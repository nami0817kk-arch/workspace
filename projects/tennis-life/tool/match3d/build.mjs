// assets/match.html を作り直す。このフォルダの .js か page.html を直したら回す。
//   npm i --prefix <どこか> three@0.170.0 esbuild@0.28.2   （リポジトリには入れない）
//   NODE_PATH=<どこか>/node_modules node tool/match3d/build.mjs
// アプリの中では file:// で開くので、外の読み込みも import も使えない。全部を1つに束ねる。
import { createRequire } from 'node:module';
import { readFileSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

const modules = process.env.NODE_PATH, { build } = createRequire(modules + '/x.js')('esbuild'), here = fileURLToPath(new URL('.', import.meta.url));
const { outputFiles } = await build({
  entryPoints: [here + 'main.js'], bundle: true, minify: true, format: 'iife', target: 'safari15', charset: 'utf8', write: false,
  loader: { '.glb': 'binary', '.mp3': 'binary' }, nodePaths: [modules], alias: { 'three/addons': modules + '/three/examples/jsm' }, legalComments: 'inline',
});
const code = outputFiles[0].text.replaceAll('</script', '<\\/script'), page = readFileSync(here + 'page.html', 'utf8');
if (!page.includes('/*CODE*/')) throw new Error('page.html に差し込む所が無い');
writeFileSync(here + '../../assets/match.html', page.replace('/*CODE*/', () => code));
console.log('assets/match.html', Math.round(code.length / 1024), 'KB');
