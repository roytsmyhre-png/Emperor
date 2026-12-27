// Datamotstander. Følger samme regler og samme krigståke som spilleren:
// den bruker bare seen, mem og synlige enheter. Eneste fordel er produksjonsfaktoren fra vanskelighetsgraden.
const KI = (() => {
  const M = Motor, T = M.TYPES;

  function run(p) {
    const S = M.S, R = M.R, P = S.players[p];
    const mine = t => S.units.filter(u => u.o === p && (!t || u.t === t));
    const troops = () => mine().filter(M.troop); // infanteri og panser
    const alive = u => M.byId(u.id);
    const foreign = i => { const c = M.cityAt(i); return !!c && P.seen[i] && M.known(p, c) && P.mem[c.id] !== p && c.owner !== p; };
    const enemyAt = i => M.at(i).length > 0 && M.at(i)[0].o !== p && M.foesSeen(p, i).length > 0;
    const freeRes = i => { const r = R.res[i]; return !!r && P.seen[i] && r.owner !== p; };
    const foes = () => S.units.filter(v => v.o !== p && !v.on && M.sees(p, v));
    const danger = c => foes().some(v => M.dist(v, c) <= 6) ||
      S.cities.some(k => P.mem[k.id] >= 0 && P.mem[k.id] !== p && R.comp[M.idx(k.x, k.y)] === R.comp[M.idx(c.x, c.y)] && M.dist(k, c) <= 9);
    const armiesIn = c => M.at(M.idx(c.x, c.y)).filter(M.troop).length;
    const good = (u, i, min) => { const f = M.defender(i); return !!f && M.canHit(u, f, i) && M.odds(u, f, i) >= min; };

    // Går langs en ny vei for hvert steg til bevegelsen er brukt opp
    function walk(u, find) {
      for (let k = 0; k < 24 && alive(u) && u.mv > 0; k++) {
        const path = find();
        if (!path || !path.length) return false;
        const r = M.go(u, path[0]);
        if (!r.ok) { M.look(p); if (k > 3) return false; } else if (r.fight || r.boarded) return true;
      }
      return true;
    }

    // ----- Forskning -----
    if (!P.goal) {
      const wish = ['stal', 'fly', 'masse', 'fort', 'rekk3', 'artilleri', 'motor', 'bombe', 'sam', 'rekk4', 'radar', 'ubat', 'hangar'], o = M.open(p);
      P.goal = wish.find((t, k) => o.includes(t) && (M.rnd() < 0.7 || k === wish.length - 1)) || o[0] || null;
    }

    // ----- Produksjon -----
    const count = {}; mine().forEach(u => { count[u.t] = (count[u.t] || 0) + 1; });
    const cities = S.cities.filter(c => c.owner === p), ports = cities.filter(c => c.coastal);
    cities.forEach(c => { if (c.work > 0 && c.prod !== 'research') count[c.prod] = (count[c.prod] || 0) + 1; });
    const landGoal = i => foreign(i) || freeRes(i) || !P.seen[i];
    for (const c of cities) {
      if (c.prod === 'road' || c.site ? !danger(c) || armiesIn(c) > 0 : c.work > 0 && c.prod !== 'research') continue;
      const comp = R.comp[M.idx(c.x, c.y)], local = troops().filter(u => !u.on && R.comp[M.idx(u.x, u.y)] === comp).length;
      const work = M.flood({ o: p, t: 'army', x: c.x, y: c.y, id: -1 }, landGoal, 40);
      let want = 'army';
      const front = S.cities.some(k => P.mem[k.id] >= 0 && P.mem[k.id] !== p && R.comp[M.idx(k.x, k.y)] === comp);
      const walled = S.cities.some(k => P.mem[k.id] >= 0 && P.mem[k.id] !== p && (P.wall?.[k.id] || 0) > 0 && R.comp[M.idx(k.x, k.y)] === comp); // forsvarsverk krever mer artilleri
      if (danger(c) && armiesIn(c) < 2) want = 'army';
      else if (danger(c) && M.canBuild(c, 'wall') && (count.wall || 0) <= cities.length / 5 && M.rnd() < 0.3) want = 'wall';
      else if (front && local >= 3 && (count.artillery || 0) < local / (walled ? 2 : 4)) want = 'artillery';
      else if (!danger(c) && local >= 4 && M.canBuild(c, 'barracks') && (count.barracks || 0) + cities.filter(k => k.bar).length <= cities.length / 5 && M.rnd() < 0.25) want = 'barracks';
      else if (front && local >= 5 && M.canBuild(c, 'general') && (count.general || 0) < 1 + cities.length / 10 && M.rnd() < 0.3) want = 'general';
      else if (!danger(c) && local >= 3 && M.canBuild(c, 'industry') && (count.industry || 0) <= cities.length / 4 && M.rnd() < 0.4) want = 'industry';
      else if (work && local < 3 + Math.min(12, cities.length)) want = 'army';
      else if (c.coastal) {
        const r = M.rnd(), pick = t => M.canBuild(c, t) && t;
        if ((count.transport || 0) < 1 + Math.floor(ports.length / 3)) want = 'transport';
        else if (local < 7 && r < 0.6) want = 'army';
        else if (r < 0.68 && (count.patrol || 0) < 1) want = 'patrol';
        else if (r < 0.8) want = pick('battleship') || pick('destroyer') || 'army';
        else if (r < 0.88) want = (M.rnd() < 0.5 && pick('bomber')) || pick('fighter') || 'army';
        else if (r < 0.93) want = pick('sub') || pick('destroyer') || 'army';
        else want = M.open(p).length ? 'research' : 'army';
      } else if (local > 8) want = M.open(p).length && M.rnd() < 0.5 ? 'research' : 'army';
      if (local >= 2 && (!danger(c) || armiesIn(c) > 1)) { // stasjoner: SAM tett på byen, radar framskutt
        const planes = foes().some(v => T[v.t].dom === 'air');
        const t = M.canBuild(c, 'sam') && (count.sam || 0) < cities.length / 3 && M.rnd() < (planes ? 0.35 : 0.06) ? 'sam' : (count.radar || 0) < cities.length / 5 && M.rnd() < 0.1 ? 'radar'
          : M.canBuild(c, 'airfield') && (count.fighter || 0) + (count.bomber || 0) > 1 + 3 * (count.airfield || 0) && M.rnd() < 0.25 ? 'airfield' : null; // flyplass når flyene er mange nok
        if (t) {
          const spots = [], far = t === 'sam' ? 2 : 6;
          for (let k = 0; k < 20; k++) { const x = c.x + M.ri(far * 2 + 1) - far, y = c.y + M.ri(far * 2 + 1) - far; if (M.inside(x, y) && M.siteOk(c, M.idx(x, y)) && !M.at(M.idx(x, y)).length) spots.push({ x, y }); }
          const goal = S.cities.filter(k => P.mem[k.id] >= 0 && P.mem[k.id] !== p).sort((a, b) => M.dist(a, c) - M.dist(b, c))[0];
          spots.sort((a, b) => goal ? M.dist(a, goal) - M.dist(b, goal) : M.dist(b, c) - M.dist(a, c));
          if (spots.length && M.startSite(c, t, M.idx(spots[0].x, spots[0].y))) { count[t] = (count[t] || 0) + 1; continue; }
        }
      }
      if (local >= 3 && !danger(c) && M.rnd() < 0.12) { // vei til nærmeste egne by på samme øy
        const near = cities.filter(k => k !== c && R.comp[M.idx(k.x, k.y)] === comp && M.dist(k, c) <= 9).sort((a, b) => M.dist(a, c) - M.dist(b, c)).slice(0, 3);
        const plan = near.length && M.roadPlanner(c), r = plan && near.map(k => plan(M.idx(k.x, k.y))).find(q => q && q.tiles.length && q.cost <= 60);
        if (r && M.startRoad(c, r.tiles)) continue;
      }
      if (want === 'army' && local > 15 && !danger(c)) // nok armeer her: bygg noe som får dem i bruk, ellers forskning
        want = c.coastal && (count.transport || 0) < ports.length / 2 ? 'transport' : M.canBuild(c, 'industry') ? 'industry' : 'research';
      // Infanteri først, så panser når øya har en grunnstamme
      if (want === 'army' && local >= 3 && (count.tank || 0) < troops().length * 0.4 && M.rnd() < (front ? 0.5 : 0.25)) want = 'tank';
      M.setProd(c, want); count[want] = (count[want] || 0) + 1;
    }

    // ----- Artilleri: skyt først, så troppene møter svekkede forsvarere. Forsvarsverk tas når garnisonen er vanskelig å slå ut -----
    const fire = u => {
      const t = M.targets(u)[0], w = M.breaches(u)[0];
      if (w && (!t || t.kill < 0.3)) M.shootWall(u, w.i); else if (t) M.shoot(u, t.i); else return false;
      return true;
    };
    for (const u of mine('artillery')) {
      if (u.on || fire(u)) continue;
      const reach = M.range(u), marks = [...S.cities.filter(c => P.mem[c.id] >= 0 && P.mem[c.id] !== p), ...foes().filter(v => T[v.t].dom === 'land')];
      const post = i => S.ter[i] > 0 && !enemyAt(i) && !foreign(i) && marks.some(m => M.dist(m, { x: i % S.W, y: (i / S.W) | 0 }) <= reach);
      if (post(M.idx(u.x, u.y))) continue;
      if (M.flood(u, post, 30)) { walk(u, () => post(M.idx(u.x, u.y)) ? null : M.flood(u, post, 30)); continue; }
      // Ingen mål på øya: bli med et transportskip som alt har armeer om bord
      const ride = i => M.at(i).some(s => s.o === p && s.t === 'transport' && !s.sail && M.cargo(s).length > 1 && M.cargo(s).length < T.transport.cap);
      if (ride(M.idx(u.x, u.y))) M.board(u); else { const q = M.flood(u, ride, 30); if (q) M.go(u, q[0]); }
    }

    // ----- Infanteri og panser på land -----
    const armyPath = u =>
      M.flood(u, i => foreign(i) || (enemyAt(i) && good(u, i, 0.35)), 10) ||
      M.flood(u, i => { const c = M.cityAt(i); return !!c && c.owner === p && !armiesIn(c) && danger(c); }, 8) ||
      M.flood(u, i => foreign(i) || freeRes(i) || !P.seen[i], 45);
    const loading = i => M.at(i).some(s => s.o === p && s.t === 'transport' && !s.sail && M.cargo(s).length < T.transport.cap);
    for (const u of troops()) {
      if (u.on || !alive(u)) continue;
      const c = M.cityAt(M.idx(u.x, u.y));
      if (c && armiesIn(c) === 1 && danger(c)) {
        const near = M.flood(u, i => enemyAt(i) && good(u, i, 0.5), 2);
        if (near && near.length === 1) M.go(u, near[0]); else M.fortify(u);
        continue;
      }
      if (walk(u, () => armyPath(u)) || !alive(u)) continue;
      // Ingenting igjen å gjøre på denne øya: finn en havn og gå om bord
      const here = M.cityAt(M.idx(u.x, u.y));
      if (here && loading(M.idx(u.x, u.y))) { M.board(u); continue; }
      const port = M.flood(u, i => loading(i), 40);
      if (port) walk(u, () => M.flood(u, i => loading(i), 40));
      else if (!here || !here.coastal) walk(u, () => M.flood(u, i => { const k = M.cityAt(i); return !!k && k.owner === p && k.coastal; }, 40));
      if (alive(u) && !u.on && loading(M.idx(u.x, u.y))) M.board(u);
    }

    // ----- Generaler: følger troppen som står nærmest fienden, og holder seg i ruter med egne tropper eller i egne byer -----
    for (const u of mine('general')) {
      if (u.on) continue;
      const comp = R.comp[M.idx(u.x, u.y)], marks = [...S.cities.filter(c => P.mem[c.id] !== undefined && P.mem[c.id] !== p), ...foes().filter(v => T[v.t].dom === 'land')].filter(m => R.comp[M.idx(m.x, m.y)] === comp);
      const front = v => Math.min(...marks.map(m => M.dist(m, v))), van = marks.length && troops().filter(v => !v.on && R.comp[M.idx(v.x, v.y)] === comp).sort((a, b) => front(a) - front(b))[0];
      if (van) {
        const post = i => M.at(i).some(v => v.o === p && M.troop(v)) && M.dist(van, { x: i % S.W, y: (i / S.W) | 0 }) <= M.command(u) - 1;
        if (!post(M.idx(u.x, u.y))) walk(u, () => post(M.idx(u.x, u.y)) ? null : M.flood(u, post, 40));
      } else { // ingen fiender på øya: bli med troppene over havet
        const ride = i => M.at(i).some(s => s.o === p && s.t === 'transport' && !s.sail && M.cargo(s).length > 1 && M.cargo(s).length < T.transport.cap);
        if (ride(M.idx(u.x, u.y))) M.board(u); else { const q = M.flood(u, ride, 30); if (q) M.go(u, q[0]); }
      }
    }

    // ----- Fly -----
    for (const u of mine('fighter')) {
      for (let k = 0; k < 14 && alive(u) && u.mv > 0; k++) {
        const h = M.home(u); if (!h.spot) break;
        const reach = Math.floor((u.fuel + 1 - h.d) / 2);
        let path = reach > 1 && u.fuel > h.d + 1 && (M.flood(u, i => enemyAt(i) && good(u, i, 0.42), reach) || M.flood(u, i => !P.seen[i], reach));
        if (!path && h.d) path = M.pathTo(u, h.spot.x, h.spot.y);
        if (!path || !path.length || !M.go(u, path[0]).ok) break;
      }
    }

    for (const u of mine('bomber')) {
      const near = i => troops().some(v => !v.on && M.dist(v, { x: i % S.W, y: (i / S.W) | 0 }) <= 4); // egne tropper klare til å storme
      const part = i => { const l = Object.keys(M.PARTS).filter(w => M.canBomb(u, i, w)); return l.includes('wall') && near(i) ? 'wall' : l[0]; };
      const plant = i => foreign(i) && !!part(i), strike = i => plant(i) || (enemyAt(i) && good(u, i, 0.55));
      for (let k = 0; k < 14 && alive(u) && u.mv > 0; k++) {
        const h = M.home(u); if (!h.spot) break;
        const reach = Math.floor((u.fuel + 1 - h.d) / 2);
        let path = !u.bombed && reach > 0 && M.flood(u, strike, reach);
        if (path && path.length === 1 && plant(path[0]) && (!enemyAt(path[0]) || M.rnd() < 0.5)) { if (!M.bombCity(u, path[0], part(path[0])).ok) break; continue; }
        if (!path && h.d) path = M.pathTo(u, h.spot.x, h.spot.y);
        if (!path || !path.length || !M.go(u, path[0]).ok) break;
      }
    }

    // ----- Krigsskip -----
    for (const u of S.units.filter(v => v.o === p && T[v.t].dom === 'sea' && v.t !== 'transport')) {
      if (!alive(u)) continue;
      const port = i => { const c = M.cityAt(i); return !!c && c.owner === p; };
      if (u.hp < T[u.t].hp / 2) { if (!port(M.idx(u.x, u.y))) walk(u, () => port(M.idx(u.x, u.y)) ? null : M.flood(u, port)); continue; }
      walk(u, () =>
        M.flood(u, i => enemyAt(i) && good(u, i, 0.5), 14) ||
        M.flood(u, i => !P.seen[i], u.t === 'patrol' ? 999 : 25) ||
        M.flood(u, i => { let hit = false; if (S.ter[i] === M.HAV) M.neigh(i, j => { if (foreign(j) && M.cityAt(j).owner >= 0) hit = true; }); return hit; }));
    }

    // ----- Transport -----
    const need = Math.min(T.transport.cap, 2 + Math.floor(S.turn / 20));
    const targets = S.cities.filter(c => P.mem[c.id] !== undefined && c.owner !== p && P.mem[c.id] !== p);
    const beach = i => {
      if (S.ter[i] !== M.HAV) return false;
      let ok = false;
      M.neigh(i, j => { if (!ok && P.seen[j] && S.ter[j]) ok = targets.some(c => R.comp[M.idx(c.x, c.y)] === R.comp[j] && M.dist(c, { x: j % S.W, y: (j / S.W) | 0 }) <= 5); });
      return ok;
    };
    for (const u of mine('transport')) {
      if (!alive(u)) continue;
      const n = M.cargo(u).length, i0 = M.idx(u.x, u.y);
      if (n >= need) u.sail = 1;
      if (!n) u.sail = 0;
      if (u.sail) {
        if (!beach(i0)) walk(u, () => beach(M.idx(u.x, u.y)) ? null : M.flood(u, beach) || M.flood(u, i => !P.seen[i]));
      } else if (!n) {
        const c = M.cityAt(i0), waiting = i => { const k = M.cityAt(i); return !!k && k.owner === p && armiesIn(k) > 0; };
        if (!c || (!armiesIn(c) && M.rnd() < 0.2)) {
          const f = () => M.flood(u, waiting) || (M.cityAt(M.idx(u.x, u.y)) ? null : M.flood(u, i => { const k = M.cityAt(i); return !!k && k.owner === p; }));
          walk(u, () => waiting(M.idx(u.x, u.y)) ? null : f());
        }
      }
    }

    // ----- Landgang -----
    for (const u of troops()) {
      if (!u.on || !alive(u)) continue;
      const ship = M.byId(u.on); if (!ship || !ship.sail) continue;
      const path = M.flood(u, i => foreign(i) || (enemyAt(i) && good(u, i, 0.4)), 16) || M.flood(u, i => S.ter[i] > 0 && freeRes(i), 6);
      if (path && path.length) M.go(u, path[0]);
    }
    for (const u of [...mine('artillery'), ...mine('general')]) {
      if (!u.on || !M.byId(u.on).sail || !beach(M.idx(u.x, u.y))) continue;
      const path = M.flood(u, i => S.ter[i] > 0 && !foreign(i) && !enemyAt(i), 1);
      if (path) M.go(u, path[0]);
    }
  }
  return { run };
})();
