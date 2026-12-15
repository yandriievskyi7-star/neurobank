// Рендер контрольных кадров одним бандлом: node tools/stills.mjs <outDir> <scale> [frames...|marks]
import {bundle} from '@remotion/bundler';
import {renderStill, selectComposition} from '@remotion/renderer';
import fs from 'node:fs';
import path from 'node:path';

const [outDir = 'out/stills', scaleArg = '0.5', ...rest] = process.argv.slice(2);
const part = process.env.PART || '1';
const tl = JSON.parse(fs.readFileSync(`src/timeline/part${part}.json`, 'utf8'));
let frames = rest.filter((x) => /^\d+$/.test(x)).map(Number);
const labels = {};
if (!frames.length || rest.includes('marks')) {
  for (const [k, v] of Object.entries(tl.marks)) { const fr = Math.round(v * 60) + 14; frames.push(fr); labels[fr] = k; }
  for (const l of tl.lines) { const fr = Math.round(((l.start + l.end) / 2) * 60); frames.push(fr); labels[fr] = l.id; }
}
frames = [...new Set(frames)].sort((a, b) => a - b);
fs.mkdirSync(outDir, {recursive: true});
const serveUrl = await bundle({entryPoint: path.resolve('src/index.ts')});
const composition = await selectComposition({serveUrl, id: `Part${part}`, browserExecutable: '/opt/pw-browsers/chromium_headless_shell'});
const t0 = Date.now();
for (const fr of frames) {
  const out = path.join(outDir, `f${String(fr).padStart(5, '0')}.png`);
  await renderStill({serveUrl, composition, frame: Math.min(fr, composition.durationInFrames - 1), output: out, scale: Number(scaleArg),
    browserExecutable: '/opt/pw-browsers/chromium_headless_shell', chromiumOptions: {gl: 'swangle'}});
}
fs.writeFileSync(path.join(outDir, 'labels.json'), JSON.stringify(labels));
console.log(`rendered ${frames.length} stills in ${((Date.now() - t0) / 1000).toFixed(1)}s`);
