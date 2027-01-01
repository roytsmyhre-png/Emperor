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
	faser_og_forsyning()
	byskade_og_vekst()
	avskjæring()
	jet_og_missil()
	miner()
	jernbaneartilleri()
	atomalder()
	fasevalg()
	M.faser = false # resten av reglene prøves uten krav om fase og forsyning, og med bomber som tar industritrinn
	M.byskade = false
	_regler()
	M.faser = true
	M.byskade = true

func byskade_og_vekst() -> void:
	M.create({ size = "liten", rivals = 1, seed = 5 })
	for P in M.players: P.human = true
	var c: By = M.cities.filter(func(q: By) -> bool: return q.owner == 1)[0]
	var i := M.idx(c.x, c.y)
	rydd(M.at(i))
	c.ind = 2
	var b := M.spawn(0, "bomber", rundt(c))
	M.look(0)
	ok("byen er bombemål, industrien er det ikke", M.can_bomb(b, i, "city") and not M.can_bomb(b, i, "industry"))
	var treff := 0
	for k in 300:
		c.dmg = 0
		b.bombed = 0; b.mv = 8; b.fuel = 20; b.hp = 2; b.xp = 0
		var r := M.bomb_city(b, i, "city")
		if r.won: treff += 1
		ok("et treff gir skade, en bom gjør ikke", r.ok and c.dmg == (M.SHELL.dmg if r.won else 0) and c.ind == 2)
	ok("treffsjansen mot byen stemmer", nær(treff / 300.0, M.BOMB_HIT, 0.1))
	for k in 60:
		b.bombed = 0; b.mv = 8; b.fuel = 20
		M.bomb_city(b, i, "city")
	b.bombed = 0; b.mv = 8; b.fuel = 20
	ok("skaden har et tak", c.dmg == M.SHELL.max and not M.can_bomb(b, i, "city"))
	var kopi := By.fra_ordbok(JSON.parse_string(JSON.stringify(c.til_ordbok())))
	ok("skaden blir lagret", kopi.dmg == c.dmg)
	M.set_prod(c, "tank")
	c.work = 0; c.grow = 3
	c.size = 3
	var n := M.repair_left(c)
	var tur := M.turns_left(c)
	var runder := 0
	while c.dmg and runder < 50:
		runder += 1
		M.begin_turn(1)
		ok("byen står mens den repareres", not c.dmg or (c.work == 0 and c.grow == 3))
	ok("reparasjonen tar så lenge som vist", runder == n and n > 2)
	ok("resten av produksjonen går til enheten", c.work >= 0 and c.work < M.output(c) and c.grow == 3)
	while c.prod == "tank" and M.units.filter(func(u: Enhet) -> bool: return u.o == 1 and u.t == "tank").is_empty() and runder < 90:
		runder += 1
		M.begin_turn(1)
	ok("også ferdigtiden stemmer", runder == tur)
	M.set_prod(c, "research")
	var full := M.science(1)
	c.dmg = 20
	ok("en skadet by forsker ikke", M.science(1) < full)
	# Vekst
	c.dmg = 0; c.grow = 0
	for k in M.GROW: M.begin_turn(1)
	ok("byer stanser på størrelse 3 i fase 1", c.size == 3 and M.max_size(1) == 3)
	for t in ["stal", "fort", "rekk3"]: M.players[1].tech[t] = 1
	for k in M.GROW: M.begin_turn(1)
	ok("og på 4 i fase 2", c.size == 4 and M.max_size(1) == 4)
	for k in M.GROW: M.begin_turn(1)
	ok("ikke 5 før fase 3", c.size == 4)
	for t in ["masse", "motor", "artilleri", "rekk4"]: M.players[1].tech[t] = 1
	for k in M.GROW: M.begin_turn(1)
	ok("5 i fase 3", c.size == 5 and M.max_size(1) == 5)

