extends Node
## Kontrollerer reglene i oppstilte situasjoner og spiller partier der bare datamotstandere deltar.
## godot --headless --path . res://test/regler.tscn -- [første frø] [siste frø] [kart] [runder]

var M := Motor
var feil := {}
var antall := 0

func ok(navn: String, v: bool) -> void:
	antall += 1
	if not v: feil[navn] = true

func nær(a: float, b: float, slingring := 1e-9) -> bool:
	return absf(a - b) <= slingring

func rydd(l: Array) -> void:
	for u: Enhet in l.duplicate():
		if M.by_id(u.id): M.kill(u)

func runde() -> void:
	M.pass_turn()
	while M.cur != 0: M.pass_turn()

func flat(p: Vector2i) -> bool:
	return M.inside(p.x, p.y) and M.ter[M.idx(p.x, p.y)] == M.SLETTE and not M.city_at(M.idx(p.x, p.y)) and not M.at(M.idx(p.x, p.y))

func rundt(c: By, r := 1) -> Vector2i: ## ledig slette ved en by
	for y in range(-r, r + 1):
		for x in range(-r, r + 1):
			if flat(Vector2i(c.x + x, c.y + y)): return Vector2i(c.x + x, c.y + y)
	return Vector2i(-1, -1)

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	regler()
	print("Regler: %d kontroller, %s" % [antall, "FEIL " + ", ".join(feil.keys()) if feil else "alle i orden"])
	var galt := not feil.is_empty()
	for frø in range(int(a[0]) if a else 1, (int(a[1]) if a.size() > 1 else 3) + 1):
		galt = not parti(frø, a[2] if a.size() > 2 else "liten", int(a[3]) if a.size() > 3 else 200) or galt
	get_tree().quit(1 if galt else 0)


