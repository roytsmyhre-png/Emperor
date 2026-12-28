extends Node
## Datamotstander. Følger samme regler og samme krigståke som spilleren: den bruker bare seen, mem og synlige enheter.
## Eneste fordel er produksjonsfaktoren fra vanskelighetsgraden. Lastes som autoload under navnet KI.

const ØNSKER := ["stal", "fly", "masse", "fort", "rekk3", "artilleri", "motor", "bombe", "torpedo", "sam", "rekk4", "radar", "overvak", "ubat", "hangar"]

var jernbane := true ## Slås av i test/spor, siden fasiten er laget før jernbane og festninger kom
var festninger := true
var nye_fly := true ## Torpedobombere og overvåkingsfly

var M: Node
var p := 0
var P: Spiller
var count := {}
var cities: Array[By] = []
var ports := 0
var _fiender: Array[Enhet] = []
var _fiender_versjon := -1


func run(spiller: int) -> void:
	M = Motor
	p = spiller
	P = M.players[p]
	_fiender_versjon = -1
	_forskning()
	_produksjon()
	_artilleri()
	_tropper()
	_generaler()
	_jagerfly()
	_bombefly()
	_torpedobombere()
	_overvåkingsfly()
	_krigsskip()
	_transport()
	_landgang()


# ---------- Hjelpere ----------
func mine(t := "") -> Array[Enhet]:
	return M.units.filter(func(u: Enhet) -> bool: return u.o == p and (not t or u.t == t))

func troops() -> Array[Enhet]: # infanteri og panser
	return M.units.filter(func(u: Enhet) -> bool: return u.o == p and u.T.troop)

func alive(u: Enhet) -> bool:
	return M.ids.has(u.id)

func enemy_city(c: By) -> bool: # tilhører et annet rike, så vidt vi vet
	var o: int = P.mem.get(c.id, -1)
	return o >= 0 and o != p

func foreign(i: int) -> bool:
	var c: By = M.city[i]
	return c != null and P.seen[i] and P.mem.has(c.id) and P.mem[c.id] != p and c.owner != p

func enemy_at(i: int) -> bool:
	var g: Array = M.grid[i]
	return not g.is_empty() and g[0].o != p and not M.foes_seen(p, i).is_empty()

func free_res(i: int) -> bool:
	var r = M.res_at[i]
	return r != null and P.seen[i] and r.owner != p

func unseen(i: int) -> bool:
	return not P.seen[i]

func foes() -> Array[Enhet]:
	if _fiender_versjon != M.versjon:
		_fiender = M.units.filter(func(v: Enhet) -> bool: return v.o != p and not v.on and M.sees(p, v))
		_fiender_versjon = M.versjon
	return _fiender

func danger(c: By) -> bool:
	for v in foes():
		if M.dist(v, c) <= 6: return true
	var k0: int = M.comp[M.idx(c.x, c.y)]
	for k: By in M.cities:
		if enemy_city(k) and M.comp[M.idx(k.x, k.y)] == k0 and M.dist(k, c) <= 9: return true
	return false

func armies_in(c: By) -> int:
	var n := 0
	for u: Enhet in M.grid[M.idx(c.x, c.y)]:
		if u.T.troop: n += 1
	return n

func good(u: Enhet, i: int, least: float) -> bool:
	var f: Enhet = M.defender(i)
	return f != null and M.can_hit(u, f, i) and M.odds(u, f, i) >= least

func own_port(i: int) -> bool:
	var c: By = M.city[i]
	return c != null and c.owner == p and c.coastal

func own_city(i: int) -> bool:
	var c: By = M.city[i]
	return c != null and c.owner == p

func here(u: Enhet) -> int:
	return M.idx(u.x, u.y)

func comp_of(q) -> int:
	return M.comp[M.idx(q.x, q.y)]

func num(t: String) -> int:
	return count.get(t, 0)

func least(l: Array) -> int:
	return l.min() if l else 1000000000