## Jetjager, jagerbomber, rakettbatteri og kystbatteri
func jet_og_missil() -> void:
	M.create({ size = "liten", rivals = 1, seed = 5 })
	for P in M.players: P.human = true
	for u in M.units.duplicate(): M.kill(u)
	var c: By = M.cities.filter(func(q: By) -> bool: return q.owner == 1)[0]
	c.coastal = true
	var by_i := M.idx(c.x, c.y)
	for l: Array in [["jet", "jet", ["olje"]], ["strike", "jabo", ["jern", "olje"]], ["rocket", "rakett", ["jern"]], ["coastal", "kyst", ["jern"]]]:
		for q in M.res: q.owner = 1
		M.players[1].tech.clear()
		ok("%s krever forskning" % l[0], not M.can_build(c, l[0]) and M.TECHS[l[1]].era == 3)
		M.players[1].tech[l[1]] = 1
		ok("%s kan bygges med forskning og forsyning" % l[0], M.can_build(c, l[0]))
		for k: String in l[2]:
			for q in M.res: q.owner = -1 if q.k == k else 1
			ok("%s krever %s" % [l[0], k], not M.can_build(c, l[0]))
	var ledig := func(d: int, hav: bool) -> Vector2i:
		for i in M.ter.size():
			if M.dist(M.pos(i), c) == d and (M.ter[i] == 0) == hav and not M.city[i] and not M.at(i) and not M.res_at[i] and (hav or M.walkable(i)): return M.pos(i)
		return Vector2i(-1, -1)
	# Jetjager
	var j := M.spawn(1, "jet", c)
	ok("jetjageren avskjærer", M.guard(j).ok)
	var ned := 0
	for k in 400:
		if not M.by_id(j.id):
			j = M.spawn(1, "jet", c)
			M.guard(j)
		j.hp = 3; j.bombed = 0; j.xp = 0
		var f := M.spawn(0, "fighter", ledig.call(2, false))
		M.look(1)
		if k == 0: ok("jetjageren treffer bedre enn jagerflyet", nær(M.scramble_chance(j, f), 0.65, 0.001))
		if M.flak(f): ned += 1
		rydd([f])
	ok("jetjageren vinner oftest mot jagerfly", nær(ned / 400.0, 0.874, 0.07)) # to treff før tre, med 65 %
	rydd([j])
	# Jagerbomber
	c.dmg = 0
	var b := M.spawn(0, "strike", rundt(c))
	M.look(0)
	ok("jagerbomberen kan bombe byen", M.can_bomb(b, by_i, "city") and M.strikes(b).any(func(t: Dictionary) -> bool: return t.get("what", "") == "city"))
	var r := M.bomb_city(b, by_i, "city")
	ok("ett angrep per runde", r.ok and not M.bomb_city(b, by_i, "city").ok and c.dmg == (M.SHELL.dmg if r.won else 0))
	rydd([b])
	var sted: Vector2i = ledig.call(3, false)
	b = M.spawn(0, "strike", sted)
	var bf := M.spawn(0, "bomber", sted)
	var ved := rundt_rute(sted)
	var mål := M.spawn(1, "recon", ved)
	M.look(0)
	ok("den kan angripe fly i lufta, det kan ikke bombeflyet", M.can_hit(b, mål, M.idx(ved.x, ved.y)) and not M.can_hit(bf, mål, M.idx(ved.x, ved.y)))
	var f := M.spawn(1, "fighter", ledig.call(4, false))
	ok("avskjæring gir ingen fordel mot jagerbombere", nær(M.scramble_chance(f, b), 0.45, 0.001) and nær(M.scramble_chance(f, bf), 0.7, 0.001))
	var hs := M.spawn(0, "carrier", ledig.call(5, true))
	ok("jetfly kan lande på hangarskip, ikke bombefly", M.ship_with_room(M.idx(hs.x, hs.y), 0, M.TYPES.strike) == hs and M.ship_with_room(M.idx(hs.x, hs.y), 0, M.TYPES.jet) == hs and M.ship_with_room(M.idx(hs.x, hs.y), 0, M.TYPES.bomber) == null)
	rydd([b, bf, mål, f, hs])
	# Rakettbatteri
	var rb := M.spawn(0, "rocket", ledig.call(3, false))
	c.wall = 2
	mål = M.spawn(1, "army", c)
	M.players[0].seen.fill(1)
	var spion := M.spawn(0, "recon", ledig.call(2, false))
	M.look(0)
	ok("fem felt uten forskning, og like langt med", M.gun_range(rb) == 5)
	M.players[0].tech["rekk3"] = 1
	ok("artilleriforskningen gjelder ikke raketter", M.gun_range(rb) == 5)
	ok("raketter kan ikke skyte på forsvarsverk", M.target(rb, by_i) == mål and not M.breaches(rb))
	var hp := rb.hp
	r = M.shoot(rb, by_i)
	ok("skyter én gang, uten å bli truffet", r.ok and rb.hp == hp and not M.shoot(rb, by_i).ok)
	ok("kan ikke angripe ved å gå inn i fienden", not M.can_hit(rb, M.spawn(1, "army", c), by_i))
	c.wall = 0
	for u in M.units.duplicate(): M.kill(u)
	# Kystbatteri
	var kyst := range(M.ter.size()).filter(func(i: int) -> bool: return M.walkable(i) and not M.city[i] and Array(M.neigh(i)).any(func(n: int) -> bool: return not M.ter[n]))
	var kb := M.spawn(1, "coastal", M.pos(kyst[0]))
	ok("et nytt kystbatteri har to skudd", kb.sh == M.COAST.shots)
	var senket := 0
	var treff := 0
	var ute: Vector2i = Vector2i(-1, -1)
	for i in M.ter.size():
		if not M.ter[i] and ute.x < 0 and M.dist(M.pos(i), kb) == 2 and not M.at(i): ute = M.pos(i)
	for k in 300:
		kb.sh = M.COAST.shots; kb.xp = 0
		var s := M.spawn(0, "battleship", ute)
		M.look(1)
		for felt in 2:
			if M.shore(s): senket += 1
		treff += (12 - s.hp) / M.COAST.dmg
		if k < 20: ok("to skudd per runde", kb.sh == 0 and not M.shore(s) and s.hp >= 6)
		rydd([s])
	ok("treffsjansen stemmer", nær(treff / 600.0, M.COAST.hit, 0.07) and senket == 0)
	for k in 30:
		kb.sh = 2; kb.xp = 0
		var s := M.spawn(0, "transport", ute)
		var om := M.spawn(0, "army", ute)
		M._place(om, ute.x, ute.y, s.id)
		M.look(1)
		if M.shore(s): ok("lasten går ned med skipet", not M.by_id(s.id) and not M.by_id(om.id))
		rydd([om, s])
	kb.sh = 2
	var ub := M.spawn(0, "sub", ute)
	M.look(1)
	ok("ubåter blir ikke sett", M.dist(ub, kb) <= 1 or not M.sees(1, ub) and not M.shore(ub) and kb.sh == 2)
	rydd([ub])
	var fly := M.spawn(0, "fighter", ute)
	M.look(1)
	ok("kystbatteriet skyter ikke på fly", not M.flak(fly) and kb.sh == 2)
	kb.sh = 0
	var lagret := Enhet.fra_ordbok(JSON.parse_string(JSON.stringify(kb.til_ordbok())))
	ok("skuddene blir lagret", lagret.sh == 0)
	M.begin_turn(1)
	ok("nye skudd neste runde", kb.sh == M.COAST.shots)

