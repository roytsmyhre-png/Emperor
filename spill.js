// Styring: mus, tastatur, paneler, lagring og rundegang.
{
  const M = Motor, T = M.TYPES, $ = id => document.getElementById(id), ME = 0, KEY = 'emperor-lagring-1';
  const cv = $('kart'), V = { x: 0, y: 0, z: 32, dpr: 1 };
  const ui = { me: ME, sel: null, city: null, path: null, blink: false, boom: [], all: false, aim: false };
  const opt = { size: 'middels', rivals: 2, diff: 'normal' };
  let busy = false, asked = false, toastT = 0, hover = null;

  // ---------- Lagring ----------
  const save = () => { try { localStorage.setItem(KEY, JSON.stringify(M.S)); } catch { /* privat modus: spillet lever bare i fanen */ } };
  const stored = () => { try { const s = JSON.parse(localStorage.getItem(KEY)); return s && s.v === 1 ? s : null; } catch { return null; } };

  // ---------- Visning ----------
  let queued = false;
  function paint() { if (!queued) { queued = true; requestAnimationFrame(() => { queued = false; if (M.S) { const more = Skjerm.draw(cv, V, ui); Skjerm.mini($('mini'), V, { w: cv.width, h: cv.height }, ME, ui.all); if (more) paint(); } }); } }
  function clamp() {
    const S = M.S, w = cv.width / V.z, h = cv.height / V.z, lim = (v, n, s) => s >= n ? (n - s) / 2 : Math.min(n - s + 1, Math.max(-1, v));
    V.x = lim(V.x, S.W, w); V.y = lim(V.y, S.H, h);
  }
  function center(x, y) { V.x = x + .5 - cv.width / V.z / 2; V.y = y + .5 - cv.height / V.z / 2; clamp(); paint(); }
  function show(x, y) { // flytt bare hvis feltet er nær kanten eller utenfor
    const w = cv.width / V.z, h = cv.height / V.z, m = Math.min(3, w / 4, h / 4);
    if (x < V.x + m || y < V.y + m || x + 1 > V.x + w - m || y + 1 > V.y + h - m) center(x, y); else paint();
  }
  function zoom(f, px = cv.width / 2, py = cv.height / 2) {
    const z = Math.min(72, Math.max(10, V.z / V.dpr * f)) * V.dpr, ax = V.x + px / V.z, ay = V.y + py / V.z;
    V.z = z; V.x = ax - px / z; V.y = ay - py / z; clamp(); paint();
  }
  const sizer = new ResizeObserver(() => {
    const d = window.devicePixelRatio || 1; if (!cv.clientWidth) return;
    const cx = V.x + cv.width / V.z / 2, cy = V.y + cv.height / V.z / 2; V.z = V.z / V.dpr * d; V.dpr = d;
    cv.width = Math.round(cv.clientWidth * d); cv.height = Math.round(cv.clientHeight * d);
    if (M.S) { V.x = cx - cv.width / V.z / 2; V.y = cy - cv.height / V.z / 2; clamp(); Skjerm.draw(cv, V, ui); paint(); }
  });
  function toast(t) { $('toast').textContent = t; $('toast').hidden = !t; clearTimeout(toastT); if (t) toastT = setTimeout(() => { $('toast').hidden = true; }, 3200); }
  function effects() {
    const calm = matchMedia('(prefers-reduced-motion:reduce)').matches;
    const list = M.R.fx.splice(0).filter(f => f.seen[ME]); if (!list.length || calm) return;
    const t0 = performance.now(), vis = M.look(ME);
    list.forEach(f => { const from = f.from && vis[M.idx(f.from.x, f.from.y)] ? f.from : null, wait = from ? .7 : 0; ui.boom.push({ x: f.x, y: f.y, from, wait, t: -wait, t0 }); });
    const tick = now => { ui.boom.forEach(b => { b.t = Math.max(0, (now - b.t0) / 480) - b.wait; }); ui.boom = ui.boom.filter(b => b.t < 1); paint(); if (ui.boom.length) requestAnimationFrame(tick); };
    requestAnimationFrame(tick);
  }
  setInterval(() => { if (ui.sel && !document.hidden) { ui.blink = !ui.blink; paint(); } }, 450);

  // ---------- Paneler ----------
  const mine = () => M.S.units.filter(u => u.o === ME);
  const cities = () => M.S.cities.filter(c => c.owner === ME);
  const idle = u => u.mv > 0 && !u.order && (!T[u.t].fuel || u.fuel > 0) && !(u.on && T[u.t].dom === 'land' && (M.cityAt(M.idx(u.x, u.y)) || !nearLand(u)));
  const ready = () => cities().filter(c => c.done); // byer som nettopp er ferdige og ikke er vist ennå
  const pending = () => ready().length > 0 || mine().some(idle);
  const nearLand = u => { let ok = false; M.neigh(M.idx(u.x, u.y), j => { if (M.S.ter[j]) ok = true; }); return ok; };
  const cap = s => s[0].toUpperCase() + s.slice(1);
  const pct = n => Math.round(n * 100) + ' %';
  const num = n => String(n).replace('.', ',');
  const made = p => p === 'road' ? 'Vei' : p === 'research' ? 'Forskning' : p === 'industry' ? 'Industri' : p === 'wall' ? 'Forsvarsverk' : p === 'barracks' ? 'Kaserne' : T[p].n;
  const aboard = v => T[M.byId(v.on).t].fixed ? 'på flyplass' : 'om bord';
  const stage = (c, w) => w === 'barracks' ? 'kasernen' : w === 'wall' ? `forsvarsverk nivå ${c.wall || 0}` : `industri trinn ${c.ind || 0}`;
  const rank = u => M.title(u);
  const dug = u => u.dug ? 'Befestet' : u.order?.k === 'fort' ? 'Befester seg' : '';
  const foeAt = (u, i) => u.t === 'artillery' && M.foesSeen(ME, i).length > 0;

  function header() {
    const S = M.S, P = S.players[ME], sc = M.science(ME);
    $('h1').textContent = `Runde ${S.turn}`;
    $('h2').textContent = `${cities().length} av ${S.cities.length} byer`;
    $('h3').textContent = P.goal ? `${M.TECHS[P.goal].n} ${Math.min(Math.floor(P.rp), M.TECHS[P.goal].cost)}/${M.TECHS[P.goal].cost} (+${sc})` : `Forskning +${sc}`;
  }
  function panel() {
    header();
    const S = M.S, u = ui.sel, c = ui.city, b = [];
    if (u) {
      const t = T[u.t], load = M.cargo(u), here = M.cityAt(M.idx(u.x, u.y)), ship = M.shipWithRoom(M.idx(u.x, u.y), ME, u.t);
      b.push(`<div class="head">${Skjerm.icon(u.t, ME, 60)}<div><h2>${t.n}</h2>${[rank(u), u.on ? aboard(u) : here ? 'i ' + here.name : ''].filter(Boolean).join(', ')}</div></div><p class="d">${t.d}</p>
        <div>Styrke ${u.hp} av ${M.maxHp(u)}${u.drill ? ', trent i kaserne' : ''}</div><div class="bar"><i style="width:${u.hp / M.maxHp(u) * 100}%"></i></div>
        <p>${t.fixed ? u.t === 'sam' ? `Skudd igjen denne runden: ${u.sh ?? M.SAM.shots} av ${M.SAM.shots}. Rekkevidde ${M.SAM.range} felt` : `Ser ${M.sight(u)} felt` : `Bevegelse ${num(u.mv)} av ${M.maxMv(u)}`}${t.fuel ? `, drivstoff ${u.fuel} av ${t.fuel}` : ''}${t.cap ? `, ${t.fixed ? 'fly' : 'last'} ${load.length} av ${t.cap}` : ''}${u.order && u.order.k === 'goto' ? '. Har marsjordre' : ''}</p>${experience(u)}
        ${u.dug ? '<p class="built">Befestet. Stillingen gjelder til enheten flytter eller angriper.</p>' : u.order?.k === 'fort' ? `<p class="built">Befester seg, klar ${u.order.n > 1 ? 'om to runder' : 'neste runde'}.</p>` : ''}
        ${aims(u)}<div class="acts" ${t.fixed ? 'hidden' : ''}><button data-a="goto" aria-pressed="${ui.aim}">Gå til (G)</button><button data-a="explore">Utforsk (U)</button><button data-a="sentry">Vakt (V)</button><button data-a="skip">Hopp over (O)</button>${M.troop(u) && !u.on && !dug(u) ? '<button data-a="fort">Befest (B)</button>' : ''}
        ${t.cap && here ? '<button data-a="load">Last om bord (L)</button>' : ''}${!t.cap && ship && !u.on ? '<button data-a="board">Gå om bord (L)</button>' : ''}</div>`);
      const others = [...M.at(M.idx(u.x, u.y)), ...M.at(M.idx(u.x, u.y)).flatMap(M.cargo)].filter(v => v !== u && v.o === ME);
      if (others.length) b.push(`<h3>På samme felt</h3>${unitList(others)}`);
      if (here) b.push(`<div class="row"><button data-city="${here.id}">Åpne ${here.name}</button></div>`);
    } else if (c && ui.site) {
      const { t, goal } = ui.site, n = Math.ceil(Math.max(1, T[t].cost - (c.prod === t ? c.work : Math.floor(c.work / 2))) / M.output(c, t));
      b.push(`<div class="head">${Skjerm.icon(t, ME, 54)}<div><h2>${T[t].n}</h2>Fra ${c.name}</div></div>
        <p>Klikk på ruten der den skal stå. Den må være utforsket, ligge på samme landmasse og være høyst ${M.SITE} felt fra byen.</p>
        <p>${t === 'sam' ? `Skyter på fly innen ${M.SAM.range} felt.` : `${t === 'airfield' ? `Plass til ${T[t].cap} fly. ` : ''}Ser ${M.sight({ t, o: ME })} felt i alle retninger.`} Den gule rammen viser dekningen.</p>
        ${goal != null ? `<p class="built">Ferdig om ${n} ${n === 1 ? 'runde' : 'runder'}</p><button class="wide go" data-a="site-ok">Bygg her</button>` : ''}
        <div class="row"><button data-a="site-no">Avbryt</button></div>`);
    } else if (c && ui.road) {
      const p = ui.road.plan;
      b.push(`<div class="head">${Skjerm.icon('road', ME, 50)}<div><h2>Vei fra ${c.name}</h2>${p ? '' : 'Velg ruten på kartet'}</div></div>
        <p>Klikk på ruten eller byen veien skal gå til. Spillet finner billigste trasé og bruker vei som alt finnes.</p>
        ${p ? `<p class="built">${roadText(c, p)}</p><button class="wide go" data-a="road-ok">Bygg veien</button>` : ''}
        <h3>Pris per rute</h3><p>Slette ${M.ROAD[1]}, skog ${M.ROAD[2]}, fjell ${M.ROAD[3]}</p><div class="row"><button data-a="road-no">Avbryt</button></div>`);
    } else if (c && c.owner === ME) {
      const left = M.turnsLeft(c);
      b.push(`<div class="head">${Skjerm.icon('by', ME, 56)}<div><h2>${c.name}</h2>Størrelse ${c.size} av 3${c.coastal ? ', havneby' : ''}<br>Industri ${c.ind || 0} av ${M.INDUSTRY.length}${c.ind ? `, +${pct(M.IND_GAIN * c.ind)}` : ''}<br>Forsvarsverk ${c.wall || 0} av ${M.WALL.length}${c.bar ? `<br>Kaserne, nye landenheter +${M.DRILL} styrke` : ''}</div></div>
        ${ui.built ? `<p class="built">${ui.built === 'road' ? 'Veien' : T[ui.built] ? T[ui.built].n : cap(stage(c, ui.built))} er ferdig bygget.${ready().length ? ` ${ready().length} ${ready().length === 1 ? 'by' : 'byer'} til.` : ''}</p>` : ''}
        <p>${c.prod === 'research' ? `Forsker: +${Math.floor(M.output(c) / 2)} per runde` : `Bygger ${c.prod === 'road' ? `vei, ${c.road.tiles.length} ${c.road.tiles.length === 1 ? 'rute' : 'ruter'} igjen` : c.prod === 'industry' ? `industri trinn ${(c.ind || 0) + 1}` : c.prod === 'wall' ? `forsvarsverk nivå ${(c.wall || 0) + 1}` : M.low(made(c.prod))}, ferdig om ${left} ${left === 1 ? 'runde' : 'runder'}`}</p>
        ${c.prod === 'research' ? '' : `<div class="bar"><i style="width:${Math.min(100, (c.prod === 'road' ? (c.road.total - M.cost(c) + c.work) / c.road.total : c.work / M.cost(c)) * 100)}%"></i></div>`}${ui.built ? `<button class="wide" data-a="next">Fortsett med ${M.low(made(c.prod))} (N)</button>` : ''}<h3>Velg produksjon</h3><div class="list">`);
      for (const t of [...Object.keys(T), 'road', 'wall', 'barracks', 'industry', 'research']) if (M.canBuild(c, t)) b.push(T[t]?.fixed
        ? `<button data-a="site:${t}" aria-pressed="${c.prod === t}">${Skjerm.icon(t, ME, 34)}${T[t].n}<span>${Math.ceil(T[t].cost / M.output(c, t))} r.</span><small>${c.prod === t ? 'Velg en ny plassering.' : T[t].d}</small></button>`
        : t === 'road'
        ? `<button data-a="road" aria-pressed="${c.prod === t}">${Skjerm.icon(t, ME, 30)}Vei<span>fra ${M.ROAD[1]} p.</span><small>${c.prod === t ? 'Velg en ny trasé.' : 'Velg hvor den skal gå. Landenheter går dobbelt så fort på vei.'}</small></button>`
        : t === 'wall'
        ? `<button data-prod="wall" aria-pressed="${c.prod === t}">${Skjerm.icon(t, ME, 34)}Forsvarsverk ${(c.wall || 0) + 1}<span>${Math.ceil(M.cost(c, t) / M.output(c, t))} r.</span><small>Gjør byen vanskeligere å angripe og storme. Fortsetter til nivå ${M.WALL.length}.</small></button>`
        : t === 'barracks'
        ? `<button data-prod="barracks" aria-pressed="${c.prod === t}">${Skjerm.icon(t, ME, 34)}Kaserne<span>${Math.ceil(M.cost(c, t) / M.output(c, t))} r.</span><small>Infanteri, panser og artilleri som byen bygger etterpå, får ${M.DRILL} høyere styrke.</small></button>`
        : t === 'industry'
        ? `<button data-prod="industry" aria-pressed="${c.prod === t}">${Skjerm.icon(t, ME, 34)}Industri ${(c.ind || 0) + 1}<span>${Math.ceil(M.cost(c, t) / M.output(c, t))} r.</span><small>Øker byens produksjon med ${pct(M.IND_GAIN)} for hvert trinn. Fortsetter til trinn ${M.INDUSTRY.length}.</small></button>`
        : t === 'research'
        ? `<button data-prod="research" aria-pressed="${c.prod === t}"><span></span>Forskning<span>+${Math.floor(M.output(c, t) / 2)}</span><small>Byen bidrar til teknologi i stedet for å bygge.</small></button>`
        : `<button data-prod="${t}" aria-pressed="${c.prod === t}">${Skjerm.icon(t, ME, 34)}${T[t].n}<span>${Math.ceil(T[t].cost / M.output(c, t))} r.</span><small>${T[t].d}</small></button>`);
      b.push('</div>');
      const g = M.at(M.idx(c.x, c.y)); if (g.length) b.push(`<h3>Garnison</h3>${unitList(g)}`);
    } else {
      const wait = mine().filter(idle).length, fresh = cities().filter(k => k.fresh).length;
      b.push(`<h2>${S.over ? 'Spillet er slutt' : wait ? `${wait} ${wait === 1 ? 'enhet venter' : 'enheter venter'} på ordre` : 'Alle ordrer er gitt'}</h2>`);
      if (wait) b.push('<button data-a="next">Neste enhet (N)</button>');
      if (S.battles?.length) b.push(`<button data-a="battles">Kamper siden sist (${S.battles.length})</button>`);
      if (fresh) b.push(`<p>${fresh} nyerobrede byer bygger infanteri til du velger noe annet.</p>`);
      b.push(`<h3>Byene dine</h3><div class="list">${cities().map(k => `<button data-city="${k.id}">${k.prod === 'research' ? '<span></span>' : Skjerm.icon(k.prod, ME, 32)}${k.name}<span>${M.turnsLeft(k) ? M.turnsLeft(k) + ' r.' : 'forsker'}</span></button>`).join('')}</div>`);
      b.push(`<h3>Siste hendelser</h3><div class="log">${S.log.slice(-30).reverse().map(l => `<button class="${l.kind}" ${l.x != null ? `data-x="${l.x}" data-y="${l.y}"` : ''}>${l.turn}: ${l.text}</button>`).join('') || '<p>Ingenting ennå.</p>'}</div>`);
    }
    if (u || c) b.push('<div class="row"><button data-a="overview">Oversikt (Esc)</button></div>');
    $('panel').innerHTML = b.join('');
    $('b-end').disabled = busy || !!S.over;
    paint();
  }
  const unitList = us => `<div class="list">${us.map(v => `<button data-unit="${v.id}">${Skjerm.icon(v.t, ME, 32)}${T[v.t].n}<span>${v.hp}/${M.maxHp(v)}</span><small>${rank(v)}, ${M.xp(v)} p. ${T[v.t].fixed ? 'Stasjon' : dug(v) ? dug(v) : v.on ? cap(aboard(v)) : v.order?.k === 'sentry' ? 'På vakt' : v.mv > 0 ? 'Klar' : 'Ferdig for runden'}</small></button>`).join('')}</div>`;

  function experience(u) {
    const l = M.level(u), a = M.RANKS[l], z = M.RANKS[l + 1], n = M.xp(u);
    const gen = M.leader(u), bonus = Math.round(M.GENERAL.hit * 100);
    return `<div>Erfaring ${n} poeng${z ? `, ${M.title(u, l + 1).toLowerCase()} ved ${z.xp}` : `, høyeste ${u.t === 'general' ? 'grad' : 'rang'}`}</div><div class="bar xp"><i style="width:${z ? (n - a.xp) / (z.xp - a.xp) * 100 : 100}%"></i></div>${M.power(u) ? `<p>Kampkraft: +${Math.round(M.power(u) * 100)} prosentpoeng treffsjanse</p>` : ''}${u.t === 'general' ? `<p class="built">${u.on ? 'Gir ingen støtte før generalen er i land.' : `+${bonus} prosentpoeng til andre enheter innen ${M.command(u)} felt. Støtter ${mine().filter(v => v !== u && !v.on && M.dist(u, v) <= M.command(u)).length} nå.`}</p>` : ''}${gen ? `<p class="built">Støttes av ${M.title(gen).toLowerCase()}, +${bonus} prosentpoeng treffsjanse</p>` : ''}`;
  }

  function aims(u) {
    if (u.t === 'bomber') {
      const l = M.strikes(u);
      return `<h3>Bombemål</h3>${u.bombed ? '<p>Bombene er sluppet for denne runden. Fly hjem.</p>' : l.length ? `<div class="list">${l.map(t => t.city
        ? `<button data-bomb="${t.i}" data-what="${t.what}">${Skjerm.icon(t.what, t.city.owner, 32)}Bomb ${made(t.what).toLowerCase()}<span>${pct(t.chance)}</span><small>${t.city.name}, ${t.what === "barracks" ? "gir +" + M.DRILL + " styrke" : stage(t.city, t.what).split(' ').slice(1).join(' ')}</small></button>`
        : `<button data-hit="${t.i}">${Skjerm.icon(t.foe.t, t.foe.o, 32)}Bomb ${M.low(T[t.foe.t].n)}<span>${pct(t.chance)}</span><small>${[`Styrke ${t.foe.hp}/${M.maxHp(t.foe)}`, M.cityAt(t.i) ? 'i ' + M.cityAt(t.i).name : ''].filter(Boolean).join(', ')}</small></button>`).join('')}</div>` : '<p>Fly helt inntil en fiende eller en by med industri, forsvarsverk eller kaserne.</p>'}`;
    }
    if (u.t !== "artillery" || u.on) return "";
    const l = M.targets(u), w = M.breaches(u);
    return `<h3>Mål innen ${M.range(u)} felt</h3>${u.mv < M.maxMv(u) ? '<p>Kan ikke skyte mer denne runden.</p>' : l.length || w.length ? `<div class="list">${w.map(t => `<button data-siege="${t.i}">${Skjerm.icon('wall', t.city.owner, 32)}Skyt på forsvarsverk<span>${pct(t.chance)}</span><small>${t.city.name}, nivå ${t.city.wall}</small></button>`).join('')}${l.map(t => `<button data-shoot="${t.i}">${Skjerm.icon(t.foe.t, t.foe.o, 32)}Skyt på ${M.low(T[t.foe.t].n)}<span>${pct(t.kill)}</span><small>${[`Styrke ${t.foe.hp}/${M.maxHp(t.foe)}`, dug(t.foe).toLowerCase(), M.cityAt(t.i) ? 'i ' + M.cityAt(t.i).name : ''].filter(Boolean).join(', ')}</small></button>`).join('')}</div>` : '<p>Ingen synlige fiender. Andre enheter kan speide for artilleriet.</p>'}`;
  }

  // ---------- Stasjoner ----------
  function pickSite(i) { // som for vei: klikk på samme rute igjen bekrefter
    if (ui.site.goal === i) return buildSite();
    if (!M.siteOk(ui.city, i)) return toast('Der kan den ikke stå. Velg en ledig, utforsket landrute innenfor den hvite rammen.');
    ui.site.goal = i; toast(''); $('panel').scrollTop = 0; panel();
  }
  function buildSite() {
    const c = ui.city, visit = ui.built, s = ui.site; if (s?.goal == null) return;
    if (!M.startSite(c, s.t, s.goal)) return toast('Ruten er ikke ledig lenger.');
    ui.site = null; ui.path = basePath(); save();
    if (visit) next(c); else panel(); toast(`${c.name} bygger ${T[s.t].n}.`);
  }

  // ---------- Vei ----------
  const basePath = () => ui.road ? ui.road.plan?.route || null : ui.city?.owner === ME && ui.city.road ? ui.city.road.tiles : ui.city?.owner === ME && ui.city.site ? [ui.city.site.i] : null;
  const roadText = (c, p) => { const n = Math.ceil(Math.max(1, p.cost - (c.prod === 'road' ? c.work : Math.floor(c.work / 2))) / M.output(c, 'road')); return `${p.tiles.length} ${p.tiles.length === 1 ? 'rute' : 'ruter'} vei, ${p.cost} poeng, ferdig om ${n} ${n === 1 ? 'runde' : 'runder'}`; };
  function pickRoad(i) { // første klikk viser traseen, klikk på samme rute igjen bygger den
    if (ui.road.plan && ui.road.goal === i) return buildRoad();
    const p = ui.road.find(i);
    if (!p) return toast('Dit går det ikke an å bygge vei. Målet må være utforsket og ligge på samme landmasse.');
    if (!p.tiles.length) return toast('Det går alt vei dit.');
    ui.road.plan = p; ui.road.goal = i; ui.path = p.route; toast(''); $('panel').scrollTop = 0; panel();
  }
  function buildRoad() {
    const c = ui.city, visit = ui.built; if (!ui.road?.plan) return;
    M.startRoad(c, ui.road.plan.tiles); ui.road = null; ui.path = basePath(); save();
    if (visit) next(c); else panel(); toast(`${c.name} bygger vei.`);
  }

  function select(u, move = true) { ui.sel = u; ui.city = null; ui.road = ui.site = null; ui.built = null; ui.aim = false; ui.path = null; $('panel').scrollTop = 0; if (u && move) show(u.x, u.y); panel(); }
  function pickCity(c) { ui.city = c; ui.built = c.done || null; delete c.done; ui.sel = null; ui.road = ui.site = null; ui.path = basePath(); ui.aim = false; $('panel').scrollTop = 0; show(c.x, c.y); panel(); }
  const visited = new Set(); // enheter N har vært innom i denne omgangen, så ingen blir hoppet over
  function next(near) {
    const l = mine().filter(idle), from = near || ui.sel || ui.city || { x: V.x + cv.width / V.z / 2, y: V.y + cv.height / V.z / 2 };
    const done = ready().sort((a, b) => M.dist(a, from) - M.dist(b, from));
    if (done.length) return pickCity(done[0]); // ferdige byer først, så enheter
    if (ui.sel) visited.add(ui.sel.id);
    if (l.every(u => visited.has(u.id))) { visited.clear(); if (ui.sel) visited.add(ui.sel.id); }
    const others = l.filter(u => u !== ui.sel && !visited.has(u.id)).sort((a, b) => M.dist(a, from) - M.dist(b, from));
    if (others.length) select(others[0]); else if (l.length) select(l[0]); else { select(null); toast('Alle ordrer er gitt. Avslutt runden når du er klar.'); }
  }

  // ---------- Ordrer ----------
  // Etter en handling: behold enheten hvis den kan gjøre mer, ellers gå til nærmeste enhet som kan flyttes.
  // city er en by som nettopp ble inntatt. Den åpnes bare når ingen enheter venter.
  function after(u, city) {
    effects(); asked = false;
    if (M.S.over) return finish();
    if (M.byId(u.id) && idle(u)) return select(u);
    ui.sel = null; ui.city = null;
    if (pending()) next({ x: u.x, y: u.y }); else if (city) pickCity(city); else select(null);
  }
  function fire(u, i) {
    if (busy) return;
    const n = M.S.log.length, r = M.shoot(u, i); if (!r.ok) return toast(r.why);
    toast(M.S.log.slice(n - M.S.log.length || M.S.log.length).map(l => l.text).join(' ') || M.S.log[M.S.log.length - 1].text); after(u);
  }
  // Artilleri mot en rute. Står både garnison og forsvarsverk der, må spilleren velge. Returnerer false uten mål.
  function aimAt(u, i) {
    const foe = M.target(u, i), wall = M.breach(u, i);
    if (foe && wall) { panel(); toast('Velg i panelet om du vil skyte på garnisonen eller forsvarsverket.'); }
    else if (foe) fire(u, i); else if (wall) siege(u, i);
    return !!(foe || wall);
  }
  function siege(u, i) {
    if (busy) return;
    const r = M.shootWall(u, i); if (!r.ok) return toast(r.why);
    toast(M.S.log.filter(l => l.x === i % M.S.W && l.y === ((i / M.S.W) | 0)).pop().text); after(u);
  }
  function bomb(u, i, what) {
    if (busy) return;
    const r = M.bombCity(u, i, what); if (!r.ok) return toast(r.why);
    toast(M.S.log[M.S.log.length - 1].text); after(u);
  }
  function move(u, x, y, sure) {
    if (busy) return;
    if (u.t === 'bomber' && !sure && M.inside(x, y) && M.strikes(u).filter(t => t.i === M.idx(x, y)).length > 1) { panel(); return toast('Velg bombemål i panelet.'); }
    if (M.inside(x, y) && aimAt(u, M.idx(x, y))) return;
    if (M.inside(x, y) && foeAt(u, M.idx(x, y))) return fire(u, M.idx(x, y));
    const n = M.S.log.length ? M.S.log[M.S.log.length - 1] : null, r = M.step(u, x, y);
    if (!r.ok) return toast(r.why);
    const l = M.S.log[M.S.log.length - 1]; if (l && l !== n) toast(l.text);
    const captured = r.storm && r.won ? r.city : null;
    if (captured) toast(`${captured.name} er inntatt! Byen bygger infanteri til du velger noe annet.`);
    after(u, captured);
  }
  function order(u, x, y) {
    if (busy) return;
    if (aimAt(u, M.idx(x, y))) return;
    if (M.dist(u, { x, y }) === 1) return move(u, x, y);
    if (u.x === x && u.y === y) return;
    const c0 = cities().length; u.order = { k: 'goto', x, y };
    const why = M.follow(u); if (why) toast(why);
    const l = M.S.log[M.S.log.length - 1]; if (!why && l && l.turn === M.S.turn && !M.byId(u.id)) toast(l.text);
    const c = M.cityAt(M.idx(x, y)); const captured = cities().length > c0 && c && c.owner === ME ? c : null;
    if (captured) toast(`${c.name} er inntatt! Byen bygger infanteri til du velger noe annet.`);
    after(u, captured);
  }
  function act(a) {
    const u = ui.sel; if (busy) return;
    if (a === 'next') return next();
    if (a === 'battles') return battleDialog();
    if (a === 'overview' && ui.road) a = 'road-no'; // Esc avbryter først valget på kartet
    if (a === 'overview' && ui.site) a = 'site-no';
    if (a.startsWith('site:')) { ui.site = { t: a.slice(5), goal: null }; ui.path = null; $('panel').scrollTop = 0; show(ui.city.x, ui.city.y); toast('Velg på kartet hvor den skal stå.'); return panel(); }
    if (a === 'site-ok') return buildSite();
    if (a === 'site-no') { ui.site = null; ui.path = basePath(); toast(''); return panel(); }
    if (a === 'overview') return select(null);
    if (a === 'road') { ui.road = { find: M.roadPlanner(ui.city), plan: null }; ui.path = null; $('panel').scrollTop = 0; toast('Velg på kartet hvor veien skal gå.'); return panel(); }
    if (a === 'road-ok') return buildRoad();
    if (a === 'road-no') { ui.road = null; ui.path = basePath(); toast(''); return panel(); }
    if (!u || T[u.t].fixed) return;
    if (a === 'goto') { ui.aim = !ui.aim; toast(ui.aim ? 'Velg målet på kartet.' : ''); return panel(); }
    if (a === 'sentry' || a === 'skip') { u.order = { k: a }; return after(u); }
    if (a === 'fort') { const r = M.fortify(u); toast(r.ok ? u.dug ? `${T[u.t].n} holder stillingen.` : `${T[u.t].n} befester seg, klar ${u.order.n > 1 ? 'om to runder' : 'neste runde'}.` : r.why); return r.ok ? after(u) : undefined; }
    if (a === 'shoot') { const t = M.targets(u)[0], w = M.breaches(u)[0]; return t ? fire(u, t.i) : w ? siege(u, w.i) : toast(u.t === 'artillery' ? 'Ingen mål innen skuddhold.' : 'Bare artilleri kan skyte på avstand.'); }
    if (a === 'explore') { u.order = { k: 'explore' }; const w = M.follow(u); if (w) toast(w); return after(u); }
    if (a === 'load') { const n = M.loadAll(u); toast(n ? `${n} om bord.` : 'Ingen å laste her.'); return panel(); }
    if (a === 'board') { M.board(u); return after(u); }
  }

  function endTurn() {
    if (busy || M.S.over) return;
    const wait = mine().filter(idle).length, dry = mine().filter(u => T[u.t].fuel && !u.on && u.fuel - u.mv <= 0 && !M.cityAt(M.idx(u.x, u.y)) && M.home(u).d > 0 && u.fuel <= 0).length;
    if (!asked && (wait || dry)) { asked = true; toast(dry ? 'Et fly styrter uten drivstoff. Trykk igjen for å avslutte likevel.' : `${wait} ${wait === 1 ? 'enhet' : 'enheter'} venter. Trykk igjen for å avslutte likevel.`); return; }
    asked = false; toast('');
    for (const u of [...mine()]) if (M.byId(u.id) && u.order && u.mv > 0 && (u.order.k === 'goto' || u.order.k === 'explore')) M.follow(u);
    ready().forEach(c => { delete c.done; });
    ui.sel = null; ui.city = null; ui.road = ui.site = null; ui.path = null; busy = true; $('b-end').textContent = 'Motstanderne trekker …'; panel();
    setTimeout(function step() {
      if (!M.S.over) { M.pass(); if (!M.S.players[M.S.cur].human && !M.S.over) { KI.run(M.S.cur); effects(); paint(); return setTimeout(step, 30); } }
      busy = false; $('b-end').textContent = 'Avslutt runde';
      if (M.S.over) return finish();
      const news = [];
      for (const u of [...mine()]) if (M.byId(u.id) && u.order && (u.order.k === 'goto' || u.order.k === 'explore')) { const w = M.follow(u); if (w) news.push(w); }
      effects(); if (M.S.over) return finish();
      save();
      const bad = M.S.log.filter(l => l.kind === 'bad' && l.turn >= M.S.turn - 1).pop();
      const tech = !M.S.players[ME].goal && M.open(ME).length;
      if (tech || pending()) next(); else select(null);
      if (M.S.battles?.length) return battleDialog(tech ? techDialog : null); // forskningen velges etter rapporten
      if (tech) techDialog();
      if (bad) toast(bad.text); else if (news.length) toast(news[0]);
    }, 20);
  }
  function finish() {
    const O = M.S.over, P = M.S.players; ui.all = true; ui.sel = null; ui.city = null; busy = false; $('b-end').textContent = 'Avslutt runde'; save(); panel();
    const win = O.winner === ME;
    dialog(`<h2>${win ? 'Verden er din' : 'Riket ditt har falt'}</h2><p>${win ? (O.how === 'erobring' ? 'Alle rivaler er knust' : `Du kontrollerer minst ${pct(M.WIN_SHARE)} av byene`) : `${P[O.winner].name} dominerer verden`} etter ${M.S.turn} runder.</p>${table()}<div class="row"><button class="go" data-new>Nytt spill</button></div>`);
  }

  // ---------- Dialoger ----------
  function dialog(html) { $('dlg-body').innerHTML = html; if (!$('dlg').open) $('dlg').showModal(); }
  // Kampene i de andre spillernes trekk. then kjøres når rapporten lukkes, men ikke når spilleren går til en kamp på kartet.
  let then = null;
  function battleDialog(after = null) {
    const S = M.S, l = S.battles || [], name = o => o < 0 ? 'Nøytral' : o === ME ? 'Du' : S.players[o].name;
    const own = l.filter(b => b.a === ME || b.d === ME), seen = l.filter(b => !own.includes(b));
    const side = (o, t, c) => `<span class="side">${t || c ? Skjerm.icon(t || 'by', o, 30) : '<i>?</i>'}<span>${name(o)}<small>${t ? T[t].n : c ? S.cities[c - 1].name : 'Ukjent enhet'}</small></span></span>`;
    const row = b => {
      const good = (b.win === 'a' ? b.a : b.d) === ME, mineToo = own.includes(b), city = b.city != null ? S.cities[b.city].name : '';
      return `<button data-x="${b.x}" data-y="${b.y}" class="${mineToo ? good ? 'good' : 'bad' : ''}">${side(b.a, b.at)}<b>mot</b>${side(b.d, b.dt, b.dt ? 0 : b.city + 1)}<small>${b.dt && city ? `I ${city}. ` : ''}${b.text}</small></button>`;
    };
    dialog(`<h2>Kamper siden sist</h2><p>${own.length ? `Du ble angrepet ${own.length} ${own.length === 1 ? 'gang' : 'ganger'}.` : 'Ingen angrep på deg.'} Klikk en kamp for å se stedet på kartet.</p>
      ${own.length ? `<h3>Dine kamper</h3><div class="fights">${own.map(row).join('')}</div>` : ''}${seen.length ? `<h3>Andre kamper du har sett</h3><div class="fights">${seen.map(row).join('')}</div>` : ''}`);
    then = after; $('dlg-x').focus(); $('dlg').scrollTop = 0;
  }
  function techDialog() {
    const P = M.S.players[ME], free = M.open(ME);
    dialog(`<h2>Forskning</h2><p>${Math.floor(P.rp)} poeng spart, +${M.science(ME)} per runde. Byer gir ett poeng hver, observatorier gir to.</p><div class="tech">${Object.entries(M.TECHS).map(([k, t]) => {
      const done = P.tech[k], can = free.includes(k);
      return `<button data-tech="${k}" class="${done ? 'done' : P.goal === k ? 'now' : ''}" ${can ? '' : 'disabled'}><span>${t.n}</span><small>${t.d}</small><small><b>${done ? 'Ferdig' : P.goal === k ? 'Forskes på nå' : t.cost + ' poeng'}</b>${!done && !can ? '. Krever ' + t.req.filter(r => !P.tech[r]).map(r => M.TECHS[r].n.toLowerCase()).join(' og ') : ''}</small></button>`;
    }).join('')}</div>`);
  }
  function table() {
    const S = M.S, me = S.players[ME];
    return `<div class="scroll"><table><thead><tr><th>Rike</th><th>Byer</th><th>Felt i kamp</th><th>Tapt</th></tr></thead><tbody>${S.players.map((P, p) => {
      const n = p === ME || S.over ? S.cities.filter(c => c.owner === p).length : S.cities.filter(c => me.mem[c.id] === p).length;
      return `<tr><td>${Skjerm.icon('army', p, 22)} ${P.name}${P.alive ? '' : ' (knust)'}</td><td>${p === ME || S.over ? n : n + ' kjente'}</td><td>${p === ME || S.over ? P.kills : '?'}</td><td>${p === ME || S.over ? P.lost : '?'}</td></tr>`;
    }).join('')}</tbody></table></div>`;
  }
  function statDialog() {
    const r = k => M.resCount(ME, k);
    dialog(`<h2>Rikene</h2>${table()}<h3>Forekomster</h3><p>${Object.entries(M.RES).map(([k, v]) => `<b>${v.n}: ${r(k)}</b> (${v.d} for hver)`).join('<br>')}</p><p>Du vinner når alle rivaler er knust, eller når du har ${Math.ceil(M.S.cities.length * M.WIN_SHARE)} av ${M.S.cities.length} byer.</p>`);
  }
  function helpDialog() {
    dialog(`<h2>Slik spiller du</h2>
      <p><b>Utforsk.</b> Kartet er mørkt til enhetene dine har vært der. Velg en enhet og trykk Utforsk, så går den selv.</p>
      <p><b>Infanteri og panser</b> er de eneste som kan innta byer, sikre forekomster og befeste seg. Panser går dobbelt så langt, har styrke ${T.tank.hp} mot ${T.army.hp} og ${Math.round(T.tank.pow * 100)} prosentpoeng bedre treffsjanse, og er like mye vanskeligere å treffe. Til gjengjeld koster det ${T.tank.cost} poeng mot ${T.army.cost}.</p>
      <p><b>Innta byer.</b> Er byen forsvart, må forsvarerne slås ut først. Lykkes stormingen, overlever enheten, får 3 erfaringspoeng og blir garnison. Mislykkes den, går enheten tapt.</p>
      <p><b>Forsvarsverk</b> bygges i byen i inntil ${M.WALL.length} nivåer, til ${M.WALL.join(', ')} poeng. Hvert nivå gir angriperne ${Math.round(M.WALL_HIT * 100)} prosentpoeng dårligere treffsjanse mot garnisonen og gjør stormingen ${pct(M.WALL_STORM)} vanskeligere. På nivå ${M.WALL.length} er sjansen for å storme byen bare en firedel. Artilleri og bombefly kan ødelegge ett nivå per runde. Faller byen, går ett nivå tapt.</p>
      <p><b>Flere i samme rute.</b> Utenfor byer er det plass til ${M.STACK} enheter i hver rute. Last om bord i skip teller ikke. Den sterkeste forsvarer ruten, men taper den, går alle enhetene i ruten tapt. Det gjelder også i byer og når artilleri skyter.</p>
      <p><b>Bygg.</b> Klikk en by for å velge produksjon. Byen fortsetter å bygge det samme. Bytter du, mister du halve framdriften.</p>
      <p><b>Industri</b> er et eget byggevalg i byen. Hvert trinn gir ${pct(M.IND_GAIN)} mer produksjon, men koster mer enn det forrige. Byen fortsetter til trinn ${M.INDUSTRY.length} eller til du velger noe annet. Faller byen, går ett trinn tapt.</p>
      <p><b>Kaserne</b> bygges én gang i en by og koster ${M.BARRACKS} poeng. Infanteri, panser og artilleri som byen bygger etterpå, får ${M.DRILL} høyere styrke. Enheter du alt har, endres ikke. Faller byen, går kasernen tapt.</p>
      <p><b>Generaler</b> rekrutteres i byer med kaserne og koster ${T.general.cost} poeng. De gir ${Math.round(M.GENERAL.hit * 100)} prosentpoeng bedre treffsjanse til alle andre enheter du har i nærheten, og gjør dem like mye vanskeligere å treffe. Støtten når ${M.GENERAL.range} felt og øker med ett felt per grad: ${M.GRADES.map((g, k) => `${g.toLowerCase()} (${M.RANKS[k].xp})`).join(', ')}. Tallene i parentes er erfaringspoeng. Generalen får poeng når enheter den støtter, er i kamp: 3 for seier, ellers 1. Flere generaler på samme sted gir ikke mer. En general kan ikke angripe, innta byer eller gi støtte fra et skip, og går tapt som andre enheter.</p>
      <p><b>Vei.</b> Velg Vei i en by og klikk på ruten eller byen den skal gå til. Klikk én gang til, eller trykk Bygg veien, for å bekrefte. Slette koster ${M.ROAD[1]} poeng per rute, skog ${M.ROAD[2]} og fjell ${M.ROAD[3]}. Byen bygger rute for rute og går så tilbake til det den bygget før. Landenheter går dobbelt så langt mellom ruter med vei som på slette, også gjennom skog og fjell. Fiender kan bruke veiene dine.</p>
      <p><b>Befest.</b> Infanteri og panser bruker én hel runde på å grave seg ned. Har enheten alt gått, starter arbeidet neste runde. Angripere treffer da ${Math.round(M.DUG * 100)} prosentpoeng sjeldnere. Stillingen forlates når enheten flytter eller angriper.</p>
      <p><b>Artilleri</b> skyter to salver hvis det ikke har flyttet i runden, og blir aldri truffet tilbake. Rekkevidden er to felt, og forskning gir tre og fire. Målet må være synlig for en av enhetene dine. I stedet for garnisonen kan artilleriet skyte på byens forsvarsverk. Artilleri kan ikke innta byer.</p>
      <p><b>Erfaring.</b> Å delta i kamp gir 1 poeng, seier gir 3. Rangene er ${M.RANKS.map(r => `${r.n.toLowerCase()} (${r.xp})`).join(', ')}. Hver rang over rekrutt gir ${Math.round(M.RANK_HIT * 100)} prosentpoeng bedre treffsjanse og gjør enheten like mye vanskeligere å treffe. Gule merker på kartet viser rangen.</p>
      <p><b>Kryss havet.</b> Bygg transportskip i en havneby, trykk Last om bord, seil til kysten og gå i land fra skipet.</p>
      <p><b>Fly</b> må lande i egen by, på flyplass eller på hangarskip før drivstoffet er slutt.</p>
      <p><b>Flyplass</b> krever Flyvning. Den bygges i en by og plasseres på kartet som en radarstasjon, og har plass til ${T.airfield.cap} jagerfly og bombefly. Fly som lander der, får fylt drivstoff. Ødelegges flyplassen, går flyene på den tapt.</p>
      <p><b>Bombefly</b> krever forskning. De bomber fra naboruten, én gang per runde: enheter, stasjoner, industrien, forsvarsverket eller kasernen i en by. Et treff på industri eller forsvarsverk ødelegger ett trinn, mens kasernen går tapt og må bygges på nytt. Enheter som alt er trent der, beholder styrken. Bombeflyet har bare halv risiko for å bli truffet når det angriper. Møter det jagerfly, gjelder vanlige regler begge veier. Det kan lande på flyplass, men ikke på hangarskip.</p>
      <p><b>Radarstasjoner og SAM-batterier</b> bygges i en by og plasseres på en rute inntil ${M.SITE} felt unna. De kan ikke flyttes, forsvarer seg som infanteri og teller som en enhet i ruten. Radaren ser dobbelt så langt som vanlige enheter. SAM krever forskning og skyter av seg selv på fiendtlige fly som flyr innen ${M.SAM.range} felt, inntil ${M.SAM.shots} ganger per runde med ${pct(M.SAM.hit)} treffsjanse. Røde rammer viser kjente fiendtlige batterier når du har valgt et fly.</p>
      <p><b>Forekomster</b> sikres ved at infanteri eller panser går over dem. <b>Skog, fjell og byer</b> gir forsvareren en fordel. Skadde enheter repareres raskest i byer.</p>
      <p><b>Ny runde.</b> Har de andre angrepet deg, eller har du sett dem kjempe, får du først en liste over kampene med resultat. Du finner den igjen i oversikten (Esc). Byer som nettopp er ferdige, vises først, én om gangen. Velg ny produksjon eller fortsett med den samme. Deretter får enhetene fokus.</p>
      <h3>Styring</h3><p>Klikk en enhet for å velge den, klikk et felt for å sende den dit. Bruk Gå til eller høyreklikk når målet er en egen by eller enhet. Dra for å flytte kartet, rull for å zoome.</p>
      <p><kbd>piltaster</kbd> / <kbd>numerisk</kbd> flytt, <kbd>N</kbd> neste, <kbd>G</kbd> gå til, <kbd>U</kbd> utforsk, <kbd>V</kbd> vakt, <kbd>B</kbd> befest, <kbd>S</kbd> skyt på beste mål, <kbd>O</kbd> hopp over, <kbd>L</kbd> last, <kbd>C</kbd> sentrer, <kbd>F</kbd> fullskjerm, <kbd>Enter</kbd> avslutt runde</p>
      <h3>Enheter</h3><div class="scroll"><table><thead><tr><th>Enhet</th><th>Pris</th><th>Styrke</th><th>Skade</th><th>Fart</th></tr></thead><tbody>${Object.entries(T).map(([k, t]) => `<tr><td>${Skjerm.icon(k, ME, 26)} ${t.n}</td><td>${t.cost}</td><td>${t.hp}</td><td>${t.str}</td><td>${t.mv}</td></tr>`).join('')}</tbody></table></div>`);
  }
  function options() {
    const G = [['size', 'Verden', [['liten', 'Liten'], ['middels', 'Middels'], ['stor', 'Stor']]], ['rivals', 'Motstandere', [[1, '1'], [2, '2'], [3, '3']]], ['diff', 'Motstand', [['lett', 'Lett'], ['normal', 'Normal'], ['hard', 'Hard']]]];
    $('valg').innerHTML = G.map(([k, n, o]) => `<fieldset><legend>${n}</legend>${o.map(([v, t]) => `<button data-opt="${k}" data-v="${v}" aria-pressed="${opt[k] === v}">${t}</button>`).join('')}</fieldset>`).join('');
  }
  function startScreen() { options(); $('s-cont').hidden = !M.S; $('dlg').close(); Skjerm.poster($('poster')); if (!$('start').open) $('start').showModal(); }
  function enter() {
    ui.sel = ui.city = ui.path = ui.road = ui.site = null; ui.boom = []; ui.all = !!M.S.over; asked = false; busy = false; $('b-end').textContent = 'Avslutt runde';
    V.z = 40 * V.dpr; const c = cities()[0] || { x: M.S.W / 2, y: M.S.H / 2 }; center(c.x, c.y);
    if (!M.S.over && pending()) next(); else select(null);
  }
  function newGame() { M.create({ ...opt }); $('start').close(); enter(); if (cities()[0]) center(cities()[0].x, cities()[0].y); save(); toast('Velg Utforsk (U) for å sende infanteriet ut i mørket.'); }

  // ---------- Hendelser ----------
  const tile = e => { const r = cv.getBoundingClientRect(); const px = (e.clientX - r.left) * V.dpr, py = (e.clientY - r.top) * V.dpr; return { px, py, x: Math.floor(V.x + px / V.z), y: Math.floor(V.y + py / V.z) }; };
  function describe(x, y) {
    if (!M.inside(x, y)) return '';
    const S = M.S, i = M.idx(x, y), P = S.players[ME]; if (!P.seen[i] && !ui.all) return 'Ukjent område';
    const c = M.cityAt(i), r = M.R.res[i], out = [['Hav', 'Slette', 'Skog', 'Fjell'][S.ter[i]]];
    if (c) { const o = ui.all ? c.owner : P.mem[c.id] ?? -1; out[0] = `${c.name} (${o < 0 ? 'nøytral' : S.players[o].name})`; }
    if (M.roadKnown(ME, i)) out.push('Vei');
    if (r) out.push(`${M.RES[r.k].n}: ${M.RES[r.k].d}`);
    const wall = c ? ui.all ? c.wall || 0 : P.wall?.[c.id] || 0 : 0;
    if (wall) out.push(`Forsvarsverk nivå ${wall}`);
    if (ui.sel) for (const w in M.PARTS) if (M.canBomb(ui.sel, i, w)) out.push(`Sjanse for å bombe ${w === "barracks" ? "" : "bort ett trinn av "}${M.PARTS[w].all} ${pct(M.bombChance(ui.sel))}`);
    if (ui.sel && M.breach(ui.sel, i)) out.push(`Sjanse for å skyte bort ett nivå ${pct(M.siegeChance(ui.sel))}`);
    const us = M.at(i).filter(u => ui.all || M.sees(ME, u));
    if (us.length) out.push(us.slice(0, 4).map(u => `${T[u.t].n} ${u.hp}/${M.maxHp(u)}${M.level(u) ? ' ' + rank(u).toLowerCase() : ''}${u.dug ? ' befestet' : ''}`).join(', ') + (us[0].o !== ME ? `, ${S.players[us[0].o].name}` : ''));
    if (us.length > 1 && us[0].o !== ME) out.push(`Alle ${us.length} går tapt hvis forsvareren taper`);
    const u = ui.sel;
    if (u && us.length && us[0].o !== ME) { const f = M.strongest(us); out.push(u.t === 'artillery' ? M.target(u, i) ? `Sjanse for å slå ut ${pct(M.killChance(u, M.target(u, i), i))}` : 'Ikke innen skuddhold' :M.canHit(u, f, i) ? `Vinnersjanse ${pct(M.odds(u, f, i))}` : 'Kan ikke angripes av denne enheten'); }
    else if (u && M.troop(u) && c && c.owner !== ME && P.mem[c.id] !== ME) out.push(`Sjanse for å innta ${pct(M.stormChance(c, u, wall))}`);
    return out.join(' · ');
  }
  function hoverAt(x, y) {
    if (!M.S || (hover && hover.x === x && hover.y === y)) return; hover = { x, y };
    $('info').textContent = describe(x, y);
    if (!ui.sel) {
      const p = ui.road && !ui.road.plan && M.inside(x, y) ? ui.road.find(M.idx(x, y)) : null;
      if (p?.tiles.length) $('info').textContent += ' · ' + roadText(ui.city, p);
      ui.path = p ? p.route : basePath(); return paint();
    }
    ui.path = ui.sel && !busy && !T[ui.sel.t].fixed && M.inside(x, y) && (x !== ui.sel.x || y !== ui.sel.y) && !M.target(ui.sel, M.idx(x, y)) && !M.breach(ui.sel, M.idx(x, y)) ? M.pathTo(ui.sel, x, y) : null; paint();
  }
  function click(x, y, force) {
    if (busy || !M.inside(x, y)) return;
    if (ui.road) return pickRoad(M.idx(x, y));
    if (ui.site) return pickSite(M.idx(x, y));
    const i = M.idx(x, y), here = M.at(i).filter(u => u.o === ME), c = M.cityAt(i), u = ui.sel && T[ui.sel.t].fixed ? null : ui.sel;
    if (u && (force || ui.aim)) { ui.aim = false; return order(u, x, y); }
    if (u && u.x === x && u.y === y && !here.includes(u) && c && c.owner === ME) return pickCity(c);
    if (u && !u.on && M.dist(u, { x, y }) === 1 && !c && M.shipWithRoom(i, ME, u.t)) return move(u, x, y);
    if (c && c.owner === ME) return pickCity(c);
    if (here.length) { const all = here.flatMap(v => [v, ...M.cargo(v)]); return select(all[(all.indexOf(ui.sel) + 1) % all.length], false); }
    if (u) return order(u, x, y);
    $('info').textContent = describe(x, y);
  }
  const ptr = new Map(); let drag = null;
  cv.addEventListener('pointerdown', e => { if (!M.S) return; cv.focus({ preventScroll: true }); cv.setPointerCapture(e.pointerId); ptr.set(e.pointerId, e); const t = tile(e); drag = { x: e.clientX, y: e.clientY, vx: V.x, vy: V.y, moved: ptr.size > 1, t, b: e.button }; if (ptr.size === 2) { const [a, b] = [...ptr.values()]; drag.gap = Math.hypot(a.clientX - b.clientX, a.clientY - b.clientY); } });
  cv.addEventListener('pointermove', e => {
    if (!M.S) return;
    if (!ptr.has(e.pointerId)) { const t = tile(e); return hoverAt(t.x, t.y); }
    ptr.set(e.pointerId, e);
    if (ptr.size === 2) { const [a, b] = [...ptr.values()], g = Math.hypot(a.clientX - b.clientX, a.clientY - b.clientY), m = tile({ clientX: (a.clientX + b.clientX) / 2, clientY: (a.clientY + b.clientY) / 2 }); if (drag.gap) zoom(g / drag.gap, m.px, m.py); drag.gap = g; return; }
    if (drag.gap) return;
    const dx = e.clientX - drag.x, dy = e.clientY - drag.y; if (Math.hypot(dx, dy) > 7) drag.moved = true;
    if (drag.moved) { V.x = drag.vx - dx * V.dpr / V.z; V.y = drag.vy - dy * V.dpr / V.z; clamp(); paint(); }
  });
  const up = e => { if (!ptr.delete(e.pointerId) || ptr.size) return; if (e.type === 'pointerup' && drag && !drag.moved) { hover = null; click(drag.t.x, drag.t.y, drag.b === 2); } };
  cv.addEventListener('pointerup', up); cv.addEventListener('pointercancel', up);
  cv.addEventListener('contextmenu', e => e.preventDefault());
  cv.addEventListener('wheel', e => { e.preventDefault(); if (M.S) { const t = tile(e); zoom(e.deltaY < 0 ? 1.15 : 1 / 1.15, t.px, t.py); } }, { passive: false });
  $('mini').addEventListener('click', e => { const r = $('mini').getBoundingClientRect(), S = M.S, k = Math.min(r.width / S.W, r.height / S.H); center((e.clientX - r.left - (r.width - S.W * k) / 2) / k, (e.clientY - r.top - (r.height - S.H * k) / 2) / k); });
  $('z-in').onclick = () => zoom(1.3); $('z-out').onclick = () => zoom(1 / 1.3);
  $('panel').addEventListener('click', e => {
    const b = e.target.closest('button'); if (!b || busy) return; const d = b.dataset;
    if (d.a) act(d.a); else if (d.city) pickCity(M.S.cities[+d.city]); else if (d.unit) { const u = M.byId(+d.unit); if (u.order && u.order.k !== 'fort') u.order = null; select(u); }
    else if (d.shoot) fire(ui.sel, +d.shoot);
    else if (d.siege) siege(ui.sel, +d.siege);
    else if (d.bomb) bomb(ui.sel, +d.bomb, d.what);
    else if (d.hit) move(ui.sel, +d.hit % M.S.W, (+d.hit / M.S.W) | 0, true);
    else if (d.prod) { const c = ui.city, visit = ui.built; M.setProd(c, d.prod); save(); if (visit) return next(c); const w = mine().filter(idle); panel(); if (w.length) toast(`${ui.city.name} er oppdatert. Trykk N for neste enhet.`); } else if (d.x) center(+d.x, +d.y);
  });
  $('dlg').addEventListener('close', () => { const f = then; then = null; f?.(); });
  $('dlg-body').addEventListener('click', e => { const b = e.target.closest('button'); if (!b) return; if (b.dataset.x) { then = null; $('dlg').close(); center(+b.dataset.x, +b.dataset.y); } else if (b.dataset.tech) { M.S.players[ME].goal = b.dataset.tech; save(); header(); $('dlg').close(); } else if ('new' in b.dataset) startScreen(); });
  $('valg').addEventListener('click', e => { const b = e.target.closest('button'); if (b) { const k = b.dataset.opt; opt[k] = k === 'rivals' ? +b.dataset.v : b.dataset.v; options(); } });
  $('dlg-x').onclick = () => $('dlg').close();
  $('b-end').onclick = endTurn; $('b-tech').onclick = techDialog; $('b-stat').onclick = statDialog; $('b-help').onclick = helpDialog; $('b-new').onclick = () => { if (!busy) startScreen(); };
  $('s-new').onclick = newGame; $('s-cont').onclick = () => { $('start').close(); };
  $('start').addEventListener('cancel', e => { if (!M.S) e.preventDefault(); });
  addEventListener('keydown', e => {
    if (!M.S || document.querySelector('dialog[open]') || e.ctrlKey || e.metaKey || e.altKey) return;
    const D = { ArrowUp: [0, -1], ArrowDown: [0, 1], ArrowLeft: [-1, 0], ArrowRight: [1, 0], Numpad8: [0, -1], Numpad2: [0, 1], Numpad4: [-1, 0], Numpad6: [1, 0], Numpad7: [-1, -1], Numpad9: [1, -1], Numpad1: [-1, 1], Numpad3: [1, 1] }[e.code];
    if (D) { e.preventDefault(); if (ui.sel) { ui.path = null; move(ui.sel, ui.sel.x + D[0], ui.sel.y + D[1]); } else { V.x += D[0] * 3; V.y += D[1] * 3; clamp(); paint(); } return; }
    if (e.key === 'Enter') { if (e.target.closest('button')) return; e.preventDefault(); return endTurn(); }
    const a = { n: 'next', g: 'goto', u: 'explore', v: 'sentry', o: 'skip', b: 'fort', s: 'shoot', escape: 'overview' }[e.key.toLowerCase()];
    if (e.key.toLowerCase() === "f" && !e.repeat) return fullscreen();
    if (a) act(a); else if (e.key.toLowerCase() === 'l' && ui.sel) act(T[ui.sel.t].cap ? 'load' : 'board'); else if (e.key.toLowerCase() === 'c' && (ui.sel || ui.city)) { const s = ui.sel || ui.city; center(s.x, s.y); }
  });

  // ---------- Fullskjerm ----------
  const root = document.documentElement, isFull = () => !!(document.fullscreenElement || document.webkitFullscreenElement);
  async function fullscreen() {
    try {
      if (isFull()) await (document.exitFullscreen || document.webkitExitFullscreen).call(document);
      else await (root.requestFullscreen || root.webkitRequestFullscreen).call(root);
    } catch { toast("Nettleseren tillater ikke fullskjerm her."); }
  }
  const fullLabel = () => { $("b-full").textContent = isFull() ? "Avslutt fullskjerm" : "Fullskjerm"; $("b-full").setAttribute("aria-pressed", isFull()); };
  $("b-full").onclick = fullscreen;
  for (const n of ["fullscreenchange", "webkitfullscreenchange"]) document.addEventListener(n, fullLabel);

  // ---------- Oppstart ----------
  sizer.observe(cv);
  window.claude?.hot?.snapshot(() => ({ S: M.S }));
  const boot = d => {
    const d0 = window.devicePixelRatio || 1; V.dpr = d0; V.z = 40 * d0; cv.width = cv.clientWidth * d0; cv.height = cv.clientHeight * d0;
    const s = d?.S || stored(); if (s) { M.load(s); while (!M.S.over && !M.S.players[M.S.cur].human) { KI.run(M.S.cur); M.pass(); } enter(); }
    if (!d?.S) startScreen();
    document.fonts?.ready.then(paint);
  };
  const hot = window.claude?.hot; if (hot?.ready) hot.ready(boot); else boot(hot?.data ?? {});
}