## Går langs en ny vei for hvert steg til bevegelsen er brukt opp
func walk(u: Enhet, find: Callable) -> bool:
	for k in 24:
		if not alive(u) or u.mv <= 0: break
		var path: PackedInt32Array = find.call()
		if not path: return false
		var r: Dictionary = M.go(u, path[0])
		if not r.ok:
			M.look(p)
			if k > 3: return false
		elif r.has("fight") or r.has("boarded"): return true
	return true


# ---------- Forskning og produksjon ----------
func _forskning() -> void:
	if P.goal: return
	var o: Array = M.open(p)
	for k in ØNSKER.size():
		if o.has(ØNSKER[k]) and (M.rnd() < 0.7 or k == ØNSKER.size() - 1):
			P.goal = ØNSKER[k]
			return
	if o: P.goal = o[0]

func _pick(c: By, t: String) -> String:
	return t if M.can_build(c, t) else ""

func _produksjon() -> void:
	count = {}
	for u in mine(): count[u.t] = num(u.t) + 1
	cities.assign(M.cities.filter(func(c: By) -> bool: return c.owner == p))
	ports = 0
	for c in cities:
		if c.coastal: ports += 1
		if c.work > 0 and c.prod != "research": count[c.prod] = num(c.prod) + 1
	var land_goal := func(i: int) -> bool: return foreign(i) or free_res(i) or not P.seen[i]
	for c in cities:
		if c.road or c.site:
			if not danger(c) or armies_in(c) > 0: continue
		elif c.work > 0 and c.prod != "research": continue
		var i0: int = M.idx(c.x, c.y)
		var k0: int = M.comp[i0]
		var local := 0
		for u in troops():
			if not u.on and comp_of(u) == k0: local += 1
		var speider := Enhet.new()
		speider.id = -1; speider.o = p; speider.t = "army"; speider.T = M.TYPES.army; speider.x = c.x; speider.y = c.y
		var work: bool = not M.flood(speider, land_goal, 40).is_empty()
		var want := "army"
		var front: bool = M.cities.any(func(k: By) -> bool: return enemy_city(k) and comp_of(k) == k0)
		var walled: bool = M.cities.any(func(k: By) -> bool: return enemy_city(k) and P.wall.get(k.id, 0) > 0 and comp_of(k) == k0) # forsvarsverk krever mer artilleri
		if not walled: walled = foes().any(func(v: Enhet) -> bool: return v.t == "fortress" and comp_of(v) == k0)
		var n := cities.size()
		if danger(c) and armies_in(c) < 2: want = "army"
		elif danger(c) and M.can_build(c, "wall") and num("wall") <= n / 5.0 and M.rnd() < 0.3: want = "wall"
		elif front and local >= 3 and num("artillery") < local / (2.0 if walled else 4.0): want = "artillery"
		elif not danger(c) and local >= 4 and M.can_build(c, "barracks") and num("barracks") + cities.filter(func(k: By) -> bool: return k.bar > 0).size() <= n / 5.0 and M.rnd() < 0.25: want = "barracks"
		elif front and local >= 5 and M.can_build(c, "general") and num("general") < 1 + n / 10.0 and M.rnd() < 0.3: want = "general"
		elif not danger(c) and local >= 3 and M.can_build(c, "industry") and num("industry") <= n / 4.0 and M.rnd() < 0.4: want = "industry"
		elif work and local < 3 + mini(12, n): want = "army"
		elif c.coastal:
			var r: float = M.rnd()
			if num("transport") < 1 + ports / 3: want = "transport"
			elif local < 7 and r < 0.6: want = "army"
			elif r < 0.68 and num("patrol") < 1: want = "patrol"
			elif r < 0.8:
				want = _pick(c, "battleship")
				if not want: want = _pick(c, "destroyer")
			elif r < 0.88:
				want = _nytt_fly(c)
				if not want: want = _pick(c, "bomber") if M.rnd() < 0.5 else ""
				if not want: want = _pick(c, "fighter")
			elif r < 0.93:
				want = _pick(c, "sub")
				if not want: want = _pick(c, "destroyer")
			else: want = "research" if M.open(p) else "army"
			if not want: want = "army"
		elif local > 8: want = "research" if M.open(p) and M.rnd() < 0.5 else "army"
		if local >= 2 and (not danger(c) or armies_in(c) > 1) and _stasjon(c): continue
		if local >= 3 and not danger(c) and M.rnd() < 0.12 and _vei(c, k0): continue
		if want == "army" and local > 15 and not danger(c): # nok armeer her: bygg noe som får dem i bruk, ellers forskning
			want = "transport" if c.coastal and num("transport") < ports / 2.0 else "industry" if M.can_build(c, "industry") else "research"
		# Infanteri først, så panser når øya har en grunnstamme
		if want == "army" and local >= 3 and num("tank") < troops().size() * 0.4 and M.rnd() < (0.5 if front else 0.25): want = "tank"
		M.set_prod(c, want)
		count[want] = num(want) + 1

