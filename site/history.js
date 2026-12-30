// Dito's window on the page: a day of prompts, a new one landing on top, then a search finding two of them.
import { drawThreads, sheet } from './threads.js';

export const prompt = 'Let’s run a code review here with the parallel code review skill. Make sure we’re following the feature layout and using the component library we’ve been building.';
const SEARCH = 'library';
// `hour` is where the note stands on the day's line, `swells` where its own wave rises.
const NOTES = [
  { time: '17:42', hour: 17.7, swells: [[0.22, 0.1], [0.5, 0.12], [0.8, 0.09]], text: prompt },
  { time: '16:20', hour: 16.33, swells: [[0.3, 0.16], [0.72, 0.1]], text: 'Use the /pr-review skill and pay special attention to how the code is structured: what’s reusable, what’s repeated, and what should be a component of its own.' },
  { time: '14:06', hour: 14.1, swells: [[0.18, 0.08], [0.42, 0.09], [0.7, 0.14]], text: 'Let’s start building this feature. Before any code, make a mock-up in a nice artifact, so I can see how it’s actually going to look. Take inspiration from this component library.' },
  { time: '11:36', hour: 11.6, swells: [[0.35, 0.2], [0.75, 0.08]], text: 'I’m just thinking out loud here. What if every side project had a live demo instead of a screenshot? Give me three ways to do it, and tell me which one you’d pick.' },
  { time: '9:24', hour: 9.4, swells: [[0.25, 0.12], [0.6, 0.18]], text: 'The goal is one simple flow from start to finish. Make sure you follow the /react-component and /ui-audit skills, and ask me if anything is unclear.' },
];
const $ = (id) => document.getElementById(id);
const [list, day, find, query, today, allDays] = ['notes', 'day', 'find', 'query', 'today', 'all-days'].map($);
const icon = (name) => `<svg><use href="#${name}"/></svg>`;
const hill = (u, middle, width) => Math.exp(-(((u - middle) / width) ** 2));
const ENDS = [[0, 0], [0.07, 1], [0.93, 1], [1, 0]];

const rows = NOTES.map((note) => {
  const row = document.createElement('div');
  row.className = 'note';
  row.innerHTML = `<canvas></canvas><p>${note.text.replace(/\/[\w-]+/g, '<span class="command">$&</span>').replace(SEARCH, `<mark>${SEARCH}</mark>`)}</p><footer><span></span>${icon('copy')}${icon('pin')}${icon('trash')}</footer>`;
  list.append(row);
  return { ...note, row, wave: row.firstChild, stamp: row.querySelector('footer span'), isFound: note.text.includes(SEARCH), tall: 0 };
});

/** After the page changes size: how tall each note is now, and its wave drawn to fit. */
export function measureHistory() {
  rows.forEach((note, n) => {
    note.tall = note.row.offsetHeight;
    const w = note.wave.offsetWidth, h = note.wave.offsetHeight;
    if (!w) return;
    const swing = (u, k) => Math.sin(Math.PI * u) ** 0.6 * note.swells.reduce((sum, [at, wide]) => sum + hill(u, at, wide), 0)
      * Math.sin(u * (13 + k * 3.4) + n * 2.3 + k * 1.3);
    drawThreads(sheet(note.wave, w, h), { w, middle: h / 2, tall: h * 0.38, weight: w / 150, swing, ends: ENDS, rings: 5 });
  });
}

/**
 * `landed` is how far the new note has come in, `opened` the search field, `typed` the word in it, and `found` the
 * list closing up on what matches. All from 0 to 1.
 */
export function drawHistory({ landed, opened, typed, found, time }) {
  let y = 0;
  rows.forEach((note, n) => {
    const shown = n ? 1 : landed, kept = note.isFound ? 1 : 1 - found;
    note.row.style.transform = `translateY(${y - (1 - shown) * 24}px)`;
    note.row.style.opacity = (n ? 1 : Math.max(0, landed * 1.6 - 0.6)) * (note.isFound ? 1 : Math.max(0, 1 - found * 2));
    note.stamp.textContent = (found > 0.5 ? 'Today at ' : '') + note.time;
    y += note.tall * shown * kept;
  });
  list.style.setProperty('--found', found);
  today.style.opacity = Math.max(0, 1 - found * 2);
  allDays.style.opacity = Math.max(0, found * 2 - 1);

  find.style.setProperty('--open', opened);
  const letters = SEARCH.slice(0, Math.round(typed * SEARCH.length));
  query.textContent = letters || 'Search history';
  query.classList.toggle('empty', !letters);

  const w = day.offsetWidth, h = day.offsetHeight;
  const swells = rows.map((note, n) => [(note.hour - 8) / 12, (n ? 0.9 : landed) * (note.isFound ? 1 : 1 - found * 0.9)]);
  const swing = (u, k) => (0.02 + swells.reduce((sum, [at, high]) => sum + high * hill(u, at, 0.042), 0))
    * Math.sin(u * (32 + k * 8.3) + time * (0.7 + k * 0.15) + k * 1.3);
  drawThreads(sheet(day, w, h), { w, middle: h / 2, tall: h * 0.4, weight: Math.max(0.55, w / 1100), swing, ends: ENDS, rings: 6, steps: 260 });
}
