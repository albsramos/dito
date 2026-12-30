// Dito's threads of light, as WaveThreads draws them in the app.
const COLOURS = ['255,107,74', '255,190,92', '92,214,255', '255,132,150', '255,240,215'];

export const calm = matchMedia('(prefers-reduced-motion: reduce)');

/** Readies a canvas `w` by `h` for drawing, sharp on any screen, and hands back its pen. */
export function sheet(canvas, w, h) {
  const scale = Math.min(2, devicePixelRatio || 1), pen = canvas.getContext('2d');
  const W = Math.max(1, Math.round(w * scale)), H = Math.max(1, Math.round(h * scale));
  if (canvas.width !== W || canvas.height !== H) { canvas.width = W; canvas.height = H; }
  pen.setTransform(scale, 0, 0, scale, 0, 0);
  pen.clearRect(0, 0, w, h);
  return pen;
}

/**
 * Draws the threads across `w`. `swing(u, k)` is how high thread `k` stands at `u` along it, from -1 to 1.
 * Each glows along its length, most where it swings highest. `ends` is how the line itself fades, side to side.
 */
export function drawThreads(pen, { w, middle, tall, weight, strength = 1, swing, ends = [[0, 0], [0.5, 1], [1, 0]], rings = 11, steps = 150 }) {
  pen.globalCompositeOperation = 'lighter';
  pen.lineJoin = 'round';
  COLOURS.forEach((colour, k) => {
    const path = new Path2D(), heat = [];
    for (let step = 0; step <= steps; step++) path.lineTo(w * step / steps, middle + swing(step / steps, k) * tall);
    for (let step = 0; step <= 40; step++) {
      const u = step / 40;
      heat.push([u, Math.sin(Math.PI * u) ** 2 * (0.25 + 0.75 * Math.min(1, swing(u, k) ** 2))]);
    }
    // Many faint layers, each a little wider, so the light falls away with no edge to see.
    pen.strokeStyle = fade(pen, w, colour, heat);
    for (let ring = 1; ring <= rings; ring++) {
      const reach = ring * 11 / rings;
      pen.globalAlpha = 0.13 * (11 / rings) * (1 - reach / 12) ** 1.6 * strength;
      pen.lineWidth = (2 + reach * reach * 0.2) * weight;
      pen.stroke(path);
    }
    pen.globalAlpha = 0.9 * strength;
    pen.lineWidth = 2 * weight;
    pen.strokeStyle = fade(pen, w, colour, ends);
    pen.stroke(path);
  });
  pen.globalAlpha = 1;
}

function fade(pen, w, colour, stops) {
  const gradient = pen.createLinearGradient(0, 0, w, 0);
  for (const [at, alpha] of stops) gradient.addColorStop(at, `rgba(${colour},${alpha.toFixed(3)})`);
  return gradient;
}
