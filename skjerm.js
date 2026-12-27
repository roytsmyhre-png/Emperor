// Tegning: vektorfigurer, terreng, krigståke og minikart. Alt tegnes i den oppløsningen skjermen faktisk bruker.
const Skjerm = (() => {
  const M = Motor, K = '#15131c', FONT = '"Barlow Condensed","Arial Narrow",sans-serif', TAU = Math.PI * 2;
  const NEUTRAL = { color: '#8b8792', light: '#c3bfca' };
  const who = o => o < 0 ? NEUTRAL : M.S.players[o];
  const rgb = h => [1, 3, 5].map(k => parseInt(h.slice(k, k + 2), 16));
  const mix = (a, b, t) => { const p = rgb(a), q = rgb(b); return '#' + p.map((v, i) => Math.round(v + (q[i] - v) * t).toString(16).padStart(2, '0')).join(''); };
  const hash = (x, y) => { let h = (x * 374761393 + y * 668265263) | 0; h = Math.imul(h ^ (h >>> 13), 1274126177); return ((h ^ (h >>> 16)) >>> 0) / 4294967296; };
  const canvas = (w, h) => { const c = document.createElement('canvas'); c.width = w; c.height = h; return c; };

  // ---------- Figurer ----------
  // Hver figur tegnes i et rutenett på 64 x 64. c: o spillerfarge, l lys, d mørk.
  function kit(g) {
    const done = (f, w, s) => { if (f) { g.fillStyle = f; g.fill(); } if (w) { g.lineWidth = w; g.strokeStyle = s; g.stroke(); } };
    const lin = (a, b, cols) => { const q = g.createLinearGradient(...a, ...b); cols.forEach((c, i) => q.addColorStop(i / (cols.length - 1), c)); return q; };
    g.lineJoin = g.lineCap = 'round';
    return {
      g,
      p(d, f, w = 2, s = K) { const q = new Path2D(d); if (f) { g.fillStyle = f; g.fill(q); } if (w) { g.lineWidth = w; g.strokeStyle = s; g.stroke(q); } },
      r(x, y, w, h, f, r = 0, lw = 2) { g.beginPath(); g.roundRect(x, y, w, h, r); done(f, lw, K); },
      c(x, y, r, f, lw = 2) { g.beginPath(); g.arc(x, y, r, 0, TAU); done(f, lw, K); },
      e(x, y, a, b, f, lw = 2) { g.beginPath(); g.ellipse(x, y, a, b, 0, 0, TAU); done(f, lw, K); },
      v: (a, b, ...cols) => lin([0, a], [0, b], cols), h: (a, b, ...cols) => lin([a, 0], [b, 0], cols),
      sh(x, y, a, b) { g.beginPath(); g.ellipse(x, y, a, b, 0, 0, TAU); g.fillStyle = 'rgba(12,16,28,.32)'; g.fill(); },
      at(x, y, a, f) { g.save(); g.translate(x, y); g.rotate(a); f(); g.restore(); },
    };
  }
  const STEEL = ['#e6eaee', '#a4acb6', '#6a727e'], GLASS = ['#d8f6ff', '#4b9ccb'];
  // Skrog med lys kant, mørk bunn og bølger i vannlinjen
  function hull(k, c, d, top, y = 51) {
    k.p(d, k.v(top, 58, c.l, c.o, c.o, c.d));
    k.g.save(); k.g.clip(new Path2D(d)); k.r(0, y, 64, 12, '#6d2530', 0, 0); k.p(`M0 ${top + 3.6}H64`, null, 1.2, 'rgba(255,255,255,.55)'); k.g.restore(); k.p(d, null, 2);
    k.p('M2 56q4 -4 8 0t8 0t8 0t8 0t8 0t8 0t8 0t6 -1V61H2Z', 'rgba(63,136,222,.92)', 0); k.p('M2 56q4 -4 8 0t8 0t8 0t8 0t8 0t8 0t8 0t4 -1', null, 1.7, '#e4f6ff');
  }
  const gun = (k, x, y, s, dir = 1) => { // kanontårn med to løp
    k.g.save(); k.g.translate(x, y); k.g.scale(s * dir, s); k.p('M3 -4L15 -7M3 -1.5L15 -4.5', null, 3.2); k.p('M3 -4L15 -7M3 -1.5L15 -4.5', null, 1.4, '#c3cad2'); k.p('M-7 2V-3Q-6 -7 0 -7Q5 -6 7 2Z', k.v(-7, 2, ...STEEL), 1.8); k.g.restore();
  };
  const panes = (k, x, y, n, step = 4, w = 2.4, h = 2.6) => { for (let i = 0; i < n; i++) k.r(x + i * step, y, w, h, '#ffe9a3', .4, 0); };
  const flag = (k, c, x, y, h = 14) => { k.p(`M${x} ${y}v${-h}`, null, 1.8); k.p(`M${x} ${y - h}q4 -2 7 0t6 0v7q-3 2 -6 0t-7 0Z`, k.h(x, x + 13, c.l, c.o, c.d), 1.4); };
  const ART = {
    army(k, c) {
      k.sh(32, 59, 20, 4);
      k.r(21, 47, 9, 11, '#3f4250', 2); k.r(34, 47, 9, 11, '#3f4250', 2); k.r(18.5, 55, 12, 5, '#2a2430', 2); k.r(33.5, 55, 12, 5, '#2a2430', 2);
      k.p('M17 50L19 36Q24 31 32 31Q40 31 45 36L47 50Q32 54 17 50Z', k.h(15, 49, c.l, c.o, c.d));
      k.p('M24 32L38 50', null, 3, '#6b4b2c'); k.p('M17.5 47Q32 51 46.5 47', null, 3.4, '#4a3524'); k.r(29.5, 46.8, 5, 4.2, '#e8c257', .8, 1);
      k.r(27, 27, 10, 7, '#d9a47e', 3, 1.5); k.e(32, 23, 9, 9.5, k.h(22, 42, '#ffd9b8', '#f0bb92', '#c98d66'));
      k.c(28.4, 24, 1.2, K, 0); k.c(35.6, 24, 1.2, K, 0); k.p('M29.5 28.4Q32 29.8 34.5 28.4', null, 1.2, '#7d4632');
      k.p('M15.5 22.5Q17 5 32 5Q47 5 48.5 22.5Q32 16.5 15.5 22.5Z', k.v(4, 23, c.l, c.o, c.d)); k.p('M22 12Q25 8.3 30 8', null, 2.2, 'rgba(255,255,255,.7)'); k.p('M18 19.5Q32 14.5 46 19.5', null, 1.2, 'rgba(21,19,28,.45)');
      k.at(32, 42, -.52, () => { k.p('M-26 -2.5L-13 -2.5L-10 -3H4V2.5H-10L-14 3L-25 6Z', k.v(-3, 6, '#b97a43', '#6e4223')); k.r(4, -2.6, 23, 3, k.v(-3, 1, '#aab2bc', '#565e69'), 1, 1.5); k.r(-4, 2.2, 3.5, 6, '#4a505a', .6, 1.4); k.r(-3, -5.5, 8, 2.2, '#5a626d', 1, 1.2); });
      k.p('M19 37Q12 43 20 48', null, 8.4); k.p('M19 37Q12 43 20 48', null, 5.2, c.o); k.p('M45 37Q49 41 42 38', null, 8.4); k.p('M45 37Q49 41 42 38', null, 5.2, c.d);
      k.c(21.5, 47.6, 3, '#f0bb92', 1.6); k.c(41, 37.4, 3, '#f0bb92', 1.6);
    },
    general(k, c) {
      k.sh(32, 59, 21, 4);
      k.r(21, 49, 9, 9, '#33323d', 2); k.r(34, 49, 9, 9, '#33323d', 2); k.r(18.5, 55, 12, 5, '#211d29', 2); k.r(33.5, 55, 12, 5, '#211d29', 2);
      k.p('M16 53L18 37Q23 32 32 32Q41 32 46 37L48 53Q32 57 16 53Z', k.h(14, 50, c.l, c.o, c.d)); k.p('M32 35V54', null, 1.4, 'rgba(21,19,28,.5)');
      k.p('M27 32.5L32 41L37 32.5Z', '#fff', 1.4); k.p('M31 34.5H33L34 41L32 43.5L30 41Z', '#33323d', .8);
      for (const y of [44, 49]) for (const x of [28.6, 35.4]) k.c(x, y, 1.3, '#ffd84a', .8);
      k.p('M20 37L31 51', null, 3.6); k.p('M20 37L31 51', null, 2, '#ffd84a'); for (const [x, q] of [[38.6, '#e2483a'], [42, '#4b9ccb'], [45.2, '#58b04a']]) k.r(x - 1.5, 39.4, 3, 2.6, q, .3, .8); k.c(40.4, 46, 2.4, '#ffd84a', 1.1);
      k.p('M19 38Q11 44 18 50', null, 8.4); k.p('M19 38Q11 44 18 50', null, 5.2, c.o); k.p('M45 38Q53 41 50 33', null, 8.4); k.p('M45 38Q53 41 50 33', null, 5.2, c.d);
      k.c(19, 50.4, 3, '#fff', 1.5); k.at(51, 27, .35, () => { k.r(-2.2, -12, 4.4, 20, k.h(-3, 3, '#a56a3a', '#5a3b22'), 1.4, 1.7); k.r(-2.8, -13.4, 5.6, 3.6, '#ffd84a', 1, 1.4); k.r(-2.8, 5.8, 5.6, 3.4, '#ffd84a', 1, 1.4); }); k.c(50, 31, 3, '#fff', 1.5);
      for (const x of [15.5, 40.5]) { k.r(x, 34, 8, 4, '#ffd84a', 1.8, 1.4); for (let i = 0; i < 3; i++) k.p(`M${x + 1.8 + i * 2.2} 38v2.2`, null, 1, '#c99a1e'); }
      k.e(32, 24, 9, 9.5, k.h(22, 42, '#ffd9b8', '#f0bb92', '#c98d66')); k.c(28.4, 24, 1.2, K, 0); k.c(35.6, 24, 1.2, K, 0); k.p('M26.5 28.8Q29.4 26.2 32 28Q34.6 26.2 37.5 28.8Q34 30 32 29.2Q30 30 26.5 28.8Z', '#e8e8ec', 1);
      k.p('M14.5 12Q32 -2 49.5 12Q48 17 43 18H21Q16 17 14.5 12Z', k.v(3, 18, c.l, c.o, c.d)); k.r(21, 15.4, 22, 4.4, '#33323d', 1, 1.6); k.p('M21 17.6H43', null, 1.2, '#ffd84a'); k.p('M20 19.8Q32 26 44 19.8Q32 21.4 20 19.8Z', '#211d29', 1.5);
      k.p('M32 6.6l1.5 3 3.3.5-2.4 2.3.6 3.3-3-1.6-3 1.6.6-3.3-2.4-2.3 3.3-.5Z', '#ffd84a', 1.1);
    },
    tank(k, c) {
      k.sh(32, 58, 28, 4);
      k.r(4, 40, 56, 17, k.v(40, 57, '#5b5f6a', '#26242e'), 8.5); for (let i = 0; i < 11; i++) k.r(8 + i * 4.6, 54.4, 2.4, 2, '#8a8f9a', .4, 0);
      for (let i = 0; i < 5; i++) { k.c(12.5 + i * 9.8, 48.5, 4.6, k.v(44, 53, ...STEEL), 1.6); k.c(12.5 + i * 9.8, 48.5, 1.5, '#3a3f49', 0); }
      k.p('M3 41L9 31H49L61 38.5L59 43H4Z', k.v(31, 43, c.l, c.o, c.d)); k.p('M11 33.4H48', null, 1.3, 'rgba(255,255,255,.6)'); k.p('M22 31V42M42 31V42', null, 1, 'rgba(21,19,28,.35)');
      k.r(41, 20.5, 19, 5.2, k.v(20, 26, ...STEEL), 1.6); k.r(57, 18.8, 5.5, 8.6, k.v(19, 28, ...STEEL), 1.6);
      k.p('M13 31.5Q14 17 22 15.5H38Q44 16.5 47 31.5Z', k.v(15, 32, c.l, c.o, c.d)); k.p('M20 19Q22 17.6 27 17.6', null, 2, 'rgba(255,255,255,.7)');
      k.r(23, 11.5, 12, 4.6, k.v(11, 16, c.l, c.d), 2, 1.7); k.p('M17 17L10 4', null, 1.3); k.c(10, 4, 1.2, c.l, .8);
      k.p('M30 20.6l1.7 3.4 3.7.4-2.8 2.5.8 3.7-3.4-1.9-3.4 1.9.8-3.7-2.8-2.5 3.7-.4Z', '#fff', 1.2);
    },
    artillery(k, c) {
      k.sh(28, 58, 26, 4);
      k.p('M26 44L4 57', null, 7); k.p('M26 44L4 57', null, 3.6, '#7d8590'); k.p('M3 52L7 60', null, 5); k.p('M3 52L7 60', null, 2.2, '#a4acb6');
      k.at(28, 35, -.62, () => { k.r(-14, -5, 26, 10, k.v(-5, 5, ...STEEL), 2); k.r(10, -3.6, 25, 7.2, k.v(-4, 4, ...STEEL), 1.5); k.r(33, -5.4, 7, 10.8, k.v(-5, 5, ...STEEL), 1.5); k.r(-4, 4.4, 24, 3.6, '#59616c', 1, 1.5); k.r(-18, -3, 5, 6, '#59616c', 1, 1.6); });
      k.p('M27 18Q38 24 42 45L35 49Q31 32 21 25Z', k.h(20, 43, c.l, c.o, c.d)); k.p('M27 21.5Q35 27 38 42', null, 1.5, 'rgba(255,255,255,.55)');
      k.c(25, 47, 11.5, '#33323d'); k.c(25, 47, 8.4, k.v(38, 56, c.l, c.o, c.d), 1.6); for (let i = 0; i < 4; i++) k.at(25, 47, i * Math.PI / 4, () => k.p('M-8 0H8', null, 1.7)); k.c(25, 47, 2.9, '#dfe4e9', 1.5);
    },
    fighter(k, c) {
      const d = 'M32 3Q36 10 37 22L58 42V48L38 43.5L37.4 51L45 57V60.5L32 58L19 60.5V57L26.6 51L26 43.5L6 48V42L27 22Q28 10 32 3Z';
      k.p(d, k.h(6, 58, c.l, c.o, c.o, c.d)); k.g.save(); k.g.clip(new Path2D(d)); k.r(32, 0, 32, 64, 'rgba(21,19,28,.16)', 0, 0); k.p('M6 46.5L26 41M58 46.5L38 41', null, 1.6, 'rgba(255,255,255,.55)'); k.p('M12 40L25 36.5M52 40L39 36.5M27 26V48M37 26V48', null, .9, 'rgba(21,19,28,.5)'); k.g.restore(); k.p(d, null, 2);
      k.p('M32 12Q35.6 17 35.4 25Q32 28.4 28.6 25Q28.4 17 32 12Z', k.v(12, 28, ...GLASS), 1.6); k.p('M30.8 16Q30 19 30.2 23', null, 1.2, '#fff');
      k.r(28.8, 55, 2.8, 5, '#59616c', .8, 1.2); k.r(32.4, 55, 2.8, 5, '#59616c', .8, 1.2); k.p('M32 31V52', null, 3); k.p('M32 32V51', null, 1.4, c.l);
      for (const x of [15.5, 48.5]) { k.c(x, 41.6, 3.1, '#fff', 1); k.c(x, 41.6, 1.4, c.d, 0); }
      k.r(5, 37, 2.2, 13, '#dfe4e9', 1, 1.1); k.r(56.8, 37, 2.2, 13, '#dfe4e9', 1, 1.1);
    },
    bomber(k, c) {
      const w = 'M27 19L3 28Q1 31 3 34L27 34H37L61 34Q63 31 61 28L37 19Z', t = 'M29 50L17 55V59.5L32 58L47 59.5V55L35 50Z', b = 'M32 3Q37.6 5 37.6 15L36.6 44L34 60H30L27.4 44L26.4 15Q26.4 5 32 3Z';
      for (const x of [11, 20.5, 43.5, 53]) { k.r(x - 2.8, 16.5, 5.6, 14, k.v(16, 30, ...STEEL), 2.4, 1.7); k.e(x, 16, 6.4, 1.5, 'rgba(230,234,238,.8)', .9); k.c(x, 16, 1.5, '#ffd84a', .9); }
      k.p(w, k.h(3, 61, c.l, c.o, c.o, c.d)); k.p('M6 30.6L27 23M58 30.6L37 23', null, 1.4, 'rgba(255,255,255,.5)'); k.p('M8 33H26M56 33H38', null, 1, 'rgba(21,19,28,.4)');
      k.p(t, k.h(17, 47, c.l, c.o, c.d)); k.p(b, k.h(26, 38, c.l, c.o, c.d)); k.p('M28.6 9.5Q32 1.5 35.4 9.5Q32 12 28.6 9.5Z', k.v(4, 11, ...GLASS), 1.3); k.r(29, 14, 6, 5, k.v(14, 19, ...GLASS), 1.4, 1.3); k.c(32, 38, 2.8, k.v(35, 41, ...GLASS), 1.2);
      k.p('M32 45V58', null, 3); k.p('M32 46V57', null, 1.3, c.l); for (const x of [15.8, 48.2]) { k.c(x, 29.4, 2.7, '#fff', .9); k.c(x, 29.4, 1.2, c.d, 0); }
    },
    radar(k, c) {
      k.sh(32, 59, 26, 4);
      k.p('M25 45L30 27H34L39 45M27 39H37M28.5 33H35.5M27 39L35.5 33M37 39L28.5 33', null, 3.6); k.p('M25 45L30 27H34L39 45M27 39H37M28.5 33H35.5M27 39L35.5 33M37 39L28.5 33', null, 1.5, '#c3cad2');
      k.at(31, 19, -.5, () => { k.p('M-21 -5Q0 28 21 -5Z', k.v(-5, 13, '#8c95a1', '#59616c')); k.e(0, -5, 21, 6.6, k.h(-21, 21, '#fff', '#c9d1d9', '#8c95a1')); k.p('M-13 -5.4L0 -17L13 -5.4M0 -1V-17', null, 1.7); k.c(0, -17, 2.6, c.o, 1.5); k.p('M-14 -7Q0 -10.4 14 -7', null, .9, 'rgba(21,19,28,.3)'); });
      k.p('M50 8Q56 13 55 21M54 3Q62 10 60.5 22', null, 2.2, '#ffd84a');
      k.p('M8 47L13 41H51L56 47Z', k.v(41, 47, c.l, c.o)); k.r(9, 47, 46, 12, k.v(47, 59, c.o, c.d), 1); k.r(28, 49, 8, 10, '#33323d', 1, 1.5); panes(k, 13, 50.4, 3, 4.6, 3.2, 3.6); panes(k, 40, 50.4, 3, 4.6, 3.2, 3.6);
    },
    sam(k, c) {
      k.sh(32, 59, 28, 4);
      k.p('M27 46L30 32H38L42 46Z', k.v(32, 46, ...STEEL));
      k.at(33, 31, -.72, () => { for (const y of [9, 0, -9]) { k.p(`M-22 ${y - 3}L-27 ${y - 6.6}V${y + 6.6}L-22 ${y + 3}Z`, c.o, 1.6); k.p(`M-24 ${y - 3}H16Q23 ${y - 2} 27 ${y}Q23 ${y + 2} 16 ${y + 3}H-24Z`, k.v(y - 3, y + 3, '#fff', '#dfe4e9', '#8c95a1'), 1.8); k.p(`M16 ${y - 3}Q23 ${y - 2} 27 ${y}Q23 ${y + 2} 16 ${y + 3}Z`, '#e2483a', 1.4); k.r(-9, y - 3, 3, 6, c.o, 0, 1); } k.r(-15, -13, 4, 26, '#59616c', 1, 1.6); k.r(3, -13, 4, 26, '#59616c', 1, 1.6); });
      k.p('M4 46H50L60 50V55H4Z', k.v(45, 55, c.l, c.o, c.d)); k.r(50, 47.6, 6, 4, k.v(47, 52, ...GLASS), 1, 1.2); k.p('M7 48.4H46', null, 1.2, 'rgba(255,255,255,.6)');
      for (const x of [11, 22, 33, 44, 54]) { k.c(x, 56, 4.4, '#2d2b36', 1.7); k.c(x, 56, 1.8, '#a4acb6', 0); }
    },
    airfield(k, c) {
      k.p('M2 40L10 24H54L62 40V58Q62 60 60 60H4Q2 60 2 58Z', k.v(24, 60, '#8aa86a', '#6d8d52'));
      k.p('M4 45H60V56H4Z', k.v(45, 56, '#5a5f6b', '#434752'), 1.7); for (let i = 0; i < 5; i++) k.r(13 + i * 8.4, 49.8, 4.8, 1.6, '#fff', .3, 0); for (const y of [46.7, 49.2, 51.7, 54]) { k.r(6, y, 4, 1.1, '#fff', 0, 0); k.r(54, y, 4, 1.1, '#fff', 0, 0); }
      k.p('M5 40V28Q17 12 29 28V40Z', k.h(5, 29, c.l, c.o, c.d)); k.p('M9 40V31Q17 20.6 25 31V40Z', '#2d2b36', 1.5); k.p('M17 27.5L19 32L24 36V38L19 36.8H15L10 38V36L15 32Z', '#c9d1d9', 1.1); k.p('M8 26.5Q17 15.5 25 25', null, 1.5, 'rgba(255,255,255,.55)');
      k.r(43, 21, 8, 19, k.h(43, 51, '#f3efe2', '#c1bbac'), 1); k.p('M38 11H56L53.5 21H40.5Z', k.v(11, 21, ...GLASS)); k.p('M44.5 11.4L45.4 21M49.5 11.4L48.6 21', null, 1.3); k.r(37, 7, 20, 4.6, k.v(7, 12, c.l, c.o), 1.4); k.p('M47 7V2', null, 1.6); k.c(47, 2.4, 1.5, '#ff5a45', .8); k.r(32, 32, 9, 8, k.v(32, 40, c.l, c.o), 1, 1.6);
    },
    barracks(k, c) {
      k.sh(32, 59, 28, 4); flag(k, c, 32, 21, 18);
      k.r(6, 34, 52, 24, k.h(6, 58, '#fbf5e4', '#e3d8bd', '#b8aa8a'), .5); k.p('M2 35L11 19H53L62 35Z', k.v(19, 35, c.l, c.o, c.d)); for (const y of [23, 27, 31]) k.p(`M${11 - (y - 19) * .56} ${y}H${53 + (y - 19) * .56}`, null, .9, 'rgba(21,19,28,.32)');
      k.p('M22 36L32 24L42 36V58H22Z', k.h(22, 42, '#fffaf0', '#d5c9ac')); k.p('M20 37L32 23L44 37', null, 5); k.p('M20 37L32 23L44 37', null, 2.4, c.o);
      k.p('M27 58V47Q32 41 37 47V58Z', '#5a3b22', 1.7); k.p('M32 44.5V58', null, 1.2); k.c(32, 36.4, 3, k.v(33, 40, ...GLASS), 1.3);
      for (const x of [9.5, 16, 44.5, 51]) { k.r(x, 41, 4, 7, k.v(41, 48, ...GLASS), .5, 1.3); k.p(`M${x + 2} 41V48`, null, .8); } k.r(3, 56, 58, 3.4, '#9a927f', 1, 1.6);
    },
    industry(k, c) {
      k.sh(32, 59, 28, 4);
      for (const [x, y, r] of [[43, 7, 5], [50, 5, 4], [55, 9, 3]]) k.c(x, y, r, 'rgba(235,238,242,.82)', 0); for (const [x, y, r] of [[28, 11, 4], [34, 8, 3.2]]) k.c(x, y, r, 'rgba(235,238,242,.7)', 0);
      for (const [x, y] of [[21, 16], [36, 11]]) { k.p(`M${x + 1} ${y}H${x + 8}L${x + 9.5} 44H${x - .5}Z`, k.h(x, x + 9, '#e0a08a', '#b3604a', '#7a3b2d')); k.r(x, y - 1, 9, 4, c.o, 1, 1.6); k.r(x + 1, y + 8, 7.4, 3, '#fff', 0, 0); }
      k.p('M4 58V34L16 25V34L28 25V34L40 25V34H60V58Z', k.v(25, 58, c.l, c.o, c.d)); for (const x of [6.5, 18.5, 30.5]) k.p(`M${x} 34L${x + 7.5} 28.6V34Z`, k.v(28, 34, ...GLASS), 1.2);
      k.r(48, 26, 10, 9, k.h(48, 58, ...STEEL), 1, 1.7); for (let i = 0; i < 6; i++) { k.r(7.5 + i * 6, 39, 4, 5, '#ffe9a3', .5, 1.2); } k.r(46, 43, 11, 15, '#33323d', 1, 1.7); for (const y of [46, 49, 52, 55]) k.p(`M47 ${y}H56`, null, .9, '#8c95a1'); k.r(8, 48, 33, 3, 'rgba(255,255,255,.28)', 0, 0);
    },
    road(k) {
      k.p('M2 58V24Q16 17 32 21T62 22V58Z', k.v(18, 58, '#8cc56b', '#4f9a45')); k.p('M28 21Q38 29 30 35T12 58H52Q50 46 44 39T36 21Z', k.v(20, 58, '#c9a870', '#f0d9a4')); k.p('M32 22Q40 30 36 37T32 58', null, 2, '#a5824d');
      for (const [x, y, s] of [[10, 34, 1], [54, 36, 1.15], [48, 24, .7], [18, 22, .6]]) { k.r(x - s, y + 4 * s, 2 * s, 5 * s, '#6b4526', 0, 1); k.c(x, y, 5.5 * s, '#2f8a45', 1.6); k.c(x - 1.6 * s, y - 1.6 * s, 2.2 * s, '#62bb63', 0); }
    },
    wall(k) {
      k.sh(32, 59, 29, 4); masonry(k, 8, 30, 48, 28); for (let i = 0; i < 6; i++) k.r(9 + i * 8, 25, 5, 6, '#c3c7cd', .5, 1.6);
      for (const x of [2, 47]) { masonry(k, x, 20, 15, 38); for (let i = 0; i < 3; i++) k.r(x - .6 + i * 5.7, 14, 4.4, 7, '#d3d7dc', .5, 1.6); k.r(x + 6, 29, 3, 8, K, 1.4, 0); }
      k.p('M23 58V46Q32 35 41 46V58Z', '#5a3b22'); k.p('M28 42V58M32 41V58M36 42V58M23 51H41', null, 1.4);
    },
    patrol(k, c) {
      k.p('M30 24V8M26 13H34', null, 2); k.c(30, 7, 1.7, '#ff5a45', 1); k.r(20, 29, 20, 12, k.v(29, 41, '#fff', '#c9d1d9'), 2); k.p('M23 29L25 22H36L39 29Z', k.v(22, 29, '#fff', '#c9d1d9')); k.p('M26.5 27L27.6 23.8H34.8L36.5 27Z', k.v(23, 28, ...GLASS), 1.2); for (const x of [25, 31, 37]) k.c(x, 35, 1.8, '#4b9ccb', 1.2);
      gun(k, 47, 39, .75); hull(k, c, 'M5 40H61Q58 50 50 57H12Q6 50 5 40Z', 40);
    },
    transport(k, c) {
      for (const x of [24, 40]) { k.p(`M${x} 38V13M${x} 15L${x + 10} 26M${x} 15L${x - 8} 26`, null, 3.4); k.p(`M${x} 38V13M${x} 15L${x + 10} 26M${x} 15L${x - 8} 26`, null, 1.3, '#ffd84a'); }
      for (const [x, y, f] of [[18, 32, '#d9793a'], [28, 32, '#4d8f5a'], [38, 32, '#4b77b5'], [23, 26, '#c9b14a'], [33, 26, '#a34a4a']]) { k.r(x, y, 10, 6, f, .5, 1.5); k.p(`M${x + 2.6} ${y + 1}V${y + 5}M${x + 5} ${y + 1}V${y + 5}M${x + 7.4} ${y + 1}V${y + 5}`, null, .7, 'rgba(21,19,28,.5)'); }
      k.r(4, 20, 12, 18, k.v(20, 38, '#fff', '#c9d1d9'), 1); k.r(3, 16, 14, 5, c.o, 1, 1.7); panes(k, 6, 23.5, 3, 3.3, 2.2, 2.6); panes(k, 6, 29, 3, 3.3, 2.2, 2.6); k.r(7, 9, 5.5, 8, c.d, 1, 1.7);
      hull(k, c, 'M2 38H50L62 34Q61 47 54 57H8Q2 49 2 38Z', 36);
    },
    destroyer(k, c) {
      k.p('M31 20V4M26 9H36M28 6H34', null, 1.9); k.r(25, 19, 13, 8, k.v(19, 27, '#fff', '#b7bfc8'), 1); panes(k, 27, 21.5, 3, 3.4, 2.4, 2.4); k.p('M20 39L22 27H43L47 39Z', k.v(27, 39, '#eef1f4', '#a4acb6')); k.p('M12 39L14 26H21L22 39Z', k.h(12, 22, ...STEEL)); k.r(13.4, 24.5, 8, 4, c.o, 1, 1.5); for (const x of [27, 33, 39]) k.c(x, 33.5, 1.4, '#4b9ccb', 1);
      gun(k, 51, 38, .72); gun(k, 7.5, 39, .55, -1); hull(k, c, 'M1 40H44L63 35Q61 47 53 57H7Q2 50 1 40Z', 38);
    },
    sub(k, c) {
      k.p('M34 24V8H39', null, 3.4); k.p('M34 24V8H39', null, 1.3, '#c3cad2'); k.p('M28 24V14', null, 1.8); k.p('M21 38L24 23Q25 21 28 21H37Q40 21 41 24L44 38Z', k.v(21, 38, c.l, c.o, c.d)); k.r(27, 25, 10, 3.4, k.v(25, 28, ...GLASS), 1.2, 1.2); k.p('M10 41L5 32H12L18 39Z', c.d, 1.8);
      k.p('M4 45Q8 37 20 37H46Q58 38 62 46Q58 56 46 57H18Q7 55 4 45Z', k.v(37, 57, c.l, c.o, c.d, mix(c.d, K, .4))); k.p('M14 41Q30 39 50 41', null, 1.7, 'rgba(255,255,255,.6)'); for (const x of [18, 25, 32, 39, 46]) k.c(x, 46, 1.5, K, 0);
      k.p('M1 52q4 -4 8 0t8 0t8 0t8 0t8 0t8 0t8 0t6 -1V60H1Z', 'rgba(63,136,222,.8)', 0); k.p('M1 52q4 -4 8 0t8 0t8 0t8 0t8 0t8 0t8 0t6 -1', null, 1.8, '#e4f6ff');
    },
    carrier(k, c) {
      k.p('M43 17V5M39 9H47', null, 1.9); k.r(37, 23, 14, 11, k.v(23, 34, '#fff', '#a4acb6'), 1); k.r(39, 16, 9, 8, k.v(16, 24, '#fff', '#b7bfc8'), 1); panes(k, 40.6, 18.5, 2, 3.4, 2.4, 2.6); panes(k, 39, 26, 3, 3.6, 2.4, 2.6); k.r(37, 31, 14, 2.6, c.o, 0, 1);
      for (const x of [8, 19, 53]) k.p(`M${x - 5} 32.6L${x - 6.4} 28.6L${x - 2} 30.6L${x + 1} 28.4L${x + 6} 31.6L${x + 1} 33.4Z`, k.v(28, 34, c.l, c.o), 1.3);
      hull(k, c, 'M5 39H59Q58 49 53 57H12Q6 50 5 39Z', 38); k.p('M1 33.5H62L63.5 37L59 41.5H5L1 38Z', k.v(33, 42, '#8c95a1', '#4a505b')); k.p('M4 36H60', null, 1.3, '#ffd84a'); for (const x of [14, 24, 34, 44]) k.r(x, 43.6, 5, 3.4, 'rgba(21,19,28,.55)', .5, 0);
    },
    battleship(k, c) {
      k.p('M33 14V2M28 6H38M30 9.5H36', null, 1.8); k.r(28, 12, 10, 8, k.v(12, 20, '#fff', '#b7bfc8'), 1); panes(k, 29.6, 14.4, 2, 3.6, 2.6, 2.4); k.p('M24 30L26 20H40L43 30Z', k.v(20, 30, '#fff', '#a4acb6')); panes(k, 28, 23.6, 4, 3.4, 2.2, 2.6); k.p('M16 39L18 29H46L49 39Z', k.v(29, 39, '#eef1f4', '#8c95a1')); k.p('M15.5 31L17 18H23L24.5 31Z', k.h(15, 25, ...STEEL)); k.r(16, 16.5, 8, 4, c.o, 1, 1.5);
      gun(k, 43, 30.5, .66); gun(k, 52, 38, .8); gun(k, 9.5, 38, .74, -1); for (const x of [23, 29, 35, 41]) k.c(x, 34.6, 1.4, '#4b9ccb', 1);
      hull(k, c, 'M1 39H46L63 34.5Q62 47 54 57.5H8Q1 50 1 39Z', 38); for (let i = 0; i < 6; i++) k.c(13 + i * 7, 46.4, 1.3, K, 0);
    },
    by1(k, c) { k.sh(32, 58, 27, 5); tree(k, 55, 53, 1); house(k, c, 34, 34, 18, 22, 11); house(k, c, 7, 30, 25, 28, 16); k.p('M17 58V48Q20 44 23 48V58Z', '#5a3b22', 1.5); flag(k, c, 19.5, 15, 13); },
    by2(k, c) {
      k.sh(32, 59, 29, 5); block(k, c, 40, 16, 15, 40); house(k, c, 3, 30, 17, 24, 11); k.r(23, 20, 12, 36, k.h(23, 35, '#fffaf0', '#cbbd9d'), .5); k.p('M21 21L29 4L37 21Z', k.h(21, 37, c.l, c.o, c.d)); k.c(29, 28, 3.6, '#fff', 1.4); k.p('M29 26V28.2H31', null, 1.2);
      house(k, c, 12, 40, 22, 19, 10); house(k, c, 38, 43, 21, 16, 9); flag(k, c, 47, 16, 12);
    },
    by3(k, c) {
      k.sh(32, 60, 30, 5); block(k, c, 4, 20, 14, 38); block(k, c, 45, 15, 15, 43); block(k, c, 25, 7, 15, 51, true); k.p('M32.5 4V-1', null, 1.8); block(k, c, 14, 28, 13, 31, true); block(k, c, 38, 31, 12, 28); house(k, c, 2, 45, 17, 14, 8); house(k, c, 46, 45, 16, 14, 8); house(k, c, 23, 47, 18, 12, 8); flag(k, c, 11, 20, 13);
    },
    // Små merker som legges oppå enheter og byer
    bags(k) {
      for (const [y, x0, n] of [[56, -2, 6], [49.5, 3.6, 5]]) for (let i = 0; i < n; i++) k.r(x0 + i * 11.6, y - 3, 11, 7, k.v(y - 3, y + 4, '#f5e4b0', '#cdae66', '#9c7f41'), 3.2, 1.7);
    },
    jern(k) { k.p('M10 52L15 34L27 25L43 28L54 41L55 52Z', k.v(25, 52, '#b9897a', '#77483c')); k.p('M15 34L28 38L27 25M28 38L43 28M28 38L33 52M44 40L54 41M44 40L43 28M44 40L33 52', null, 1.4, 'rgba(21,19,28,.45)'); for (const [x, y, r] of [[21, 44, 3.6], [38, 34, 4], [46, 47, 3.2]]) { k.c(x, y, r, '#f39b63', 1.4); k.c(x - 1, y - 1.2, 1.2, '#ffe0c4', 0); } },
    olje(k) { k.sh(32, 55, 22, 4); const d = 'M20 54L29 14H35L44 54M23 42H41M26 28H38M23 42L38 28M41 42L26 28'; k.p(d, null, 5); k.p(d, null, 2.2, '#c3cad2'); k.r(14, 51, 36, 5, '#59616c', 1); k.r(27, 9, 10, 6, '#ffd84a', 1); k.p('M50 28Q58 39 54 43Q50 46 46.5 43Q43 39 50 28Z', '#2d2b36', 1.6); k.p('M49 36Q47 40 49 41.6', null, 1.4, '#9aa6b8'); },
    obs(k) { k.sh(32, 55, 23, 4); k.r(14, 34, 36, 20, k.h(14, 50, '#fffaf0', '#cfc4aa'), 1); k.p('M12 35Q13 13 32 13Q51 13 52 35Z', k.h(12, 52, '#e3f7ff', '#7fc4de', '#3f7f9e')); k.p('M28 13.5L25 34H35L36 13.5Z', '#2d2b36', 1.5); k.at(31, 23, -.7, () => k.r(-2, -3, 23, 6, k.v(-3, 3, ...STEEL), 1.5, 1.7)); k.r(28, 42, 8, 12, '#5a3b22', 1, 1.5); for (const x of [18, 41]) k.r(x, 41, 5, 5, '#ffe9a3', .5, 1.2); },
  };
  function masonry(k, x, y, w, h) {
    k.r(x, y, w, h, k.v(y, y + h, '#c3c7cd', '#7f8690'), .5); k.g.save(); k.g.beginPath(); k.g.rect(x, y, w, h); k.g.clip();
    for (let r = 0, b = y; b < y + h; b += 5, r++) for (let a = x - (r % 2) * 4; a < x + w; a += 8) k.r(a + .5, b + .5, 7, 4, `rgba(${hash(a | 0, b | 0) > .5 ? '255,255,255' : '30,30,45'},.17)`, .8, 0);
    k.g.restore(); k.r(x, y, w, h, null, .5);
  }
  function house(k, c, x, y, w, h, roof) {
    k.r(x, y, w, h, k.h(x, x + w, '#fffaf0', '#eadfc6', '#bdae8e'), .5, 1.8); const n = w > 20 ? 3 : 2, s = w / n;
    for (let i = 0; i < n; i++) { k.r(x + s * i + s / 2 - 1.8, y + 3.6, 3.6, 4.6, k.v(y + 3, y + 9, ...GLASS), .4, 1.1); }
    k.p(`M${x - 2.5} ${y + 1}L${x + w * .22} ${y - roof}H${x + w * .78}L${x + w + 2.5} ${y + 1}Z`, k.v(y - roof, y + 1, c.l, c.o, c.d), 1.9);
    for (let i = 1; i < 3; i++) k.p(`M${x + w * .22 * (1 - i / 3)} ${y - roof + roof * i / 3}H${x + w - w * .22 * (1 - i / 3)}`, null, .8, 'rgba(21,19,28,.3)');
  }
  function block(k, c, x, y, w, h, lit) {
    k.r(x, y, w, h, lit ? k.h(x, x + w, '#cfe6f2', '#7fa9c4', '#4c6f8c') : k.h(x, x + w, '#f3f0e8', '#c9c5bd', '#8f8b88'), .5, 1.9); const n = Math.floor((w - 2) / 4), s = (w - 2) / n;
    for (let r = y + 7; r < y + h - 3; r += 5) for (let i = 0; i < n; i++) k.r(x + 1 + i * s + s / 2 - 1.2, r, 2.4, 3, hash(i + x, r) > .45 ? '#ffe08a' : '#3d5b78', .3, 0);
    k.r(x - 1, y - 1.5, w + 2, 5.6, k.h(x, x + w, c.l, c.o, c.d), .8, 1.7);
  }
  function tree(k, x, y, s, n = 0) {
    const g = k.g; g.save(); g.translate(x, y); g.scale(s, s);
    k.sh(2.5, 0, 7.5, 2.4); k.r(-1.2, -5, 2.4, 5, '#5c3a22', .4, 0);
    if (n % 3 === 2) { k.c(0, -10.5, 6.8, '#143f25', 0); k.c(0, -10.9, 6, '#2c8443', 0); k.c(-1.8, -12.6, 3.7, '#4ca656', 0); k.c(-2.6, -13.6, 1.7, '#86cc78', 0); }
    else for (const [b, w, h] of [[-3, 7, 8], [-7.4, 5.8, 7.4], [-11.6, 4.3, 7]]) { k.p(`M0 ${b - h}L${w} ${b}Q0 ${b + 1.7} ${-w} ${b}Z`, n % 3 ? '#1d6438' : '#236f3c', .7, '#103520'); k.p(`M0 ${b - h}L${-w} ${b}Q${-w * .4} ${b + 1} 0 ${b + .4}Z`, n % 3 ? '#358d4b' : '#409b52', 0); }
    g.restore();
  }
  // Mur foran byen: høyere for hvert nivå, med tårn fra nivå 2
  function cityWall(k, n) {
    const top = 58 - n * 7.5; masonry(k, 0, top, 64, 64 - top); for (let i = 0; i < 8; i++) k.r(1 + i * 8.1, top - 5, 4.8, 6, k.v(top - 5, top + 1, '#e3e6ea', '#aab0b9'), .4, 1.4);
    if (n > 1) for (const x of [-1, 51]) { masonry(k, x, top - 9, 14, 73 - top); for (let i = 0; i < 3; i++) k.r(x + .2 + i * 4.8, top - 14, 3.8, 6, '#d9dde2', .4, 1.4); k.r(x + 5.7, top - 3, 2.6, 6.5, K, 1.2, 0); }
    if (n > 2) { k.p('M25 64V51Q32 43 39 51V64Z', '#5a3b22', 1.8); k.p('M29.5 49V64M34.5 49V64M25 57H39', null, 1.1); }
  }
  for (const n of [1, 2, 3]) ART['mur' + n] = k => cityWall(k, n);

  // Figurene tegnes på nytt for hver størrelse, så de alltid er skarpe
  const cache = new Map();
  function sprite(t, o, px, spent) { // spent: enheten har brukt opp bevegelsen og vises mørkere
    const w = who(o), key = `${t} ${w.color} ${px} ${!!spent}`; let im = cache.get(key); if (im) return im;
    if (cache.size > 500) cache.clear();
    im = canvas(px, px); const g = im.getContext('2d'); g.scale(px / 64, px / 64); ART[t](kit(g), { o: w.color, l: w.light, d: mix(w.color, K, .42) }); if (spent) { g.globalCompositeOperation = "source-atop"; g.fillStyle = "rgba(38,34,52,.42)"; g.fillRect(0, 0, 64, 64); }
    cache.set(key, im); return im;
  }

  // ---------- Terreng: ruter på 8 x 8 felt, tegnet etter hvert som de trengs ----------
  const N = 256, noise = (() => { // glatt støy som kan gjentas
    const out = new Float32Array(N * N);
    for (const [f, a] of [[8, .5], [16, .27], [32, .15], [64, .08]]) for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) {
      const u = x * f / N, v = y * f / N, i = u | 0, j = v | 0, s = t => t * t * (3 - 2 * t), a1 = s(u - i), b1 = s(v - j), h = (p, q) => hash((p % f) + f * 7, (q % f) + f * 13);
      out[y * N + x] += a * ((h(i, j) * (1 - a1) + h(i + 1, j) * a1) * (1 - b1) + (h(i, j + 1) * (1 - a1) + h(i + 1, j + 1) * a1) * b1);
    }
    return out;
  })();
  const nz = (u, v) => { const i = Math.floor(u), j = Math.floor(v), a = u - i, b = v - j, x = i & 255, x1 = (i + 1) & 255, y = (j & 255) * N, y1 = ((j + 1) & 255) * N; return (noise[y + x] * (1 - a) + noise[y + x1] * a) * (1 - b) + (noise[y1 + x] * (1 - a) + noise[y1 + x1] * a) * b; };
  const RAMP = (() => { // fra dypt hav via skum og strand til gress
    const st = [[0, '#2450b8'], [.16, '#2b62ca'], [.32, '#3d8bdc'], [.43, '#6fc3ea'], [.458, '#e2f6fa'], [.475, '#d6eef0'], [.49, '#cdb06c'], [.54, '#efdca0'], [.585, '#e0d088'], [.625, '#7dbb58'], [.72, '#5cb04c'], [1, '#55a948']].map(([p, h]) => [p, rgb(h)]), out = new Float32Array(1025 * 3);
    for (let i = 0; i < 1025; i++) { const v = i / 1024; let n = 1; while (n < st.length - 1 && st[n][0] < v) n++; const [p, a] = st[n - 1], [q, b] = st[n], t = (v - p) / (q - p); for (let k = 0; k < 3; k++) out[i * 3 + k] = a[k] + (b[k] - a[k]) * t; }
    return out;
  })();
  const CH = 8, BASE = 8, LEVELS = [16, 32, 64, 96, 128];
  let chunks = new Map(), base = null, landOf = null, shelf = null, frame = 0;
  function mountain(k, X, Y, seed) {
    const g = k.g, peak = (x, y, w, h, s) => {
      const r = n => hash(seed * 31 + n, s) - .5, tx = x + r(1) * w * .25, ty = y - h, L = [[x - w / 2, y], [x - w * .36 + r(2) * 3, y - h * .34], [x - w * .19 + r(3) * 3, y - h * .66]], R = [[x + w * .17 + r(4) * 3, y - h * .68], [x + w * .34 + r(5) * 3, y - h * .36], [x + w / 2, y]], mid = [[tx + r(6) * 3 + 1, y - h * .7], [tx + 3 + r(7) * 5, y - h * .4], [tx + r(8) * 7, y]], j = a => a.map(p => p.map(v => v.toFixed(1)).join(' ')).join('L');
      k.p(`M${j([...L, [tx, ty], ...R])}Z`, k.v(ty, y, '#8d8391', '#6c6063', '#5e5a4c'), 1.6, '#2c2730'); k.p(`M${j([...L, [tx, ty], ...mid])}Z`, k.v(ty, y, '#d8cfcb', '#b0a29b', '#8f8a70'), 0);
      k.p(`M${j([L[1], [x - w * .2, y - h * .3], [x - w * .24, y - h * .08]])}M${j([R[1], [x + w * .22, y - h * .26], [x + w * .27, y - h * .06]])}`, null, .9, 'rgba(44,39,48,.4)');
      const q = .3, a = [x - w * .19 + (tx - x + w * .19) * .1, y - h * (1 - q)], b = [x + w * .17, y - h * (1 - q)], m = [tx + 1, y - h * (1 - q * 1.15)];
      k.p(`M${j([a, [tx, ty], m, [(a[0] + m[0]) / 2 + 1, a[1] - h * .06], [(a[0] * 2 + m[0]) / 3, a[1] + h * .06]])}Z`, '#fff', 0); k.p(`M${j([[tx, ty], b, [(b[0] * 2 + m[0]) / 3, b[1] - h * .06], [(b[0] + m[0]) / 2, b[1] + h * .05], m])}Z`, '#b9c8dc', 0);
    };
    g.save(); g.translate(X, Y); k.sh(34, 57, 29, 5);
    const f = hash(seed, 3) > .5 ? 1 : -1, w = 40 + hash(seed, 5) * 6; peak(32 + f * 15, 53, 32, 32 + hash(seed, 6) * 7, 1); peak(32 - f * 7, 58, w, 50 + hash(seed, 4) * 6, 2); peak(32 + f * 18, 60, 22, 17 + hash(seed, 8) * 5, 3);
    g.restore();
  }
  function chunk(cx, cy, n, m, q) { // n x m felt fra (cx, cy), q piksler per felt
    const S = M.S, W = S.W, H = S.H, w = n * q, h = m * q, c = canvas(w, h), g = c.getContext('2d'), im = g.createImageData(w, h), d = im.data;
    const at = (x, y) => Math.min(H - 1, Math.max(0, y)) * W + Math.min(W - 1, Math.max(0, x));
    for (let y = 0; y < h; y++) {
      const wy = cy + (y + .5) / q, fy = wy - .5, y0 = Math.floor(fy), b = fy - y0;
      for (let x = 0; x < w; x++) {
        const wx = cx + (x + .5) / q, fx = wx - .5, x0 = Math.floor(fx), a = fx - x0;
        const i0 = at(x0, y0), i1 = at(x0 + 1, y0), i2 = at(x0, y0 + 1), i3 = at(x0 + 1, y0 + 1), k0 = (1 - a) * (1 - b), k1 = a * (1 - b), k2 = (1 - a) * b, k3 = a * b, t0 = S.ter[i0], t1 = S.ter[i1], t2 = S.ter[i2], t3 = S.ter[i3];
        const n1 = nz(wx * 21.3, wy * 21.3) - .5, n2 = nz(wx * 5.1 + 40, wy * 5.1 + 90) - .5, n3 = nz(wx * 67, wy * 67) - .5;
        const v = Math.min(1, Math.max(0, (t0 ? k0 : 0) + (t1 ? k1 : 0) + (t2 ? k2 : 0) + (t3 ? k3 : 0) + n1 * .3 + n3 * .04)), r = Math.round(v * 1024) * 3;
        let R = RAMP[r], G = RAMP[r + 1], B = RAMP[r + 2];
        if (v < .45) { const s = Math.min(1, (shelf[i0] * k0 + shelf[i1] * k1 + shelf[i2] * k2 + shelf[i3] * k3) * 2.6), e = (1 - s) * (1 - v / .45), l = 1 + n2 * .22 + n1 * .07; R = (R + (24 - R) * e * .8) * l; G = (G + (52 - G) * e * .8) * l; B = (B + (142 - B) * e * .8) * l; }
        else if (v > .56) {
          const f = (t0 === M.SKOG ? k0 : 0) + (t1 === M.SKOG ? k1 : 0) + (t2 === M.SKOG ? k2 : 0) + (t3 === M.SKOG ? k3 : 0), p = (t0 === M.FJELL ? k0 : 0) + (t1 === M.FJELL ? k1 : 0) + (t2 === M.FJELL ? k2 : 0) + (t3 === M.FJELL ? k3 : 0), e = Math.min(1, (v - .56) * 12), F = Math.min(1, Math.max(0, f * 1.5 - .3 + n1)) * e, Q = Math.min(1, Math.max(0, p * 1.6 - .35 + n1)) * e, l = 1 + (n2 * .3 + n1 * .1 + n3 * .22) * e;
          R += (44 - R) * F * .75; G += (116 - G) * F * .75; B += (56 - B) * F * .75; R += (139 - R) * Q * .8; G += (134 - G) * Q * .8; B += (100 - B) * Q * .8; R *= l * (1 + n2 * .25 * e); G *= l; B *= l;
        }
        const o = (y * w + x) * 4; d[o] = R; d[o + 1] = G; d[o + 2] = B; d[o + 3] = 255;
      }
    }
    g.putImageData(im, 0, 0); g.scale(q / 64, q / 64); const k = kit(g);
    for (let y = -1; y <= m; y++) for (let x = -1; x <= n; x++) {
      const tx = cx + x, ty = cy + y; if (tx < 0 || ty < 0 || tx >= W || ty >= H) continue;
      const i = ty * W + tx, t = S.ter[i], X = x * 64, Y = y * 64, h1 = s => hash(i, s);
      if (t === M.SKOG) { const l = []; for (let s = 0; s < 11; s++) l.push([6 + ((s % 4) * 17 + (s >> 2) * 8) % 56 + h1(s + 20) * 7, 21 + (s >> 2) * 17 + h1(s + 40) * 9, .92 + h1(s + 60) * .38, (h1(s + 80) * 9) | 0]); l.sort((a, b) => a[1] - b[1]).forEach(([a, b, s, v]) => tree(k, X + a, Y + b, s, v)); }
      else if (t === M.FJELL) mountain(k, X, Y, i);
      else if (q >= 32) {
        if (t) for (let s = 0; s < 6; s++) { const a = X + 8 + h1(s) * 48, b = Y + 10 + h1(s + 9) * 46; k.p(`M${a} ${b}q-1 -3 -2.4 -4M${a} ${b}v-5M${a} ${b}q1 -3 2.4 -4`, null, .9, h1(s + 5) > .5 ? 'rgba(33,92,40,.6)' : 'rgba(178,222,120,.65)'); }
        else for (let s = 0; s < 2; s++) if (h1(s) > .35) { const a = X + 6 + h1(s + 9) * 38, b = Y + 10 + h1(s + 3) * 44; k.p(`M${a} ${b}q4 -3.6 8 0t8 0`, null, 1.3, `rgba(214,236,255,${.16 + h1(s + 7) * .2})`); }
      }
    }
    return c;
  }
  function newLand() {
    const S = M.S, W = S.W, H = S.H; chunks = new Map(); landOf = S; shelf = new Float32Array(W * H);
    for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { let s = 0, n = 0; for (let b = -2; b < 3; b++) for (let a = -2; a < 3; a++) if (M.inside(x + a, y + b)) { n++; if (S.ter[(y + b) * W + x + a]) s++; } shelf[y * W + x] = s / n; }
    base = chunk(0, 0, W, H, BASE);
  }
  // Tegner synlige ruter. Mangler noen, vises en grovere utgave til de er klare. Returnerer true når det gjenstår arbeid.
  function drawLand(g, V, w, h, X, Y) {
    const S = M.S, q = LEVELS.find(l => l >= V.z * .95) || LEVELS[LEVELS.length - 1], wait = []; frame++;
    g.imageSmoothingEnabled = true; g.imageSmoothingQuality = 'high'; g.drawImage(base, X(0), Y(0), X(S.W) - X(0), Y(S.H) - Y(0));
    const paste = (im, a, b) => g.drawImage(im, X(a * CH), Y(b * CH), X(Math.min(S.W, a * CH + CH)) - X(a * CH), Y(Math.min(S.H, b * CH + CH)) - Y(b * CH));
    for (let b = Math.max(0, Math.floor(V.y / CH)); b * CH < Math.min(S.H, V.y + h / V.z); b++) for (let a = Math.max(0, Math.floor(V.x / CH)); a * CH < Math.min(S.W, V.x + w / V.z); a++) {
      const own = chunks.get(`${a} ${b} ${q}`), e = own || LEVELS.map(l => chunks.get(`${a} ${b} ${l}`)).filter(Boolean).pop();
      if (e) { e.used = frame; paste(e.im, a, b); } if (!own) wait.push([a, b]);
    }
    const mx = (V.x + w / V.z / 2) / CH - .5, my = (V.y + h / V.z / 2) / CH - .5, t0 = performance.now(); wait.sort((p, r) => Math.hypot(p[0] - mx, p[1] - my) - Math.hypot(r[0] - mx, r[1] - my));
    while (wait.length && performance.now() - t0 < 16) { const [a, b] = wait.shift(), im = chunk(a * CH, b * CH, Math.min(CH, S.W - a * CH), Math.min(CH, S.H - b * CH), q); chunks.set(`${a} ${b} ${q}`, { im, used: frame }); paste(im, a, b); }
    let sum = 0; for (const e of chunks.values()) sum += e.im.width * e.im.height;
    if (sum > 4e7) for (const [key, e] of [...chunks].sort((p, r) => p[1].used - r[1].used)) { if (sum <= 4e7 || e.used === frame) break; sum -= e.im.width * e.im.height; chunks.delete(key); }
    return wait.length > 0;
  }

  // Veien tegnes fra midten av ruten mot hver nabo med vei eller by. Skrå forbindelser sløyfes der veien uansett går rundt hjørnet.
  function drawRoads(g, list, X, Y, z, has) {
    const S = M.S, path = new Path2D();
    for (const i of list) {
      const cx = i % S.W, cy = (i / S.W) | 0, on = (a, b) => M.inside(cx + a, cy + b) && (has(i + a + b * S.W) || !!M.cityAt(i + a + b * S.W)), x = X(cx) + z / 2, y = Y(cy) + z / 2; let n = 0;
      for (let b = -1; b < 2; b++) for (let a = -1; a < 2; a++) if ((a || b) && on(a, b) && !(a && b && (on(a, 0) || on(0, b)))) { n++; path.moveTo(x, y); path.lineTo(x + a * z / 2, y + b * z / 2); }
      if (!n) { path.moveTo(x - z * .12, y); path.lineTo(x + z * .12, y); }
    }
    g.lineCap = g.lineJoin = 'round'; for (const [w, col] of [[.31, 'rgba(60,44,26,.85)'], [.245, '#b9935a'], [.19, '#e8cd97'], [.03, 'rgba(140,104,58,.75)']]) { g.lineWidth = w * z; g.strokeStyle = col; g.stroke(path); }
  }

  // Myk overgang mot ukjent område, tegnet innover i det kjente
  const fade = [0, 1].map(corner => { const c = canvas(64, 64), g = c.getContext('2d'), q = corner ? g.createRadialGradient(0, 0, 0, 0, 0, 26) : g.createLinearGradient(0, 0, 26, 0); q.addColorStop(0, '#17151f'); q.addColorStop(.45, 'rgba(23,21,31,.5)'); q.addColorStop(1, 'rgba(23,21,31,0)'); g.fillStyle = q; g.fillRect(0, 0, 64, 64); return c; });
  const mask = canvas(1, 1);

  // V = { x, y (kartfelt øverst til venstre), z (piksler per felt) }. Returnerer true når terrenget ikke er ferdig tegnet.
  function draw(cv, V, ui) {
    const S = M.S; if (landOf !== S) newLand();
    const g = cv.getContext('2d'), z = V.z, W = cv.width, H = cv.height, me = ui.me, vis = M.look(me), seen = S.players[me].seen, all = ui.all;
    g.fillStyle = K; g.fillRect(0, 0, W, H);
    const X = x => Math.round((x - V.x) * z), Y = y => Math.round((y - V.y) * z), more = drawLand(g, V, W, H, X, Y);
    const x0 = Math.max(0, Math.floor(V.x) - 1), x1 = Math.min(S.W - 1, Math.ceil(V.x + W / z)), y0 = Math.max(0, Math.floor(V.y) - 1), y1 = Math.min(S.H - 1, Math.ceil(V.y + H / z));
    const put = (t, o, x, y, scale = 1, lift = 0, spent = false) => { const px = Math.max(4, Math.round(z * scale)); g.drawImage(sprite(t, o, px, spent), X(x) + Math.round((z - px) / 2), Y(y) + Math.round((z - px) / 2 - lift * z)); };
    const badge = (x, y, s, txt, bg, fg) => { g.beginPath(); g.roundRect(x, y, s, s, s * .28); g.fillStyle = bg; g.fill(); g.lineWidth = Math.max(1, z * .025); g.strokeStyle = bg === K ? '#fff' : K; g.stroke(); g.fillStyle = fg; g.font = `600 ${s * .9}px ${FONT}`; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText(txt, x + s / 2, y + s * .55); };
    const label = [], roads = [], has = j => all ? S.road[j] : M.roadKnown(me, j), each = f => { for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) f(x, y, y * S.W + x); }, open = i => all || seen[i];
    each((x, y, i) => { if (open(i) && has(i)) roads.push(i); }); if (roads.length) drawRoads(g, roads, X, Y, z, has);
    each((x, y, i) => {
      if (!open(i)) return; const c = M.cityAt(i), r = M.R.res[i];
      if (r) { put(r.k, -1, x, y, .8); if (r.owner >= 0) { const u = z / 64, a = X(x) + 50 * u, b = Y(y) + 4 * u; g.fillStyle = K; g.fillRect(a - 1.6 * u, b, 3.2 * u, 26 * u); g.beginPath(); g.moveTo(a, b); g.lineTo(a + 13 * u, b + 5 * u); g.lineTo(a, b + 11 * u); g.closePath(); g.lineWidth = 2.4 * u; g.strokeStyle = K; g.stroke(); g.fillStyle = who(r.owner).color; g.fill(); } }
      if (c) {
        const o = all ? c.owner : S.players[me].mem[c.id] ?? -1; put('by' + c.size, o, x, y, 1.12); label.push([c, o]);
        const wall = all ? c.wall || 0 : S.players[me].wall?.[c.id] || 0; if (wall) put('mur' + wall, -1, x, y);
      }
    });
    if (!all) {
      if (mask.width !== S.W || mask.height !== S.H) { mask.width = S.W; mask.height = S.H; }
      const mg = mask.getContext('2d'), im = mg.createImageData(S.W, S.H); for (let i = 0; i < S.W * S.H; i++) if (!vis[i]) { im.data[i * 4] = 21; im.data[i * 4 + 1] = 19; im.data[i * 4 + 2] = 34; im.data[i * 4 + 3] = 112; } mg.putImageData(im, 0, 0);
      g.drawImage(mask, X(0), Y(0), X(S.W) - X(0), Y(S.H) - Y(0));
      const dark = (x, y) => M.inside(x, y) && !seen[y * S.W + x]; g.beginPath(); each((x, y, i) => { if (!seen[i]) g.rect(X(x), Y(y), X(x + 1) - X(x), Y(y + 1) - Y(y)); }); g.fillStyle = '#17151f'; g.fill();
      each((x, y, i) => {
        if (!seen[i]) return; const w = X(x + 1) - X(x), h = Y(y + 1) - Y(y), turn = (k, im) => { g.save(); g.translate(X(x) + w / 2, Y(y) + h / 2); g.rotate(k * Math.PI / 2); g.drawImage(im, -w / 2, -h / 2, w, h); g.restore(); };
        [[-1, 0], [0, -1], [1, 0], [0, 1]].forEach(([a, b], k) => { if (dark(x + a, y + b)) turn(k, fade[0]); });
        [[-1, -1], [1, -1], [1, 1], [-1, 1]].forEach(([a, b], k) => { if (dark(x + a, y + b) && !dark(x + a, y) && !dark(x, y + b)) turn(k, fade[1]); });
      });
    }
    if (ui.path) ui.path.forEach((i, k) => { const last = k === ui.path.length - 1; g.beginPath(); g.arc(X(i % S.W) + z / 2, Y((i / S.W) | 0) + z / 2, z * (last ? .15 : .1), 0, TAU); g.fillStyle = last ? '#ff5a45' : '#fff'; g.fill(); g.lineWidth = Math.max(1.5, z * .045); g.strokeStyle = K; g.stroke(); });
    each((x, y, i) => {
      const us = M.at(i).filter(u => all || M.sees(me, u)); if (!us.length) return;
      const c = M.cityAt(i), sel = ui.sel && us.find(u => u === ui.sel || u.id === ui.sel.on), s = Math.max(9 * V.dpr, z * .32);
      if (c && !(sel && ui.sel && us.includes(ui.sel))) return badge(X(x) + z - s, Y(y), s, us.length, K, '#fff'); // garnison vises som et lite merke
      const u = sel || M.defender(i), T = M.TYPES[u.t], n = M.cargo(u).length, full = M.maxHp(u), air = T.dom === 'air';
      if (air) { g.beginPath(); g.ellipse(X(x) + z * .54, Y(y) + z * .88, z * .27, z * .08, 0, 0, TAU); g.fillStyle = 'rgba(12,16,28,.36)'; g.fill(); }
      put(u.t, u.o, x, y, air ? .92 : .96, air ? .06 : 0, u.o === me && u.mv <= 0 && !T.fixed);
      if (u.dug) put('bags', -1, x, y);
      for (let k = 0, n = M.level(u); k < n; k++) { const a = X(x) + z * .72, b = Y(y) + z * (.05 + k * .115), w = z * .23; g.beginPath(); g.moveTo(a, b + w * .5); g.lineTo(a + w / 2, b); g.lineTo(a + w, b + w * .5); g.lineCap = g.lineJoin = 'round'; for (const [l, col] of [[.115, K], [.06, '#ffd84a']]) { g.lineWidth = l * z; g.strokeStyle = col; g.stroke(); } }
      if (u.hp < full) { const a = X(x) + z * .12, b = Y(y) + z * .89, w = z * .76, h = z * .095, p = z * .02; g.beginPath(); g.roundRect(a, b, w, h, h / 2); g.fillStyle = K; g.fill(); g.beginPath(); g.roundRect(a + p, b + p, Math.max(h - p * 2, (w - p * 2) * u.hp / full), h - p * 2, h / 2 - p); g.fillStyle = u.hp / full > .5 ? '#7be06a' : '#ff5a45'; g.fill(); }
      if (us.length > 1) badge(X(x), Y(y), s, us.length, K, '#fff'); else if (n) badge(X(x), Y(y), s, n, '#fff', K);
      if (u.o === me && u.order && z > 20) { const t = { sentry: 'V', goto: 'G', explore: 'U', fort: u.dug ? '' : 'B' }[u.order.k]; if (t) badge(X(x) + z - s * .9, Y(y) + z - s * .9, s * .85, t, '#ffd84a', K); }
    });
    const box = (x, y, col) => {
      const l = Math.max(2, z * .06), n = z * .26, a = X(x) + l / 2, b = Y(y) + l / 2, e = X(x + 1) - l / 2, f = Y(y + 1) - l / 2; g.beginPath(); g.lineCap = g.lineJoin = 'round';
      for (const [p, q, sx, sy] of [[a, b, 1, 1], [e, b, -1, 1], [a, f, 1, -1], [e, f, -1, -1]]) { g.moveTo(p, q + sy * n); g.lineTo(p, q); g.lineTo(p + sx * n, q); }
      for (const [w, c] of [[l * 1.9, K], [l, col]]) { g.lineWidth = w; g.strokeStyle = c; g.stroke(); }
    };
    const zone = (x, y, r, col) => {
      const l = Math.max(2, z * .045); g.lineCap = 'butt'; g.setLineDash([z * .25, z * .15]); g.beginPath(); g.roundRect(X(x - r), Y(y - r), (r * 2 + 1) * z, (r * 2 + 1) * z, z * .25);
      for (const [w, c] of [[l * 2.2, K], [l, col]]) { g.lineWidth = w; g.strokeStyle = c; g.stroke(); }
      g.setLineDash([]);
    };
    if (ui.site) { // hvor stasjonen kan stå, og hva den dekker fra valgt rute
      zone(ui.city.x, ui.city.y, M.SITE, '#fff');
      if (ui.site.goal != null) { const x = ui.site.goal % S.W, y = (ui.site.goal / S.W) | 0; zone(x, y, ui.site.t === 'sam' ? M.SAM.range : M.sight({ t: ui.site.t, o: me }), '#ffd84a'); g.globalAlpha = .75; put(ui.site.t, me, x, y); g.globalAlpha = 1; }
    }
    const gen = ui.sel && (ui.sel.t === 'general' ? !ui.sel.on && ui.sel : M.leader(ui.sel)); if (gen) zone(gen.x, gen.y, M.command(gen), '#7be06a'); // dekningen til generalen
    if (ui.sel && M.TYPES[ui.sel.t].fixed) zone(ui.sel.x, ui.sel.y, ui.sel.t === 'sam' ? M.SAM.range : M.sight(ui.sel), '#ffd84a');
    if (ui.sel && M.TYPES[ui.sel.t].dom === 'air') {
      S.units.forEach(v => { if (v.t === 'sam' && v.o !== me && M.sees(me, v)) zone(v.x, v.y, M.SAM.range, '#ff5a45'); });
      M.strikes(ui.sel).forEach(t => box(t.i % S.W, (t.i / S.W) | 0, '#ffd84a'));
    }
    const reach = ui.sel && !ui.sel.on && ui.sel.mv >= M.maxMv(ui.sel) ? M.range(ui.sel) : 0;
    if (reach) { // skuddhold og mål for valgt artilleri
      const s = ui.sel; zone(s.x, s.y, reach, '#ffd84a'); [...M.targets(s), ...M.breaches(s)].forEach(t => box(t.i % S.W, (t.i / S.W) | 0, '#ffd84a'));
    }
    if (ui.city) box(ui.city.x, ui.city.y, '#fff');
    if (ui.sel) box(ui.sel.x, ui.sel.y, ui.blink ? '#fff' : '#ff5a45');
    if (z / V.dpr >= 26) {
      g.font = `600 ${Math.max(14 * V.dpr, z * .32)}px ${FONT}`; g.textAlign = 'center'; g.textBaseline = 'top'; g.lineJoin = 'round';
      label.forEach(([c, o]) => { const y = Y(c.y + 1) + z * .06; g.lineWidth = 4 * V.dpr; g.strokeStyle = K; g.strokeText(c.name, X(c.x) + z / 2, y); g.fillStyle = who(o).light; g.fillText(c.name, X(c.x) + z / 2, y); });
    }
    (ui.boom || []).forEach(b => {
      const ball = (x, y, r, cols) => { if (r <= 0) return; const q = g.createRadialGradient(x, y, 0, x, y, r); cols.forEach((c, i) => q.addColorStop(i / (cols.length - 1), c)); g.fillStyle = q; g.beginPath(); g.arc(x, y, r, 0, TAU); g.fill(); };
      if (b.t < 0) { // granat på vei
        if (b.from) { const k = 1 + b.t / b.wait, a = X(b.from.x + (b.x - b.from.x) * k) + z / 2, e = Y(b.from.y + (b.y - b.from.y) * k) + z / 2 - Math.sin(k * Math.PI) * z * .7; ball(a, e, z * .24, ['#ffe98a', 'rgba(255,170,50,.6)', 'rgba(255,120,40,0)']); g.beginPath(); g.arc(a, e, z * .08, 0, TAU); g.fillStyle = K; g.fill(); }
        return;
      }
      const t = b.t, x = X(b.x) + z / 2, y = Y(b.y) + z / 2; g.globalAlpha = Math.min(1, (1 - t) * 1.8);
      for (let k = 0; k < 7; k++) { const a = k * .9 + b.x, r = z * (.1 + t * .42); ball(x + Math.cos(a) * r, y + Math.sin(a) * r - t * z * .12, z * (.16 + t * .16), ['rgba(70,62,66,.75)', 'rgba(70,62,66,.4)', 'rgba(70,62,66,0)']); }
      ball(x, y, z * (.22 + t * .42), t < .45 ? ['#fff', '#ffe98a', '#ff9a2e', 'rgba(226,59,46,0)'] : ['#ffd84a', '#ff7a35', 'rgba(226,59,46,.5)', 'rgba(226,59,46,0)']);
      g.lineCap = 'round'; g.strokeStyle = '#ffe98a'; g.lineWidth = z * .035; for (let k = 0; k < 10; k++) { const a = k * .63 + b.y, r = z * (.15 + t * .6); g.beginPath(); g.moveTo(x + Math.cos(a) * r, y + Math.sin(a) * r); g.lineTo(x + Math.cos(a) * (r + z * .1 * (1 - t)), y + Math.sin(a) * (r + z * .1 * (1 - t))); g.stroke(); }
      g.globalAlpha = 1;
    });
    return more;
  }

  function mini(cv, V, view, me, all) {
    const S = M.S, k = 12, w = S.W * k, h = S.H * k; if (landOf !== S) newLand(); if (cv.width !== w || cv.height !== h) { cv.width = w; cv.height = h; }
    const g = cv.getContext('2d'), P = S.players[me]; g.imageSmoothingQuality = 'high'; g.drawImage(base, 0, 0, w, h);
    const dot = (x, y, r, col) => { g.beginPath(); g.arc((x + .5) * k, (y + .5) * k, r, 0, TAU); g.fillStyle = col; g.fill(); g.lineWidth = 2.5; g.strokeStyle = K; g.stroke(); };
    g.fillStyle = '#e8cd97'; S.ter.forEach((t, i) => { if (M.roadKnown(me, i)) g.fillRect((i % S.W) * k + 2, ((i / S.W) | 0) * k + 2, k - 4, k - 4); });
    if (!all) { g.beginPath(); S.ter.forEach((t, i) => { if (!P.seen[i]) g.rect((i % S.W) * k, ((i / S.W) | 0) * k, k, k); }); g.fillStyle = '#17151f'; g.fill(); }
    S.units.forEach(u => { if (!u.on && !M.cityAt(M.idx(u.x, u.y)) && (all || M.sees(me, u))) dot(u.x, u.y, k * .42, who(u.o).color); });
    S.cities.forEach(c => { if (all || c.id in P.mem) { g.beginPath(); g.roundRect(c.x * k - 2, c.y * k - 2, k + 4, k + 4, 3); g.fillStyle = who(all ? c.owner : P.mem[c.id]).color; g.fill(); g.lineWidth = 3; g.strokeStyle = K; g.stroke(); } });
    g.strokeStyle = '#fff'; g.lineWidth = 5; g.strokeRect(V.x * k, V.y * k, view.w / V.z * k, view.h / V.z * k);
  }
  const urls = new Map();
  function icon(t, o, size = 32) {
    const px = Math.round(size * Math.max(2, window.devicePixelRatio || 1)), key = `${t} ${who(o).color} ${px}`; if (!urls.has(key)) urls.set(key, sprite(t === 'by' ? 'by3' : t, o, px).toDataURL());
    return `<img alt="" src="${urls.get(key)}" style="width:${size}px;height:${size}px">`;
  }
  // Tittelbildet: slagskip i solnedgang
  function poster(cv) {
    const Q = 5, g = cv.getContext('2d'), W = 320, H = 120; cv.width = W * Q; cv.height = H * Q; g.scale(Q, Q); const k = kit(g);
    k.r(0, 0, W, 80, k.v(0, 80, '#47237a', '#8a2f86', '#c23a70', '#f0693f', '#ffb648', '#ffe08a'), 0, 0);
    let q = g.createRadialGradient(218, 60, 8, 218, 60, 90); q.addColorStop(0, 'rgba(255,244,190,.95)'); q.addColorStop(.3, 'rgba(255,205,110,.5)'); q.addColorStop(1, 'rgba(255,170,80,0)'); g.fillStyle = q; g.fillRect(0, 0, W, 80); k.c(218, 60, 21, k.v(40, 80, '#fffbe0', '#ffd76a'), 0);
    for (let i = 0; i < 26; i++) { const x = hash(i, 1) * W, y = 8 + hash(i, 2) * 46, w = 14 + hash(i, 3) * 38; k.e(x, y, w, 1 + hash(i, 4) * 2, `rgba(${y > 34 ? '255,205,140' : '236,140,170'},${.14 + hash(i, 5) * .2})`, 0); }
    for (const [a, y, h, col] of [[31, 1.2, 14, '#7d2f74'], [17, 2.6, 9, '#4f1f5c']]) { let d = 'M0 80'; for (let x = 0; x <= W; x += 2) d += `L${x} ${(79 - h * (.35 + .4 * Math.abs(Math.sin(x / a + y)) + .25 * Math.sin(x / 9 + y) ** 2)).toFixed(2)}`; k.p(d + `L${W} 80Z`, col, 0); }
    k.r(0, 78, W, 42, k.v(78, 120, '#7a4a9c', '#2b4db0', '#16307f'), 0, 0);
    for (let i = 0; i < 420; i++) { const y = 79 + hash(i, 6) ** 1.4 * 40, s = 2 + (y - 78) / 3.2, x = hash(i, 7) * W, sun = Math.abs(x - 218) < 14 + (y - 78) * .5; k.p(`M${x} ${y}q${s / 2} ${-s * .16} ${s} 0`, null, .25 + (y - 78) * .016, sun ? 'rgba(255,214,120,.85)' : 'rgba(140,180,240,.38)'); }
    const c = { o: '#e23b2e', l: '#ff8a75', d: mix('#e23b2e', K, .42) }, s = (t, x, y, w, a = 0) => { g.save(); g.translate(x + w / 2, y + w / 2); g.rotate(a); g.scale(w / 64, w / 64); g.translate(-32, -32); ART[t](kit(g), c); g.restore(); };
    s('carrier', 268, 53, 36); s('destroyer', 150, 54, 40); s('battleship', 26, 18, 98); s('fighter', 148, 10, 22, 1.1); s('fighter', 178, 22, 22, 1.1); s('bomber', 262, 8, 26, -1.1);
  }
  return { draw, mini, icon, poster, who };
})();
