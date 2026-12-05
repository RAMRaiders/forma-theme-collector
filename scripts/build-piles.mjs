// Draws the home's piles once: for each kind of system (Forma's: console, portable, computer,
// virtual, educational…), the best sellers of its best-selling systems heaped as arranged by hand
// (each in its own place, turned its own way, a shadow under it), into godot/art/piles/<kind>.webp.
// The theme shows these as they are: the same whoever's library, nothing scraped, nothing composed
// on the box. Run after scripts/fetch-systems.sh (npm run piles); commit what it makes.
import { mkdir, readFile, readdir, access } from 'node:fs/promises';
import sharp from 'sharp';

const root = new URL('../', import.meta.url);
const systems = new URL('systems/', root);
const out = new URL('godot/art/piles/', root);

// The pile's picture, as big as the home shows it.
const SIZE = { width: 540, height: 560 };
const MIDDLE = { x: SIZE.width / 2, y: SIZE.height / 2 };
// Where each picture lies, the first on top: its middle from the pile's, its turn, its longest side.
const PLACES = [
  { x: 0, y: 18, turn: -6, size: 250 },
  { x: -122, y: -64, turn: 14, size: 218 },
  { x: 124, y: -58, turn: -15, size: 218 },
  { x: -132, y: 98, turn: -11, size: 206 },
  { x: 130, y: 102, turn: 12, size: 206 },
  { x: 4, y: -150, turn: 5, size: 196 },
  { x: -30, y: 176, turn: 19, size: 196 },
  { x: 178, y: 22, turn: -24, size: 186 },
  { x: -180, y: 8, turn: 22, size: 186 },
];
const MOST = PLACES.length;

const exists = (url) => access(url).then(() => true, () => false);

// Forma's kinds: Batocera's hardware words, but fantasy consoles and homebrew machines are
// virtual consoles, learning machines for children educational ones (as Forma's core files them).
const VIRTUAL = ['pico8', 'tic80', 'wasm4', 'lowresnx', 'uzebox'];
const EDUCATIONAL = ['vsmile', 'socrates', 'beena', 'pico', 'segaai'];
const kindOf = (id, hardware) => (VIRTUAL.includes(id) ? 'virtual' : EDUCATIONAL.includes(id) ? 'educational' : hardware);

// `~49.1 million` → 49100000; nothing known → 0.
function sold(info) {
  const said = String(info?.specs?.unitsSold ?? '');
  const m = said.replace(/,/g, '').match(/([\d.]+)\s*(million|thousand)?/i);
  if (!m) return 0;
  return Number(m[1]) * (/million/i.test(m[2] ?? '') ? 1e6 : /thousand/i.test(m[2] ?? '') ? 1e3 : 1);
}

async function info(id) {
  try {
    return JSON.parse(await readFile(new URL(`${id}/info.json`, systems), 'utf8'));
  } catch {
    return {};
  }
}

// Each kind's systems Cyber has pictures of, best-selling first (then oldest).
async function kinds() {
  const rows = (await readFile(new URL('batocera-systems.tsv', systems), 'utf8')).trim().split('\n').slice(1);
  const here = new Set(await readdir(systems));
  const out = {};
  for (const row of rows) {
    const [id, , , year, hardware] = row.split('\t');
    if (!here.has(id) || !hardware) continue;
    (out[kindOf(id, hardware)] ??= []).push({ id, year: Number(year) || 9999, sold: sold(await info(id)) });
  }
  for (const list of Object.values(out)) list.sort((a, b) => b.sold - a.sold || a.year - b.year);
  return out;
}

// A kind's pictures, as files: every system's first best seller, then every second, then every
// third; a kind with none, its machines' photos; one with no photos either, their logos.
async function pictures(list) {
  const files = [];
  for (let n = 1; n <= 3; n++) {
    for (const s of list) {
      if (files.length === MOST) return files;
      const file = new URL(`${s.id}/bestsellers/${n}.webp`, systems);
      if (await exists(file)) files.push(file);
    }
  }
  for (const own of ['photo.webp', 'logo.webp']) {
    if (files.length) break;
    for (const s of list) {
      if (files.length === MOST) break;
      const file = new URL(`${s.id}/${own}`, systems);
      if (await exists(file)) files.push(file);
    }
  }
  return files;
}

// One picture laid: turned, and its shadow (its own shape, dark and soft, a little below).
async function lay(file, place, grow) {
  const longest = Math.round(place.size * grow);
  const turned = await sharp(file.pathname)
    .resize(longest, longest, { fit: 'inside' })
    .rotate(place.turn, { background: { r: 0, g: 0, b: 0, alpha: 0 } })
    .png()
    .toBuffer({ resolveWithObject: true });
  const { width, height } = turned.info;
  const shadow = await sharp(turned.data)
    .ensureAlpha()
    .linear([0, 0, 0, 0.6], [0, 0, 0, 0])
    .blur(7)
    .png()
    .toBuffer();
  const left = Math.round(MIDDLE.x + place.x * (grow > 1 ? 0.72 : 1) - width / 2);
  const top = Math.round(MIDDLE.y + place.y * (grow > 1 ? 0.72 : 1) - height / 2);
  return [
    { input: shadow, left: left + 7, top: top + 11 },
    { input: turned.data, left, top },
  ];
}

async function pile(kind, files) {
  // Fewer lie bigger and closer.
  const grow = files.length <= 2 ? 1.45 : files.length <= 4 ? 1.22 : 1;
  const layers = [];
  for (let n = files.length - 1; n >= 0; n--) layers.push(...(await lay(files[n], PLACES[n], grow)));
  // Pictures reaching past the edge are cut there.
  const parts = await Promise.all(layers.map(async (layer) => {
    const meta = await sharp(layer.input).metadata();
    const left = Math.max(0, layer.left);
    const top = Math.max(0, layer.top);
    const width = Math.min(meta.width - (left - layer.left), SIZE.width - left);
    const height = Math.min(meta.height - (top - layer.top), SIZE.height - top);
    if (width <= 0 || height <= 0) return null;
    const input = await sharp(layer.input).extract({ left: left - layer.left, top: top - layer.top, width, height }).png().toBuffer();
    return { input, left, top };
  }));
  await sharp({ create: { ...SIZE, channels: 4, background: { r: 0, g: 0, b: 0, alpha: 0 } } })
    .composite(parts.filter(Boolean))
    .webp({ quality: 86, alphaQuality: 90 })
    .toFile(new URL(`${kind}.webp`, out).pathname);
}

await mkdir(out, { recursive: true });
for (const [kind, list] of Object.entries(await kinds())) {
  const files = await pictures(list);
  if (!files.length) continue;
  await pile(kind, files);
  console.log(`${kind}: ${files.length} pictures (${list.slice(0, 4).map((s) => s.id).join(', ')}…)`);
}
