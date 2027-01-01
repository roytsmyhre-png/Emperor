extends Node
## Datamotstander. Følger samme regler og samme krigståke som spilleren: den bruker bare seen, mem og synlige enheter.
## Fordelene den får, følger av vanskelighetsgraden: DIFF og BRUTAL i motor.gd. På lett spiller den uten vurderingene under «Vurdering».
## Lastes som autoload under navnet KI.

const ØNSKER := ["stal", "fly", "masse", "fort", "rekk3", "artilleri", "motor", "bombe", "torpedo", "sam", "rekk4", "radar", "overvak", "ubat", "missil", "jet", "rakett", "jabo", "kyst", "mine", "jernart", "kjerne", "abm", "satellitt", "icbm", "hangar"]
const ØNSKER_SKARP := ["stal", "masse", "rekk3", "fort", "fly", "bombe", "sam", "motor", "artilleri", "jet", "rekk4", "mine", "jernart", "rakett", "ubat", "kjerne", "abm", "satellitt", "missil", "icbm", "jabo", "torpedo", "kyst", "radar", "overvak", "hangar"]

var jernbane := true ## Slås av i test/spor, siden fasiten er laget før jernbane og festninger kom
var festninger := true
var nye_fly := true ## Torpedobombere og overvåkingsfly

var enkle: Array = [] ## Spillere som alltid bruker den enkle utgaven. Brukes av testene.
var skarp := true
var luft := true ## Om riket bygger fly for å bombe byer og avskjære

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
	skarp = M.diff != "lett" and not enkle.has(p)
	luft = skarp
	_krav.clear()
	_mangler = ["jern", "olje"].filter(func(k: String) -> bool: return M.faser and M.used(p, k) >= M.capacity(p, k))
	if M.faser and M.era(p) >= 3 and M.used(p, "uran") >= M.capacity(p, "uran"): _mangler.append("uran")
	_nok = M.cities.any(enemy_city) and troops().size() >= 2 * M.city_count(p)
	_forskning()
	_produksjon()
	_evakuer()
	_atommissiler()
	_artilleri()
	_tropper()
	_generaler()
	_infiltratører()
	_minører()
	_jagerfly()
	_bombefly()
	_torpedobombere()
	_overvåkingsfly()
	_missiler()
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
	var f: Enhet = M.defender(i, u)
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


# ---------- Vurdering ----------
## Skaden u kan regne med å gjøre før den selv er slått ut
func _skade(u: Enhet, foe: Enhet, i: int) -> float:
	var h: float = M.hit_chance(u, foe, i)
	return ceilf(float(u.hp) / M.damage_back(u, foe, i)) * h / (1 - h) * M.damage(u, foe, i)

## Skaden alle troppene som når fram denne runden, kan gjøre til sammen. Skaden består fra angrep til angrep.
func _samlet(i: int, foe: Enhet) -> float:
	var q: Vector2i = M.pos(i)
	var n := 0.0
	for v in troops():
		if not v.on and v.mv > 0 and M.dist(v, q) <= maxf(1, v.mv) and comp_of(v) == M.comp[i]: n += _skade(v, foe, i)
	return n

## Hva det er verdt å slå ut det som står i ruten
func _verdi(i: int) -> float:
	var n := 0.0
	for v: Enhet in M.foes_seen(p, i): n += v.T.cost + (60 if v.t == "transport" else 0)
	if M.city[i]: n += 80
	if M.res_at[i] and M.res_at[i].k in _mangler: n += 50
	var q: Vector2i = M.pos(i)
	for c in cities:
		if M.dist(c, q) <= 2: return n + 40
	return n

## Om angrepet lønner seg, alene eller sammen med dem som kan følge etter
func _lønner(u: Enhet, i: int) -> bool:
	var f: Enhet = M.defender(i, u)
	if not f or not M.can_hit(u, f, i): return false
	var o: float = M.odds(u, f, i)
	if o >= 0.8: return true
	var v := _verdi(i)
	var egen: float = u.T.cost * (0.5 + 0.5 * u.hp / M.max_hp(u))
	if o >= (0.2 if M.city[i] else 0.4) and o * v > (1 - o) * egen * 1.2: return true
	return u.T.troop and v > egen * 0.5 and _samlet(i, f) >= f.hp * 1.1