## Miner på land og til sjøs, pionerer og minefartøy
func miner() -> void:
	M.create({ size = "liten", rivals = 1, seed = 5, myr = false, elver = false })
	for P in M.players: P.human = true
	for u in M.units.duplicate(): M.kill(u)
	var c: By = M.cities.filter(func(q: By) -> bool: return q.owner == 1)[0]
	c.coastal = true
	for t in ["pioneer", "minelayer"]:
		M.players[1].tech.clear()
		ok("%s krever forskning" % t, not M.can_build(c, t))
		M.players[1].tech["mine"] = 1
		ok("%s kan bygges" % t, M.can_build(c, t))
	for P in M.players: P.seen.fill(1)
	# To slette ved siden av hverandre, og to havruter, langt fra alle byer
	var par := func(slag: int) -> Array:
		for i in M.ter.size():
			if M.ter[i] != slag or M.at(i) or M.res_at[i] or M.city[i]: continue
			for j: int in M.neigh(i):
				if M.ter[j] == slag and not M.at(j) and not M.res_at[j] and not M.city[j] and M.cities.all(func(b: By) -> bool: return M.dist(b, M.pos(i)) > 3): return [i, j]
		return []
	for slag: Array in [[M.SLETTE, "pioneer", "army", M.MINE.land], [M.HAV, "minelayer", "battleship", M.MINE.sea]]:
		var l: Array = par.call(slag[0])
		ok("fant ruter til %s" % slag[1], l.size() == 2)
		var A: int = l[0]
		var B: int = l[1]
		var q := M.pos(B)
		var m := M.spawn(1, slag[1], M.pos(B))
		ok("%s har fire miner" % slag[1], m.sh == 4)
		ok("legger en mine", M.lay(m).ok and M.mines.has(B) and m.sh == 3 and m.mv == 0)
		ok("ikke to på samme rute", not M.lay(m).ok and m.sh == 3)
		m.mv = 2
		ok("heller ikke med bevegelse igjen", not M.lay(m).ok)
		ok("eieren kjenner den, fienden ikke", M.mine_known(1, B) and not M.mine_known(0, B))
		rydd([m])
		ok("minen blir liggende", M.mines.has(B))
		var egen := M.spawn(1, slag[2], M.pos(A))
		ok("egne går trygt", M.step(egen, q.x, q.y).ok and egen.hp == M.max_hp(egen) and M.mines.has(B))
		rydd([egen])
		var smell := 0
		for k in 400:
			M.mines[B] = { o = 1, s = 0 }
			var u := M.spawn(0, slag[2], M.pos(A))
			var hp := u.hp
			var fart := u.mv
			var r := M.step(u, q.x, q.y)
			if M.mines.has(B):
				if k < 30: ok("en mine som ikke går av, blir oppdaget", r.ok and not r.has("fight") and M.mine_known(0, B) and u.hp == hp and u.mv == fart - 1)
			else:
				smell += 1
				if k < 30: ok("en mine som går av, skader og stanser", r.has("fight") and r.won and u.hp == hp - slag[3] and u.mv == 0 and u.y == q.y and u.x == q.x)
			rydd([u])
		ok("sjansen stemmer", nær(smell / 400.0, M.MINE.hit, 0.09))
		# Svake enheter går tapt, med last
		var tapt := 0
		for k in 30:
			M.mines[B] = { o = 1, s = 0 }
			var u := M.spawn(0, "transport" if slag[0] == M.HAV else "artillery", M.pos(A))
			var last := M.spawn(0, "army", M.pos(A)) if slag[0] == M.HAV else null
			if last: M._place(last, u.x, u.y, u.id)
			M.step(u, q.x, q.y)
			if not M.mines.has(B):
				tapt += 1
				ok("går tapt med lasten", not M.by_id(u.id) and (not last or not M.by_id(last.id)))
			rydd([u] + ([last] if last else []))
		ok("noen gikk tapt", tapt > 5)
		# Fly går fri
		M.mines[B] = { o = 1, s = 0 }
		var fly := M.spawn(0, "fighter", M.pos(A))
		ok("fly går fri", M.step(fly, q.x, q.y).ok and M.mines.has(B) and not M.mine_known(0, B))
		rydd([fly])
		# Oppdage og rydde
		var ry := M.spawn(0, slag[1], M.pos(A))
		M.look(0)
		ok("ser skjulte miner i nærheten", M.mine_known(0, B) and M.sweeps(ry) == [B])
		var vei := M.path_to(ry, q.x, q.y)
		ok("marsjordre stanser foran en kjent mine", vei.size() == 1)
		ry.ord = "goto"; ry.ord_x = q.x; ry.ord_y = q.y
		ok("med beskjed", M.follow(ry) != "" and M.idx(ry.x, ry.y) == A and not ry.ord)
		ok("rydder", M.sweep(ry, B).ok and not M.mines.has(B) and ry.mv == 0 and ry.xp == 1)
		M.mines[B] = { o = 1, s = 1 }
		ok("én rydding per runde", not M.sweep(ry, B).ok)
		ry.mv = 2
		var annen := M.spawn(0, "minelayer" if slag[0] != M.HAV else "pioneer", M.pos(A))
		ok("rydder bare i sitt eget element", M.sweeps(annen).is_empty())
		rydd([annen])
		ry.sh = 0
		M.mines.erase(B)
		ok("må ha miner igjen", not M.lay(ry).ok)
		M.begin_turn(0)
		ok("fyller ikke opp ute", ry.sh == 0)
		rydd([ry])
		M.mines.clear()
	var hjemme := M.spawn(1, "pioneer", c)
	hjemme.sh = 1
	ok("ingen miner i byer", not M.lay(hjemme).ok)
	M.begin_turn(1)
	ok("fyller opp i egen by", hjemme.sh == 4)
	hjemme.sh = 2
	ok("antallet blir lagret", Enhet.fra_ordbok(JSON.parse_string(JSON.stringify(hjemme.til_ordbok()))).sh == 2)
	ok("pionerer kan ikke angripe", not M.can_hit(hjemme, M.spawn(0, "army", rundt(c)), M.idx(c.x, c.y)))
	# Omvei rundt en kjent mine, men ikke rundt en ukjent
	for u in M.units.duplicate(): M.kill(u)
	var midt := -1
	for i in M.ter.size():
		var p := M.pos(i)
		if M.inside(p.x - 1, p.y - 1) and M.inside(p.x + 1, p.y + 1) and M.ter[i] == M.SLETTE and not M.city[i] and Array(M.neigh(i)).all(func(j: int) -> bool: return M.ter[j] == M.SLETTE and not M.city[j]): midt = i
	ok("fant åpen mark", midt >= 0)
	var p := M.pos(midt)
	var g := M.spawn(0, "army", p - Vector2i(1, 0))
	M.mines[midt] = { o = 1, s = 0 }
	var u1 := M.path_to(g, p.x + 1, p.y)
	M.mines[midt].s = 1
	var u2 := M.path_to(g, p.x + 1, p.y)
	ok("veivalget går utenom kjente miner", u1.size() == 2 and u2.size() == 2 and not Array(u2).has(midt))
	# Datamotstanderen rydder en kjent mine, og legger en ved en utsatt by
	for u in M.units.duplicate(): M.kill(u)
	M.mines.clear()
	M.diff = "normal"
	M.mines[midt] = { o = 1, s = 1 }
	var pio := M.spawn(0, "pioneer", p - Vector2i(1, 0))
	KI.run(0)
	ok("datamotstanderen rydder", not M.mines.has(midt) and pio.xp == 1)
	M.mines[midt] = { o = 1, s = 1 }
	var før: Dictionary = M.mines.duplicate(true)
	M.fra_ordbok(JSON.parse_string(JSON.stringify(M.til_ordbok())))
	ok("minene blir lagret", M.mines == før)
	var gammel: Dictionary = JSON.parse_string(JSON.stringify(M.til_ordbok()))
	gammel.erase("mines")
	M.fra_ordbok(gammel)
	ok("eldre spill åpnes uten miner", M.mines.is_empty())

