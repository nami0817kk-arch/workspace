// レースの3Dを assets/game/scene.js の1つにまとめる。このフォルダの .js・rider.glb・art/ を直したら回す。
//   npm i --prefix <どこか> three@0.170.0 esbuild@0.28.2   （リポジトリには入れない）
//   NODE_PATH=<どこか>/node_modules node tool/race3d/build.mjs
// アプリの中では file:// で開くので、外の読み込みも import も使えない。
import { createRequire } from 'node:module'; import { writeFileSync } from 'node:fs'; import { fileURLToPath } from 'node:url';
const modules = process.env.NODE_PATH, { build } = createRequire(modules + '/x.js')('esbuild'), here = fileURLToPath(new URL('.', import.meta.url));
const { outputFiles } = await build({ entryPoints: [here + 'main.js'], bundle: true, minify: true, format: 'iife', target: 'safari15', charset: 'utf8', write: false, loader: { '.glb': 'binary', '.webp': 'dataurl' }, nodePaths: [modules], alias: { 'three/addons': modules + '/three/examples/jsm' }, legalComments: 'inline', banner: { js: '// tool/race3d/build.mjs が作る。手で直さない' } });
writeFileSync(here + '../../assets/game/scene.js', outputFiles[0].text); console.log('assets/game/scene.js', Math.round(outputFiles[0].text.length / 1024), 'KB');