## Fremmed by eller fiende det er verdt å gå løs på nå
func _mål(u: Enhet, i: int) -> bool:
	if enemy_at(i): return _lønner(u, i)
	if not foreign(i): return false
	var c: By = M.city[i]
	var s: float = M.storm_chance(c, u, P.wall.get(c.id, 0))
	return s >= 0.4 or (s >= 0.15 and troops().filter(func(v: Enhet) -> bool: return not v.on and M.dist(v, c) <= 3).size() >= 3)

## Rutene troppene er på vei til, så de sprer seg i stedet for å gå til samme sted: enhetens id -> rute
var _krav := {}
var _mangler: Array = [] ## Forekomstene riket trenger flere av
var _nok := false ## Et annet rike er funnet, og det er tropper nok til å holde vakt i alle byene

## Ruter andre alt har tatt på seg: nøytrale byer med to på vei, og det ukjente rundt målet til en speider
func _tatt(u: Enhet) -> Dictionary:
	var ut := {}
	var antall := {}
	for id: int in _krav:
		if id == u.id or not M.ids.has(id): continue
		var i: int = _krav[id]
		if P.seen[i]:
			antall[i] = antall.get(i, 0) + 1
			if antall[i] > 1 or M.res_at[i]: ut[i] = true
			continue
		var q: Vector2i = M.pos(i)
		for y in range(maxi(0, q.y - 2), mini(M.H, q.y + 3)):
			for x in range(maxi(0, q.x - 2), mini(M.W, q.x + 3)): ut[y * M.W + x] = true
	return ut

## Veien ut for en tropp som ikke har noe å gjøre i nærheten
func _utover(u: Enhet) -> PackedInt32Array:
	var tatt := _tatt(u)
	var q: PackedInt32Array = M.flood(u, func(i: int) -> bool: return not (tatt.has(i) and not enemy_city_at(i)) and (not P.seen[i] or free_res(i) or _mål(u, i)), 45)
	if not q and tatt: q = M.flood(u, func(i: int) -> bool: return not P.seen[i] or free_res(i) or _mål(u, i), 45)
	if q: _krav[u.id] = q[-1]
	return q

func enemy_city_at(i: int) -> bool:
	return M.city[i] != null and enemy_city(M.city[i])

## Skadde tropper trekker seg tilbake til en egen by i nærheten og blir der til de er hele. Returnerer true når enheten er opptatt med det.
func _pleie(u: Enhet) -> bool:
	if u.hp * 2 > M.max_hp(u): return false
	if own_city(here(u)):
		M.fortify(u)
		return true
	if not M.flood(u, own_city, 5): return false
	walk(u, func() -> PackedInt32Array: return PackedInt32Array() if own_city(here(u)) else M.flood(u, own_city, 8))
	return true

## Er en by for godt forsvart, samles troppene et par felt unna til de er mange nok
func _samles(u: Enhet) -> bool:
	var k0 := comp_of(u)
	var mål: Array = M.cities.filter(func(c: By) -> bool: return enemy_city(c) and comp_of(c) == k0)
	if not mål: return false
	var post := func(i: int) -> bool:
		if not M.ter[i] or M.ter[i] == M.MYR or M.city[i] and not own_city(i): return false
		var q: Vector2i = M.pos(i)
		var nær := false
		for c: By in mål:
			var d: int = M.dist(c, q)
			if d < 2: return false
			if d <= 3: nær = true
		return nær
	if not post.call(here(u)):
		if not M.flood(u, post, 40): return false
		walk(u, func() -> PackedInt32Array: return PackedInt32Array() if post.call(here(u)) else M.flood(u, post, 40))
	if alive(u) and post.call(here(u)): M.fortify(u)
	return true

## Målene artilleri og missiler har, det mest lønnsomme først
func _skuddmål(u: Enhet) -> Array:
	var l: Array = M.targets(u)
	return M.sortert(l, func(t: Dictionary) -> float: return -(t.kill + 0.15) * _verdi(t.i)) if skarp else l


# ---------- Forskning og produksjon ----------
func _forskning() -> void:
	if P.goal: return
	var o: Array = M.open(p)
	if skarp:
		for t in ØNSKER_SKARP:
			if o.has(t) and M.rnd() < 0.85:
				P.goal = t
				return
	for k in ØNSKER.size():
		if o.has(ØNSKER[k]) and (M.rnd() < 0.7 or k == ØNSKER.size() - 1):
			P.goal = ØNSKER[k]
			return
	if o: P.goal = o[0]

