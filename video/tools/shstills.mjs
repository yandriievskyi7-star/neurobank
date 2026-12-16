import {bundle} from '@remotion/bundler';
import {renderStill, selectComposition} from '@remotion/renderer';
import fs from 'node:fs';
import path from 'node:path';
const [list, outDir] = process.argv.slice(2);
const fr = JSON.parse(fs.readFileSync(list, 'utf8'));
fs.mkdirSync(outDir, {recursive: true});
const serveUrl = await bundle({entryPoint: path.resolve('src/index.ts')});
const comps = {};
const be = '/opt/pw-browsers/chromium_headless_shell';
for (const [n, f] of fr) {
  comps[n] ??= await selectComposition({serveUrl, id: `Short${n}`, browserExecutable: be});
  await renderStill({serveUrl, composition: comps[n], frame: f, output: path.join(outDir, `s${String(n).padStart(2,'0')}_${String(f).padStart(5,'0')}.png`), scale: 0.3, browserExecutable: be, chromiumOptions: {gl: 'swangle'}});
}
console.log('ok', fr.length);