# ---------- Oppstilte situasjoner ----------
func regler() -> void:
	M.create({ size = "liten", rivals = 1, seed = 5 })
	var elver := M.river.duplicate()
	M.create({ size = "liten", rivals = 1, seed = 5, myr = false })
	var terreng := M.ter.duplicate()
	ok("kartet har elver, bare mellom landruter", Array(elver).any(func(v: int) -> bool: return v > 0) and range(elver.size()).all(func(i: int) -> bool: return (not elver[i] & 1 or (M.ter[i] and M.ter[i + 1])) and (not elver[i] & 2 or (M.ter[i] and M.ter[i + M.W]))))
	M.create({ size = "liten", rivals = 1, seed = 5 })
	ok("samme frø gir samme elver", M.river == elver)
	M.create({ size = "liten", rivals = 1, seed = 5, elver = false, myr = false })
	ok("elvene endrer ikke resten av kartet", M.ter == terreng)
	for frø in range(1, 5):
		M.create({ size = "middels", rivals = 1, seed = frø, myr = false })
		terreng = M.ter.duplicate()
		var høyder := M.high.duplicate()
		M.create({ size = "middels", rivals = 1, seed = frø })
		var myrer := range(M.ter.size()).filter(func(i: int) -> bool: return M.ter[i] == M.MYR)
		ok("kartet har passe mye myr", myrer.size() > 20 and myrer.size() < Array(terreng).filter(func(t: int) -> bool: return t > 0).size() * 0.08)
		ok("myr endrer ikke resten av kartet", M.high == høyder and range(M.ter.size()).all(func(i: int) -> bool: return M.ter[i] == terreng[i] or (M.ter[i] == M.MYR and terreng[i] in [M.SLETTE, M.SKOG])))
		ok("myr ligger ikke inntil byer eller på forekomster", myrer.all(func(i: int) -> bool: return not M.res_at[i] and not M.city[i] and not Array(M.nabo[i]).any(func(j: int) -> bool: return M.city[j] != null)))
	for grad: String in M.DIFF:
		M.create({ size = "liten", rivals = 1, seed = 5, diff = grad })
		ok("startstyrke på " + grad, M.units.filter(func(u: Enhet) -> bool: return u.o == 0).size() == 2 and M.units.filter(func(u: Enhet) -> bool: return u.o == 1).size() == (5 if grad == "brutal" else 2))
		ok("forskning på " + grad, M.science(0) == 1 and M.science(1) == (2 if grad == "brutal" else 1))
		var hs: Array = [0, 1].map(func(o: int) -> float: return M.output(M.cities.filter(func(q: By) -> bool: return q.owner == o)[0], "army"))
		ok("produksjon på " + grad, nær(hs[1] / hs[0], M.DIFF[grad]))
	var fordeling := [0, 0, 0, 0]
	for frø in range(1, 9):
		M.create({ size = ["liten", "middels", "stor"][frø % 3], rivals = 1, seed = frø, elver = false })
		for v in M.high: fordeling[v] += 1
		ok("bare fjell har høyde", range(M.ter.size()).all(func(i: int) -> bool: return (M.high[i] > 0) == (M.ter[i] == M.FJELL)))
		ok("høye topper står ikke ved kysten og har ingen forekomster", range(M.ter.size()).all(func(i: int) -> bool: return M.high[i] < M.PEAK or (not M.res_at[i] and Array(M.nabo[i]).all(func(j: int) -> bool: return M.ter[j] > 0))))
		# Alt som kan passeres på en landmasse, skal fortsatt henge sammen
		var sett := {}
		var masser := {}
		for i in M.ter.size():
			if not M.walkable(i) or sett.has(i): continue
			masser[M.comp[i]] = masser.get(M.comp[i], 0) + 1
			var q := [i]
			sett[i] = true
			while q:
				for j in M.nabo[q.pop_back()]:
					if M.walkable(j) and not sett.has(j):
						sett[j] = true
						q.append(j)
		ok("toppene stenger ikke av land", masser.values().all(func(n: int) -> bool: return n == 1))
	print("Fjell etter høyde: ", fordeling.slice(1))
	ok("alle høydene finnes", fordeling.min() > 0)
	M.create({ size = "liten", rivals = 1, seed = 5, elver = false })
	for P in M.players: P.human = false
	var jeg := M.players[0]
	jeg.seen.fill(1)
	var r := Vector2i(-1, -1)
	for i in M.ter.size():
		if range(5).all(func(k: int) -> bool: return flat(M.pos(i) + Vector2i(k, 0))):
			r = M.pos(i)
			break
	var p := func(k: int) -> Vector2i: return r + Vector2i(k, 0)
	var I := func(k: int) -> int: return M.idx(r.x + k, r.y)

	# Befesting
	var a := M.spawn(0, "army", p.call(0))
	var g := M.spawn(0, "artillery", p.call(1))
	var f := M.spawn(1, "army", p.call(3))
	var før := M.hit_chance(f, a, I.call(0))
	M.fortify(a)
	ok("ikke befestet med en gang", not a.dug)
	runde()
	ok("befestet etter én runde", a.dug and nær(før - M.hit_chance(f, a, I.call(0)), M.DUG))
	runde()
	ok("befesting varer", a.dug)
	M.step(a, r.x + 1, r.y)
	ok("befesting slutter ved flytting", not a.dug and not a.ord and a.x == r.x + 1)
	M.fortify(a)
	runde()
	ok("ikke klar etter delvis brukt runde", not a.dug)
	runde()
	ok("klar etter neste hele runde", a.dug)
	ok("artilleri kan ikke befestes", not M.fortify(g).ok)

	# Artilleri
	ok("når to felt", M.target(g, I.call(3)) != null)
	var f2 := M.spawn(1, "army", p.call(4))
	ok("når ikke tre felt", not M.target(g, I.call(4)))
	jeg.tech.rekk3 = 1
	ok("målet må være synlig", M.gun_range(g) == 3 and not M.target(g, I.call(4)))
	var s2 := M.spawn(0, "army", p.call(2))
	ok("når tre felt med forskning og speider", M.target(g, I.call(4)) != null)
	jeg.tech.rekk4 = 1
	ok("når fire felt med forskning", M.gun_range(g) == 4)
	ok("artilleri går ikke til angrep", not M.can_hit(g, f, I.call(3)))
	for k in 60:
		if not M.by_id(f.id): break
		g.mv = 1
		var xp := g.xp
		var s := M.shoot(g, I.call(3))
		ok("erfaring per skudd", g.xp - xp == (3 if s.won else 1))
		ok("artilleri tar aldri skade", g.hp == 1 and g.x == r.x + 1)
		ok("ett skudd per runde", not M.shoot(g, I.call(4)).ok)
	ok("målet slås ut", not M.by_id(f.id))

	# Rang og stabling
	for l: Array in [[4, 0], [5, 1], [10, 2], [20, 3]]:
		a.xp = l[0]
		ok("rang ved %d poeng" % l[0], M.level(a) == l[1])
	var b := M.spawn(0, "army", p.call(3))
	b.hp = 50
	M.step(b, r.x + 4, r.y)
	ok("seier gir tre poeng", b.xp == 3 and not M.by_id(f2.id))
	s2.mv = 2
	ok("tredje enhet avvises", not M.step(s2, r.x + 1, r.y).ok and s2.x == r.x + 2 and M.at(I.call(1)).size() == 2)
	ok("veivalg går utenom full rute", not M.path_to(s2, r.x, r.y).has(I.call(1)))
	var m1 := M.spawn(1, "army", p.call(4))
	var m2 := M.spawn(1, "army", p.call(4))
	var tapt := M.players[1].lost
	b.hp = 50
	b.mv = 2
	M.step(b, r.x + 4, r.y)
	ok("hele ruten går tapt", not M.by_id(m1.id) and not M.by_id(m2.id) and M.players[1].lost == tapt + 2 and b.x == r.x + 3)

	# Storming
	var mål: By
	for c in M.cities:
		if c.owner < 0 and not mål and rundt(c).x >= 0: mål = c
	var ved := rundt(mål)
	for k in 40:
		if mål.owner == 0: break
		var h := M.spawn(0, "army", ved)
		var vant: bool = M.step(h, mål.x, mål.y).won
		ok("bare vellykket storming overleves", (M.by_id(h.id) != null) == vant)
		if vant: ok("garnison med erfaring", h.x == mål.x and h.y == mål.y and h.xp == 3 and h.mv == 0)
	ok("byen ble inntatt", mål.owner == 0)

	# Industri og forsvarsverk
	var c: By = M.cities.filter(func(q: By) -> bool: return q.owner == 0)[0]
	c.size = 3
	for l: Array in [["industry", M.INDUSTRY.size()], ["wall", M.WALL.size()]]:
		M.set_prod(c, l[0])
		var trinn := []
		for k in 200:
			if c.prod != l[0]: break
			var n: int = c.ind if l[0] == "industry" else c.wall
			var o := M.output(c)
			runde()
			if (c.ind if l[0] == "industry" else c.wall) > n:
				trinn.append(n + 1)
				if l[0] == "industry": ok("industri øker produksjonen", M.output(c) > o)
		ok("%s bygges trinn for trinn" % l[0], trinn == range(1, l[1] + 1) and c.prod == "army" and not M.can_build(c, l[0]))
	c.wall = 0

	# Vei
	var plan := {}
	var legger = M.road_planner(c)
	for i in M.ter.size():
		if not M.ter[i]: ok("ikke vei på hav", not legger.find(i))
		elif not plan:
			var q: Dictionary = legger.find(i)
			if q and q.tiles.size() >= 4 and q.tiles.size() < 9: plan = q
	var sum := 0
	for i: int in plan.tiles: sum += M.ROAD[M.ter[i]]
	ok("prisen er summen av rutene", plan.cost == sum)
	M.start_road(c, plan.tiles)
	for k in 80:
		if c.prod == "road": runde()
	ok("veien blir ferdig", plan.tiles.all(func(i: int) -> bool: return M.road[i]) and c.prod == "army" and not c.road)
	var steg: Array = Array(plan.route).slice(0, 4)
	for i: int in steg: rydd(M.at(i))
	var ga := M.spawn(0, "army", c)
	ok("dobbel fart på vei", steg.all(func(i: int) -> bool: return M.go(ga, i).ok) and ga.mv == 0)
	rydd([ga])

	# Jernbane, først oppå veien som nettopp ble bygd
	var over_vei: Dictionary = M.road_planner(c, "rail").find(plan.route[-1])
	sum = 0
	for i: int in over_vei.tiles: sum += M.ROAD[M.ter[i]] * 3
	ok("jernbane koster tre ganger så mye som vei", over_vei.cost == sum and over_vei.tiles.size() >= 4)
	M.start_road(c, over_vei.tiles, "rail")
	ok("resten av jernbanen er hele prisen", M.cost(c) == sum and c.prod == "rail" and c.road.back == "army")
	c.work = 0
	runde()
	var lagret := JSON.stringify(M.til_ordbok())
	M.fra_ordbok(JSON.parse_string(lagret))
	c = M.cities.filter(func(k: By) -> bool: return k.id == c.id)[0]
	jeg = M.players[0]
	ok("jernbane under bygging overlever lagring", JSON.stringify(M.til_ordbok()) == lagret and c.prod == "rail")
	for k in 200:
		if c.prod == "rail": runde()
	ok("jernbanen blir ferdig", over_vei.tiles.all(func(i: int) -> bool: return M.rail[i] and M.road[i]) and c.prod == "army" and not c.road)
	ok("vei legges ikke der det går jernbane", not M.road_planner(c).find(plan.route[-1]).tiles)
	steg = Array(over_vei.route).slice(0, 4)
	for i: int in steg: rydd(M.at(i))
	ga = M.spawn(0, "army", c)
	ga.mv = 1
	ok("fire ruter per bevegelsespoeng på jernbane", steg.all(func(i: int) -> bool: return M.go(ga, i).ok) and ga.mv == 0)
	rydd([ga])
	ga = M.spawn(0, "army", c)
	var ende: Vector2i = M.pos(steg[3])
	ok("veivalget følger jernbanen", Array(M.path_to(ga, ende.x, ende.y)).all(func(i: int) -> bool: return M.rail[i] != 0))
	ga.mv = 0.25
	for i: int in steg: M.rail[i] = 0
	ok("et siste kvart poeng holder til ett steg på vei", M.go(ga, steg[0]).ok and ga.mv == 0)
	rydd([ga])
	var gammel: Dictionary = JSON.parse_string(lagret)
	gammel.erase("rail")
	M.fra_ordbok(gammel)
	ok("spill lagret før jernbanen kan åpnes", M.rail.size() == M.W * M.H and not Array(M.rail).any(func(v: int) -> bool: return v != 0))
	M.fra_ordbok(JSON.parse_string(lagret))
	c = M.cities.filter(func(k: By) -> bool: return k.id == c.id)[0]
	jeg = M.players[0]
	M.set_prod(c, "army")
	ok("jernbanen kan avbrytes", c.prod == "army" and not c.road)

	# Stasjoner
	var plasser := func() -> Array: return range(M.ter.size()).filter(func(i: int) -> bool: return M.site_ok(c, i) and not M.at(i))
	ok("SAM og bombefly krever forskning", not M.can_build(c, "sam") and not M.can_build(c, "bomber") and M.can_build(c, "radar"))
	for t in ["sam", "bombe", "fly"]: jeg.tech[t] = 1
	ok("forskning åpner", M.can_build(c, "sam") and M.can_build(c, "bomber") and M.can_build(c, "airfield"))
	ok("ikke stasjon i by", not M.site_ok(c, M.idx(c.x, c.y)))
	var der: int = plasser.call()[0]
	M.start_site(c, "radar", der)
	c.work = 1000
	runde()
	var radar := M.at(der).filter(func(u: Enhet) -> bool: return u.t == "radar")
	ok("radar settes ut og byen fortsetter", radar.size() == 1 and c.prod == "army" and not c.site)
	ok("radar står fast", not M.step(radar[0], radar[0].x + 1, radar[0].y).ok)

	# Et åpent felt på slette brukes til resten
	var L := Vector2i(-1, -1)
	for i in M.ter.size():
		if L.x < 0 and flat(M.pos(i)) and flat(M.pos(i) + Vector2i(1, 0)): L = M.pos(i)
	var N := L + Vector2i(1, 0)
	var LI := M.idx(L.x, L.y)
	var NI := M.idx(N.x, N.y)
	var sjanse := func(at: String, df: String) -> float:
		var A := M.spawn(0, at, L)
		var B := M.spawn(1, df, N)
		var o := M.odds(A, B, NI)
		rydd([A, B])
		return o
	for l: Array in [["bomber", "army"], ["fighter", "bomber"], ["tank", "army"]]:
		var vant := 0
		for k in 400:
			var A := M.spawn(0, l[0], L)
			var B := M.spawn(1, l[1], N)
			if M.step(A, N.x, N.y).won: vant += 1
			rydd([A, B])
		ok("vist vinnersjanse stemmer for %s mot %s" % l, nær(vant / 400.0, sjanse.call(l[0], l[1]), 0.09))
	ok("bombefly har halv risiko", nær(sjanse.call("bomber", "army"), 20 / 27.0, 0.001))
	ok("panser slår infanteri", sjanse.call("tank", "army") > 0.75 and sjanse.call("army", "tank") < 0.3)

	# Bombing og beskytning av by
	var by: By
	for q in M.cities:
		if q != c and not by and rundt(q).x >= 0: by = q
	ved = rundt(by)
	var bi := M.idx(by.x, by.y)
	rydd(M.at(bi))
	by.owner = 1
	M.index()
	M.players[1].tech.erase("fort")
	var bf := M.spawn(0, "bomber", ved)
	var ka := M.spawn(0, "artillery", ved)
	M.look(0)
	var forrige := 1.0
	for n in 4:
		by.wall = n
		var s := M.storm_chance(by, ka)
		ok("hvert nivå gjør stormingen vanskeligere", s < forrige)
		forrige = s
	for hva: String in M.PARTS:
		if hva == "fortress": continue # står ikke i byer, se lenger ned
		var felt: String = { industry = "ind", wall = "wall", barracks = "bar" }[hva]
		by.set(felt, 1 if hva == "barracks" else 3)
		for k in 80:
			if not by.get(felt): break
			bf.bombed = 0
			bf.mv = 8
			bf.fuel = 20
			var n: int = by.get(felt)
			var q := M.bomb_city(bf, bi, hva)
			ok("bombefly tar ett trinn " + hva, q.ok and by.get(felt) == n - int(q.won) and not M.bomb_city(bf, bi, hva).ok)
		ok("%s kan bombes bort" % hva, not by.get(felt) and not M.can_bomb(bf, bi, hva))
	ok("ingen mål uten forsvarsverk", not M.breaches(ka))
	by.wall = 2
	for k in 80:
		if not by.wall: break
		ka.mv = 1
		var n := by.wall
		var q := M.shoot_wall(ka, bi)
		ok("artilleri tar ett nivå", q.ok and by.wall == n - int(q.won) and not M.shoot_wall(ka, bi).ok)
	ok("artilleri kan ødelegge forsvarsverk", not by.wall)
	rydd([bf, ka])

	# SAM
	var sam := M.spawn(1, "sam", L)
	var tatt := 0
	for k in 300:
		sam.sh = 3
		sam.xp = 0
		var j := M.spawn(0, "fighter", N)
		for q in 5:
			if M.by_id(j.id): M.flak(j)
		if M.by_id(j.id):
			ok("SAM har tre skudd", sam.sh == 0)
			rydd([j])
		else: tatt += 1
	ok("SAM skyter ned omtrent halvparten", nær(tatt / 300.0, 0.5, 0.1))
	rydd([sam])

	# Flyplass
	var fp := M.spawn(0, "airfield", N)
	var fly := []
	for t in ["fighter", "bomber", "fighter", "bomber"]:
		var v := M.spawn(0, t, L)
		v.fuel = 5
		ok("fly lander og fyller", M.step(v, N.x, N.y).ok and v.on == fp.id and v.fuel == 20)
		fly.append(v)
	var femte := M.spawn(0, "bomber", L)
	var vakt := M.spawn(0, "army", N) # ruten er full, så flyet kan ikke stå ved siden av flyplassen heller
	ok("bare fire fly", not M.step(femte, N.x, N.y).ok and M.cargo(fp).size() == 4)
	rydd([femte, vakt])
	var tp := M.spawn(1, "tank", L)
	tp.hp = 90
	ok("flyene går tapt med flyplassen", M.step(tp, N.x, N.y).won and fly.all(func(v: Enhet) -> bool: return not M.by_id(v.id)))
	rydd([tp])

	# Kaserne og general
	var ny := func(t: String) -> Enhet:
		c.prod = "army"
		M.set_prod(c, t)
		c.work = 1000
		var alt := {}
		for u in M.units: alt[u.id] = 1
		M.begin_turn(0)
		for u in M.units:
			if not alt.has(u.id) and u.t == t: return u
		return null
	c.bar = 0
	ok("general krever kaserne", not M.can_build(c, "general"))
	var gml: Enhet = ny.call("army")
	c.bar = 1
	var n1: Enhet = ny.call("army")
	var n2: Enhet = ny.call("fighter")
	ok("kaserne gir nye landenheter én mer", gml.hp == 2 and n1.hp == 3 and M.max_hp(n1) == 3 and n2.hp == 2)
	var g0: Enhet = ny.call("general")
	ok("general rekrutteres", g0 != null and g0.hp == 2 and c.prod == "army")
	rydd([gml, n1, n2, g0])
	var gen := M.spawn(0, "general", L)
	a = M.spawn(0, "army", L)
	b = M.spawn(1, "army", N)
	ok("støtte i angrep og forsvar", nær(M.hit_chance(a, b, NI), 0.6) and nær(M.hit_chance(b, a, LI), 0.4))
	ok("general angriper ikke", not M.can_hit(gen, b, NI) and not M.step(gen, N.x, N.y).ok)
	a.hp = 99
	ok("general får tre poeng for seier", M.step(a, N.x, N.y).won and gen.xp == 3)
	var rekker := []
	for x in [0, 5, 10, 20]:
		gen.xp = x
		rekker.append(M.command(gen))
	ok("rekkevidden øker med graden", rekker == [2, 3, 4, 5] and M.title(gen) == "Feltmarskalk")
	rydd([gen, a])

	# Elv mellom L og N
	a = M.spawn(0, "army", L)
	b = M.spawn(1, "army", N)
	var kanon := M.spawn(0, "artillery", L)
	var uten := [M.hit_chance(a, b, NI), M.hit_chance(kanon, b, NI)]
	M.river[LI] = 1
	M.index_rivers()
	ok("elva ligger mellom rutene, begge veier", M.crosses(LI, NI) and M.crosses(NI, LI) and M.by_river[LI] and M.by_river[NI])
	ok("elv gir forsvareren fordel", nær(uten[0] - M.hit_chance(a, b, NI), M.RIVER_HIT))
	ok("skudd over elv påvirkes ikke", nær(uten[1], M.hit_chance(kanon, b, NI)))
	rydd([b, kanon])
	var full := M.max_mv(a)
	a.mv = 1
	M.step(a, N.x, N.y)
	ok("enheten skylder ett poeng når den ikke har nok til elva", a.mv == -1)
	runde()
	ok("det trekkes fra neste runde", a.mv == full - 1)
	runde()
	ok("men bare den ene", a.mv == full)
	rydd([a])
	var st := M.spawn(0, "tank", L)
	M.step(st, N.x, N.y)
	ok("elv koster to poeng på slette", st.mv == M.max_mv(st) - 2)
	rydd([st])
	for slag: String in ["road", "rail"]:
		M.pave(LI, 0, slag)
		M.pave(NI, 0, slag)
		a = M.spawn(0, "army", L)
		M.step(a, N.x, N.y)
		ok("bro gir vanlig fart: " + slag, a.mv == full - (M.ROAD_MV if slag == "road" else M.RAIL_MV))
		rydd([a])
	a = M.spawn(0, "army", L)
	b = M.spawn(1, "army", N)
	ok("forsvarsfordelen består ved bro", nær(uten[0] - M.hit_chance(a, b, NI), M.RIVER_HIT))
	rydd([a, b])
	M.road[LI] = 0; M.road[NI] = 0; M.rail[LI] = 0; M.rail[NI] = 0; M.river[LI] = 0
	M.index()
	var hj := -1 # skrå steg rundt et hjørne
	for i in M.ter.size():
		if hj < 0 and i % M.W < M.W - 1 and i / M.W < M.H - 1: hj = i
	M.river[hj] = 1
	ok("skrå steg rundt enden av elva er fritt", not M.crosses(hj, hj + M.W + 1))
	M.river[hj + M.W] = 1
	ok("skrå steg tvers over elva koster", M.crosses(hj, hj + M.W + 1) and M.crosses(hj + 1, hj + M.W))
	M.river[hj] = 0; M.river[hj + M.W] = 0
	M.index_rivers()

	# Festning
	var fi := -1
	for i in M.ter.size():
		if fi < 0 and M.site_ok(c, i, "fortress") and not M.at(i) and M.ter[i] == M.SLETTE and M.nabo[i].size() == 8: fi = i
	var sum_pris := 0
	for n in 3:
		ok("festning kan bygges og utvides", M.start_site(c, "fortress", fi))
		ok("prisen stiger for hvert nivå", M.cost(c) == M.FORTRESS[n])
		sum_pris += M.cost(c)
		c.work = 1000
		runde()
		ok("festningen får nivå %d" % (n + 1), M.at(fi).size() == 1 and M.fort_at(fi).lvl == n + 1 and c.prod == "army" and not c.site)
	ok("tre nivåer er dyrt", sum_pris == 330)
	ok("ikke mer enn tre nivåer", not M.start_site(c, "fortress", fi))
	var borg := M.fort_at(fi)
	var ang: int = M.nabo[fi].duplicate()[0]
	for j in M.nabo[fi]:
		if M.ter[j] and not M.city[j] and not M.at(j): ang = j
	a = M.spawn(1, "tank", M.pos(ang))
	b = M.spawn(0, "army", M.pos(fi))
	var vern := []
	for n in [1, 2, 3]:
		borg.lvl = n
		vern.append(M.hit_chance(a, b, fi))
	ok("vernet øker for hvert nivå og gjelder hele ruten", nær(vern[0] - vern[1], M.FORTRESS_HIT) and nær(vern[1] - vern[2], M.FORTRESS_HIT) and nær(vern[2], M.hit_chance(a, borg, fi) + M.power(borg) - M.power(b)))
	var rundtur := JSON.stringify(M.til_ordbok())
	ok("nivået lagres", '"lvl":3' in rundtur.replace(" ", ""))
	rydd([a])
	kanon = M.spawn(1, "artillery", M.pos(ang))
	M.look(1)
	ok("festningen er et mål for artilleri", M.breaches(kanon).any(func(t: Dictionary) -> bool: return t.i == fi and t.what == "fortress"))
	for k in 80:
		if borg.lvl == 1: break
		kanon.mv = 1
		var n := borg.lvl
		var q := M.shoot_wall(kanon, fi)
		ok("artilleri tar ett nivå av festningen", q.ok and borg.lvl == n - int(q.won))
	kanon.mv = 1
	ok("siste nivå må slås ut som en enhet", borg.lvl == 1 and not M.breach(kanon, fi) and M.target(kanon, fi) != null)
	rydd([kanon])
	borg.lvl = 2
	for k in 40:
		if borg.lvl == 1: break
		var bfly := M.spawn(1, "bomber", M.pos(ang))
		M.look(1)
		ok("festningen er et mål for bombefly", M.strikes(bfly).any(func(t: Dictionary) -> bool: return t.get("what") == "fortress"))
		M.bomb_city(bfly, fi, "fortress")
		rydd([bfly])
	ok("bombefly tar nivåer av festningen", borg.lvl == 1)
	rydd([b, borg])

	# Fjellhøyder på N
	var før_ter := M.ter[NI]
	M.ter[NI] = M.FJELL
	b = M.spawn(1, "army", N)
	a = M.spawn(0, "army", L)
	var vern_h := []
	for n in [1, 2]:
		M.high[NI] = n
		vern_h.append(M.hit_chance(a, b, NI))
	ok("høyde 2 verner bedre enn høyde 1", nær(vern_h[0] - vern_h[1], 0.08))
	rydd([a, b])
	for l: Array in [["army", 1, 0], ["army", 2, -1], ["tank", 1, 2], ["tank", 2, 1]]:
		M.high[NI] = l[1]
		a = M.spawn(0, l[0], L)
		a.mv = {"army": 2, "tank": 4}[l[0]]
		var hel: bool = a.mv == M.max_mv(a)
		M.step(a, N.x, N.y)
		ok("%s på høyde %d" % [l[0], l[1]], not hel or a.mv == l[2])
		rydd([a])
	for slag: String in ["road", "rail"]:
		M.pave(LI, 0, slag); M.pave(NI, 0, slag)
		a = M.spawn(0, "army", L)
		M.step(a, N.x, N.y)
		ok("vei gir vanlig fart over høyde 2", a.mv == full - (M.ROAD_MV if slag == "road" else M.RAIL_MV))
		rydd([a])
	M.road[LI] = 0; M.road[NI] = 0; M.rail[LI] = 0; M.rail[NI] = 0
	M.index()
	M.high[NI] = 3
	for t in ["army", "tank", "artillery", "general"]:
		a = M.spawn(0, t, L)
		ok("høyde 3 stenger for " + t, not M.step(a, N.x, N.y).ok and a.x == L.x and not M.path_to(a, N.x, N.y) and not M.passable(a, NI))
		rydd([a])
	a = M.spawn(0, "fighter", L)
	ok("fly passerer høyde 3", M.step(a, N.x, N.y).ok)
	rydd([a])
	ok("ingen stasjon eller vei på høyde 3", not M.site_ok(c, NI, "fortress") and not M.road_planner(c).find(NI))
	M.ter[NI] = før_ter
	M.high[NI] = 0

	# Kamprapport
	jeg.human = true
	M.battles.clear()
	M.cur = 1
	a = M.spawn(1, "army", L)
	b = M.spawn(0, "army", N)
	var vant: bool = M.step(a, N.x, N.y).won
	ok("angrep på spilleren rapporteres", M.battles.size() == 1 and M.battles[0].a == 1 and M.battles[0].d == 0 and M.battles[0].win == ("a" if vant else "d"))
	rydd([a, b])
	M.cur = 0
	jeg.human = false

	# Lagring
	var tekst := JSON.stringify(M.til_ordbok())
	M.fra_ordbok(JSON.parse_string(tekst))
	ok("lagring gir samme spill", JSON.stringify(M.til_ordbok()) == tekst)
	enheter_og_rapport()