func _pick(c: By, t: String) -> String:
	return t if M.TYPES.has(t) and M.can_build(c, t) else ""


## Om byen kan bli angrepet uten forvarsel: et annet rike er funnet, og byen ligger ved kysten eller på samme øy som det
func _utsatt(c: By) -> bool:
	if danger(c): return true
	if not _nok: return false
	if c.coastal: return true
	return M.cities.any(func(k: By) -> bool: return enemy_city(k) and comp_of(k) == comp_of(c))

## Det en by bygger for å styrke seg selv, når den er trygg og har tropper nok i nærheten. Tom når den heller bør bygge enheter.
func _utbygging(c: By, local: int, front: bool) -> String:
	if danger(c) or local < 2: return ""
	var n := cities.size()
	var kaserner := cities.filter(func(k: By) -> bool: return k.bar > 0).size() + num("barracks")
	if n >= 4 and c.size >= 2 and kaserner < (n / 3.0 if front else n / 5.0) and M.can_build(c, "barracks") and M.rnd() < 0.5: return "barracks"
	if c.ind < (2 if c.size < 3 else 3) and num("industry") <= n / 2.5 and M.rnd() < 0.5: return "industry"
	return ""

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
		if M.stuck(c): M.set_prod(c, "army") # mistet forsyningen underveis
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
		if skarp and _utsatt(c) and not armies_in(c):
			M.set_prod(c, "army")
			count.army = num("army") + 1
			continue
		if skarp and front and local >= 5 and (not danger(c) or armies_in(c) > 0) and M.has(p, "jernart") and M.rnd() < 0.4:
			if num("railgun") < 1 + n / 8 and _pick(c, "railgun") and _bane_til_front(c):
				M.set_prod(c, "railgun")
				count.railgun = num("railgun") + 1
				continue
			if _frontbane(c): continue
		if skarp and local >= 4 and M.era(p) >= 4 and M.faser:
			var atom := _atomalder(c)
			if atom == "stasjon": continue
			if atom:
				M.set_prod(c, atom)
				count[atom] = num(atom) + 1
				continue
		var fly := _krigsfly(c, local) if luft and not danger(c) else ""
		if fly:
			M.set_prod(c, fly)
			count[fly] = num(fly) + 1
			continue
		if skarp and (front or work) and local < 14: # tropper går foran alt annet så lenge det er noe å ta på øya
			var hva := "army"
			if local >= 3 and num("tank") < local * 0.6: hva = "tank"
			elif front and num("artillery") + num("rocket") < local / 4.0: hva = _kanon(c)
			if front and local >= 5 and num("pioneer") < 1 + n / 10 and not danger(c) and _pick(c, "pioneer") and M.rnd() < 0.2: hva = "pioneer"
			if front and local >= 5 and num("spy") < 1 + n / 12 and not danger(c) and _pick(c, "spy") and M.rnd() < 0.3: hva = "spy"
			M.set_prod(c, hva)
			count[hva] = num(hva) + 1
			continue
		var utbygging := _utbygging(c, local, front) if skarp else ""
		if danger(c) and armies_in(c) < 2: want = "army"
		elif utbygging: want = utbygging
		elif danger(c) and M.can_build(c, "wall") and num("wall") <= n / 5.0 and M.rnd() < 0.3: want = "wall"
		elif front and local >= 3 and num("artillery") + num("rocket") < local / (2.0 if walled else 4.0): want = _kanon(c)
		elif not danger(c) and local >= 4 and M.can_build(c, "barracks") and num("barracks") + cities.filter(func(k: By) -> bool: return k.bar > 0).size() <= n / 5.0 and M.rnd() < 0.25: want = "barracks"
		elif front and local >= 5 and M.can_build(c, "general") and num("general") < 1 + n / 10.0 and M.rnd() < 0.3: want = "general"
		elif skarp and front and local >= 4 and num("spy") < 1 + n / 12 and _pick(c, "spy") and M.rnd() < 0.3: want = "spy"
		elif skarp and front and local >= 4 and num("pioneer") < 1 + n / 10 and _pick(c, "pioneer") and M.rnd() < 0.2: want = "pioneer"
		elif skarp and _nok and c.coastal and num("minelayer") < 1 + ports / 8 and _pick(c, "minelayer") and M.rnd() < 0.15: want = "minelayer"
		elif not danger(c) and local >= 3 and M.can_build(c, "industry") and num("industry") <= n / 4.0 and M.rnd() < 0.4: want = "industry"
		elif work and local < 3 + mini(12, n): want = "army"
		elif c.coastal:
			var r: float = M.rnd()
			if num("transport") < 1 + ports / 3: want = "transport"
			elif local < 7 and r < 0.6: want = "army"
			elif r < 0.68 and num("patrol") < 1: want = "patrol"
			elif r < 0.8:
				want = _pick(c, "cruiser") if num("cruiser") < 1 + num("battleship") else ""
				if not want: want = _pick(c, "battleship")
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