## Ett overvåkingsfly til å begynne med, og torpedobombere først og fremst når fienden har skip i sikte
func _nytt_fly(c: By) -> String:
	if not nye_fly: return ""
	if M.can_build(c, "recon") and num("recon") < 1 + cities.size() / 12 and M.rnd() < 0.4: return "recon"
	var skip := foes().any(func(v: Enhet) -> bool: return v.T.dom == Enhetstype.SEA)
	return "torpedo" if M.can_build(c, "torpedo") and M.rnd() < (0.6 if skip else 0.15) else ""

## Stasjoner: SAM tett på byen, radar framskutt, flyplass når flyene er mange nok
func _stasjon(c: By) -> bool:
	var n := cities.size()
	var planes := foes().any(func(v: Enhet) -> bool: return v.T.dom == Enhetstype.AIR)
	var t := ""
	if M.can_build(c, "sam") and num("sam") < n / 3.0 and M.rnd() < (0.35 if planes else 0.06): t = "sam"
	elif num("radar") < n / 5.0 and M.rnd() < 0.1: t = "radar"
	elif M.can_build(c, "airfield") and num("fighter") + num("bomber") + num("torpedo") + num("recon") > 1 + 3 * num("airfield") and M.rnd() < 0.25: t = "airfield"
	elif festninger and c.ind > 0 and M.rnd() < 0.08: # få og dyre: ny ved fronten, eller et nivå til på en som står
		var gamle := mine("fortress").filter(func(f: Enhet) -> bool: return M.site_ok(c, here(f), "fortress"))
		if gamle and num("fortress") <= n / 6.0: return M.start_site(c, "fortress", here(gamle[0]))
		if num("fortress") < n / 6.0 and M.cities.any(func(k: By) -> bool: return enemy_city(k) and comp_of(k) == comp_of(c)): t = "fortress"
	if not t: return false
	var spots := []
	var far := 2 if t == "sam" else 4 if t == "fortress" else 6
	for k in 20:
		var x: int = c.x + M.ri(far * 2 + 1) - far
		var y: int = c.y + M.ri(far * 2 + 1) - far
		if M.inside(x, y) and M.site_ok(c, M.idx(x, y)) and not M.at(M.idx(x, y)): spots.append(Vector2i(x, y))
	if not spots: return false
	var goals: Array = M.sortert(M.cities.filter(enemy_city), func(k: By) -> int: return M.dist(k, c))
	spots = M.sortert(spots, func(s: Vector2i) -> int: return M.dist(s, goals[0]) if goals else -M.dist(s, c))
	if not M.start_site(c, t, M.idx(spots[0].x, spots[0].y)): return false
	count[t] = num(t) + 1
	return true

## Vei til nærmeste egne by på samme øy. Når veiene er på plass, legger byer med industri jernbane der avstanden er kort.
func _vei(c: By, k0: int) -> bool:
	var near: Array = M.sortert(cities.filter(func(k: By) -> bool: return k != c and comp_of(k) == k0 and M.dist(k, c) <= 9), func(k: By) -> int: return M.dist(k, c)).slice(0, 3)
	if not near: return false
	var plan = M.road_planner(c)
	for k: By in near:
		var q: Dictionary = plan.find(M.idx(k.x, k.y))
		if q and q.tiles and q.cost <= 60: return M.start_road(c, q.tiles)
	if not jernbane or c.ind < 2: return false
	plan = M.road_planner(c, "rail")
	for k: By in near:
		var q: Dictionary = plan.find(M.idx(k.x, k.y))
		if q and q.tiles and q.cost <= 100: return M.start_road(c, q.tiles, "rail")
	return false


