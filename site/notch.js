// The page is one long zoom out of the notch. `p` is how far you've scrolled through it, from 0 to 1.
(() => {
  const $ = (id) => document.getElementById(id);
  const [stage, view, notch, light, words, hero, slot, mac, typed, sayStart, sayEnd] =
    ['stage', 'view', 'notch', 'light', 'words', 'hero', 'slot', 'mac', 'typed', 'say-start', 'say-end'].map($);
  const sentence = 'Let’s move the launch to Thursday, so there’s time to test it.'.split(' ');
  const threads = ['255,107,74', '255,190,92', '92,214,255', '255,132,150', '255,240,215'];
  const calm = matchMedia('(prefers-reduced-motion: reduce)');
  const pen = light.getContext('2d');
  // The glow: the same picture at a quarter of the size, then an eighth, and so on.
  const haze = [4, 8, 16, 32].map((shrink) => ({ shrink, pen: document.createElement('canvas').getContext('2d') }));
  document.documentElement.classList.add('js');

  const mix = (a, b, t) => a + (b - a) * t;
  // Sizes shrink evenly to the eye when they're multiplied, not subtracted.
  const zoom = (a, b, t) => a * Math.pow(b / a, t);
  const clamp = (t) => Math.min(1, Math.max(0, t));
  const between = (p, from, to) => { const t = clamp((p - from) / (to - from)); return t * t * (3 - 2 * t); };

  let box, p = -1, last = performance.now();

  function measure() {
    const w = view.clientWidth, h = view.clientHeight;
    const isTall = w / h < 0.85, isShort = h < 500;
    const spare = isShort ? 116 : 190;
    document.documentElement.classList.toggle('tall', isTall);
    const macW = Math.min(1000, w * 0.88, (h - spare) * (isTall ? 0.8 : 1.56));
    const macH = isTall ? Math.min(h - spare, macW * 1.5) : macW / 1.56;
    const slotBox = slot.getBoundingClientRect(), heroBox = hero.getBoundingClientRect();
    box = {
      w, h, macW, macH, top: Math.max(isShort ? 84 : 110, (h - macH) / 2 + 34),
      openW: isTall ? macW * 0.86 : Math.max(macW * 0.46, Math.min(290, macW * 0.84)), openH: Math.max(macW * (isTall ? 0.36 : 0.18), 104),
      shutW: macW * (isTall ? 0.28 : 0.15), shutH: macW * (isTall ? 0.05 : 0.0225),
      openR: macW * (isTall ? 0.075 : 0.026), shutR: macW * (isTall ? 0.028 : 0.009),
      // The hero is scaled while it fades, so undo that.
      slotY: (slotBox.top + slotBox.height / 2 - heroBox.top) * (h / heroBox.height), slotH: slot.offsetHeight,
    };
    mac.style.width = macW + 'px';
    mac.style.height = macH + 'px';
    mac.style.fontSize = macW / (isTall ? 30 : 78) + 'px';
    words.style.fontSize = Math.max(macW * (isTall ? 0.034 : 0.0165), 12.5) + 'px';
    // A tall frame starts just inside the edges, so its sides are never cut off.
    box.cover = isTall ? w / (macW * 1.09) : Math.max(w / macW, h / macH) * 1.25;
    sayStart.style.top = sayEnd.style.top = Math.max(18, box.top - macW * 0.014 - 78) + 'px';
  }

  function target() {
    const distance = stage.offsetHeight - view.offsetHeight;
    const raw = clamp(-stage.getBoundingClientRect().top / distance);
    // Without motion: three still pictures instead of a zoom.
    return calm.matches ? (raw < 0.25 ? 0 : raw < 0.7 ? 0.74 : 1) : raw;
  }

  function draw(now) {
    const { w, h } = box;
    const out = between(p, 0.04, 0.54), shut = between(p, 0.76, 0.85);
    const y = mix(0, box.top, out);
    const width = zoom(zoom(w, box.openW, out), box.shutW, shut);
    const height = zoom(zoom(h, box.openH, out), box.shutH, shut);

    mac.style.transform = `translate(-50%, ${y}px) scale(${zoom(box.cover, 1, out)})`;
    // One pixel up, so no sky shows between the notch and the bezel.
    notch.style.top = y - 1 + 'px';
    notch.style.width = width + 'px';
    notch.style.height = height + 1 + 'px';
    const radius = mix(mix(0, box.openR, between(out, 0, 0.3)), box.shutR, shut);
    notch.style.borderRadius = `0 0 ${radius}px ${radius}px`;

    const left = 1 - between(p, 0.05, 0.2);
    hero.style.opacity = left;
    hero.style.height = h + 'px';
    hero.style.transform = `translateX(-50%) scale(${mix(0.86, 1, left)})`;
    hero.style.transformOrigin = `50% ${box.slotY}px`;
    hero.style.visibility = left ? 'visible' : 'hidden';

    const spoken = Math.round(clamp((p - 0.5) / 0.2) * sentence.length);
    words.textContent = sentence.slice(0, spoken).join(' ');
    words.style.opacity = between(p, 0.48, 0.52) * (1 - between(p, 0.755, 0.785));
    typed.textContent = p > 0.85 ? sentence.join(' ') : '';
    sayStart.style.opacity = between(p, 0.5, 0.56) * (1 - between(p, 0.74, 0.78));
    sayEnd.style.opacity = between(p, 0.8, 0.86);

    ripple(now, width, height + 1, mix(box.slotY, box.openH * 0.34, out), zoom(box.slotH * 0.46, box.openH * 0.17, out) * (1 - shut), zoom(1.5, 0.75, out), 1 - shut);
  }

  // The same threads as RippleView in the app, with a glow that's strongest in the middle.
  function ripple(now, w, h, middle, tall, weight, strength) {
    const scale = Math.min(2, devicePixelRatio || 1);
    resize(light, w * scale, h * scale);
    pen.setTransform(scale, 0, 0, scale, 0, 0);
    pen.clearRect(0, 0, w, h);
    if (strength < 0.02) return;
    pen.globalCompositeOperation = 'lighter';
    const time = calm.matches ? 1 : now / 1000;
    const loud = 0.6 + 0.3 * Math.abs(Math.sin(time * 1.9) * Math.cos(time * 0.8));
    const paths = threads.map((_, k) => {
      const path = new Path2D();
      for (let step = 0; step <= 140; step++) {
        const u = step / 140;
        const wave = Math.sin(u * (10 + k * 2.6) + time * (1.5 + k * 0.32) + k * 1.3);
        path.lineTo(w * u, middle + Math.pow(Math.sin(Math.PI * u), 2.2) * loud * tall * wave);
      }
      return path;
    });
    bloom(w, h, paths, weight, strength * (0.35 + loud * 0.6));
    paths.forEach((path, k) => {
      pen.globalAlpha = 0.95 * strength;
      pen.lineWidth = 2 * weight;
      pen.strokeStyle = fade(pen, w, threads[k], [[0, 0], [0.5, 1], [1, 0]]);
      pen.stroke(path);
      // A bright core, only near the middle.
      pen.globalAlpha = 0.5 * strength * loud;
      pen.lineWidth = weight;
      pen.strokeStyle = fade(pen, w, '255,255,255', [[0.28, 0], [0.5, 1], [0.72, 0]]);
      pen.stroke(path);
    });
    pen.globalAlpha = 1;
  }

  // Shrinking the lines and stretching them back, over and over, blurs them with no edges left to see.
  function bloom(w, h, paths, weight, strength) {
    for (const { shrink, pen: mist } of haze) {
      resize(mist.canvas, w / shrink, h / shrink);
      mist.setTransform(1, 0, 0, 1, 0, 0);
      mist.clearRect(0, 0, mist.canvas.width, mist.canvas.height);
      mist.globalCompositeOperation = 'lighter';
      mist.imageSmoothingQuality = 'high';
    }
    const [first] = haze;
    first.pen.setTransform(first.pen.canvas.width / w, 0, 0, first.pen.canvas.height / h, 0, 0);
    first.pen.lineWidth = 7 * weight;
    paths.forEach((path, k) => {
      first.pen.strokeStyle = fade(first.pen, w, threads[k], [[0, 0], [0.22, 0.05], [0.36, 0.4], [0.5, 1], [0.64, 0.4], [0.78, 0.05], [1, 0]]);
      first.pen.stroke(path);
    });
    first.pen.setTransform(1, 0, 0, 1, 0, 0);
    const stretch = (from, to) => to.drawImage(from.canvas, 0, 0, to.canvas.width, to.canvas.height);
    for (let i = 1; i < haze.length; i++) stretch(haze[i - 1].pen, haze[i].pen);
    // The sharpest copy is left out, or the outlines would come back.
    for (let i = haze.length - 1; i > 1; i--) stretch(haze[i].pen, haze[i - 1].pen);
    first.pen.clearRect(0, 0, first.pen.canvas.width, first.pen.canvas.height);
    stretch(haze[1].pen, first.pen);
    pen.globalAlpha = Math.min(1, strength * 0.62);
    pen.drawImage(first.pen.canvas, 0, 0, w, h);
  }

  function resize(canvas, w, h) {
    const W = Math.max(1, Math.round(w)), H = Math.max(1, Math.round(h));
    if (canvas.width !== W || canvas.height !== H) { canvas.width = W; canvas.height = H; }
  }

  function fade(context, w, colour, stops) {
    const gradient = context.createLinearGradient(0, 0, w, 0);
    for (const [at, alpha] of stops) gradient.addColorStop(at, `rgba(${colour},${alpha})`);
    return gradient;
  }

  function frame(now) {
    const isNear = stage.getBoundingClientRect().bottom > 0;
    if (isNear) {
      const goal = target(), elapsed = Math.min(50, now - last);
      // Follows the scroll with a little weight, so a mouse wheel feels smooth.
      p = p < 0 || calm.matches ? goal : p + (goal - p) * (1 - Math.exp(-elapsed / 90));
      if (Math.abs(goal - p) < 0.0004) p = goal;
      draw(now);
    }
    last = now;
    requestAnimationFrame(frame);
  }

  addEventListener('resize', measure);
  // Tabbing back to a hidden link brings the start of the page back.
  hero.addEventListener('focusin', () => { if (p > 0.1) scrollTo({ top: 0 }); });
  measure();
  requestAnimationFrame(frame);
})();