func jernbaneartilleri() -> void:
	M.create({ size = "liten", rivals = 1, seed = 5, myr = false, elver = false })
	for P in M.players: P.human = true
	for u in M.units.duplicate(): M.kill(u)
	var c: By = M.cities.filter(func(q: By) -> bool: return q.owner == 0)[0]
	c.coastal = true
	for q in M.res: q.owner = 0
	M.players[0].tech["jernart"] = 1
	ok("krever jernbane ved byen", not M.can_build(c, "railgun"))
	var q1 := rundt_rute(Vector2i(c.x, c.y))
	ok("fant naborute", q1.x >= 0)
	var r1 := M.idx(q1.x, q1.y)
	M.pave(r1, 0, "road")
	ok("vei er ikke nok", not M.can_build(c, "railgun"))
	M.pave(r1, 0, "rail")
	ok("kan bygges med jernbane", M.can_build(c, "railgun"))
	M.players[0].tech.erase("jernart")
	ok("krever forskning", not M.can_build(c, "railgun"))
	for q in M.res: q.owner = 1
	M.players[0].tech["jernart"] = 1
	ok("krever jern", not M.can_build(c, "railgun"))
	var k := M.spawn(0, "railgun", c)
	var p := M.pos(r1)
	var fri := -1
	for j: int in M.neigh(M.idx(c.x, c.y)):
		if j != r1 and M.walkable(j) and not M.rail[j]: fri = j
	ok("kan ikke forlate jernbanen", fri < 0 or not M.step(k, M.pos(fri).x, M.pos(fri).y).ok and M.idx(k.x, k.y) == M.idx(c.x, c.y))
	ok("flytter langs jernbanen", M.step(k, p.x, p.y).ok and k.mv == M.max_mv(k) - M.RAIL_MV)
	ok("skyter ikke etter flytting", not M.can_shoot(k))
	k.mv = M.max_mv(k)
	ok("rekker seks felt, også med artilleriforskning", M.gun_range(k) == 6)
	M.players[0].tech["rekk3"] = 1
	ok("uendret av forskningen", M.gun_range(k) == 6)
	var skip := M.spawn(0, "transport", c)
	ok("kan ikke lastes på skip", M.ship_with_room(M.idx(c.x, c.y), 0, k.T) == null)
	rydd([skip])
	# Skyter på en by seks felt unna
	var mål: By = M.cities.filter(func(q: By) -> bool: return q != c)[0]
	for i in M.ter.size():
		if M.dist(M.pos(i), mål) == 6: k.x = i % M.W; k.y = i / M.W
	M.index()
	mål.owner = 1; mål.wall = 2
	var v := M.spawn(1, "tank", mål)
	var speider := M.spawn(0, "recon", mål)
	rydd([speider])
	var nabo := M.pos(Array(M.neigh(M.idx(mål.x, mål.y))).filter(func(i: int) -> bool: return not M.at(i))[0])
	M.spawn(0, "recon", nabo)
	M.look(0)
	ok("har garnisonen og forsvarsverket som mål", M.target(k, M.idx(mål.x, mål.y)) == v and M.breaches(k).size() == 1)
	ok("gjør to i skade", M.damage(k, v, M.idx(mål.x, mål.y)) == 2)
	var s := M.shoot_wall(k, M.idx(mål.x, mål.y))
	ok("river forsvarsverk", s.ok and mål.wall == (1 if s.won else 2) and k.mv == 0)
	ok("kan ikke angripe ved å gå inn", not M.can_hit(k, v, M.idx(mål.x, mål.y)))