## Rakettbatterier så lenge de er færre enn artilleriet, som fortsatt trengs mot forsvarsverk
func _kanon(c: By) -> String:
	if skarp and num("railgun") < 1 + cities.size() / 8 and _pick(c, "railgun") and _bane_til_front(c): return "railgun"
	return "rocket" if skarp and num("rocket") < num("artillery") and _pick(c, "rocket") else "artillery"

## Om jernbanen fra byen når fram til en rute der jernbaneartilleri har en fiendtlig by innen skuddhold
func _bane_til_front(c: By) -> bool:
	var u := Enhet.new()
	u.id = -1; u.o = p; u.t = "railgun"; u.T = M.TYPES.railgun; u.x = c.x; u.y = c.y
	var post := func(i: int) -> bool: return _på_bane(i) and M.cities.any(func(k: By) -> bool: return enemy_city(k) and M.dist(k, M.pos(i)) <= u.T.gun)
	return post.call(here(u)) or not M.flood(u, post, 30).is_empty()

func _på_bane(i: int) -> bool:
	return own_city(i) or M.rail_known(p, i)

## Bombefly når en fiendtlig by er innen rekkevidde, og jagerfly til å avskjære når fienden har fly
func _krigsfly(c: By, local: int) -> String:
	if local < 4 or M.rnd() >= 0.35: return ""
	var n := cities.size()
	if _fly_i_sikte() and num("fighter") + num("jet") < 1 + n / 6:
		var jager := _pick(c, "jet")
		if not jager: jager = _pick(c, "fighter")
		if jager: return jager
	if num("bomber") + num("strike") < 1 + n / 6 and M.cities.any(func(k: By) -> bool: return enemy_city(k) and M.dist(k, c) <= 16):
		var bombe := _pick(c, "strike")
		return bombe if bombe else _pick(c, "bomber")
	return ""

func _fly_i_sikte() -> bool:
	return cities.any(func(c: By) -> bool: return c.dmg > 0) or foes().any(func(v: Enhet) -> bool: return v.T.dom == Enhetstype.AIR)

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
	elif skarp and c.coastal and num("coastal") < ports / 3.0 and _pick(c, "coastal") and M.rnd() < (0.25 if foes().any(func(v: Enhet) -> bool: return v.T.dom == Enhetstype.SEA) else 0.05): t = "coastal"
	elif num("radar") < n / 5.0 and M.rnd() < 0.1: t = "radar"
	elif M.can_build(c, "airfield") and num("fighter") + num("bomber") + num("torpedo") + num("recon") + num("jet") + num("strike") > 1 + 3 * num("airfield") and M.rnd() < 0.25: t = "airfield"
	elif festninger and c.ind > 0 and M.rnd() < 0.08: # få og dyre: ny ved fronten, eller et nivå til på en som står
		var gamle := mine("fortress").filter(func(f: Enhet) -> bool: return M.site_ok(c, here(f), "fortress"))
		if gamle and num("fortress") <= n / 6.0: return M.start_site(c, "fortress", here(gamle[0]))
		if num("fortress") < n / 6.0 and M.cities.any(func(k: By) -> bool: return enemy_city(k) and comp_of(k) == comp_of(c)): t = "fortress"
	return _plasser(c, t) if t else false

