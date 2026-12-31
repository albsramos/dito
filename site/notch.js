import { calm, drawThreads, sheet } from './threads.js';
import { drawHistory, measureHistory, prompt } from './history.js';

// The page is one long zoom out of the notch. `p` is how far you've scrolled through it, from 0 to 1.
const $ = (id) => document.getElementById(id);
const [stage, view, notch, light, words, hero, slot, mac, pane, sayTalk, sayKept, sayFound] =
  ['stage', 'view', 'notch', 'light', 'words', 'hero', 'slot', 'mac', 'window', 'say-start', 'say-kept', 'say-found'].map($);
const said = document.createElement('span');
const spoken = prompt.split(' ').map((word) => {
  const span = document.createElement('span');
  span.textContent = word + ' ';
  said.append(span);
  return span;
});
words.append(said);
document.documentElement.classList.add('js');

const mix = (a, b, t) => a + (b - a) * t;
// Sizes shrink evenly to the eye when they're multiplied, not subtracted.
const zoom = (a, b, t) => a * Math.pow(b / a, t);
const clamp = (t) => Math.min(1, Math.max(0, t));
const between = (p, from, to) => { const t = clamp((p - from) / (to - from)); return t * t * (3 - 2 * t); };

// How many milliseconds the picture trails the scroll. A finger already moves smoothly, so touch needs very little.
const touch = matchMedia('(pointer: coarse)');
const trail = () => touch.matches ? 30 : 90;

let box, p = -1, last = performance.now();

function measure() {
  const w = view.clientWidth, h = view.clientHeight;
  const isTall = w / h < 0.85, isShort = h < 500;
  const spare = isShort ? 116 : 190;
  document.documentElement.classList.toggle('tall', isTall);
  const macW = Math.min(1240, w * 0.88, (h - spare) * (isTall ? 0.8 : 1.56));
  const macH = isTall ? Math.min(h - spare, macW * 1.65) : macW / 1.56;
  const slotBox = slot.getBoundingClientRect(), heroBox = hero.getBoundingClientRect();
  box = {
    w, h, macW, macH, isTall, top: Math.max(isShort ? 84 : 110, (h - macH) / 2 + 34),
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
  sayTalk.style.top = sayKept.style.top = sayFound.style.top = Math.max(18, box.top - macW * 0.014 - 78) + 'px';
  measureHistory();
}

function target() {
  const distance = stage.offsetHeight - view.offsetHeight;
  const raw = clamp(-stage.getBoundingClientRect().top / distance);
  // Without motion: four still pictures instead of a zoom.
  return calm.matches ? (raw < 0.2 ? 0 : raw < 0.48 ? 0.515 : raw < 0.75 ? 0.72 : 1) : raw;
}

function draw(now) {
  const { w, h } = box;
  const out = between(p, 0.025, 0.31), shut = between(p, 0.53, 0.6);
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

  const left = 1 - between(p, 0.03, 0.12);
  hero.style.opacity = left;
  hero.style.height = h + 'px';
  hero.style.transform = `translateX(-50%) scale(${mix(0.86, 1, left)})`;
  hero.style.transformOrigin = `50% ${box.slotY}px`;
  hero.style.visibility = left ? 'visible' : 'hidden';

  const count = between(p, 0.27, 0.32) && clamp((p - 0.3) / 0.19) * (spoken.length + 1);
  spoken.forEach((word, n) => {
    word.style.display = count > n ? '' : 'none';
    word.style.opacity = clamp(count - n);
  });
  words.style.opacity = 1 - between(p, 0.525, 0.55);
  sayTalk.style.opacity = between(p, 0.28, 0.32) * (1 - between(p, 0.52, 0.55));
  sayKept.style.opacity = between(p, 0.57, 0.61) * (1 - between(p, 0.73, 0.76));
  sayFound.style.opacity = between(p, 0.77, 0.81);

  if (p > 0.03) {
    // The window waits below the open notch, then comes up to take the note.
    pane.style.transform = `translateY(${mix(box.openH + box.macW * 0.03, box.shutH + box.macW * (box.isTall ? 0.05 : 0.025), between(p, 0.54, 0.65))}px)`;
    drawHistory({
      landed: between(p, 0.58, 0.68), opened: between(p, 0.765, 0.81), typed: clamp((p - 0.81) / 0.06), found: between(p, 0.88, 0.93),
      time: calm.matches ? 1 : now / 1000,
    });
  }

  if (shut < 0.98) ripple(now, width, height + 1, mix(box.slotY, box.openH * 0.32, out), zoom(box.slotH * 0.46, box.openH * 0.17, out) * (1 - shut), zoom(1.5, 0.75, out), 1 - shut);
  else sheet(light, width, height + 1);
}

function ripple(now, w, h, middle, tall, weight, strength) {
  const time = calm.matches ? 1 : now / 1000;
  const loud = 0.6 + 0.3 * Math.abs(Math.sin(time * 1.9) * Math.cos(time * 0.8));
  const swing = (u, k) => Math.sin(Math.PI * u) ** 2.2 * Math.sin(u * (10 + k * 2.6) + time * (1.5 + k * 0.32) + k * 1.3);
  drawThreads(sheet(light, w, h), { w, middle, tall: tall * loud, weight, strength, swing });
}

function frame(now) {
  const isNear = stage.getBoundingClientRect().bottom > 0;
  if (isNear) {
    const goal = target(), elapsed = Math.min(50, now - last);
    // Follows the scroll with a little weight, so a mouse wheel feels smooth.
    p = p < 0 || calm.matches ? goal : p + (goal - p) * (1 - Math.exp(-elapsed / trail()));
    if (Math.abs(goal - p) < 0.0004) p = goal;
    draw(now);
  }
  last = now;
  requestAnimationFrame(frame);
}

addEventListener('resize', measure);
document.fonts?.ready.then(measure);
// Tabbing back to a hidden link brings the start of the page back.
hero.addEventListener('focusin', () => { if (p > 0.1) scrollTo({ top: 0 }); });
measure();
requestAnimationFrame(frame);