# ---------- Land ----------
## Skyt først, så troppene møter svekkede forsvarere. Forsvarsverk tas når garnisonen er vanskelig å slå ut.
func _fire(u: Enhet) -> bool:
	var t: Array = M.targets(u)
	var w: Array = M.breaches(u)
	if w and (not t or t[0].kill < 0.3): M.shoot_wall(u, w[0].i)
	elif t: M.shoot(u, t[0].i)
	else: return false
	return true

## Transportskip som alt har tropper om bord og plass til flere
func _ride(i: int) -> bool:
	for s: Enhet in M.grid[i]:
		if s.o == p and s.t == "transport" and not s.sail and s.hold.size() > 1 and s.hold.size() < s.T.cap: return true
	return false

func _loading(i: int) -> bool:
	for s: Enhet in M.grid[i]:
		if s.o == p and s.t == "transport" and not s.sail and s.hold.size() < s.T.cap: return true
	return false

func _hitch(u: Enhet) -> void:
	if _ride(here(u)): M.board(u)
	else:
		var q: PackedInt32Array = M.flood(u, _ride, 30)
		if q: M.go(u, q[0])

func _artilleri() -> void:
	for u in mine("artillery"):
		if u.on or _fire(u): continue
		var reach: int = M.gun_range(u)
		var marks := []
		marks.append_array(M.cities.filter(enemy_city))
		marks.append_array(foes().filter(func(v: Enhet) -> bool: return v.T.dom == Enhetstype.LAND))
		var post := func(i: int) -> bool:
			if not M.ter[i] or enemy_at(i) or foreign(i): return false
			var q: Vector2i = M.pos(i)
			for m in marks:
				if M.dist(m, q) <= reach: return true
			return false
		if post.call(here(u)): continue
		if M.flood(u, post, 30):
			walk(u, func() -> PackedInt32Array: return PackedInt32Array() if post.call(here(u)) else M.flood(u, post, 30))
			continue
		_hitch(u) # ingen mål på øya

func _army_path(u: Enhet) -> PackedInt32Array:
	var q: PackedInt32Array = M.flood(u, func(i: int) -> bool: return foreign(i) or (enemy_at(i) and good(u, i, 0.35)), 10)
	if q: return q
	q = M.flood(u, func(i: int) -> bool: return own_city(i) and not armies_in(M.city[i]) and danger(M.city[i]), 8)
	if q: return q
	return M.flood(u, func(i: int) -> bool: return not P.seen[i] or foreign(i) or free_res(i), 45)

func _tropper() -> void:
	for u in troops():
		if u.on or not alive(u): continue
		var c: By = M.city[here(u)]
		if c and armies_in(c) == 1 and danger(c):
			var near: PackedInt32Array = M.flood(u, func(i: int) -> bool: return enemy_at(i) and good(u, i, 0.5), 2)
			if near.size() == 1: M.go(u, near[0])
			else: M.fortify(u)
			continue
		if walk(u, _army_path.bind(u)) or not alive(u): continue
		# Ingenting igjen å gjøre på denne øya: finn en havn og gå om bord
		var by: By = M.city[here(u)]
		if by and _loading(here(u)):
			M.board(u)
			continue
		if M.flood(u, _loading, 40): walk(u, func() -> PackedInt32Array: return M.flood(u, _loading, 40))
		elif not by or not by.coastal: walk(u, func() -> PackedInt32Array: return M.flood(u, own_port, 40))
		if alive(u) and not u.on and _loading(here(u)): M.board(u)