## Setter ut en stasjon på den beste av noen tilfeldige ruter rundt byen: siloer langt fra fienden, missilforsvar tett på byen og de andre framskutt
func _plasser(c: By, t: String) -> bool:
	var spots := []
	var far := 2 if t in ["sam", "coastal", "abm"] else 4 if t == "fortress" else 6
	for k in 20:
		var x: int = c.x + M.ri(far * 2 + 1) - far
		var y: int = c.y + M.ri(far * 2 + 1) - far
		if M.inside(x, y) and M.site_ok(c, M.idx(x, y)) and not M.at(M.idx(x, y)) and (t != "coastal" or Array(M.neigh(M.idx(x, y))).any(func(j: int) -> bool: return not M.ter[j])): spots.append(Vector2i(x, y))
	if not spots: return false
	var goals: Array = M.sortert(M.cities.filter(enemy_city), func(k: By) -> int: return M.dist(k, c))
	spots = M.sortert(spots, func(s: Vector2i) -> int: return (-M.dist(s, goals[0]) if t == "silo" else M.dist(s, goals[0])) if goals else -M.dist(s, c))
	if not M.start_site(c, t, M.idx(spots[0].x, spots[0].y)): return false
	count[t] = num(t) + 1
	return true

## Det byen bør bygge av atomvåpen, forsvar mot dem og satellitter. "stasjon" når en stasjon er påbegynt, tom når den heller bør bygge noe annet.
func _atomalder(c: By) -> String:
	if danger(c) and armies_in(c) < 2: return ""
	var n := cities.size()
	if _pick(c, "silo") and num("silo") < 1 + n / 12 and M.rnd() < 0.5 and _plasser(c, "silo"): return "stasjon"
	var vernet := mine("abm").any(func(v: Enhet) -> bool: return M.dist(v, c) <= M.ABM.range)
	if not vernet and c.size >= 3 and _pick(c, "abm") and num("abm") < 1 + n / 6 and M.rnd() < 0.3 and _plasser(c, "abm"): return "stasjon"
	if not P.sats and num("satellite") < 1 and M.can_build(c, "satellite") and M.rnd() < 0.4: return "satellite"
	if c.coastal and num("nsub") < 1 + ports / 8 and _pick(c, "nsub") and M.rnd() < 0.3: return "nsub"
	return ""

## Enheter som står der et fiendtlig atommissil skal treffe, går så langt unna de kan
func _evakuer() -> void:
	for f: Dictionary in M.flights:
		var q: Vector2i = M.pos(f.i)
		var trygg := func(i: int) -> bool: return M.dist(M.pos(i), q) > M.NUKE.radius and not enemy_at(i) and not foreign(i)
		for u in mine():
			if u.on or u.T.fixed or u.T.dom == Enhetstype.AIR or M.dist(u, q) > M.NUKE.radius: continue
			walk(u, func() -> PackedInt32Array: return PackedInt32Array() if trygg.call(here(u)) else M.flood(u, trygg, 8))
			if alive(u) and trygg.call(here(u)): u.mv = 0 # blir der til det har smelt

## Skyter mot den mest verdifulle fiendtlige byen som ikke ligger tett på egne styrker
func _atommissiler() -> void:
	for u in mine("silo"):
		var best := -1
		var verdi := 90.0
		for c: By in M.cities:
			var i: int = M.idx(c.x, c.y)
			if not enemy_city(c) or not P.seen[i] or M.flights.any(func(f: Dictionary) -> bool: return M.dist(M.pos(f.i), c) <= 2): continue
			var b: Dictionary = M.blast(i, p)
			if b.egne: continue
			var v: float = 30.0 * c.size + b.fiender.reduce(func(n: float, w: Enhet) -> float: return n + w.T.cost * 0.7, 0.0)
			if foes().any(func(w: Enhet) -> bool: return w.t == "abm" and M.dist(w, c) <= M.ABM.range): v *= 0.35
			if troops().any(func(w: Enhet) -> bool: return not w.on and M.dist(w, c) <= 4): v *= 1.3 # kan følges opp
			if v > verdi:
				verdi = v
				best = i
		if best >= 0: M.launch(u, best)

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


## Jernbane fra byen til en rute der jernbaneartilleri når en fiendtlig by. Bare når byen er nærmest, og riket har jern til det.
func _frontbane(c: By) -> bool:
	if num("railgun") > cities.size() / 8 or M.lacking(p, "railgun", c) or _bane_til_front(c) and _pick(c, "railgun"): return false
	if cities.any(func(k: By) -> bool: return k.road and k.prod == "rail"): return false
	var mål: Array = M.sortert(M.cities.filter(func(k: By) -> bool: return enemy_city(k) and comp_of(k) == comp_of(c) and M.dist(k, c) <= 14), func(k: By) -> int: return M.dist(k, c))
	if not mål: return false
	var plan = M.road_planner(c, "rail")
	var best := {}
	for y in range(maxi(0, c.y - 9), mini(M.H, c.y + 10)):
		for x in range(maxi(0, c.x - 9), mini(M.W, c.x + 10)):
			var d: int = M.dist(mål[0], Vector2i(x, y))
			var i: int = M.idx(x, y)
			if d < 4 or d > M.TYPES.railgun.gun or not M.walkable(i) or M.city[i] or enemy_at(i): continue
			var q: Dictionary = plan.find(i)
			if q and q.tiles and q.cost <= 120 and (not best or q.cost < best.cost): best = q
	return not best.is_empty() and M.start_road(c, best.tiles, "rail")