func atomalder() -> void:
	# Uran i nye verdener
	for frø in 6:
		M.create({ size = ["liten", "middels", "stor"][frø % 3], rivals = 1 + frø % 3, seed = 40 + frø })
		var uran := M.res.filter(func(q: Dictionary) -> bool: return q.k == "uran")
		ok("én uranforekomst per rike og én til", uran.size() == M.players.size() + 1)
		for c: By in M.cities.filter(func(q: By) -> bool: return q.owner >= 0):
			ok("uran på landmassen til hovedstaden", uran.any(func(q: Dictionary) -> bool: return M.comp[M.idx(q.x, q.y)] == M.comp[M.idx(c.x, c.y)]))
		for q: Dictionary in uran: ok("uran ligger på fri, farbar rute", M.walkable(M.idx(q.x, q.y)) and not M.city[M.idx(q.x, q.y)] and M.res.filter(func(v: Dictionary) -> bool: return v.x == q.x and v.y == q.y).size() == 1)
	M.create({ size = "liten", rivals = 1, seed = 5, myr = false, elver = false })
	for P in M.players:
		P.human = true
		P.seen.fill(1)
	for u in M.units.duplicate(): M.kill(u)
	var c: By = M.cities.filter(func(q: By) -> bool: return q.owner == 0)[0]
	var f: By = M.cities.filter(func(q: By) -> bool: return q.owner == 1)[0]
	c.coastal = true
	for q in M.res: q.owner = 0
	# Fasen
	for t: String in M.TECHS:
		if M.TECHS[t].era < 3: M.players[0].tech[t] = 1
	ok("fase 4 er stengt uten fase 3", M.era(0) == 3 and not M.open(0).has("kjerne"))
	for t: String in ["sam", "kyst", "rakett"]: M.players[0].tech[t] = 1
	ok("tre åpner fase 4", M.era(0) == 4 and M.open(0).has("kjerne") and not M.open(0).has("icbm"))
	ok("byene vokser ikke mer", M.max_size(0) == 5)
	# Forsyning
	var før := M.output(c, "army")
	for l: Array in [["nsub", "kjerne"], ["silo", "icbm"], ["abm", "abm"]]:
		ok("%s krever forskning" % l[0], not M.can_build(c, l[0]))
		M.players[0].tech[l[1]] = 1
		ok("%s kan bygges" % l[0], M.can_build(c, l[0]))
	ok("kjernefysikk og uran øker produksjonen", M.output(c, "army") > før)
	ok("uran forsyner to for hver", M.capacity(0, "uran") == M.res_count(0, "uran") * 2)
	for q in M.res:
		if q.k == "uran": q.owner = 1
	ok("atomvåpen krever uran", not M.can_build(c, "nsub") and not M.can_build(c, "silo") and M.can_build(c, "abm"))
	for q in M.res: q.owner = 0
	# Atomubåt
	var hav := -1
	for i in M.ter.size():
		if not M.ter[i] and M.dist(M.pos(i), f) >= 3 and M.dist(M.pos(i), f) <= 5: hav = i
	if ok_fant("hav ved fienden", hav >= 0):
		var s := M.spawn(0, "nsub", M.pos(hav))
		var v := M.spawn(1, "tank", f)
		M.index()
		ok("atomubåten er skjult", not M.sees(1, s))
		s.mv = M.max_mv(s)
		M.look(0)
		v.hp = v.T.hp
		var ser := M.spawn(0, "recon", M.pos(hav))
		ok("sender missiler mot land", M.can_shoot(s) and M.target(s, M.idx(f.x, f.y)) == v)
		ok("går ikke til angrep på land selv", not M.can_hit(s, v, M.idx(f.x, f.y)))
		M.shoot(s, M.idx(f.x, f.y))
		ok("bare én gang per runde", not M.can_shoot(s))
		rydd([s, ser])
		if M.by_id(v.id): rydd([v])
	# Satellitt
	ok("satellitt krever forskning", not M.can_build(c, "satellite"))
	M.players[0].tech["satellitt"] = 1
	ok("satellitt kan bygges", M.can_build(c, "satellite"))
	M.players[0].seen.fill(0)
	c.prod = "satellite"
	c.work = M.SAT.cost
	c.dmg = 0
	M.begin_turn(0)
	ok("satellitten er i bane, og byen bygger infanteri", M.players[0].sats.size() == 1 and c.prod == "army")
	var fri := Array(M.look(0))
	var x0 := M.sat_start(M.players[0].sats[0])
	ok("ser hele båndet", range(M.SAT.width).all(func(d: int) -> bool: return range(M.H).all(func(y: int) -> bool: return fri[y * M.W + posmod(x0 + d, M.W)])))
	ok("ser ikke utenfor båndet", fri.count(0) > M.W * M.H / 3)
	M.turn += 1
	ok("båndet flytter seg", M.sat_start(M.players[0].sats[0]) == posmod(x0 + M.SAT.step, M.W))
	M.players[0].sats.append([M.turn, 3])
	ok("høyst to om gangen", not M.can_build(c, "satellite"))
	M.turn += M.SAT.rounds - 1
	M.begin_turn(0)
	ok("den eldste faller ned først", M.players[0].sats.size() == 1)
	M.players[0].sats.clear()
	# Oppskyting
	for P in M.players: P.seen.fill(1)
	var fq := rundt_rute(Vector2i(f.x, f.y))
	var mål := M.idx(f.x, f.y)
	var langt := M.pos(range(M.W * M.H).filter(func(i: int) -> bool: return M.walkable(i) and not M.city[i] and M.dist(M.pos(i), f) > 6 and M.dist(M.pos(i), c) > 2)[0])
	var silo := M.spawn(0, "silo", langt)
	ok("ikke for nær siloen", not M.launch(silo, M.idx(langt.x, langt.y)).ok and M.by_id(silo.id) != null)
	M.players[0].seen[mål] = 0
	ok("målet må være utforsket", not M.launch(silo, mål).ok)
	M.players[0].seen[mål] = 1
	var tapt: int = M.players[0].lost
	f.size = 4; f.ind = 1; f.wall = 2; f.bar = 1; f.dmg = 0; f.work = 5
	var i_by := M.spawn(1, "tank", f)
	var nær_by := M.spawn(1, "army", fq)
	M.battles.clear()
	ok("skyter opp", M.launch(silo, mål).ok)
	ok("siloen er brukt, men ikke tapt i kamp", not M.by_id(silo.id) and M.players[0].lost == tapt)
	ok("motstanderen er varslet", M.hendelser.any(func(h: Dictionary) -> bool: return h.text.begins_with("Atommissil fra")) and M.battles.size() == 1)
	ok("ingenting skjer før runden er omme", f.size == 4 and M.by_id(i_by.id) != null)
	var kopi: Dictionary = JSON.parse_string(JSON.stringify(M.til_ordbok()))
	M.fra_ordbok(kopi)
	ok("missilet er med i lagringen", M.flights.size() == 1 and M.flights[0].i == mål)
	c = M.cities[c.id]; f = M.cities[f.id]
	M.begin_turn(1)
	ok("treffer ikke i motstanderens runde", M.flights.size() == 1)
	M.begin_turn(0)
	ok("byen er ødelagt, men har samme eier", f.size == 2 and not f.ind and not f.wall and not f.bar and f.dmg == M.NUKE.work and f.owner == 1)
	ok("enhetene i målet og infanteriet ved siden av er tapt", not M.by_id(i_by.id) and not M.by_id(nær_by.id))
	ok("missilet er brukt opp", M.flights.is_empty())
	# Skade på naboruten
	var sterk := M.spawn(1, "fortress", fq)
	sterk.hp = 6
	M._detonate(0, mål)
	ok("sterke enheter på naboruten overlever", M.by_id(sterk.id) != null and sterk.hp == 6 - M.NUKE.dmg)
	ok("byen blir aldri mindre enn 1", f.size == 1)
	rydd([sterk])
	# Missilforsvar
	var vern := M.spawn(1, "abm", fq)
	var stanset := 0
	for k in 300:
		f.size = 5
		if not M.by_id(vern.id): vern = M.spawn(1, "abm", fq)
		M.flights.append({ o = 0, i = mål })
		M._land(0)
		if f.size == 5: stanset += 1
	ok("missilforsvaret stanser om lag 70 %", stanset > 180 and stanset < 240)
	if not M.by_id(vern.id): vern = M.spawn(1, "abm", fq)
	f.size = 5
	M.flights.append({ o = 1, i = mål })
	M._land(1)
	ok("stanser ikke egne missiler", f.size == 3)
	# Motstanderen går unna et missil
	for u in M.units.duplicate(): M.kill(u)
	M.players[1].human = false
	M.flights = [{ o = 0, i = mål }] as Array[Dictionary]
	var redd := M.spawn(1, "tank", fq)
	KI.enkle = []
	KI.run(1)
	ok("motstanderen trekker seg unna", M.by_id(redd.id) != null and M.dist(redd, f) > M.NUKE.radius)
	M.flights.clear()
	# Eldre spill får uran
	kopi = JSON.parse_string(JSON.stringify(M.til_ordbok()))
	kopi.res = kopi.res.filter(func(q: Dictionary) -> bool: return q.k != "uran")
	kopi.erase("flights")
	for P: Dictionary in kopi.players: P.erase("sats")
	M.fra_ordbok(kopi)
	ok("eldre spill får uran", M.res.any(func(q: Dictionary) -> bool: return q.k == "uran") and M.flights.is_empty())

