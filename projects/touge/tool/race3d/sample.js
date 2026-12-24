// 見本のページ。?hold を付けると止めたままにして、window.demo から1こまずつ描ける
import { make } from './main.js';
const $ = id => document.getElementById(id);
make($('c'), $('o')).then(d => {
  window.demo = d; const fit = () => d.size($('b').clientWidth, $('b').clientHeight, Math.min(2, devicePixelRatio || 1)); fit(); addEventListener('resize', fit);
  if (location.search.includes('hold')) { d.draw(); return; }
  let last = 0; const loop = n => { const dt = Math.min(.05, (n - last) / 1000 || 0); last = n; if (d.t >= d.END + .4) d.reset(); d.step(dt); d.draw(); requestAnimationFrame(loop); }; requestAnimationFrame(loop);
}).catch(e => { document.body.style.color = '#fff'; document.body.append(String(e.stack)); });
