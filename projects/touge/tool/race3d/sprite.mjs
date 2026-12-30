// 選手の絵を作る道具。1) NODE_PATH=<build.mjs と同じ> node sprite.mjs <出す先.js>  2) それを読んだページで await sprite('hero', 'side', {…}) → canvas
// 出した絵は assets/game/ の ride_*.webp（10こま横並び。720 で描いて 360 に縮める）と me_*.webp
// 走る絵の姿勢・表情と、ほかの学校の選手の設定は sprite.js の sheet()
import { createRequire } from 'node:module'; import { fileURLToPath } from 'node:url';
const modules = process.env.NODE_PATH, { build } = createRequire(modules + '/x.js')('esbuild');
await build({ entryPoints: [fileURLToPath(new URL('./sprite.js', import.meta.url))], bundle: true, minify: true, format: 'iife', outfile: process.argv[2], loader: { '.glb': 'binary', '.webp': 'dataurl' }, nodePaths: [modules], alias: { 'three/addons': modules + '/three/examples/jsm' } });