## Fart, reparasjon, landingsplasser, general og kaserne, kamprapport og lasting
func enheter_og_rapport() -> void:
	M.create({ "size": "liten", "rivals": 1, "seed": 5, "elver": false, "høyder": false })
	for P in M.players: P.human = false
	var jeg := M.players[0]
	jeg.seen.fill(1)
	var L := Vector2i(-1, -1)
	for i in M.ter.size():
		if L.x < 0 and range(3).all(func(k: int) -> bool: return flat(M.pos(i) + Vector2i(k, 0))): L = M.pos(i)
	var N := L + Vector2i(1, 0)
	var NI := M.idx(N.x, N.y)
	var c: By = M.cities.filter(func(q: By) -> bool: return q.owner == 0)[0]

	# Fart
	var a := M.spawn(0, "tank", L)
	ok("panser går fire felt, seks med motorisering", M.max_mv(a) == 4)
	jeg.tech.motor = 1
	ok("panser går fire felt, seks med motorisering", M.max_mv(a) == 6)
	jeg.tech.erase("motor")
	ok("panser kan befeste seg", M.fortify(a).ok)
	rydd([a])
	var skog := -1
	for i in M.ter.size():
		if skog < 0 and M.ter[i] and i % M.W < M.W - 2 and [i, i + 1, i + 2].all(func(j: int) -> bool: return not M.at(j) and not M.city_at(j)) and M.ter[i + 1] in [M.SKOG, M.FJELL] and M.ter[i + 2] in [M.SKOG, M.FJELL]: skog = i
	ok("fant skog", skog >= 0)
	var s := M.pos(skog)
	a = M.spawn(0, "tank", s)
	var b := M.spawn(0, "army", s)
	M.step(a, s.x + 1, s.y)
	M.step(b, s.x + 1, s.y)
	ok("panser går to skogruter, infanteri én", a.mv == 2 and b.mv == 0 and M.step(a, s.x + 2, s.y).ok and a.mv == 0)
	rydd([a, b])
	M.road[M.idx(L.x, L.y)] = 1
	M.road[NI] = 1
	M.index()
	var kanon := M.spawn(0, "artillery", L)
	b = M.spawn(1, "army", N + Vector2i(1, 0))
	M.step(kanon, N.x, N.y)
	ok("artilleri skyter ikke etter flytting", kanon.mv == 0.5 and not M.targets(kanon) and not M.shoot(kanon, NI + 1).ok)
	rydd([kanon, b])
	M.road[M.idx(L.x, L.y)] = 0
	M.road[NI] = 0
	M.index()

	# Fly
	a = M.spawn(0, "fighter", L)
	b = M.spawn(1, "bomber", N)
	ok("jagerfly og bombefly møtes på like vilkår", nær(M.odds(a, b, NI), 0.5, 0.001))
	rydd([a, b])
	a = M.spawn(0, "bomber", L)
	a.hp = 99
	b = M.spawn(1, "army", N)
	M.step(a, N.x, N.y)
	rydd([b])
	b = M.spawn(1, "army", N)
	a.mv = 8
	ok("ett bombetokt per runde", not M.step(a, N.x, N.y).ok)
	rydd([a, b])
	var fp := M.spawn(0, "airfield", N)
	var fly := []
	for k in 4:
		fly.append(M.spawn(0, "bomber", L))
		M.step(fly[k], N.x, N.y)
	var femte := M.spawn(0, "bomber", L)
	ok("full flyplass er ikke hjem for flere", M.home(femte).spot != fp and M.home(fly[1]).spot == fp)
	ok("flyet tar av og gir plass til et nytt", M.step(fly[1], L.x, L.y).ok and not fly[1].on and M.step(femte, N.x, N.y).ok and femte.on == fp.id)
	rydd(fly + [femte, fp])
	var skip := M.spawn(0, "carrier", c)
	b = M.spawn(0, "bomber", c)
	ok("bombefly lander ikke på hangarskip", not M.board(b))
	var jager := M.spawn(0, "fighter", c)
	ok("jagerfly lander på hangarskip", M.board(jager))
	rydd([jager, b, skip])

	# Torpedobomber og overvåkingsfly
	var hav := Vector2i(-1, -1)
	for i in M.ter.size():
		if hav.x < 0 and not M.ter[i] and Array(M.nabo[i]).size() == 8 and Array(M.nabo[i]).all(func(j: int) -> bool: return not M.ter[j] and not M.at(j)) and not M.at(i): hav = M.pos(i)
	var øst := hav + Vector2i(1, 0)
	var ØI := M.idx(øst.x, øst.y)
	jeg = M.players[0]
	for q in ["torpedo", "overvak", "fly", "stal"]: jeg.tech.erase(q)
	ok("nye fly krever forskning", not M.can_build(c, "torpedo") and not M.can_build(c, "recon") and not M.open(0).has("torpedo") and not M.open(0).has("overvak"))
	jeg.tech["fly"] = 1
	ok("langdistansefly krever flyvning", M.open(0).has("overvak") and not M.open(0).has("torpedo"))
	jeg.tech["stal"] = 1
	ok("flytorpedoer krever stålskrog også", M.open(0).has("torpedo"))
	jeg.tech["torpedo"] = 1
	ok("hvert fly har sin egen forskning", M.can_build(c, "torpedo") and not M.can_build(c, "recon"))
	jeg.tech["overvak"] = 1
	ok("overvåkingsfly kan bygges", M.can_build(c, "recon"))
	for l: Array in [["battleship", 4 / 9.0], ["carrier", 20 / 27.0], ["destroyer", 8 / 9.0]]:
		var vant := 0
		for k in 400:
			a = M.spawn(0, "torpedo", hav)
			b = M.spawn(1, l[0], øst)
			if not k: ok("vinnersjanse mot " + l[0], nær(M.odds(a, b, ØI), l[1], 0.001))
			if M.step(a, øst.x, øst.y).won: vant += 1
			rydd([a, b])
		ok("vist sjanse stemmer mot " + l[0], nær(vant / 400.0, l[1], 0.09))
	a = M.spawn(0, "torpedo", hav)
	a.hp = 99
	b = M.spawn(1, "transport", øst)
	M.look(0)
	ok("torpedobomberen ser skipet som mål", M.strikes(a).size() == 1)
	M.step(a, øst.x, øst.y)
	b = M.spawn(1, "transport", øst)
	ok("ett torpedoangrep per runde", a.mv > 0 and not M.strikes(a) and not M.step(a, øst.x, øst.y).ok)
	rydd([a, b])
	a = M.spawn(0, "torpedo", L)
	b = M.spawn(1, "army", N)
	ok("torpedobomber angriper ikke på land", not M.can_hit(a, b, NI) and not M.step(a, N.x, N.y).ok)
	rydd([a, b])
	a = M.spawn(0, "fighter", hav)
	b = M.spawn(1, "torpedo", øst)
	ok("torpedoskaden gjelder ikke mot fly", nær(M.odds(a, b, ØI), 0.5, 0.001))
	rydd([a, b])
	skip = M.spawn(0, "carrier", øst)
	a = M.spawn(0, "torpedo", hav)
	b = M.spawn(0, "recon", hav)
	ok("bare torpedobomberen lander på hangarskip", M.step(a, øst.x, øst.y).ok and a.on == skip.id and M.step(b, øst.x, øst.y).ok and not b.on)
	rydd([a, b, skip])
	# Motstanderen angriper skipet og lander igjen
	KI.M = M
	KI.p = 1
	KI.P = M.players[1]
	var senket := 0
	for k in 40:
		skip = M.spawn(1, "carrier", hav + Vector2i(-1, 0))
		a = M.spawn(1, "torpedo", hav + Vector2i(-1, 0))
		M.board(a)
		b = M.spawn(0, "transport", øst)
		KI._torpedobombere()
		ok("motstanderens torpedobomber angriper og lander", not M.by_id(a.id) or (a.bombed == 1 and a.on == skip.id and not M.by_id(b.id)))
		if not M.by_id(b.id): senket += 1
		rydd([a, b, skip])
	ok("den senker de fleste transportskip", senket > 25)
	myr_og_krysser(L, hav)
	infiltratør(L)
	# Alle kamper har en lyd, og filene finnes
	for t: String in M.TYPES.keys() + ["sam", "styrt", "missile"]:
		for d: String in M.TYPES.keys() + [""]:
			var navn: String = Lyd.velg({ a = t, d = d, storm = d == "" })
			if not Lyd._hent(navn): ok("lyd for %s mot %s: %s" % [t, d, navn], false)
	for navn: String in Lyd.TREFF.keys() + Lyd.FLYTT.values() + ["skip", "gevaer1", "gevaer2", "storm", "nedslag1", "nedslag2", "luftkamp", "sirene", "ferdig", "graving", "erobret", "runde", "klikk", "krigsmarsj", "seier", "nederlag"]:
		ok("lydfilen " + navn, Lyd._hent(navn) != null)
	M.fx.clear()
	a = M.spawn(0, "torpedo", hav)
	b = M.spawn(1, "transport", øst)
	M.step(a, øst.x, øst.y)
	ok("kampen sier hvem som slåss", M.fx.size() == 1 and M.fx[0].a == "torpedo" and M.fx[0].d == "transport" and M.fx[0].mot == 1)
	ok("torpedolyd", Lyd.velg(M.fx[0]) == "torpedo")
	rydd([a, b])
	a = M.spawn(0, "recon", hav)
	b = M.spawn(1, "transport", øst)
	ok("overvåkingsfly kan ikke angripe", not M.step(a, øst.x, øst.y).ok)
	rydd([b])
	ok("overvåkingsfly ser lenger enn radar", M.sight(a) > M.sight_type("radar", 0))
	for n in 4:
		M._finish_turn(0)
		M.begin_turn(0)
		ok("fortsatt i luften etter runde %d" % (n + 1), M.by_id(a.id) == a and a.fuel == 4 - n)
	ok("siste runde varsles", M.dry(a))
	var kopi := Enhet.fra_ordbok(JSON.parse_string(JSON.stringify(a.til_ordbok())))
	ok("rundene lagres", kopi.t == "recon" and kopi.fuel == 1)
	M._finish_turn(0)
	ok("styrter etter fem runder", not M.by_id(a.id))
	fp = M.spawn(0, "airfield", N)
	a = M.spawn(0, "recon", L)
	a.fuel = 1
	M.step(a, N.x, N.y)
	ok("fylles ved landing", a.on == fp.id and a.fuel == 5)
	M._finish_turn(0)
	ok("runder på bakken teller ikke", a.fuel == 5)
	M.step(a, L.x, L.y)
	ok("å fly bruker ikke av rundene", a.fuel == 5 and a.mv == 8)
	a.fuel = 1
	a.ord = "sentry"
	M.begin_turn(0)
	ok("vakten avbrytes når flyet må snu", a.ord == "")
	rydd([a, fp])

	# Reparasjon til styrken fra kasernen
	a = M.spawn(0, "army", c, 1)
	a.hp = 1
	M.begin_turn(0)
	ok("repareres til styrken fra kasernen", a.hp == 3)
	rydd([a])

	# General
	var g := M.spawn(0, "general", L)
	a = M.spawn(0, "army", L)
	ok("storming støttes av general", nær(M.storm_chance(M.cities.filter(func(q: By) -> bool: return q.owner < 0)[0], a), 0.7))
	b = M.spawn(1, "army", N)
	b.hp = 99
	M.step(a, N.x, N.y)
	ok("generalen får ett poeng uten seier", g.xp == 1)
	rydd([a])
	g.xp = 0
	a = M.spawn(0, "army", L)
	var g2 := M.spawn(0, "general", L)
	ok("støtte legges ikke sammen", nær(M.hit_chance(a, b, NI), 0.6))
	rydd([g2, b])
	b = M.spawn(1, "tank", N)
	b.hp = 99
	M.step(b, L.x, L.y)
	ok("general går tapt med ruten", not M.by_id(g.id) and not M.by_id(a.id))
	rydd([b])
	g = M.spawn(1, "general", N)
	b = M.spawn(1, "army", N)
	a = M.spawn(0, "army", L)
	ok("synlig fiendtlig general regnes med", nær(M.hit_chance(a, b, NI), 0.4))
	g.x = L.x + 3
	g.xp = 5
	var fjerne := M.units.filter(func(u: Enhet) -> bool: return u.o == 0 and u != a and M.dist(u, g) < 9)
	ok("oppsettet skjuler generalen", not fjerne and M.dist(c, g) > 3)
	M.index()
	ok("usynlig general røpes ikke", not M.sees(0, g) and nær(M.hit_chance(a, b, NI), 0.5) and nær(M.hit_chance(a, b, NI, -1), 0.4))
	rydd([g, a, b])
	c.bar = 1
	c.prod = "general"
	var ved := M.pos(Array(M.nabo[M.idx(c.x, c.y)]).filter(func(i: int) -> bool: return not M.at(i))[0])
	for k in 80:
		if not c.bar: break
		b = M.spawn(1, "bomber", ved)
		M.look(1)
		M.bomb_city(b, M.idx(c.x, c.y), "barracks")
		rydd([b])
	ok("rekruttering stanser uten kaserne", not c.bar and c.prod == "army")

	# Kamprapport
	jeg.human = true
	M.battles.clear()
	M.cur = 0
	a = M.spawn(0, "army", L)
	b = M.spawn(1, "army", N)
	M.step(a, N.x, N.y)
	ok("egne trekk rapporteres ikke", not M.battles)
	rydd([a, b])
	M.cur = 1
	a = M.spawn(1, "army", L)
	b = M.spawn(0, "army", N)
	M.step(a, N.x, N.y)
	rydd([a, b])
	M.cur = 0
	var før := M.battles.size()
	M.pass_turn()
	ok("rapporten tømmes når runden avsluttes", før == 1 and not M.battles)
	while M.cur != 0: M.pass_turn()
	jeg.human = false

	# Last
	kanon = M.spawn(0, "artillery", c)
	a = M.spawn(0, "army", c)
	skip = M.spawn(0, "transport", c)
	a.dug = 1
	M.load_all(skip)
	ok("befestet garnison blir igjen", kanon.on == skip.id and not a.on)
	rydd([kanon, a, skip])