# ---------- Land ----------
## Skyt først, så troppene møter svekkede forsvarere. Forsvarsverk tas når garnisonen er vanskelig å slå ut.
func _fire(u: Enhet) -> bool:
	var t := _skuddmål(u)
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

func _missiler() -> void:
	for u: Enhet in M.units.filter(func(v: Enhet) -> bool: return v.o == p and v.T.missile > 0):
		var t := _skuddmål(u)
		if t: M.shoot(u, t[0].i)

func _artilleri() -> void:
	for u: Enhet in mine().filter(func(v: Enhet) -> bool: return v.T.gun > 0):
		if u.on or _fire(u): continue
		var reach: int = M.gun_range(u)
		var marks := []
		marks.append_array(M.cities.filter(enemy_city))
		marks.append_array(foes().filter(func(v: Enhet) -> bool: return v.T.dom == Enhetstype.LAND))
		var post := func(i: int) -> bool:
			if not M.ter[i] or enemy_at(i) or foreign(i) or u.T.track and not _på_bane(i): return false
			var q: Vector2i = M.pos(i)
			for m in marks:
				if M.dist(m, q) <= reach: return true
			return false
		if post.call(here(u)): continue
		if M.flood(u, post, 30):
			walk(u, func() -> PackedInt32Array: return PackedInt32Array() if post.call(here(u)) else M.flood(u, post, 30))
			continue
		if not u.T.track: _hitch(u) # ingen mål på øya

func _army_path(u: Enhet) -> PackedInt32Array:
	var mål := func(i: int) -> bool: return foreign(i) or (enemy_at(i) and good(u, i, 0.35))
	var q: PackedInt32Array
	if skarp:
		var tatt := _tatt(u)
		if _mangler: # jern og olje går foran det meste når riket mangler det
			q = M.flood(u, func(i: int) -> bool: return free_res(i) and M.res_at[i].k in _mangler and not tatt.has(i) and not enemy_at(i), 12)
			if q:
				_krav[u.id] = q[-1]
				return q
		q = M.flood(u, func(i: int) -> bool: return _mål(u, i) and (not tatt.has(i) or enemy_city_at(i)), 10)
		if q: _krav[u.id] = q[-1]
	else: q = M.flood(u, mål, 10)
	if q: return q
	q = M.flood(u, func(i: int) -> bool: return own_city(i) and not armies_in(M.city[i]) and (_utsatt(M.city[i]) if skarp else danger(M.city[i])), 8)
	if q: return q
	if skarp: return _utover(u)
	return M.flood(u, func(i: int) -> bool: return not P.seen[i] or foreign(i) or free_res(i), 45)

func _tropper() -> void:
	var alle := troops()
	if skarp: alle.assign(M.sortert(alle, func(u: Enhet) -> float: return -u.hp * (1 + 4 * M.power(u)))) # de sterkeste først
	for u in alle:
		if u.on or not alive(u): continue
		var c: By = M.city[here(u)]
		if c and armies_in(c) == 1 and (_utsatt(c) if skarp else danger(c)):
			var near: PackedInt32Array = M.flood(u, func(i: int) -> bool: return enemy_at(i) and good(u, i, 0.6 if skarp else 0.5), 2)
			if near.size() == 1: M.go(u, near[0])
			else: M.fortify(u)
			continue
		if skarp and _pleie(u): continue
		if walk(u, _army_path.bind(u)) or not alive(u): continue
		if skarp and _samles(u): continue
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