## Generaler følger troppen som står nærmest fienden, og holder seg i ruter med egne tropper eller i egne byer
func _generaler() -> void:
	for u in mine("general"):
		if u.on: continue
		var k0 := comp_of(u)
		var marks := []
		marks.append_array(M.cities.filter(func(c: By) -> bool: return P.mem.has(c.id) and P.mem[c.id] != p))
		marks.append_array(foes().filter(func(v: Enhet) -> bool: return v.T.dom == Enhetstype.LAND))
		marks = marks.filter(func(m) -> bool: return comp_of(m) == k0)
		var van: Enhet = null
		if marks:
			var best := 0
			for v in troops():
				if v.on or comp_of(v) != k0: continue
				var e := least(marks.map(func(m) -> int: return M.dist(m, v)))
				if not van or e < best:
					van = v
					best = e
		if van:
			var post := func(i: int) -> bool:
				return M.grid[i].any(func(v: Enhet) -> bool: return v.o == p and v.T.troop) and M.dist(van, M.pos(i)) <= M.command(u) - 1
			if not post.call(here(u)): walk(u, func() -> PackedInt32Array: return PackedInt32Array() if post.call(here(u)) else M.flood(u, post, 40))
		else: _hitch(u) # ingen fiender på øya: bli med troppene over havet


# ---------- Luft ----------
func _jagerfly() -> void:
	for u in mine("fighter"):
		for k in 14:
			if not alive(u) or u.mv <= 0: break
			var h: Dictionary = M.home(u)
			if not h.spot: break
			var reach := floori((u.fuel + 1 - h.d) / 2.0)
			var path := PackedInt32Array()
			if reach > 1 and u.fuel > h.d + 1:
				path = M.flood(u, func(i: int) -> bool: return enemy_at(i) and good(u, i, 0.42), reach)
				if not path: path = M.flood(u, unseen, reach)
			if not path and h.d: path = M.path_to(u, h.spot.x, h.spot.y)
			if not path or not M.go(u, path[0]).ok: break

func _bombefly() -> void:
	for u in mine("bomber"):
		var part := func(i: int) -> String: # forsvarsverk først når egne tropper er klare til å storme
			var l: Array = M.PARTS.keys().filter(func(w: String) -> bool: return M.can_bomb(u, i, w))
			if l.has("wall") and troops().any(func(v: Enhet) -> bool: return not v.on and M.dist(v, M.pos(i)) <= 4): return "wall"
			return l[0] if l else ""
		var plant := func(i: int) -> bool: return (foreign(i) or M.fort_at(i)) and part.call(i) != ""
		var strike := func(i: int) -> bool: return plant.call(i) or (enemy_at(i) and good(u, i, 0.55))
		for k in 14:
			if not alive(u) or u.mv <= 0: break
			var h: Dictionary = M.home(u)
			if not h.spot: break
			var reach := floori((u.fuel + 1 - h.d) / 2.0)
			var path := PackedInt32Array()
			if not u.bombed and reach > 0: path = M.flood(u, strike, reach)
			if path.size() == 1 and plant.call(path[0]) and (not enemy_at(path[0]) or M.rnd() < 0.5):
				if not M.bomb_city(u, path[0], part.call(path[0])).ok: break
				continue
			if not path and h.d: path = M.path_to(u, h.spot.x, h.spot.y)
			if not path or not M.go(u, path[0]).ok: break


## Angriper skip innen rekkevidde og flyr så hjem igjen
func _torpedobombere() -> void:
	for u in mine("torpedo"):
		for k in 14:
			if not alive(u) or u.mv <= 0: break
			var h: Dictionary = M.home(u)
			if not h.spot: break
			var rekker := floori((u.fuel + 1 - h.d) / 2.0)
			var path := PackedInt32Array()
			if not u.bombed and rekker > 0: path = M.flood(u, func(i: int) -> bool: return enemy_at(i) and good(u, i, 0.4), rekker)
			if not path and h.d: path = M.path_to(u, h.spot.x, h.spot.y)
			if not path or not M.go(u, path[0]).ok: break

## Utforsker først. Når kartet er kjent, holder flyet øye med fiendens byer, utenfor rekkevidden til luftvernet i dem.
func _overvåkingsfly() -> void:
	for u in mine("recon"):
		var post := func(i: int) -> bool:
			var q: Vector2i = M.pos(i)
			var nær := false
			for c: By in M.cities:
				if not enemy_city(c): continue
				var d: int = M.dist(c, q)
				if d <= M.SAM.range: return false
				if d <= M.sight(u): nær = true
			return nær and not M.city[i]
		for k in 14:
			if not alive(u) or u.mv <= 0: break
			var h: Dictionary = M.home(u)
			if not h.spot: break
			var path := PackedInt32Array()
			if M.can_stay(u):
				var rekker: int = (M.reach(u) - h.d) / 2
				path = M.flood(u, unseen, rekker)
				if not path:
					if post.call(here(u)): break
					path = M.flood(u, post, rekker)
			if not path and h.d: path = M.path_to(u, h.spot.x, h.spot.y)
			if not path or not M.go(u, path[0]).ok: break


