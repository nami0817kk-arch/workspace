// レースの3Dの見本を1つの html にまとめる。
//   npm i --prefix <どこか> three@0.170.0 esbuild@0.28.2   （リポジトリには入れない）
//   NODE_PATH=<どこか>/node_modules node tool/race3d/build.mjs
import { createRequire } from 'node:module'; import { readFileSync, writeFileSync } from 'node:fs'; import { fileURLToPath } from 'node:url';
const modules = process.env.NODE_PATH, { build } = createRequire(modules + '/x.js')('esbuild'), here = fileURLToPath(new URL('.', import.meta.url));
const { outputFiles } = await build({ entryPoints: [here + 'sample.js'], bundle: true, minify: true, format: 'iife', target: 'safari15', charset: 'utf8', write: false, loader: { '.glb': 'binary', '.webp': 'dataurl' }, nodePaths: [modules], alias: { 'three/addons': modules + '/three/examples/jsm' }, legalComments: 'inline' });
const code = outputFiles[0].text.replaceAll('</script', '<\\/script'), page = readFileSync(here + 'page.html', 'utf8'); if (!page.includes('/*CODE*/')) throw new Error('page.html に差し込む所が無い');
const out = here + '../../prototype/race3d.html'; writeFileSync(out, page.replace('/*CODE*/', () => code)); console.log(out, Math.round(code.length / 1024), 'KB');