## Infiltratører saboterer installasjoner de kjenner til, tar fiendtlige infiltratører, og speider ellers der det er ukjent eller ved fiendens byer
func _infiltratører() -> void:
	for u in mine("spy"):
		if u.on: continue
		var post := func(i: int) -> bool: # naboruten til en fiendtlig installasjon
			if enemy_at(i) or not M.walkable(i): return false
			var q: Vector2i = M.pos(i)
			return foes().any(func(v: Enhet) -> bool: return v.T.fixed and M.dist(v, q) == 1)
		var mål: Array = M.cities.filter(func(c: By) -> bool: return enemy_city(c) and comp_of(c) == comp_of(u))
		var by: By = mål[(M.turn / 12 + u.id) % mål.size()] if mål else null # på runde mellom byene, så den finner installasjonene rundt dem
		var vakt := func(i: int) -> bool:
			return by != null and M.walkable(i) and not enemy_at(i) and not foreign(i) and M.dist(by, M.pos(i)) == M.SPY.near + 1
		for k in 6:
			if not alive(u) or u.mv <= 0: break
			var l: Array = M.sabotages(u)
			if l:
				l = M.sortert(l, func(t: Dictionary) -> int: return -t.foe.T.cost)
				M.sabotage(u, l[0].i)
				break
			var path: PackedInt32Array = M.flood(u, func(i: int) -> bool: return enemy_at(i) and good(u, i, 0.5), 3)
			if not path and not post.call(here(u)): path = M.flood(u, post, 80)
			if not path: path = M.flood(u, unseen, 6 if by else 25)
			if not path and not vakt.call(here(u)): path = M.flood(u, vakt, 80)
			if not path or not M.go(u, path[0]).ok: break
		if alive(u) and u.mv >= M.max_mv(u) and not vakt.call(here(u)): _hitch(u) # ingenting å gjøre på øya


## Pionerer og minefartøy rydder kjente miner i nærheten, og legger ellers miner rundt utsatte byer, på siden som vender mot fienden
func _minører() -> void:
	var alle := mine().filter(func(v: Enhet) -> bool: return v.T.mines > 0 and not v.on)
	if not alle: return
	var fiender: Array = M.cities.filter(enemy_city)
	var utsatte := cities.filter(func(c: By) -> bool: return c.owner == p and _utsatt(c))
	for u: Enhet in alle:
		var sjø: bool = u.T.dom == Enhetstype.SEA
		var egne := func(c: By) -> int: return M.mines.keys().filter(func(i: int) -> bool: return M.mines[i].o == p and (M.ter[i] == M.HAV) == sjø and M.dist(c, M.pos(i)) <= 2).size()
		var byer := utsatte.filter(func(c: By) -> bool: return (c.coastal or not sjø) and egne.call(c) < 3)
		var nær_mine := func(i: int) -> bool: # herfra kan den rydde
			return (M.ter[i] == M.HAV) == sjø and not enemy_at(i) and not foreign(i) and not M.mines.has(i) and Array(M.nabo[i]).any(func(j: int) -> bool: return M.mine_known(p, j) and M.mines[j].o != p and (M.ter[j] == M.HAV) == sjø)
		var plass := func(i: int) -> bool:
			if M.city[i] or (M.ter[i] == M.HAV) != sjø or enemy_at(i) or not sjø and not M.walkable(i) or M.mine_known(p, i): return false
			var q: Vector2i = M.pos(i)
			for c: By in byer:
				if M.dist(c, q) > 2: continue
				if sjø or not fiender: return true
				var k: By = M.sortert(fiender, func(f: By) -> int: return M.dist(f, c))[0]
				return M.dist(k, q) < M.dist(k, c)
			return false
		var mål := own_port if sjø else own_city
		for k in 8:
			if not alive(u) or u.mv <= 0: break
			var l: Array = M.sweeps(u)
			if l:
				M.sweep(u, l[0])
				break
			if u.sh > 0 and plass.call(here(u)):
				M.lay(u)
				break
			var path: PackedInt32Array = M.flood(u, nær_mine, 10) if M.mines else PackedInt32Array()
			if not path and u.sh > 0 and byer: path = M.flood(u, plass, 30)
			if not path and not mål.call(here(u)): path = M.flood(u, mål, 60)
			if not path or not M.go(u, path[0]).ok: break