func fasevalg() -> void:
	# Alle 15 utvalg: bare valgte faser, alt kan forskes fram, og den siste fasen kan nås
	for b in range(1, 16):
		var valgt := range(1, 5).filter(func(e: int) -> bool: return b & (1 << (e - 1)))
		M.create({ size = "liten", rivals = 1, seed = 5, eras = valgt })
		ok("starter i den første valgte fasen", M.era(0) == valgt[0])
		ok("uran bare med fase 4", M.res.any(func(q: Dictionary) -> bool: return q.k == "uran") == valgt.has(4))
		var n := 0
		while M.open(0):
			var t: String = M.open(0)[0]
			ok("bare teknologi fra valgte faser", valgt.has(M.TECHS[t].era))
			M.players[0].tech[t] = 1
			n += 1
		ok("alt i de valgte fasene kan forskes fram", n == M.TECHS.values().filter(func(t: Dictionary) -> bool: return valgt.has(t.era)).size() and M.era(0) == valgt[-1])
		var c: By = M.cities.filter(func(q: By) -> bool: return q.owner == 0)[0]
		c.coastal = true; c.bar = 1
		for q in M.res: q.owner = 0
		for i: int in M.neigh(M.idx(c.x, c.y)):
			if M.walkable(i): M.pave(i, 0, "rail")
		for t: String in M.TYPES: ok("%s følger fasene" % t, M.can_build(c, t) == M.in_game(t))
		ok("lagres", JSON.parse_string(JSON.stringify(M.til_ordbok())).eras.size() == valgt.size())
	M.create({ size = "liten", rivals = 1, seed = 5, eras = [4, 2] })
	ok("krav fra en utelatt fase arves", M.reqs("satellitt") == ["haub"] or M.reqs("satellitt") == M.reqs("rakett"))
	var q: Dictionary = JSON.parse_string(JSON.stringify(M.til_ordbok()))
	M.fra_ordbok(q)
	ok("utvalget følger med lagringen", M.eras == [2, 4])
	q.erase("eras")
	M.fra_ordbok(q)
	ok("eldre spill har alle fasene", M.eras == [1, 2, 3, 4])