# ---------- Sjø ----------
func _krigsskip() -> void:
	for u: Enhet in M.units.filter(func(v: Enhet) -> bool: return v.o == p and v.T.dom == Enhetstype.SEA and v.t != "transport"):
		if not alive(u): continue
		if u.hp < u.T.hp / 2.0:
			if not own_city(here(u)): walk(u, func() -> PackedInt32Array: return PackedInt32Array() if own_city(here(u)) else M.flood(u, own_city))
			continue
		walk(u, _skipsvei.bind(u))

func _skipsvei(u: Enhet) -> PackedInt32Array:
	var q: PackedInt32Array = M.flood(u, func(i: int) -> bool: return enemy_at(i) and good(u, i, 0.5), 14)
	if q: return q
	q = M.flood(u, unseen, 999 if u.t == "patrol" else 25)
	if q: return q
	return M.flood(u, func(i: int) -> bool:
		if M.ter[i] != M.HAV: return false
		for j: int in M.nabo[i]:
			if foreign(j) and M.city[j].owner >= 0: return true
		return false)

var _mal: Array = []
func _beach(i: int) -> bool: # herfra kan tropper gå i land nær et mål
	if M.ter[i] != M.HAV: return false
	for j: int in M.nabo[i]:
		if not P.seen[j] or not M.ter[j]: continue
		var q: Vector2i = M.pos(j)
		for c: By in _mal:
			if comp_of(c) == M.comp[j] and M.dist(c, q) <= 5: return true
	return false

func _waiting(i: int) -> bool:
	return own_city(i) and armies_in(M.city[i]) > 0

func _transport() -> void:
	var need := mini(M.TYPES.transport.cap, 2 + M.turn / 20)
	_mal = M.cities.filter(func(c: By) -> bool: return P.mem.has(c.id) and c.owner != p and P.mem[c.id] != p)
	for u in mine("transport"):
		if not alive(u): continue
		var n := u.hold.size()
		if n >= need: u.sail = true
		if not n: u.sail = false
		if u.sail:
			if not _beach(here(u)): walk(u, _til_strand.bind(u))
		elif not n:
			var c: By = M.city[here(u)]
			if not c or (not armies_in(c) and M.rnd() < 0.2): walk(u, _til_last.bind(u))

func _til_strand(u: Enhet) -> PackedInt32Array:
	if _beach(here(u)): return PackedInt32Array()
	var q: PackedInt32Array = M.flood(u, _beach)
	return q if q else M.flood(u, unseen)

func _til_last(u: Enhet) -> PackedInt32Array:
	if _waiting(here(u)): return PackedInt32Array()
	var q: PackedInt32Array = M.flood(u, _waiting)
	if q or M.city[here(u)]: return q
	return M.flood(u, own_city)

func _landgang() -> void:
	for u in troops():
		if not u.on or not alive(u): continue
		var ship: Enhet = M.by_id(u.on)
		if not ship or not ship.sail: continue
		var path: PackedInt32Array = M.flood(u, func(i: int) -> bool: return foreign(i) or (enemy_at(i) and good(u, i, 0.4)), 16)
		if not path: path = M.flood(u, func(i: int) -> bool: return M.ter[i] > 0 and free_res(i), 6)
		if path: M.go(u, path[0])
	for u: Enhet in mine("artillery") + mine("general"):
		if not alive(u) or not u.on or not M.by_id(u.on).sail or not _beach(here(u)): continue
		var path: PackedInt32Array = M.flood(u, func(i: int) -> bool: return M.ter[i] > 0 and not foreign(i) and not enemy_at(i), 1)
		if path: M.go(u, path[0])