## Myr, missilkrysser og skip i havn. L og feltet øst for den er slette, hav er åpent hav på alle kanter.
func myr_og_krysser(L: Vector2i, hav: Vector2i) -> void:
	var jeg := M.players[0]
	var N := L + Vector2i(1, 0)
	var LI := M.idx(L.x, L.y)
	var NI := M.idx(N.x, N.y)
	var a := M.spawn(0, "army", L)
	var b := M.spawn(1, "army", N)
	var før := M.hit_chance(a, b, NI)
	M.ter[NI] = M.MYR
	ok("myr gjør forsvareren lettere å treffe", nær(M.hit_chance(a, b, NI) - før, M.BOG_HIT))
	rydd([a, b])
	for t in ["army", "tank", "artillery", "general"]:
		a = M.spawn(0, t, L)
		ok("myr stanser " + t, M.step(a, N.x, N.y).ok and a.mv == 0 and a.x == N.x)
		rydd([a])
	a = M.spawn(0, "fighter", L)
	M.step(a, N.x, N.y)
	ok("fly bryr seg ikke om myr", a.mv == 9)
	rydd([a])
	M.pave(LI, 0); M.pave(NI, 0)
	a = M.spawn(0, "tank", L)
	M.step(a, N.x, N.y)
	ok("vei gjennom myr gir vanlig fart", a.mv == 3.5)
	rydd([a])
	ok("vei i myr koster mer enn i skog", M.way_price("road", NI) == 12 and M.way_price("rail", NI) == 36)
	M.road[LI] = 0; M.road[NI] = 0
	M.ter[NI] = M.SLETTE
	M.index()

	# Forskning
	for q in ["stal", "masse", "fly", "sam", "artilleri", "missil"]: jeg.tech.erase(q)
	jeg.tech["masse"] = 1
	ok("missilkrysser krever luftvernraketter", not M.open(0).has("missil"))
	jeg.tech["sam"] = 1
	ok("og masseproduksjon, men ikke skipskanoner", M.open(0).has("missil"))
	jeg.tech.erase("masse")
	ok("luftvernraketter alene er ikke nok", not M.open(0).has("missil"))
	var kyst: By = M.cities.filter(func(q: By) -> bool: return q.coastal and q.owner == 0)[0]
	ok("ingen krysser uten egen forskning", not M.can_build(kyst, "cruiser"))
	jeg.tech["missil"] = 1
	ok("krysseren åpnes av sin egen forskning", M.can_build(kyst, "cruiser"))

	# Missiler
	var T: Dictionary = M.TYPES
	ok("sterkere og en god del dyrere enn slagskip", T.cruiser.hp > T.battleship.hp and T.cruiser.cost >= T.battleship.cost * 1.5)
	var k := M.spawn(0, "cruiser", hav)
	var øst := hav + Vector2i(1, 0)
	b = M.spawn(1, "battleship", øst)
	ok("krysseren slår slagskip oftere enn ikke", M.odds(k, b, M.idx(øst.x, øst.y)) > 0.6)
	b.hp = 99
	M.look(0)
	M.step(k, hav.x - 1, hav.y)
	ok("kan skyte etter å ha flyttet", M.can_shoot(k) and M.targets(k).any(func(t: Dictionary) -> bool: return t.foe == b))
	var mv := k.mv
	var r := M.shoot(k, M.idx(øst.x, øst.y))
	ok("to missiler med to i skade, uten svar", r.ok and b.hp == 99 - 2 * r.hits and k.hp == T.cruiser.hp and k.mv == mv - 2)
	ok("ett missilangrep per runde", not M.can_shoot(k) and not M.shoot(k, M.idx(øst.x, øst.y)).ok)
	ok("missiler har egen lyd", M.fx[-1].a == "missile" and Lyd.velg(M.fx[-1]) == "missil")
	M.step(k, hav.x, hav.y)
	k.hp = 200
	ok("vanlig angrep er mulig etterpå", M.step(k, øst.x, øst.y).has("fight"))
	k.hp = T.cruiser.hp
	var kopi := Enhet.fra_ordbok(JSON.parse_string(JSON.stringify(k.til_ordbok())))
	ok("brukte missiler lagres", kopi.bombed == 1 and kopi.sh == 3)
	M.begin_turn(0)
	ok("nye missiler neste runde", M.can_shoot(k))
	rydd([b])
	b = M.spawn(1, "fighter", øst)
	ok("missilene er ikke for fly i lufta", not M.target(k, M.idx(øst.x, øst.y)))
	for n in 5:
		if M.by_id(b.id): M.flak(b)
	ok("krysseren skyter på fly med tre skudd", not M.by_id(b.id) or k.sh == 0)
	rydd([b])
	b = M.spawn(1, "sub", hav + Vector2i(1, 1))
	var sett := M.sees(0, b)
	b.x = hav.x + 2
	M.index()
	ok("krysseren oppdager ubåter på to felt", sett and M.sees(0, b))
	rydd([b, k])
	# Rekkevidde: et mål på land fire felt unna, men ikke fem
	for d in [4, 5]:
		k = M.spawn(0, "cruiser", hav)
		k.x = N.x - d; k.y = N.y
		b = M.spawn(1, "army", N)
		if k.x >= 0:
			M.index()
			var øye := M.spawn(0, "army", L)
			ok("missiler når fire felt, også på land", (M.target(k, NI) != null) == (d == 4))
			rydd([øye])
		rydd([k, b])

	# Skip i by. En nøytral by lånes av motstanderen
	var c: By = M.cities.filter(func(q: By) -> bool: return q.owner < 0 and rundt(q).x >= 0)[0]
	var ved := rundt(c)
	var i := M.idx(c.x, c.y)
	rydd(M.at(i))
	var gml := c.owner
	c.owner = 1
	c.wall = 0
	M.index()
	for t: String in ["transport", "destroyer", "battleship", "cruiser"]:
		b = M.spawn(1, t, c)
		a = M.spawn(0, "tank", ved)
		var land := M.odds(a, b, i)
		ok("panser slår oftest ut %s i havn" % t, land > 0.6)
		ok("hvert treff gir tre i skade og skipet gjør én", M.damage(a, b, i) == 3 and M.damage_back(a, b, i) == 1)
		var vant := 0
		rydd([a, b])
		for n in 200:
			b = M.spawn(1, t, c)
			a = M.spawn(0, "tank", ved)
			if M.step(a, c.x, c.y).won: vant += 1
			rydd([a, b])
		ok("vist sjanse stemmer for %s i havn" % t, nær(vant / 200.0, land, 0.12))
	b = M.spawn(1, "battleship", c)
	a = M.spawn(0, "battleship", hav)
	ok("angrep fra skip påvirkes ikke", M.damage(a, b, i) == 2 and M.damage_back(a, b, i) == 2)
	rydd([a])
	var vakt := M.spawn(1, "army", c)
	vakt.dug = 1
	a = M.spawn(0, "army", ved)
	ok("garnisonen forsvarer foran skipet mot landenheter", M.defender(i, a) == vakt and M.defender(i) == b)
	rydd([a, b, vakt])
	c.owner = gml
	M.index()