func ok_fant(navn: String, v: bool) -> bool:
	ok("fant " + navn, v)
	return v

func rundt_rute(p: Vector2i) -> Vector2i: ## en ledig naborute på land
	for j in M.nabo[M.idx(p.x, p.y)]:
		if M.walkable(j) and not M.at(j) and not M.city[j]: return M.pos(j)
	return Vector2i(-1, -1)

func avskjæring() -> void:
	M.create({ size = "liten", rivals = 1, seed = 5 })
	for P in M.players: P.human = true
	var c: By = M.cities.filter(func(q: By) -> bool: return q.owner == 1)[0]
	var nær_by := func(d: int) -> Vector2i: # en rute uten by eller enheter så langt fra byen
		for i in M.ter.size():
			if M.dist(M.pos(i), c) == d and not M.city[i] and not M.at(i): return M.pos(i)
		return Vector2i(-1, -1)
	var j := M.spawn(1, "fighter", c)
	var ute := M.spawn(1, "fighter", nær_by.call(3))
	ok("bare jagerfly på en base kan avskjære", M.guard(j).ok and not M.guard(ute).ok and not M.guard(M.at(M.idx(c.x, c.y))[0]).ok)
	rydd([ute])
	for l: Array in [["bomber", 0.784], ["fighter", 0.5]]: # best av tre runder med 70 % og 50 %
		var ned := 0
		for k in 400:
			if not M.by_id(j.id):
				j = M.spawn(1, "fighter", c)
				M.guard(j)
			j.hp = 2; j.bombed = 0; j.xp = 0
			var b := M.spawn(0, l[0], nær_by.call(2))
			M.look(1)
			var død := M.flak(b)
			if død: ned += 1
			if k < 30:
				ok("ett av flyene går tapt", død == (M.by_id(b.id) == null) and død == (M.by_id(j.id) != null))
				ok("jagerflyet blir på basen", not død or (j.x == c.x and j.y == c.y and j.ord == "intercept" and j.bombed == 1))
			rydd([b])
		ok("sjansen for å avskjære %s stemmer" % l[0], nær(ned / 400.0, l[1], 0.08))
	if not M.by_id(j.id): j = M.spawn(1, "fighter", c)
	M.guard(j)
	j.hp = 2; j.bombed = 1
	var b := M.spawn(0, "bomber", nær_by.call(2))
	M.look(1)
	ok("bare én utrykning per runde", not M.flak(b) and b.hp == 2 and j.hp == 2)
	M.begin_turn(1)
	ok("klar igjen neste runde, med samme ordre", not j.bombed and j.ord == "intercept")
	rydd([b])
	b = M.spawn(0, "bomber", nær_by.call(6 + 1))
	M.look(1)
	ok("ikke utenfor rekkevidden", not M.flak(b) and not j.bombed)
	rydd([b])
	b = M.spawn(0, "bomber", nær_by.call(6))
	M.look(1)
	ok("ikke mot fly det ikke ser", M.sees(1, b) or (not M.flak(b) and not j.bombed))
	rydd([b])
	b = M.spawn(1, "bomber", nær_by.call(2))
	ok("ikke mot egne fly", not M.flak(b) and not j.bombed)
	rydd([b])
	var lagret := Enhet.fra_ordbok(JSON.parse_string(JSON.stringify(j.til_ordbok())))
	ok("ordren blir lagret", lagret.ord == "intercept")
	var ved: Vector2i = nær_by.call(1)
	M.cur = 1
	ok("ordren oppheves når flyet flytter", M.step(j, ved.x, ved.y).ok and j.ord == "")

