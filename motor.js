// Spillmotor: regler og tilstand, uten noe om skjerm eller mus.
// All lagret tilstand ligger i S (ren JSON). R er avledede oppslag som bygges på nytt ved lasting.
const Motor = (() => {
  const HAV = 0, SLETTE = 1, SKOG = 2, FJELL = 3;

  // cost = produksjonspoeng, mv = felt per runde, str = skade per treff
  const TYPES = {
    // troop: kan innta byer, sikre forekomster og befeste seg. pow = tillegg på treffsjansen, og like mye fratrekk for den som angriper enheten
    army:       { n: 'Infanteri',   cost: 20,  hp: 2,  str: 1, mv: 2,  dom: 'land', sight: 2, troop: true, d: 'Billig. Kan innta byer, sikre forekomster og befeste seg.' },
    tank:       { n: 'Panser',      cost: 45,  hp: 3,  str: 1, mv: 4,  dom: 'land', sight: 2, troop: true, pow: 0.1, d: 'Går dobbelt så langt som infanteri, tåler mer og treffer oftere. Kan innta byer, sikre forekomster og befeste seg.' },
    artillery:  { n: 'Artilleri',   cost: 40,  hp: 1,  str: 1, mv: 1,  dom: 'land', sight: 2, shots: 2, d: 'Skyter to salver på avstand uten å bli truffet tilbake. Sårbart hvis fienden når fram.' },
    general:    { n: 'General',     cost: 60,  hp: 2,  str: 1, mv: 4,  dom: 'land', sight: 2, bar: true, d: 'Rekrutteres i byer med kaserne. Gir alle andre vennlige enheter i nærheten økt kampkraft. Rekkevidden øker med graden. Kan ikke angripe selv.' },
    patrol:     { n: 'Patruljebåt', cost: 30,  hp: 2,  str: 1, mv: 6,  dom: 'sea',  sight: 3, d: 'Rask speider til havs.' },
    transport:  { n: 'Transport',   cost: 50,  hp: 3,  str: 1, mv: 4,  dom: 'sea',  sight: 2, cap: 6, carries: 'land', d: 'Frakter 6 landenheter. Kan ikke angripe.' },
    fighter:    { n: 'Jagerfly',    cost: 40,  hp: 2,  str: 1, mv: 10, dom: 'air',  sight: 3, fuel: 20, tech: 'fly', d: 'Drivstoff til 20 felt. Må lande i egen by, på flyplass eller på hangarskip.' },
    bomber:     { n: 'Bombefly',    cost: 70,  hp: 2,  str: 1, mv: 8,  dom: 'air',  sight: 2, fuel: 20, landOnly: true, tech: 'bombe', d: 'Bomber enheter, stasjoner, industri, forsvarsverk og kaserner én gang per runde, med halv risiko for å bli truffet. Må lande i egen by eller på flyplass.' },
    radar:      { n: 'Radarstasjon', cost: 40, hp: 2,  str: 1, mv: 0,  dom: 'land', sight: 4, fixed: true, d: 'Plasseres på kartet. Ser dobbelt så langt som vanlige enheter og forsvarer seg som infanteri.' },
    sam:        { n: 'SAM-batteri', cost: 60,  hp: 2,  str: 1, mv: 0,  dom: 'land', sight: 3, fixed: true, tech: 'sam', d: 'Plasseres på kartet. Skyter på fiendtlige fly innen tre felt, inntil tre ganger per runde. Forsvarer seg som infanteri.' },
    airfield:   { n: 'Flyplass',    cost: 50,  hp: 2,  str: 1, mv: 0,  dom: 'land', sight: 2, fixed: true, cap: 4, carries: 'air', tech: 'fly', d: 'Plasseres på kartet. Inntil fire jagerfly og bombefly kan lande og fylle drivstoff her. Forsvarer seg som infanteri.' },
    destroyer:  { n: 'Destroyer',   cost: 60,  hp: 5,  str: 1, mv: 5,  dom: 'sea',  sight: 2, tech: 'stal', d: 'Allsidig. Oppdager ubåter på to felts avstand.' },
    sub:        { n: 'Ubåt',        cost: 60,  hp: 3,  str: 3, mv: 4,  dom: 'sea',  sight: 2, tech: 'ubat', d: 'Usynlig til den er nær. Treffer hardt, men bare skip.' },
    carrier:    { n: 'Hangarskip',  cost: 100, hp: 8,  str: 1, mv: 4,  dom: 'sea',  sight: 2, cap: 6, carries: 'air', tech: 'hangar', d: 'Flytende flyplass for 6 jagerfly.' },
    battleship: { n: 'Slagskip',    cost: 140, hp: 12, str: 2, mv: 4,  dom: 'sea',  sight: 2, tech: 'artilleri', d: 'Hersker til havs og bombarderer kysten.' },
  };

  const TECHS = {
    fly:       { n: 'Flyvning',         cost: 45,  req: [], d: 'Åpner for jagerfly og flyplasser.' },
    stal:      { n: 'Stålskrog',        cost: 45,  req: [], d: 'Åpner for destroyere.' },
    fort:      { n: 'Bunkerteknikk',    cost: 60,  req: [], d: 'Alle byene dine blir vanskeligere å innta, med eller uten forsvarsverk.' },
    ubat:      { n: 'Dykkerteknikk',    cost: 95,  req: ['stal'], d: 'Åpner for ubåter.' },
    bombe:     { n: 'Bombefly',         cost: 110, req: ['fly'], d: 'Åpner for bombefly.' },
    sam:       { n: 'Luftvernraketter', cost: 100, req: ['fly'], d: 'Åpner for SAM-batterier.' },
    radar:     { n: 'Fjernoptikk',            cost: 95,  req: ['fly'], d: 'Alle enheter og byer ser ett felt lenger.' },
    masse:     { n: 'Masseproduksjon',  cost: 130,  req: ['stal'], d: 'Byene produserer 25 % mer.' },
    motor:     { n: 'Motorisering',     cost: 150,  req: ['masse'], d: 'Infanteri går tre felt per runde, panser og generaler seks.' },
    hangar:    { n: 'Hangarskip',       cost: 150,  req: ['fly', 'stal'], d: 'Åpner for hangarskip.' },
    artilleri: { n: 'Skipskanoner',     cost: 180, req: ['masse'], d: 'Åpner for slagskip.' },
    rekk3:     { n: 'Riflede løp',      cost: 80,  req: [], d: 'Artilleri skyter tre felt.' },
    rekk4:     { n: 'Haubitser',        cost: 160, req: ['rekk3'], d: 'Artilleri skyter fire felt.' },
  };

  // Erfaring: 1 poeng for å delta i kamp, 3 for seier. Hver rang over den første gir RANK_HIT på treffsjansen.
  const RANKS = [{ n: 'Rekrutt', xp: 0 }, { n: 'Veteran', xp: 5 }, { n: 'Elite', xp: 10 }, { n: 'Legende', xp: 20 }];
  const RANK_HIT = 0.06, DUG = 0.15, GUN = 0.6;
  // Pris for hvert industritrinn. Hvert trinn gir byen IND_GAIN mer produksjon.
  const INDUSTRY = [25, 35, 45, 55, 65], IND_GAIN = 0.2;
  // Forsvarsverk: pris per nivå. Hvert nivå trekker WALL_HIT fra angripernes treffsjanse og WALL_STORM av sjansen for å storme.
  // På nivå 3 er både kampen mot en jevnbyrdig garnison og stormingen omtrent fire ganger så vanskelig.
  const WALL = [30, 45, 60], WALL_HIT = 0.08, WALL_STORM = 0.25;
  // Kaserne: pris, og hvor mye styrke landenheter som bygges i byen etterpå får i tillegg. Gjelder ikke stasjoner.
  const BARRACKS = 60, DRILL = 1;
  // General: tillegg på kampkraften til andre vennlige enheter innen GENERAL.range felt pluss ett per grad. Flere generaler legges ikke sammen.
  const GENERAL = { hit: 0.1, range: 2 }, GRADES = ['Brigader', 'Generalmajor', 'Generalløytnant', 'Feltmarskalk'];
  // Deler av en by som kan ødelegges: felt i byen, navn på ett trinn og navn på helheten
  const PARTS = { industry: { k: 'ind', one: 'et industritrinn', all: 'industrien' }, wall: { k: 'wall', one: 'ett nivå av forsvarsverket', all: 'forsvarsverket' }, barracks: { k: 'bar', one: 'kasernen', all: 'kasernen' } };

  // SAM: rekkevidde, skudd per runde og treffsjanse. SITE er hvor langt fra byen en stasjon kan plasseres.
  const SAM = { range: 3, shots: 3, hit: 0.5 }, SITE = 8, BOMB_HIT = 0.6, BOMB_RISK = 0.5;
  // Pris per rute vei, etter terreng. Mellom to ruter med vei koster et steg ROAD_MV i stedet for 1.
  const ROAD = { [SLETTE]: 4, [SKOG]: 8, [FJELL]: 16 }, ROAD_MV = 0.5;

  const low = n => n.startsWith("SAM") ? n : n.toLowerCase(); // navn midt i en setning

  const RES = {
    jern: { n: 'Jern', d: '+6 % produksjon i alle byer' },
    olje: { n: 'Olje', d: '+15 % på skip og fly' },
    obs:  { n: 'Observatorium', d: '+2 forskning per runde' },
  };

  const NAMES = ('Ravnhavn Stormvik Jernby Gråfjord Solund Nordhamn Kongsnes Tårnby Skarvik Eldborg Havøy Vinterfoss Bronsund Ulvdal Falkenes ' +
    'Tordalen Sølvik Kråkstad Myrheim Klippevik Åsgard Lyngmo Fyrvik Steinsund Vargnes Hvalvik Brattås Dyphavn Morkved Rimstad Kvitøy Ormdal ' +
    'Saltnes Tindeby Varden Bølgen Furuset Isfoss Granheim Rødberg Svartvik Torshavn Hammerås Sandøy Elvestad Skogby Bergvik Holmgard Trollnes Ostby').split(' ');

  const PLAYERS = [
    { name: 'Keiseren', color: '#e23b2e', light: '#ff8a75' },
    { name: 'Gulriket', color: '#f0c419', light: '#fff09a' },
    { name: 'Purpurligaen', color: '#a743d6', light: '#dd9bff' },
    { name: 'Den hvite pakt', color: '#dfe7ee', light: '#ffffff' },
  ];
  const SIZES = { liten: [40, 28], middels: [56, 36], stor: [72, 46] };
  const DIFF = { lett: 0.75, normal: 1, hard: 1.3 };
  const WIN_SHARE = 0.7;

  let S = null, R = null;
  const D8 = [[0, -1], [1, 0], [0, 1], [-1, 0], [1, -1], [1, 1], [-1, 1], [-1, -1]];

  function rnd() {
    S.rng = (S.rng + 0x6D2B79F5) | 0;
    let t = S.rng;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  }
  const ri = n => Math.floor(rnd() * n);
  const idx = (x, y) => y * S.W + x;
  const inside = (x, y) => x >= 0 && y >= 0 && x < S.W && y < S.H;
  const dist = (a, b) => Math.max(Math.abs(a.x - b.x), Math.abs(a.y - b.y));
  const cityAt = i => R.city[i];
  const at = i => R.grid[i];
  const byId = id => R.ids.get(id);
  const has = (p, t) => !!S.players[p].tech[t];
  function neigh(i, f) {
    const x = i % S.W, y = (i / S.W) | 0;
    for (const [dx, dy] of D8) if (inside(x + dx, y + dy)) f(i + dx + dy * S.W);
  }

  // ---------- Ny verden ----------
  function makeTerrain(W, H) {
    const noise = step => {
      const gw = Math.ceil(W / step) + 2, g = Array.from({ length: gw * (Math.ceil(H / step) + 2) }, rnd);
      return (x, y) => {
        const fx = x / step, fy = y / step, x0 = fx | 0, y0 = fy | 0;
        const s = t => t * t * (3 - 2 * t), a = s(fx - x0), b = s(fy - y0), q = (i, j) => g[(y0 + j) * gw + x0 + i];
        return (q(0, 0) * (1 - a) + q(1, 0) * a) * (1 - b) + (q(0, 1) * (1 - a) + q(1, 1) * a) * b;
      };
    };
    const a = noise(9), b = noise(4.5), c = noise(2), wood = noise(3), hill = noise(4);
    const h = [];
    for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
      const edge = Math.min(x, y, W - 1 - x, H - 1 - y);
      h.push(a(x, y) * 0.55 + b(x, y) * 0.32 + c(x, y) * 0.13 - (edge < 1 ? 1 : edge < 3 ? 0.12 : 0));
    }
    const cut = [...h].sort((p, q) => q - p)[Math.floor(W * H * 0.36)];
    return h.map((v, i) => {
      if (v <= cut) return HAV;
      const x = i % W, y = (i / W) | 0;
      if (hill(x, y) > 0.7) return FJELL;
      return wood(x, y) > 0.6 ? SKOG : SLETTE;
    });
  }

  function label() { // nummererer sammenhengende landmasser
    const comp = new Int16Array(S.W * S.H).fill(-1); let n = 0;
    for (let i = 0; i < comp.length; i++) if (S.ter[i] && comp[i] < 0) {
      const q = [i]; comp[i] = n;
      while (q.length) neigh(q.pop(), j => { if (S.ter[j] && comp[j] < 0) { comp[j] = n; q.push(j); } });
      n++;
    }
    return comp;
  }

  function create({ size = 'middels', rivals = 2, diff = 'normal', seed = (Math.random() * 2 ** 31) | 0, demo = false } = {}) {
    const [W, H] = SIZES[size];
    for (let tries = 0; ; tries++) {
      S = { v: 1, W, H, size, rivals, diff, seed, rng: (seed + tries * 7919) | 0, turn: 1, cur: 0, nextId: 1, ter: [], road: [], cities: [], res: [], units: [], players: [], log: [], over: null };
      S.ter = makeTerrain(W, H); S.road = new Array(W * H).fill(0);
      const comp = label(), land = [];
      S.ter.forEach((t, i) => t && land.push(i));
      const coastal = i => { let c = false; neigh(i, j => { if (!S.ter[j]) c = true; }); return c; };
      const names = [...NAMES];
      const want = Math.min(names.length, Math.round(W * H / 66));
      for (let k = 0; k < 6000 && S.cities.length < want; k++) {
        const i = land[ri(land.length)], x = i % W, y = (i / W) | 0, co = coastal(i);
        if (!co && rnd() < 0.55) continue;
        if (S.cities.some(c => dist(c, { x, y }) < 3)) continue;
        S.ter[i] = SLETTE;
        S.cities.push({ id: S.cities.length, x, y, name: names.splice(ri(names.length), 1)[0], owner: -1, size: 1 + ri(2), prod: 'army', work: 0, grow: 0, coastal: co });
      }
      const nCity = {}; // hovedsteder må ha noe å ekspandere til på egen landmasse
      S.cities.forEach(c => { const k = comp[idx(c.x, c.y)]; nCity[k] = (nCity[k] || 0) + 1; });
      const cand = S.cities.filter(c => c.coastal && nCity[comp[idx(c.x, c.y)]] >= 3);
      if (cand.length <= rivals) continue;
      let best = null, bestD = -1;
      for (let k = 0; k < 400; k++) {
        const pick = []; while (pick.length < rivals + 1) { const c = cand[ri(cand.length)]; if (!pick.includes(c)) pick.push(c); }
        let d = 1e9; pick.forEach((a, i) => pick.slice(i + 1).forEach(b => { d = Math.min(d, dist(a, b)); }));
        if (d > bestD) { bestD = d; best = pick; }
      }
      if (bestD < 10 && tries < 40) continue;
      const free = land.filter(i => !S.cities.some(c => idx(c.x, c.y) === i));
      const kinds = Object.keys(RES);
      for (let k = 0; k < want * 0.7; k++) {
        const i = free.splice(ri(free.length), 1)[0];
        S.res.push({ x: i % W, y: (i / W) | 0, k: kinds[k % 3], owner: -1 });
      }
      for (let p = 0; p <= rivals; p++) S.players.push({ ...PLAYERS[p], human: p === 0 && !demo, alive: true, seen: new Array(W * H).fill(0), mem: {}, tech: {}, goal: null, rp: 0, lost: 0, kills: 0 });
      index();
      best.forEach((c, p) => { c.owner = p; c.size = 3; for (let k = 0; k < 2; k++) spawn(p, 'army', c); });
      S.players.forEach((_, p) => look(p));
      break;
    }
    return S;
  }

  function index() {
    S.road ||= new Array(S.W * S.H).fill(0); // lagringer fra før veiene kom
    R = { roads: S.road.flatMap((v, i) => v ? [i] : []), grid: Array.from({ length: S.W * S.H }, () => []), ids: new Map(), city: new Array(S.W * S.H).fill(null), res: new Array(S.W * S.H).fill(null), vis: [], dirty: [], comp: null, fx: [] };
    S.cities.forEach(c => { R.city[idx(c.x, c.y)] = c; });
    S.res.forEach(r => { R.res[idx(r.x, r.y)] = r; });
    S.units.forEach(u => { R.ids.set(u.id, u); if (!u.on) R.grid[idx(u.x, u.y)].push(u); });
    S.players.forEach((_, p) => { R.dirty[p] = true; });
    R.comp = label();
  }
  function load(state) { S = state; index(); return S; }

  // ---------- Enheter ----------
  const troop = u => !!TYPES[u.t].troop;
  const drills = t => TYPES[t].dom === 'land' && !TYPES[t].fixed && !TYPES[t].bar;
  const maxHp = u => TYPES[u.t].hp + (u.drill || 0);
  const maxMv = u => TYPES[u.t].mv + ((troop(u) || u.t === 'general') && has(u.o, 'motor') ? TYPES[u.t].mv / 2 : 0);
  // Bevegelse som går med i skog og fjell. Panser og generaler tar to slike ruter per runde, andre én.
  const rough = u => u.t === 'tank' || u.t === 'general' ? maxMv(u) / 2 : maxMv(u);
  const xp = u => u.xp || 0;
  const power = u => RANK_HIT * level(u) + (TYPES[u.t].pow || 0);
  const level = u => RANKS.reduce((n, r, k) => xp(u) >= r.xp ? k : n, 0);
  const title = (u, l = level(u)) => u.t === 'general' ? GRADES[l] : RANKS[l].n;
  // Generalen som støtter enheten: den nærmeste innen rekkevidde, ellers null. Om bord i skip gir generalen ingen støtte.
  // Med view regnes bare generaler spilleren view kan se, så visningen ikke røper skjulte generaler.
  const command = g => GENERAL.range + level(g);
  function leader(u, view = null) {
    let best = null, d = 0;
    for (const g of S.units) if (g.t === 'general' && g.o === u.o && g !== u && !g.on) {
      const e = dist(g, u); if (e > command(g) || (view != null && !sees(view, g))) continue;
      if (!best || e < d || (e === d && xp(g) > xp(best))) { best = g; d = e; }
    }
    return best;
  }
  const lead = (u, view) => leader(u, view) ? GENERAL.hit : 0;
  // Generalen får samme poeng som enheten han støttet: 3 for seier, ellers 1. En general som gikk tapt i kampen, får ingenting.
  const credit = (g, n) => { if (g && R.ids.has(g.id)) grant(g, n); };
  function grant(u, n) {
    const before = level(u); u.xp = xp(u) + n;
    if (level(u) > before) log(u.o, `${TYPES[u.t].n} er forfremmet til ${title(u).toLowerCase()}!`, u.x, u.y, 'good');
  }
  // Befesting tar én hel runde. Har enheten alt gått, begynner den å telle neste runde.
  function fortify(u) {
    if (!troop(u)) return { ok: false, why: 'Bare infanteri og panser kan befeste seg.' };
    if (u.on) return { ok: false, why: 'Enheten må stå på land.' };
    if (!u.order || u.order.k !== 'fort') u.order = { k: 'fort', n: u.dug ? 0 : u.mv >= maxMv(u) ? 1 : 2 };
    return { ok: true };
  }
  function leave(u) { u.dug = 0; if (u.order && u.order.k === 'fort') u.order = null; }
  function spawn(o, t, c, drill = 0) {
    const u = { id: S.nextId++, o, t, x: c.x, y: c.y, hp: TYPES[t].hp, xp: 0, dug: 0, mv: 0, on: 0, order: null, fuel: TYPES[t].fuel || 0 };
    u.mv = maxMv(u); if (drill) { u.drill = drill; u.hp += drill; }
    S.units.push(u); R.ids.set(u.id, u); R.grid[idx(u.x, u.y)].push(u); touch();
    return u;
  }
  const touch = () => { for (let p = 0; p < R.dirty.length; p++) R.dirty[p] = true; };
  const cargo = u => S.units.filter(v => v.on === u.id);
  function lift(u) { const g = R.grid[idx(u.x, u.y)], k = g.indexOf(u); if (k >= 0) g.splice(k, 1); }
  function kill(u) {
    if (!R.ids.has(u.id)) return;
    cargo(u).forEach(kill);
    if (!u.on) lift(u);
    R.ids.delete(u.id); S.units.splice(S.units.indexOf(u), 1);
    S.players[u.o].lost++; touch();
  }
  function place(u, x, y, on = 0) {
    if (!u.on) lift(u);
    leave(u);
    u.x = x; u.y = y; u.on = on;
    if (!on) R.grid[idx(x, y)].push(u);
    if (TYPES[u.t].cap) S.units.forEach(v => { if (v.on === u.id) { v.x = x; v.y = y; } });
    touch();
  }
  const shipWithRoom = (i, o, t) => at(i).find(v => v.o === o && (!TYPES[t].landOnly || TYPES[v.t].fixed) && TYPES[v.t].carries === TYPES[t].dom && cargo(v).length < TYPES[v.t].cap);

  // Utenfor byer er det plass til STACK enheter i samme rute. Last om bord teller ikke.
  const STACK = 2;
  const full = (u, i) => !cityAt(i) && at(i).length >= STACK && at(i)[0].o === u.o && !shipWithRoom(i, u.o, u.t);
  // Når forsvareren taper, går alt i ruten tapt, også last og fly på flyplass. Returnerer antall enheter.
  function wipe(i) { const us = at(i).flatMap(u => [u, ...cargo(u)]); us.forEach(kill); return us.length; }
  const also = n => n > 1 ? ` ${n} enheter gikk tapt i ruten.` : '';

  // Tar om bord alt som får plass fra samme by. Befestede enheter blir igjen som garnison.
  function loadAll(ship) {
    const T = TYPES[ship.t]; let n = 0;
    for (const v of [...at(idx(ship.x, ship.y))]) if (v.o === ship.o && TYPES[v.t].dom === T.carries && !TYPES[v.t].landOnly && !TYPES[v.t].fixed && !v.dug && v.order?.k !== 'fort' && cargo(ship).length < T.cap) {
      place(v, ship.x, ship.y, ship.id); v.order = null; n++;
    }
    return n;
  }
  function board(u) {
    const s = !u.on && shipWithRoom(idx(u.x, u.y), u.o, u.t);
    if (s) { place(u, u.x, u.y, s.id); u.order = null; }
    return !!s;
  }

  // ---------- Synsfelt ----------
  const sight = u => { const extra = has(u.o, 'radar') ? 1 : 0; return u.t === 'radar' ? 2 * (TYPES.army.sight + extra) : TYPES[u.t].sight + extra; };
  function look(p) {
    if (!R.dirty[p] && R.vis[p]) return R.vis[p];
    const v = new Uint8Array(S.W * S.H), P = S.players[p], extra = has(p, 'radar') ? 1 : 0;
    const mark = (x, y, r) => {
      for (let b = Math.max(0, y - r); b <= Math.min(S.H - 1, y + r); b++)
        for (let a = Math.max(0, x - r); a <= Math.min(S.W - 1, x + r); a++) { const i = b * S.W + a; v[i] = 1; P.seen[i] = 1; }
    };
    S.units.forEach(u => { if (u.o === p) mark(u.x, u.y, sight(u)); });
    S.cities.forEach(c => { if (c.owner === p) mark(c.x, c.y, 2 + extra); });
    S.cities.forEach(c => { if (v[idx(c.x, c.y)]) { P.mem[c.id] = c.owner; (P.wall ||= {})[c.id] = c.wall || 0; } });
    for (const i of R.roads) if (v[i]) S.road[i] |= 2 << p;
    R.vis[p] = v; R.dirty[p] = false;
    return v;
  }
  function sees(p, u) {
    if (u.o === p) return true;
    if (!look(p)[idx(u.x, u.y)]) return false;
    if (u.t !== 'sub' || cityAt(idx(u.x, u.y))) return true;
    return S.units.some(w => w.o === p && dist(w, u) <= (w.t === 'destroyer' ? 2 : 1));
  }
  const foesSeen = (p, i) => at(i).filter(u => u.o !== p && sees(p, u));
  const known = (p, c) => c.id in S.players[p].mem;

  // ---------- Vei ----------
  // S.road[i] er 0 uten vei, ellers 1 pluss én bit for hver spiller som har sett veien.
  const roadKnown = (p, i) => !!(S.road[i] & (2 << p));
  const paved = i => !!S.road[i] || !!cityAt(i);
  function pave(i, p) { if (!S.road[i]) R.roads.push(i); S.road[i] |= 1 | (2 << p); }
  // Billigste vei fra byen til alle kjente ruter på land. Eksisterende vei er gratis.
  // Returnerer en funksjon som gir { tiles, cost } for ett mål, eller null.
  function roadPlanner(c) {
    const p = c.owner, start = idx(c.x, c.y), seen = S.players[p].seen, D = new Map([[start, 0]]), from = {}, done = new Set(), buckets = [[start]];
    const foreign = i => { const k = cityAt(i); return !!k && k.owner !== p; };
    const price = i => cityAt(i) || roadKnown(p, i) ? 0 : ROAD[S.ter[i]];
    for (let d = 0; d < buckets.length; d++) for (const i of buckets[d] || []) {
      if (done.has(i)) continue; done.add(i);
      if (foreign(i)) continue; // veien kan gå fram til en fremmed by, men ikke gjennom
      neigh(i, j => {
        if (!seen[j] || !S.ter[j] || done.has(j)) return;
        const straight = i % S.W === j % S.W || ((i / S.W) | 0) === ((j / S.W) | 0), e = d + price(j) * 8 + (straight ? 2 : 3); // korteste av like billige
        if (!D.has(j) || e < D.get(j)) { D.set(j, e); from[j] = i; (buckets[e] ||= []).push(j); }
      });
    }
    return goal => {
      if (goal === start || !done.has(goal)) return null;
      const route = []; for (let k = goal; k !== start; k = from[k]) route.unshift(k);
      const tiles = route.filter(i => price(i) > 0);
      return { route, tiles, cost: tiles.reduce((n, i) => n + price(i), 0) };
    };
  }
  function startRoad(c, tiles) {
    if (!tiles.length) return false;
    const back = c.prod === 'road' ? c.road.back : c.site ? c.site.back : c.prod; delete c.site;
    if (c.prod !== 'road') c.work = Math.floor(c.work / 2);
    c.prod = 'road'; c.road = { tiles: [...tiles], back, total: tiles.reduce((n, i) => n + ROAD[S.ter[i]], 0) }; delete c.fresh;
    return true;
  }
  const roadLeft = c => c.road ? c.road.tiles.reduce((n, i) => n + (S.road[i] ? 0 : ROAD[S.ter[i]]), 0) : 0;
  function buildRoad(c) {
    const o = c.owner, l = c.road.tiles; c.work += output(c);
    while (l.length) {
      const i = l[0], price = ROAD[S.ter[i]];
      if (S.road[i]) { pave(i, o); l.shift(); continue; }
      if (at(i).some(u => u.o !== o)) { c.work = Math.min(c.work, price); log(o, `Veien fra ${c.name} er stanset av fiender.`, i % S.W, (i / S.W) | 0, 'bad'); break; }
      if (c.work < price) break;
      c.work -= price; pave(i, o); l.shift();
    }
    if (l.length) return;
    c.prod = canBuild(c, c.road.back) ? c.road.back : 'army'; delete c.road; c.work = 0;
    if (S.players[o].human) c.done = 'road';
    log(o, `${c.name} har bygget ferdig veien.`, c.x, c.y, 'good');
  }

  // ---------- Kamp ----------
  function canHit(u, foe, i) {
    const land = S.ter[i] > 0;
    if (troop(u)) return land;
    if (u.t === 'transport' || u.t === 'artillery' || u.t === 'general') return false; // artilleri skyter i stedet, se shoot
    if (u.t === 'sub') return !land && TYPES[foe.t].dom === 'sea';
    if (u.t === 'patrol' || u.t === 'carrier') return !land;
    if (u.t === 'bomber') return TYPES[foe.t].dom !== 'air' || !!cityAt(i); // bare fly som står på bakken
    return true;
  }
  const worth = u => u.hp * TYPES[u.t].str * (1 + 4 * power(u)) * (u.dug ? 1.5 : 1);
  const strongest = us => us.reduce((a, b) => (!a || worth(b) > worth(a) ? b : a), null);
  const defender = i => strongest(at(i));
  // Med view (vanligvis angriperen) regnes bare fiendtlige generaler som er synlige. Selve kampen bruker null og regner med alle.
  function hitChance(u, foe, i, view = u.o) {
    let p = (u.t === 'artillery' ? GUN : 0.5) + power(u) - power(foe) + lead(u) - lead(foe, view); const c = cityAt(i);
    if (foe.dug) p -= DUG;
    if (c) p -= (has(foe.o, 'fort') ? 0.16 : 0.07) + WALL_HIT * (c.wall || 0);
    else if (S.ter[i] === FJELL) p -= 0.12;
    else if (S.ter[i] === SKOG) p -= 0.07;
    if (troop(u) && S.ter[idx(u.x, u.y)] === HAV) p -= 0.07;
    return Math.min(0.9, Math.max(0.1, p));
  }
  // Bombefly som angriper, blir bare truffet av annethvert treff. Mot jagerfly gjelder vanlige regler.
  const risk = (u, foe) => u.t === 'bomber' && foe.t !== 'fighter' ? BOMB_RISK : 1;
  function odds(u, foe, i) {
    const p = hitChance(u, foe, i), q = (1 - p) * risk(u, foe), memo = {};
    const f = (a, b) => b <= 0 ? 1 : a <= 0 ? 0 : (memo[a * 99 + b] ??= (p * f(a, b - TYPES[u.t].str) + q * f(a - TYPES[foe.t].str, b)) / (p + q));
    return f(u.hp, foe.hp);
  }

  // ---------- Kamprapport ----------
  // S.battles er kampene i de andre spillernes trekk siden sist, slik mennesket kjenner dem: egne kamper og dem det så.
  // a og d er angriper og forsvarer, win er hvem det gikk best for, text er resultatet.
  function report(a, d, x, y, win, text) {
    const h = S.players.findIndex(P => P.human); if (h < 0 || S.players[S.cur].human) return;
    const own = a.o === h || d.o === h;
    if (!own && !(look(h)[idx(x, y)] && (!d.t || sees(h, d)))) return;
    (S.battles ||= []).push({ a: a.o, at: own || sees(h, a) ? a.t : null, d: d.o, dt: d.t || null, city: cityAt(idx(x, y))?.id ?? null, x, y, win, text });
  }

  // ---------- Artilleri ----------
  const range = u => u.t === 'artillery' ? 2 + has(u.o, 'rekk3') + has(u.o, 'rekk4') : 0;
  // Synlig mål på feltet som artilleriet kan ramme nå, ellers null. Fly i lufta kan ikke treffes.
  function target(u, i) {
    if (!range(u) || u.on || u.mv < maxMv(u) || dist(u, { x: i % S.W, y: (i / S.W) | 0 }) > range(u)) return null;
    return strongest(foesSeen(u.o, i).filter(v => TYPES[v.t].dom !== 'air' || cityAt(i)));
  }
  function targets(u) {
    const out = [], r = range(u);
    if (r && u.mv >= maxMv(u)) for (let y = u.y - r; y <= u.y + r; y++) for (let x = u.x - r; x <= u.x + r; x++)
      if (inside(x, y)) { const foe = target(u, idx(x, y)); if (foe) out.push({ i: idx(x, y), foe, kill: killChance(u, foe, idx(x, y)) }); }
    return out.sort((a, b) => b.kill - a.kill);
  }
  // Sjansen for at én runde med skudd slår ut målet
  function killChance(u, foe, i) {
    const p = hitChance(u, foe, i), f = (n, hp) => hp <= 0 ? 1 : !n ? 0 : p * f(n - 1, hp - TYPES[u.t].str) + (1 - p) * f(n - 1, hp);
    return f(TYPES[u.t].shots, foe.hp);
  }
  // Forsvarsverk artilleriet kan skyte på nå. En salverunde kan ødelegge ett nivå.
  const siegeChance = u => Math.min(0.9, GUN + power(u) + lead(u));
  function breach(u, i) {
    const c = cityAt(i);
    return c && range(u) && !u.on && u.mv >= maxMv(u) && dist(u, c) <= range(u) && c.owner >= 0 && c.owner !== u.o && (c.wall || 0) > 0 && look(u.o)[i] ? c : null;
  }
  const breaches = u => !range(u) ? [] : S.cities.filter(c => breach(u, idx(c.x, c.y))).map(c => ({ i: idx(c.x, c.y), city: c, chance: siegeChance(u) }));
  function shootWall(u, i) {
    const c = !S.over && breach(u, i); if (!c) return { ok: false, why: 'Ingen forsvarsverk innen skuddhold der.' };
    const won = rnd() < siegeChance(u), gen = leader(u); u.mv = 0;
    R.fx.push({ x: c.x, y: c.y, from: { x: u.x, y: u.y }, seen: S.players.map((_, q) => look(q)[i]) });
    raze(u, c, 'wall', won); report(u, { o: c.owner }, c.x, c.y, won ? 'a' : 'd', won ? `Ett nivå av forsvarsverket ødelagt, ${c.wall} igjen` : 'Bommet på forsvarsverket');
    grant(u, won ? 3 : 1); credit(gen, won ? 3 : 1); look(u.o);
    return { ok: true, won };
  }
  // Ødelegger ett trinn av industrien eller forsvarsverket, eller kasernen, hvis det ble treff, og melder fra til begge parter
  function raze(u, c, what, won) {
    const W = PARTS[what], A = TYPES[u.t].n, o = c.owner;
    if (won) { c[W.k]--; if (c.prod === what) c.work = 0; if (!canBuild(c, c.prod)) { c.prod = 'army'; c.work = 0; } touch(); } const left = what === "barracks" ? "" : ` ${c[W.k]} igjen.`;
    log(u.o, won ? `${A} ødela ${W.one} i ${c.name}.${left}` : `${A} bommet på ${W.all} i ${c.name}.`, c.x, c.y, won ? 'good' : '');
    log(o, won ? `${A} fra ${S.players[u.o].name} ødela ${W.one} i ${c.name}.` : `${A} fra ${S.players[u.o].name} bommet på ${W.all} i ${c.name}.`, c.x, c.y, won ? 'bad' : '');
  }
  function shoot(u, i) {
    if (S.over) return { ok: false, why: 'Spillet er over.' };
    if (u.mv < maxMv(u)) return { ok: false, why: 'Artilleriet kan ikke skyte etter å ha flyttet eller skutt.' };
    const foe = target(u, i); if (!foe) return { ok: false, why: `Ingen mål innen ${range(u)} felt der.` };
    const p = hitChance(u, foe, i, null), ours = leader(u), theirs = leader(foe), x = i % S.W, y = (i / S.W) | 0, A = TYPES[u.t], B = TYPES[foe.t]; let hits = 0;
    for (let k = 0; k < A.shots && foe.hp > 0; k++) if (rnd() < p) { hits++; foe.hp -= A.str; }
    const won = foe.hp <= 0; u.mv = 0;
    R.fx.push({ x, y, from: { x: u.x, y: u.y }, seen: S.players.map((_, q) => look(q)[i]) });
    const how = won ? 'slo ut' : hits ? 'skadet' : 'bommet på', name = low(B.n);
    const n = won ? wipe(i) : 0;
    log(u.o, `${A.n} ${how} ${name}.${also(n)}`, x, y, won ? 'good' : '');
    log(foe.o, won ? `${B.n} ble slått ut av artilleri fra ${S.players[u.o].name}.${also(n)}` : `${B.n} ble beskutt av artilleri fra ${S.players[u.o].name}${hits ? ' og tok skade' : ''}.`, x, y, won || hits ? 'bad' : '');
    report(u, foe, x, y, hits ? 'a' : 'd', won ? `${B.n} slått ut.${also(n)}` : hits ? `${B.n} skadet, styrke ${foe.hp} av ${maxHp(foe)}` : 'Bommet');
    if (won) S.players[u.o].kills += n; else grant(foe, 1);
    grant(u, won ? 3 : 1); credit(ours, won ? 3 : 1); credit(theirs, 1);
    look(u.o); checkEnd();
    return { ok: true, hits, won };
  }

  // ---------- Bombing og luftvern ----------
  const bombChance = u => Math.min(0.9, BOMB_HIT + RANK_HIT * level(u) + lead(u));
  const canBomb = (u, i, what) => { const c = cityAt(i); return u.t === 'bomber' && !!c && c.owner >= 0 && c.owner !== u.o && (c[PARTS[what].k] || 0) > 0 && !!look(u.o)[i]; };
  // Mål et bombefly kan ramme fra der det er: enheter, industri, forsvarsverk og kaserner på nabofeltene
  function strikes(u) {
    const out = []; if (u.t !== 'bomber' || u.bombed || u.mv <= 0 || u.fuel <= 0) return out;
    neigh(idx(u.x, u.y), i => {
      const foe = strongest(foesSeen(u.o, i));
      if (foe && canHit(u, foe, i)) out.push({ i, foe, chance: odds(u, foe, i) });
      for (const what in PARTS) if (canBomb(u, i, what)) out.push({ i, what, city: cityAt(i), chance: bombChance(u) });
    });
    return out;
  }
  function bombCity(u, i, what) {
    if (S.over || u.bombed || u.mv <= 0 || u.fuel <= 0 || !canBomb(u, i, what) || dist(u, { x: i % S.W, y: (i / S.W) | 0 }) !== 1) return { ok: false, why: `Bombeflyet kan ikke bombe ${PARTS[what].all} der nå.` };
    const c = cityAt(i), o = c.owner;
    u.bombed = 1; u.mv = Math.max(0, u.mv - 2); u.fuel--;
    if (flak(u)) return { ok: true, fight: true, won: false };
    R.fx.push({ x: c.x, y: c.y, seen: S.players.map((_, q) => look(q)[i]) });
    const won = rnd() < bombChance(u), ours = leader(u);
    raze(u, c, what, won);
    const W = PARTS[what], did = won ? `${W.one[0].toUpperCase() + W.one.slice(1)} ødelagt${what === "barracks" ? "" : `, ${c[W.k]} igjen`}` : `Bommet på ${W.all}`, tell = end => report(u, { o }, c.x, c.y, won ? 'a' : 'd', did + end);
    const guard = defender(i), theirs = guard && leader(guard); // garnisonen skyter tilbake
    if (guard && rnd() < (1 - hitChance(u, guard, i, null)) * risk(u, guard)) {
      u.hp -= TYPES[guard.t].str;
      if (u.hp <= 0) { tell('. Bombeflyet ble skutt ned'); log(u.o, `Bombeflyet ble skutt ned over ${c.name}.`, c.x, c.y, 'bad'); log(o, `Garnisonen i ${c.name} skjøt ned et bombefly.`, c.x, c.y, 'good'); S.players[o].kills++; kill(u); grant(guard, 3); credit(theirs, 3); credit(ours, won ? 3 : 1); return { ok: true, fight: true, won }; }
      grant(guard, 1); credit(theirs, 1);
    }
    tell(''); grant(u, won ? 3 : 1); credit(ours, won ? 3 : 1);
    return { ok: true, fight: true, won };
  }
  // Fiendtlige SAM-batterier skyter på et fly i lufta. Returnerer true hvis det ble skutt ned.
  function flak(u) {
    const i = idx(u.x, u.y);
    for (const s of S.units.filter(v => v.t === 'sam' && v.o !== u.o && (v.sh ?? SAM.shots) > 0 && dist(v, u) <= SAM.range)) {
      s.sh = (s.sh ?? SAM.shots) - 1;
      R.fx.push({ x: u.x, y: u.y, from: { x: s.x, y: s.y }, seen: S.players.map((_, q) => look(q)[i]) });
      if (rnd() >= Math.min(0.9, Math.max(0.1, SAM.hit + RANK_HIT * (level(s) - level(u)) + lead(s) - lead(u)))) continue;
      const name = TYPES[u.t].n, ours = leader(s), theirs = leader(u); u.hp--;
      const dead = u.hp <= 0;
      log(u.o, `${name} ble ${dead ? 'skutt ned' : 'truffet'} av et SAM-batteri.`, u.x, u.y, 'bad');
      log(s.o, `SAM-batteri ${dead ? 'skjøt ned' : 'traff'} ${low(name)} fra ${S.players[u.o].name}.`, u.x, u.y, 'good');
      report(u, s, u.x, u.y, 'd', dead ? 'Flyet ble skutt ned av luftvern' : `Flyet ble truffet av luftvern, styrke ${u.hp} av ${maxHp(u)}`);
      if (dead) { S.players[s.o].kills++; kill(u); }
      grant(s, dead ? 3 : 1); credit(ours, dead ? 3 : 1); credit(theirs, 1);
      if (dead) return true;
    }
    return false;
  }

  // u er enheten som stormer. wall kan oppgis når spilleren bare husker hvordan byen så ut.
  const stormChance = (c, u, wall = c.wall || 0) => ((c.owner < 0 ? 0.6 : has(c.owner, 'fort') ? 0.55 : 0.7) + (TYPES[u?.t]?.pow || 0) + (u?.id ? lead(u) : 0)) * (1 - WALL_STORM * wall);

  function log(p, text, x, y, kind = '') {
    if (!S.players[p]?.human) return;
    S.log.push({ turn: S.turn, text, x, y, kind });
    if (S.log.length > 120) S.log.shift();
  }

  function fight(u, foe, i) {
    const p = hitChance(u, foe, i, null), ours = leader(u), theirs = leader(foe), x = i % S.W, y = (i / S.W) | 0, A = TYPES[u.t], B = TYPES[foe.t];
    const r = risk(u, foe);
    while (u.hp > 0 && foe.hp > 0) if (rnd() < p) foe.hp -= A.str; else if (r === 1 || rnd() < r) u.hp -= B.str;
    R.fx.push({ x, y, seen: S.players.map((_, q) => look(q)[i]) }); // før taperen fjernes, så begge ser kampen
    const won = u.hp > 0, n = won ? wipe(i) : 1 + cargo(u).length; if (!won) kill(u);
    const left = won ? u : foe; report(u, foe, x, y, won ? 'a' : 'd', `${won ? `${B.n} slått ut.${also(n)}` : 'Angrepet slått tilbake.'} ${won ? A.n : B.n} har styrke ${left.hp} av ${maxHp(left)}`);
    log(u.o, won ? `${A.n} beseiret ${low(B.n)}.${also(n)}` : `${A.n} gikk tapt i angrep på ${low(B.n)}.`, x, y, won ? 'good' : 'bad');
    log(foe.o, won ? `${B.n} ble slått ut av ${low(A.n)} fra ${S.players[u.o].name}.${also(n)}` : `${B.n} slo tilbake et angrep fra ${S.players[u.o].name}.`, x, y, won ? 'bad' : 'good');
    S.players[won ? u.o : foe.o].kills += n;
    grant(won ? u : foe, 3); // kampen går til en part er slått ut, så bare vinneren får poeng
    credit(ours, won ? 3 : 1); credit(theirs, won ? 1 : 3);
    return won;
  }

  function storm(u, c) {
    const old = c.owner, gen = leader(u), ok = rnd() < stormChance(c, u), i = idx(c.x, c.y);
    R.fx.push({ x: c.x, y: c.y, seen: S.players.map((_, q) => look(q)[i]) });
    const o = u.o; report(u, { o: old }, c.x, c.y, ok ? 'a' : 'd', ok ? `${c.name} falt` : 'Stormingen mislyktes');
    if (ok) { // enheten overlever og går inn som garnison
      c.owner = o; c.work = 0; delete c.done; delete c.road; delete c.site; c.grow = 0; c.prod = 'army'; c.fresh = S.players[o].human;
      if (old >= 0) { c.size = Math.max(1, c.size - 1); c.ind = Math.max(0, (c.ind || 0) - 1); c.wall = Math.max(0, (c.wall || 0) - 1); c.bar = 0; }
      place(u, c.x, c.y); u.mv = 0; u.order = null;
      S.players.forEach((_, q) => look(q));
      log(o, `${c.name} er inntatt!`, c.x, c.y, 'good');
      if (old >= 0) log(old, `${c.name} falt til ${S.players[o].name}!`, c.x, c.y, 'bad');
      grant(u, 3);
    } else {
      kill(u);
      log(o, `Stormingen av ${c.name} mislyktes.`, c.x, c.y, 'bad');
      if (old >= 0) log(old, `${c.name} holdt stand mot ${S.players[o].name}.`, c.x, c.y, 'good');
    }
    credit(gen, ok ? 3 : 1); checkEnd();
    return ok;
  }

  // Ett steg til nabofelt. Angrep skjer ved å gå inn i fienden.
  function step(u, x, y) {
    const no = why => ({ ok: false, why });
    if (S.over) return no('Spillet er over.');
    if (u.mv <= 0) return no('Ingen bevegelse igjen denne runden.');
    if (!inside(x, y) || dist(u, { x, y }) !== 1) return no('Utenfor rekkevidde.');
    const i = idx(x, y), T = TYPES[u.t], c = cityAt(i), foe = at(i).some(v => v.o !== u.o) && defender(i), ter = S.ter[i];
    if (foe) {
      if (!canHit(u, foe, i)) return no(`${T.n} kan ikke angripe her.`);
      if (T.dom === 'air' && u.fuel <= 0) return no('Tom for drivstoff.');
      if (u.bombed) return no('Bombene er sluppet for denne runden.');
      u.mv = troop(u) ? 0 : Math.max(0, u.mv - 2); u.fuel = Math.max(0, u.fuel - 1);
      leave(u); if (u.t === 'bomber') u.bombed = 1;
      if (T.dom === 'air' && flak(u)) return { ok: true, fight: true, won: false };
      const won = fight(u, foe, i);
      checkEnd();
      return { ok: true, fight: true, won };
    }
    if (c && c.owner !== u.o) {
      if (u.t === 'bomber') { const what = Object.keys(PARTS).find(w => canBomb(u, i, w)); return u.bombed ? no('Bombene er sluppet for denne runden.') : what ? bombCity(u, i, what) : no('Byen har verken industri, forsvarsverk eller kaserne å bombe.'); }
      if (!troop(u)) return no('Bare infanteri og panser kan innta byer.');
      return { ok: true, fight: true, storm: true, won: storm(u, c), city: c };
    }
    if (full(u, i)) return no(`Det er plass til høyst ${STACK} enheter i samme rute utenfor byer.`);
    if (T.dom === 'land') {
      if (ter === HAV) {
        const s = shipWithRoom(i, u.o, u.t);
        if (!s) return no('Landenheter trenger et transportskip med plass.');
        place(u, x, y, s.id); u.mv = 0; u.order = null; return { ok: true, boarded: true };
      }
      const fromSea = u.on, road = !fromSea && paved(idx(u.x, u.y)) && paved(i);
      place(u, x, y);
      u.mv = road ? u.mv - ROAD_MV : fromSea ? 0 : Math.max(0, u.mv - (ter !== SLETTE && !c ? rough(u) : 1));
      const r = R.res[i];
      if (r && r.owner !== u.o && troop(u)) {
        log(r.owner, `${RES[r.k].n} gikk tapt til ${S.players[u.o].name}.`, x, y, 'bad');
        r.owner = u.o; log(u.o, `${RES[r.k].n} sikret: ${RES[r.k].d}.`, x, y, 'good');
      }
    } else if (T.dom === 'sea') {
      if (ter !== HAV && !(c && c.coastal)) return no('Skip må holde seg til havs eller i havnebyer.');
      place(u, x, y); u.mv--;
      if (c) cargo(u).forEach(v => { place(v, x, y); if (v.t === 'fighter') v.fuel = TYPES.fighter.fuel; });
    } else {
      if (u.fuel <= 0) return no('Tom for drivstoff.');
      place(u, x, y); u.mv--; u.fuel--;
      const s = !c && shipWithRoom(i, u.o, u.t);
      if (!c && !s && flak(u)) return { ok: true, fight: true, won: false };
      if (s) place(u, x, y, s.id);
      if (c || s) u.fuel = T.fuel;
    }
    look(u.o);
    return { ok: true };
  }

  // ---------- Veivalg ----------
  function passable(u, i) {
    const P = S.players[u.o], dom = TYPES[u.t].dom, c = cityAt(i);
    if (!P.seen[i]) return true;
    if (c && known(u.o, c) && c.owner !== u.o) return false;
    if (at(i).length && at(i)[0].o !== u.o && foesSeen(u.o, i).length) return false;
    if (full(u, i)) return false;
    if (dom === 'air') return true;
    if (dom === 'land') return S.ter[i] > 0;
    return S.ter[i] === HAV || !!(c && c.coastal && !(TYPES[u.t].cap && cargo(u).length));
  }
  // Nærmeste felt som oppfyller goal. Returnerer veien dit (uten startfeltet), eller null.
  // Fulle ruter regnes ikke som mål, unntatt med force (spilleren har pekt på ruten selv).
  function flood(u, want, max = 999, force = false) {
    const goal = (i, d) => want(i, d) && (force || !full(u, i));
    const start = idx(u.x, u.y), N = S.W * S.H, D = new Int16Array(N).fill(-1), from = new Int32Array(N).fill(-1), done = new Uint8Array(N);
    const buckets = [[start]]; D[start] = 0;
    // Avstander regnes i halve steg, så vei (ett halvt) kan sammenlignes med åpen mark (to halve)
    const land = TYPES[u.t].dom === 'land', slow = land ? rough(u) : 1, lane = i => roadKnown(u.o, i) || !!cityAt(i);
    for (let d = 0; d < buckets.length && d <= max * 2; d++) for (const i of buckets[d] || []) {
      if (done[i]) continue; done[i] = 1;
      if (i !== start) {
        if (goal(i, d)) { const path = []; for (let k = i; k !== start; k = from[k]) path.unshift(k); path.cost = d / 2; return path; }
        if (!passable(u, i)) continue;
      }
      neigh(i, j => {
        if (done[j] || !(passable(u, j) || goal(j, d + 1))) return;
        const wild = slow > 1 && S.players[u.o].seen[j] && S.ter[j] > SLETTE, e = d + (land && lane(i) && lane(j) ? 1 : wild ? slow * 2 : 2);
        if (D[j] < 0 || e < D[j]) { D[j] = e; from[j] = i; (buckets[e] ||= []).push(j); }
      });
    }
    return null;
  }
  const pathTo = (u, x, y) => { const g = idx(x, y); return flood(u, i => i === g, 999, true); };
  const go = (u, i) => step(u, i % S.W, (i / S.W) | 0);

  // Avstand hjem i luftlinje for fly
  function home(u) {
    let best = null, d = 1e9;
    for (const c of S.cities) if (c.owner === u.o && dist(c, u) < d) { d = dist(c, u); best = c; }
    for (const s of S.units) if (s.o === u.o && TYPES[s.t].carries === 'air' && (!TYPES[u.t].landOnly || TYPES[s.t].fixed) && dist(s, u) < d && (u.on === s.id || cargo(s).length < TYPES[s.t].cap)) { d = dist(s, u); best = s; }
    return { spot: best, d };
  }
  function explorePath(u) {
    const seen = S.players[u.o].seen;
    if (!TYPES[u.t].fuel) return flood(u, i => !seen[i]);
    const h = home(u);
    if (h.d < u.fuel - 1) {
      const p = flood(u, i => !seen[i] && !!h.spot, Math.floor((u.fuel + h.d) / 2));
      if (p) return p;
    }
    return h.d ? h.spot && pathTo(u, h.spot.x, h.spot.y) : null;
  }

  // Utfører stående ordre. Returnerer en melding hvis ordren stoppet.
  function follow(u) {
    let why = '';
    for (let k = 0; k < 40 && byId(u.id) && u.mv > 0 && u.order && (u.order.k === 'goto' || u.order.k === 'explore'); k++) {
      const O = u.order;
      if (O.k === 'goto' && inside(O.x, O.y) && (target(u, idx(O.x, O.y)) || breach(u, idx(O.x, O.y)))) { why = 'Målet er innen skuddhold.'; u.order = null; break; }
      if (O.k === 'goto' && u.x === O.x && u.y === O.y) { u.order = null; break; }
      const path = O.k === 'goto' ? pathTo(u, O.x, O.y) : explorePath(u);
      if (!path || !path.length) { why = O.k === 'goto' ? 'Finner ingen vei dit.' : 'Ikke mer å utforske herfra.'; u.order = null; break; }
      const before = threats(u.o), hp = u.hp, r = go(u, path[0]);
      if (!r.ok) { if (!byId(u.id)) break; if (O.k === 'goto' || k > 30) { why = r.why; u.order = null; break; } look(u.o); continue; }
      if (r.fight) { u.order = null; break; }
      if (u.hp < hp) { why = `${TYPES[u.t].n} er truffet av luftvern. Ordren er stanset.`; u.order = null; break; }
      if (threats(u.o) > before) { if (u.x !== O.x || u.y !== O.y) why = 'Fiende i sikte. Ordren er stanset.'; u.order = null; break; }
    }
    return why;
  }
  const threats = p => { let n = 0; for (const v of S.units) if (v.o !== p && !v.on && sees(p, v)) n++; return n; };

  // ---------- Økonomi ----------
  const resCount = (p, k) => S.res.filter(r => r.owner === p && r.k === k).length;
  function output(c, kind = c.prod) {
    const P = S.players[c.owner]; let m = 1 + 0.06 * resCount(c.owner, 'jern') + (has(c.owner, 'masse') ? 0.25 : 0) + IND_GAIN * (c.ind || 0);
    if (TYPES[kind] && TYPES[kind].dom !== 'land') m += 0.15 * resCount(c.owner, 'olje');
    if (!P.human) m *= DIFF[S.diff];
    return (3 + c.size) * m;
  }
  const cost = (c, t = c.prod) => t === 'road' ? roadLeft(c) : t === 'industry' ? INDUSTRY[c.ind || 0] : t === 'wall' ? WALL[c.wall || 0] : t === 'barracks' ? BARRACKS : TYPES[t].cost;
  const canBuild = (c, t) => t === 'research' || t === 'road' || (t === 'industry' ? (c.ind || 0) < INDUSTRY.length : t === 'wall' ? (c.wall || 0) < WALL.length : t === 'barracks' ? !c.bar : (!TYPES[t].bar || !!c.bar) && (!TYPES[t].tech || has(c.owner, TYPES[t].tech)) && (TYPES[t].dom !== 'sea' || c.coastal));
  const turnsLeft = c => c.prod === 'research' ? null : Math.max(1, Math.ceil((cost(c) - c.work) / output(c)));
  // Stasjoner bygges i byen, men settes ut på en valgt rute. Etterpå går byen tilbake til det den bygde.
  const siteFree = (o, i) => S.ter[i] > 0 && !cityAt(i) && at(i).length < STACK && at(i).every(u => u.o === o);
  function siteOk(c, i) {
    const x = i % S.W, y = (i / S.W) | 0;
    return !!S.players[c.owner].seen[i] && S.ter[i] > 0 && !cityAt(i) && dist(c, { x, y }) <= SITE && R.comp[i] === R.comp[idx(c.x, c.y)] &&
      !foesSeen(c.owner, i).length && at(i).filter(u => u.o === c.owner).length < STACK;
  }
  function startSite(c, t, i) {
    if (!TYPES[t]?.fixed || !canBuild(c, t) || !siteOk(c, i)) return false;
    const back = c.site?.back || c.road?.back || c.prod;
    if (c.prod !== t) c.work = Math.floor(c.work / 2);
    delete c.road; delete c.fresh; c.prod = t; c.site = { i, back };
    return true;
  }
  function placeSite(c) {
    const { i, back } = c.site, o = c.owner, t = c.prod, x = i % S.W, y = (i / S.W) | 0;
    if (!siteFree(o, i)) { c.work = cost(c); log(o, `${TYPES[t].n} fra ${c.name} venter. Ruten er opptatt.`, x, y, 'bad'); return; }
    spawn(o, t, { x, y }); c.work = 0; delete c.site; c.prod = canBuild(c, back) ? back : 'army';
    if (S.players[o].human) c.done = t;
    log(o, `${TYPES[t].n} fra ${c.name} er på plass.`, x, y, 'good');
  }
  function setProd(c, t) { if (c.prod !== t && t !== 'road' && !TYPES[t]?.fixed && canBuild(c, t)) { delete c.road; delete c.site; c.prod = t; c.work = Math.floor(c.work / 2); } delete c.fresh; }
  const science = p => 2 * resCount(p, 'obs') + S.cities.reduce((n, c) => n + (c.owner !== p ? 0 : 1 + (c.prod === 'research' ? Math.floor(output(c) / 2) : 0)), 0);
  const open = p => Object.keys(TECHS).filter(t => !has(p, t) && TECHS[t].req.every(r => has(p, r)));

  function beginTurn(p) {
    const P = S.players[p];
    P.rp += science(p);
    if (P.goal && P.rp >= TECHS[P.goal].cost) {
      P.rp -= TECHS[P.goal].cost; P.tech[P.goal] = 1; touch();
      log(p, `Forskning ferdig: ${TECHS[P.goal].n}.`, null, null, 'good'); P.goal = null;
    }
    for (const u of S.units) if (u.o === p) {
      const c = cityAt(idx(u.x, u.y)), T = TYPES[u.t], rested = u.mv >= maxMv(u), full = maxHp(u);
      if (u.hp < full && (c || rested)) u.hp = Math.min(full, u.hp + (c ? 2 : 1));
      u.mv = maxMv(u); if (u.bombed) u.bombed = 0; if (u.t === 'sam') u.sh = SAM.shots;
      if (T.fuel && (u.on || c)) u.fuel = T.fuel;
      if (u.order && u.order.k === 'skip') u.order = null;
      if (u.order && u.order.k === 'fort' && !u.dug && --u.order.n <= 0) u.dug = 1;
    }
    for (const c of S.cities) if (c.owner === p) {
      if (c.size < 3 && ++c.grow >= 25) { c.size++; c.grow = 0; log(p, `${c.name} har vokst.`, c.x, c.y); }
      if (c.prod === 'research') continue;
      if (c.prod === 'road') { buildRoad(c); continue; }
      c.work += output(c);
      if (c.site) { if (c.work >= cost(c)) placeSite(c); continue; }
      if (c.work >= cost(c) && c.prod === 'industry') { // neste trinn følger av seg selv til industrien er fullt utbygd
        c.work = 0; c.ind = (c.ind || 0) + 1; if (P.human) c.done = 'industry';
        if (c.ind >= INDUSTRY.length) c.prod = 'army';
        log(p, `${c.name} har bygget industri trinn ${c.ind}.`, c.x, c.y, 'good');
      } else if (c.work >= cost(c) && c.prod === 'wall') { // også her følger neste nivå av seg selv
        c.work = 0; c.wall = (c.wall || 0) + 1; touch(); if (P.human) c.done = 'wall';
        if (c.wall >= WALL.length) c.prod = 'army';
        log(p, `${c.name} har bygget forsvarsverk nivå ${c.wall}.`, c.x, c.y, 'good');
      } else if (c.work >= cost(c) && c.prod === 'barracks') {
        c.work = 0; c.bar = 1; c.prod = 'army'; if (P.human) c.done = 'barracks';
        log(p, `${c.name} har bygget kaserne.`, c.x, c.y, 'good');
      } else if (c.work >= cost(c)) { c.work = 0; spawn(p, c.prod, c, c.bar && drills(c.prod) ? DRILL : 0); if (P.human) c.done = c.prod; // vises for spilleren ved rundestart
        log(p, `${c.name} har bygget ${low(TYPES[c.prod].n)}.`, c.x, c.y); if (c.prod === 'general') c.prod = 'army'; } // én general om gangen
    }
    look(p);
  }
  function finishTurn(p) {
    for (const u of S.units.filter(v => v.o === p && TYPES[v.t].fuel && !v.on && v.fuel <= 0 && !cityAt(idx(v.x, v.y)))) {
      log(p, `${TYPES[u.t].n} styrtet uten drivstoff.`, u.x, u.y, 'bad'); kill(u);
    }
  }
  // Avslutter runden for gjeldende spiller og gir turen videre
  function pass() {
    finishTurn(S.cur);
    if (S.over) return;
    if (S.players[S.cur].human) S.battles = []; // ny rapport for de andres trekk
    do { S.cur = (S.cur + 1) % S.players.length; if (!S.cur) S.turn++; } while (!S.players[S.cur].alive);
    beginTurn(S.cur);
  }

  function checkEnd() {
    S.players.forEach((P, p) => {
      if (P.alive && !S.cities.some(c => c.owner === p) && !S.units.some(u => u.o === p && troop(u))) {
        P.alive = false; S.units.filter(u => u.o === p).forEach(kill);
        S.res.forEach(r => { if (r.owner === p) r.owner = -1; });
        S.players.forEach((_, q) => { if (q !== p) log(q, `${P.name} er knust.`, null, null, 'good'); });
      }
    });
    if (S.over) return;
    const alive = S.players.map((_, p) => p).filter(p => S.players[p].alive);
    const dom = alive.find(p => S.cities.filter(c => c.owner === p).length >= S.cities.length * WIN_SHARE);
    const human = S.players.findIndex(P => P.human);
    if (alive.length === 1 || dom !== undefined) S.over = { winner: alive.length === 1 ? alive[0] : dom, how: alive.length === 1 ? 'erobring' : 'herredømme' };
    else if (human >= 0 && !S.players[human].alive) S.over = { winner: alive.sort((a, b) => S.cities.filter(c => c.owner === b).length - S.cities.filter(c => c.owner === a).length)[0], how: 'nederlag' };
  }

  return {
    low, GENERAL, GRADES, title, command, leader, BARRACKS, DRILL, maxHp, drills, SAM, SITE, sight, strikes, bombChance, canBomb, bombCity, PARTS, WALL, WALL_HIT, WALL_STORM, troop, power, breach, breaches, siegeChance, shootWall, flak, siteOk, startSite, ROAD, ROAD_MV, roadKnown, roadPlanner, startRoad, roadLeft, pave, STACK, full, RANKS, RANK_HIT, DUG, INDUSTRY, IND_GAIN, xp, level, fortify, strongest, range, target, targets, killChance, shoot, cost, hitChance,
    HAV, SLETTE, SKOG, FJELL, TYPES, TECHS, RES, SIZES, WIN_SHARE, create, load, rnd, ri, idx, inside, dist, cityAt, at, byId, has, neigh, maxMv, cargo, loadAll, board,
    look, sees, foesSeen, known, canHit, defender, odds, stormChance, step, go, passable, flood, pathTo, explorePath, home, follow, resCount, output, canBuild,
    turnsLeft, setProd, science, open, beginTurn, pass, spawn, checkEnd, shipWithRoom,
    get S() { return S; }, get R() { return R; },
  };
})();