## L og to felt øst for den er slette uten by. Kampen om skjuling prøves mange ganger, så andelen kan sammenlignes med sjansen som vises.
func infiltratør(L: Vector2i) -> void:
	var N := L + Vector2i(1, 0)
	var NI := M.idx(N.x, N.y)
	var LI := M.idx(L.x, L.y)
	var før := M.units.duplicate()
	var fri := func() -> void: rydd(M.units.filter(func(v: Enhet) -> bool: return not før.has(v)))
	for v in M.units.duplicate(): # ingen andre i nærheten
		if M.dist(v, L) <= 5: rydd([v])
	var a := M.spawn(0, "army", N)
	var s := M.spawn(1, "spy", L)
	M.look(0)
	ok("infiltratøren er skjult for vanlige enheter", M.look(0)[LI] == 1 and not M.sees(0, s) and M.foes_seen(0, LI).is_empty())
	ok("eieren ser den selv", M.sees(1, s))
	var egen := M.spawn(0, "spy", N)
	ok("fiendens infiltratør ser den", M.sees(0, s) and M.sees(1, egen))
	ok("infiltratører kan ta hverandre, men ingen andre", M.can_hit(egen, s, LI) and not M.can_hit(s, a, NI))
	rydd([egen])
	s.expo = 1
	M.touch()
	ok("avslørt infiltratør er synlig", M.sees(0, s))
	var kopi := Enhet.fra_ordbok(JSON.parse_string(JSON.stringify(s.til_ordbok())))
	ok("avsløringen lagres", kopi.expo == 1)
	M.begin_turn(1)
	ok("den er skjult igjen neste runde", not M.sees(0, s))
	ok("ingen ekstra styrke fra kaserne", not M.drills("spy"))
	rydd([s, a])

	# Sjansene følger rangen
	s = M.spawn(0, "spy", L)
	var sist := [0.0, 0.0]
	for q in M.RANKS:
		s.xp = q.xp
		var nå := [M.hide_chance(s), M.sabotage_chance(s)]
		ok("bedre sjanser som " + q.n, nå[0] > sist[0] and nå[1] > sist[1] and nå[0] < 1 and nå[1] < 1)
		sist = nå
	ok("svak start", M.SPY.hide <= 0.5 and M.SPY.sab < 0.5)
	rydd([s])

	# Sabotasje
	for t: String in ["radar", "sam", "airfield", "fortress"]:
		var vant := 0
		var skjult := 0
		for k in 200:
			var mål := M.spawn(1, t, N)
			var vakt := M.spawn(1, "army", N)
			s = M.spawn(0, "spy", L)
			M.look(0)
			var r := M.sabotage(s, NI)
			if r.won: vant += 1
			if r.hidden: skjult += 1
			if k < 20:
				ok("sabotasje rammer bare installasjonen", r.ok and (M.by_id(mål.id) == null) == r.won and M.by_id(vakt.id) == vakt and vakt.hp == 2)
				ok("sabotøren synes bare når den er avslørt", M.sees(1, s) == not r.hidden)
				ok("erfaring og ett forsøk per runde", s.xp == (3 if r.won else 1) and s.mv == 0 and not M.sabotage(s, NI).ok)
			rydd([mål, vakt, s])
		ok("sjansen for å sabotere %s stemmer" % t, nær(vant / 200.0, M.SPY.sab, 0.12))
		ok("sjansen for å forbli skjult stemmer", nær(skjult / 200.0, M.SPY.hide, 0.12))
	var fort := M.spawn(1, "fortress", N)
	fort.lvl = 3
	s = M.spawn(0, "spy", L)
	for k in 200:
		if fort.lvl < 3: break
		s.bombed = 0; s.mv = 3
		M.look(0)
		M.sabotage(s, NI)
	ok("festning mister ett nivå", fort.lvl == 2 and M.by_id(fort.id) == fort)
	ok("skipet og troppene er ikke mål", M.sabotages(M.spawn(0, "army", L)).is_empty())
	fri.call()
	var fly := M.spawn(1, "airfield", N)
	var jager := M.spawn(1, "fighter", N)
	M._place(jager, N.x, N.y, fly.id)
	s = M.spawn(0, "spy", L)
	for k in 200:
		if not M.by_id(fly.id): break
		s.bombed = 0; s.mv = 3
		M.look(0)
		M.sabotage(s, NI)
	ok("fly på sabotert flyplass går tapt", not M.by_id(fly.id) and not M.by_id(jager.id))
	fri.call()

	# Datamotstanderen finner fram til en installasjon den ser, og saboterer den
	s = M.spawn(1, "spy", L + Vector2i(-1, 0) if flat(L + Vector2i(-1, 0)) else L)
	M.spawn(0, "radar", N + Vector2i(1, 0) if flat(N + Vector2i(1, 0)) else N)
	KI.M = M; KI.p = 1; KI.P = M.players[1]; KI._fiender_versjon = -1
	var forsøkt := false
	for k in 3:
		if not M.by_id(s.id): break
		s.mv = 3; s.bombed = 0
		M.look(1)
		KI._infiltratører()
		forsøkt = forsøkt or s.bombed == 1
	ok("motstanderne saboterer det de ser", forsøkt)
	fri.call()

	# Oppdagelse ved slutten av runden
	var oppdaget := 0
	for k in 300:
		s = M.spawn(0, "spy", L)
		a = M.spawn(1, "army", N)
		M._patrulje(0)
		if s.expo: oppdaget += 1
		if k < 20: ok("erfaring for å holde seg skjult", s.xp == (0 if s.expo else 1) and M.sees(1, s) == (s.expo > 0))
		rydd([s, a])
	ok("sjansen for å bli oppdaget stemmer", nær(oppdaget / 300.0, 1 - M.SPY.hide, 0.12))
	var by_nær: bool = M.cities.any(func(q: By) -> bool: return q.owner > 0 and M.dist(q, L) <= M.SPY.near)
	s = M.spawn(0, "spy", L)
	for k in 30: M._patrulje(0)
	ok("ingen fare langt fra fienden", by_nær or (not s.expo and s.xp == 0))
	rydd([s])

	# Noen går inn i ruten uten å vite om den
	var unna := 0
	for k in 200:
		s = M.spawn(1, "spy", N)
		a = M.spawn(0, "army", L)
		M.look(0)
		var r := M.step(a, N.x, N.y)
		if not r.has("fight"):
			unna += 1
			if k < 40: ok("den trekker seg unna uten å bli sett", r.ok and a.x == N.x and M.by_id(s.id) and not M.sees(0, s) and M.dist(s, N) == 1)
		fri.call()
	ok("sjansen for å slippe unna stemmer", nær(unna / 200.0, M.SPY.hide, 0.12))
	s = M.spawn(1, "spy", N)
	var over := M.spawn(0, "recon", L)
	ok("fly passerer uten å merke noe", M.step(over, N.x, N.y).ok and over.x == N.x and M.by_id(s.id) and not M.sees(0, s))
	fri.call()
	s = M.spawn(1, "spy", N)
	s.xp = 20
	a = M.spawn(1, "army", N)
	ok("infiltratøren forsvarer ikke foran andre", M.defender(NI) == a)
	fri.call()