func faser_og_forsyning() -> void:
	for kart: Array in [["liten", 1], ["middels", 3], ["stor", 2]]:
		for frø in range(1, 6):
			M.create({ size = kart[0], rivals = kart[1], seed = frø, jevnt = false })
			var terreng := M.ter.duplicate()
			var antall_før := M.res.size()
			M.create({ size = kart[0], rivals = kart[1], seed = frø })
			ok("forekomstene endrer ikke terrenget", M.ter == terreng and M.res.size() >= antall_før and M.res.size() <= antall_før + 2)
			for c in M.cities:
				if c.owner < 0: continue
				for k in ["jern", "olje"]:
					ok("hovedstaden har %s i nærheten" % k, M.res.any(func(q: Dictionary) -> bool: return q.k == k and M.dist(q, c) <= M.NEAR and M.comp[M.idx(q.x, q.y)] == M.comp[M.idx(c.x, c.y)]))
			var brukt := {}
			for q in M.res:
				var i := M.idx(q.x, q.y)
				ok("forekomsten står på ledig land", M.walkable(i) and M.ter[i] != M.MYR and not M.city[i] and not brukt.has(i) and M.res_at[i] == q or M.high[i] == M.PEAK)
				brukt[i] = true
	M.create({ size = "liten", rivals = 1, seed = 5 })
	var P := M.players[0]
	P.human = true
	var c: By = M.cities.filter(func(q: By) -> bool: return q.owner == 0)[0]
	c.coastal = true
	# Faser
	ok("starter i fase 1", M.era(0) == 1 and M.open(0).all(func(t: String) -> bool: return M.TECHS[t].era == 1))
	ok("nok teknologier i hver fase", range(1, M.ERAS.size()).all(func(e: int) -> bool: return M.TECHS.values().filter(func(t: Dictionary) -> bool: return t.era == e).size() >= M.ERAS[e - 1].need))
	ok("ingen teknologi krever noe fra en senere fase", M.TECHS.values().all(func(t: Dictionary) -> bool: return t.req.all(func(r: String) -> bool: return M.TECHS[r].era <= t.era)))
	for t in ["stal", "fort"]: P.tech[t] = 1
	ok("to teknologier er ikke nok", M.era(0) == 1 and not M.open(0).has("masse"))
	P.goal = "rekk3"; P.rp = 100
	M.begin_turn(0)
	ok("den tredje åpner fase 2", M.era(0) == 2 and M.open(0).has("masse") and M.hendelser.any(func(h: Dictionary) -> bool: return h.text.begins_with("Ny fase")))
	for t in ["fly", "masse", "bombe", "ubat"]: P.tech[t] = 1
	ok("fase 3 er stengt med tre fra fase 2", M.era(0) == 2 and not M.open(0).has("sam"))
	P.tech["artilleri"] = 1
	ok("fire åpner fase 3", M.era(0) == 3 and M.open(0).has("sam"))
	ok("motstanderen er fortsatt i fase 1", M.era(1) == 1)
	# Forsyning
	for q in M.res: q.owner = -1
	ok("slagskip og bombefly krever forsyning", not M.can_build(c, "battleship") and not M.can_build(c, "bomber") and M.can_build(c, "fighter") and M.can_build(c, "tank") and M.can_build(c, "destroyer"))
	var jern: Array = M.res.filter(func(q: Dictionary) -> bool: return q.k == "jern")
	jern[0].owner = 0
	ok("jern åpner for slagskip, ikke bombefly", M.can_build(c, "battleship") and not M.can_build(c, "bomber"))
	var flåte := []
	for k in M.SUPPLY - 1: flåte.append(M.spawn(0, "battleship", c))
	M.set_prod(c, "battleship")
	ok("byen kan fortsette på den siste plassen", M.can_build(c, "battleship") and M.used(0, "jern") == M.SUPPLY)
	var annen: By = M.cities.filter(func(q: By) -> bool: return q.owner < 0)[0]
	annen.owner = 0; annen.coastal = true
	ok("det som bygges i andre byer, regnes med", not M.can_build(annen, "battleship"))
	annen.owner = -1
	c.work = 1000
	M.begin_turn(0)
	ok("den siste blir bygget, og byen bytter til infanteri", M.used(0, "jern", false) == M.SUPPLY and c.prod == "army")
	flåte = M.units.filter(func(u: Enhet) -> bool: return u.t == "battleship")
	ok("alle er forsynt", M.unsupplied(0).is_empty())
	jern[1].owner = 0
	M.set_prod(c, "battleship")
	jern[1].owner = -1
	c.work = M.TYPES.battleship.cost - 1
	M.begin_turn(0)
	ok("byen venter når forsyningen er tapt", M.stuck(c) and c.prod == "battleship" and M.used(0, "jern", false) == M.SUPPLY and M.hendelser[-1].text.contains("jern"))
	M.begin_turn(0)
	jern[1].owner = 0
	M.begin_turn(0)
	ok("og leverer når den er tilbake", not M.stuck(c) and M.used(0, "jern", false) == M.SUPPLY + 1)
	jern[1].owner = -1
	flåte = M.units.filter(func(u: Enhet) -> bool: return u.t == "battleship")
	ok("den nyeste mangler forsyning", M.unsupplied(0).keys() == [flåte[-1].id])
	for u: Enhet in flåte: u.hp = 5
	M.begin_turn(0)
	ok("uten forsyning blir den ikke reparert", flåte[-1].hp == 5 and flåte[0].hp == 7)
	# Nærmeste by
	ok("enhet i byen er framme", M.nearest_home(flåte[0]) == M.idx(c.x, c.y))
	var ute := M.spawn(0, "army", rundt(c))
	ok("infanteri finner hjem", M.nearest_home(ute) == M.idx(c.x, c.y))
	var fly := M.spawn(0, "fighter", rundt(c))
	ok("fly finner nærmeste landingsplass", M.nearest_home(fly) == M.idx(c.x, c.y))

func _regler() -> void:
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
		if hva in ["fortress", "city"]: continue # festningen prøves lenger ned, og byskade i byskade_og_vekst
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