# ---------- Luft ----------
func _jagerfly() -> void:
	for u: Enhet in mine().filter(func(v: Enhet) -> bool: return v.T.guard > 0):
		for k in 14:
			if not alive(u) or u.mv <= 0: break
			var h: Dictionary = M.home(u)
			if not h.spot: break
			var reach := floori((u.fuel + 1 - h.d) / 2.0)
			var path := PackedInt32Array()
			if reach > 1 and u.fuel > h.d + 1:
				path = M.flood(u, func(i: int) -> bool: return enemy_at(i) and good(u, i, 0.42), reach)
				if not path: path = M.flood(u, unseen, reach)
			if not path: path = _ny_base(u)
			if not path and h.d: path = M.path_to(u, h.spot.x, h.spot.y)
			if not path or not M.go(u, path[0]).ok: break
		if skarp and alive(u) and M.can_guard(u): M.guard(u) # står klart til å avskjære når det er hjemme

## Veien til en by nærmere fienden, når flyet ikke har noe å gjøre der det er. Tom når det alt står riktig.
func _ny_base(u: Enhet) -> PackedInt32Array:
	if not luft: return PackedInt32Array()
	var mål: Array = M.cities.filter(enemy_city)
	if not mål: return PackedInt32Array()
	var front := func(c) -> int: return mål.map(func(k: By) -> int: return M.dist(k, c)).min()
	var best: By = null
	var d: int = front.call(u)
	if M.city[here(u)] or u.on: d -= 2 # en base i nærheten er god nok
	for c in cities:
		if M.dist(c, u) < u.fuel and c.owner == p and front.call(c) < d and (armies_in(c) > 0 or not danger(c)):
			best = c
			d = front.call(c)
	return M.path_to(u, best.x, best.y) if best else PackedInt32Array()

func _bombefly() -> void:
	for u: Enhet in mine().filter(func(v: Enhet) -> bool: return v.T.bomb):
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
			if not path: path = _ny_base(u)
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
	for u: Enhet in M.units.filter(func(v: Enhet) -> bool: return v.o == p and v.T.dom == Enhetstype.SEA and v.t != "transport" and not v.T.mines):
		if not alive(u): continue
		if skarp: # skip er sårbare i havn når fienden kommer over land
			var trygg := func(i: int) -> bool: return own_city(i) and not _truet(i)
			if u.hp < u.T.hp / 2.0 and M.flood(u, trygg):
				if not trygg.call(here(u)): walk(u, func() -> PackedInt32Array: return PackedInt32Array() if trygg.call(here(u)) else M.flood(u, trygg))
				continue
			if walk(u, _skipsvei.bind(u)) or not alive(u) or not M.city[here(u)] or not _truet(here(u)): continue
			var ut: PackedInt32Array = M.flood(u, func(i: int) -> bool: return M.ter[i] == M.HAV, 2)
			if ut: M.go(u, ut[0])
			continue
		if u.hp < u.T.hp / 2.0:
			if not own_city(here(u)): walk(u, func() -> PackedInt32Array: return PackedInt32Array() if own_city(here(u)) else M.flood(u, own_city))
			continue
		walk(u, _skipsvei.bind(u))

## Om fienden har landenheter tett på ruten
func _truet(i: int) -> bool:
	var q: Vector2i = M.pos(i)
	return foes().any(func(v: Enhet) -> bool: return v.T.dom == Enhetstype.LAND and not v.T.fixed and M.dist(v, q) <= 3)

func _skipsvei(u: Enhet) -> PackedInt32Array:
	var q: PackedInt32Array = M.flood(u, func(i: int) -> bool: return enemy_at(i) and (_lønner(u, i) if skarp else good(u, i, 0.5)), 14)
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
	return own_city(i) and armies_in(M.city[i]) > (1 if skarp and _utsatt(M.city[i]) else 0)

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
		var path: PackedInt32Array = M.flood(u, func(i: int) -> bool: return _mål(u, i) if skarp else foreign(i) or (enemy_at(i) and good(u, i, 0.4)), 16)
		if skarp and not path and _beach(M.idx(ship.x, ship.y)): path = M.flood(u, func(i: int) -> bool: return M.walkable(i) and M.ter[i] != M.MYR and not foreign(i) and not enemy_at(i), 1)
		if not path: path = M.flood(u, func(i: int) -> bool: return M.ter[i] > 0 and free_res(i), 6)
		if path: M.go(u, path[0])
	for u: Enhet in mine("artillery") + mine("rocket") + mine("general") + mine("spy"):
		if not alive(u) or not u.on or not M.by_id(u.on).sail or not _beach(here(u)): continue
		var path: PackedInt32Array = M.flood(u, func(i: int) -> bool: return M.ter[i] > 0 and not foreign(i) and not enemy_at(i), 1)
		if path: M.go(u, path[0])
