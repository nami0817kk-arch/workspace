// 簡素化（2026-12-09）A：出来事は大きいものだけ・手を打つ知らせ・練習は重点1つ
module.exports = (YA, ok) => {
  const w = YA.newWorld(77);
  const roll0 = YA.rollEvents;
  const seen = [];
  YA.rollEvents = function (ww) { const o = roll0.apply(this, arguments); for (const e of o) seen.push(e); return o; };
  let g = 0;
  try { while (w.year < 4 && g++ < 300) YA.simulate(w, { until: 'week', stopOnImportant: false }); } finally { YA.rollEvents = roll0; }
  const ids = new Set(seen.map((e) => e.id));
  console.log('簡素化A：3年で出た出来事', seen.length, [...ids].join(','));
  ok(seen.length > 0 && seen.every((e) => YA.eventKept(w, e)), '出来事は許可した種類だけが出る');
  ok(seen.filter((e) => e.id === 'ms').every((e) => e.ms === 'star') && seen.filter((e) => e.id === 'scene').every((e) => e.sc === 'enter' || e.sc === 'grad'), '節目の会話は最初の話だけ・場面は入学式と卒業式だけ');
  ok(ids.has('dir'), '強化部長との面談が出来事で届く');
  ok(seen.length / (3 * 40) <= 3, '出来事は週に平均3件まで（' + (seen.length / 120).toFixed(2) + '件/週）');
  const ps = Object.values(w.players);
  ok(ps.some((p) => p.kc && p.kc.self), '本人の言葉は面談なしで届く');
  // 手を打つ知らせ：読むだけの知らせは出さない
  const act = YA.actNotices(w);
  ok(Array.isArray(act) && act.every((n) => n.tier === 1 && YA.ACT_NOTE.some((re) => re.test(n.text))), '手を打つ知らせは怪我・出場停止・退団だけ');
  const a = ps.find((p) => p.team === 'A');
  w.inbox.push({ week: w.week, year: w.year, tier: 1, text: a.name + 'が怪我から復帰した。', pid: a.id });
  w.inbox.push({ week: w.week, year: w.year, tier: 1, text: 'リーグ戦に勝った。' });
  ok(YA.actNotices(w).length === act.length, '復帰や試合結果の知らせは、手を打つ知らせに入らない');
  w.inbox.push({ week: w.week, year: w.year, tier: 1, text: a.name + 'が退団を申し出た。', pid: a.id });
  ok(YA.actNotices(w).length === act.length + 1, '退団の知らせは手を打つ知らせに入る');
  // 練習：重点は変えるまで続く
  const tf = Object.keys(YA.TEAM_FOCUS)[1];
  w.plan.teamFocus = tf;
  YA.autoPlan(w);
  ok(w.plan.teamFocus === tf, 'チームの重点は、おまかせで組み直しても変わらない');
};