# ---------- Prøvepartier ----------
func sjekk() -> Array: ## det som ikke er gyldig i tilstanden nå
	var l := []
	for u in M.units:
		var i := M.idx(u.x, u.y)
		var c := M.city_at(i)
		if u.hp <= 0 or u.hp > M.max_hp(u): l.append("ugyldig styrke")
		if u.on:
			var s := M.by_id(u.on)
			if not s or s.x != u.x or s.y != u.y or s.o != u.o: l.append("last uten skip")
			elif M.cargo(s).size() > s.T.cap: l.append("overlastet")
			if M.at(i).has(u): l.append("last ligger i rutenettet")
		else:
			if not M.at(i).has(u): l.append("mangler i rutenettet")
			if u.T.dom == Enhetstype.LAND and not M.walkable(i) and not u.on: l.append("landenhet i havet eller på en topp")
			if u.T.dom == Enhetstype.SEA and M.ter[i] and not (c and c.coastal): l.append("skip på land")
			if c and c.owner != u.o: l.append("enhet i fremmed by")
		if u.T.fixed and (c or u.on): l.append("stasjon på ulovlig sted")
		if u.dug and (not u.T.troop or u.on): l.append("ugyldig befesting")
		if not M.players[u.o].alive: l.append("enhet for knust rike")
	for i in M.ter.size():
		var her := M.at(i)
		if her.size() > M.STACK and not M.city_at(i): l.append("for mange i ruten")
		if her.any(func(u: Enhet) -> bool: return u.o != her[0].o): l.append("to eiere i samme rute")
	for c in M.cities:
		if c.ind > M.INDUSTRY.size() or c.wall > M.WALL.size() or c.work < 0: l.append("ugyldig by")
	return l

func parti(frø: int, kart: String, maks: int) -> bool:
	M.create({ size = kart, rivals = 1 + frø % 3, seed = frø, demo = true })
	var verst := 0
	var l := []
	while not M.over and M.turn <= maks and not l:
		var t := Time.get_ticks_msec()
		KI.run(M.cur)
		verst = maxi(verst, Time.get_ticks_msec() - t)
		l = sjekk()
		M.pass_turn()
	print("Parti %d: %s, %d runder, %s, tregeste trekk %d ms" % [frø, "FEIL " + ", ".join(l) if l else "i orden", M.turn, "vunnet av " + M.players[M.over.winner].name if M.over else "uavgjort", verst])
	return l.is_empty()
