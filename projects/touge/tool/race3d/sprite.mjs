// 選手の絵を作る道具。1) NODE_PATH=<build.mjs と同じ> node sprite.mjs <出す先.js>  2) それを読んだページで await sprite('hero', 'side', {…}) → canvas
// 出した絵は assets/game/ の ride_*.webp（10こま横並び。720 で描いて 360 に縮める）と me_*.webp
// 姿勢（すべて 'side'）: ride_ {push:.4,yaw:.45,mood:{focus:1}} ／ up_ 立ちこぎ {stand:1,push:.7,yaw:.45,mood:{grit:1,focus:.6}} ／ low_ 伏せる {push:.5,tuck:1,pitch:-.05,yaw:.45,mood:{grit:.6,focus:.6}}。yaw で顔だけ少し手前へ向ける（真横だと表情が見えない）
// ほかの学校（tool/way_art.py の元。foe0=kijima foe1=iguchi foe2=hayase）: foeNu {stand:1,push:.7,yaw:.45} ／ foeNl {push:.5,tuck:1,yaw:.45}。look:{cap} で頭の色を 0xf7f7f4・0x1f9a82・0x20262e
import { createRequire } from 'node:module'; import { fileURLToPath } from 'node:url';
const modules = process.env.NODE_PATH, { build } = createRequire(modules + '/x.js')('esbuild');
await build({ entryPoints: [fileURLToPath(new URL('./sprite.js', import.meta.url))], bundle: true, minify: true, format: 'iife', outfile: process.argv[2], loader: { '.glb': 'binary', '.webp': 'dataurl' }, nodePaths: [modules], alias: { 'three/addons': modules + '/three/examples/jsm' } });
