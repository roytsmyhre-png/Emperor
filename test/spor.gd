extends Node
## Spiller partiene i fasiten på nytt og sammenligner tilstanden etter hvert trekk.
## godot --headless --path . res://test/spor.tscn -- res://test/spor.txt [første parti] [antall partier]

func h(s: String) -> int:
	var v := 7
	for k in s.length(): v = (v * 31 + s.unicode_at(k)) & 0xffffffff
	return v

func linje() -> Array:
	var M := Motor
	var u := ";".join(M.units.map(func(q: Enhet): return ",".join([q.id, q.o, q.t, q.x, q.y, q.hp, int(q.mv * 2), q.xp, q.dug, q.on, q.fuel, q.drill, q.ord].map(str))))
	var c := ";".join(M.cities.map(func(q: By): return ",".join([q.id, q.owner, q.size, q.prod, floori(q.work * 1000 + 0.5), q.ind, q.wall, q.bar, q.done].map(str))))
	var r := "".join(Array(M.road).map(str)) + ",".join(M.res.map(func(q): return str(q.owner))) + ";".join(M.players.map(func(P: Spiller): return ",".join([str(P.rp), P.goal, str(P.lost), str(P.kills), "+".join(P.tech.keys()), "".join(Array(P.seen).map(str))])))
	var l := "|".join(M.hendelser.map(func(q): return "%d%s%d%s" % [q.turn, q.text, q.x, q.kind])) + "|".join(M.battles.map(func(b): return ",".join([b.a, b.at, b.d, b.dt, b.city, b.win, b.text].map(str))))
	return ["%d %d %d %d %d %d %d %d" % [M.turn, M.cur, M.rng, M.units.size(), h(u), h(c), h(r), h(l)], u, c, l]

func bot(p: int) -> void:
	var M := Motor
	var P := M.players[p]
	if not P.goal:
		var o := M.open(p)
		if o: P.goal = o[M.ri(o.size())]
	for c in M.cities:
		if c.owner != p: continue
		if c.done or c.fresh or M.rnd() < 0.05:
			c.done = ""
			var v: Array = (M.TYPES.keys() + ["wall", "barracks", "industry", "research"]).filter(func(t): return t != "fortress" and M.can_build(c, t))
			var t: String = v[M.ri(v.size())]
			if M.TYPES.has(t) and M.TYPES[t].fixed:
				var x := c.x + M.ri(9) - 4
				var y := c.y + M.ri(9) - 4
				if M.inside(x, y): M.start_site(c, t, M.idx(x, y))
			else: M.set_prod(c, t)
		elif M.rnd() < 0.03:
			var g: Dictionary = M.road_planner(c).find(M.ri(M.W * M.H))
			if g and g.tiles.size() < 12: M.start_road(c, g.tiles)
	for u: Enhet in M.units.filter(func(v): return v.o == p):
		if not M.by_id(u.id) or u.T.fixed: continue
		var r := M.rnd()
		if u.t == "artillery":
			var t := M.targets(u)
			var w := M.breaches(u)
			if t:
				M.shoot(u, t[0].i)
				continue
			if w:
				M.shoot_wall(u, w[0].i)
				continue
		if u.t == "bomber":
			var l := M.strikes(u)
			if l:
				var t: Dictionary = l[M.ri(l.size())]
				if t.has("what"): M.bomb_city(u, t.i, t.what)
				else: M.go(u, t.i)
		if not M.by_id(u.id): continue
		if u.T.cap and r < 0.6: M.load_all(u)
		if r < 0.1 and not u.on:
			M.fortify(u)
			continue
		if r < 0.15:
			M.board(u)
			continue
		if u.ord == "fort" and r < 0.8: continue
		if not u.ord or u.ord == "fort":
			if r < 0.6: u.ord = "explore"
			else:
				u.ord = "goto"
				u.ord_x = M.ri(M.W)
				u.ord_y = M.ri(M.H)
		M.follow(u)
		for k in 3:
			if not M.by_id(u.id) or u.mv <= 0: break
			var f := -1
			for j in M.neigh(M.idx(u.x, u.y)):
				var c := M.city_at(j)
				if f < 0 and (M.foes_seen(p, j) or (c and c.owner != p)): f = j
			if f < 0 or not M.go(u, f).ok: break

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var l := FileAccess.get_file_as_string(a[0] if a else "res://test/spor.txt").split("\n", false)
	var fra := int(a[1]) if a.size() > 1 else 0
	var ant := int(a[2]) if a.size() > 2 else 99
	var nr := -1
	var k := 0
	while k < l.size():
		var o: Dictionary = JSON.parse_string(l[k].substr(2))
		nr += 1
		var slutt := k + 1
		while slutt < l.size() and not l[slutt].begins_with("#"): slutt += 1
		if nr >= fra and nr < fra + ant: parti(o, l.slice(k + 1, slutt))
		k = slutt
	get_tree().quit()

func parti(o: Dictionary, fasit: PackedStringArray) -> void:
	for f in ["rivals", "seed"]: o[f] = int(o[f])
	KI.jernbane = false # fasiten er laget før jernbane, festninger, elver, fjellhøyder, torpedobombere, overvåkingsfly, myr, missilkryssere og den smartere datamotstanderen kom
	KI.festninger = false
	KI.nye_fly = false
	KI.enkle = [0, 1, 2, 3]
	for t in ["torpedo", "recon", "cruiser", "spy", "jet", "strike", "rocket", "coastal", "railgun", "pioneer", "minelayer", "nsub", "silo", "abm"]: Motor.TYPES.erase(t)
	for t in ["torpedo", "overvak", "missil", "jet", "jabo", "rakett", "kyst", "mine", "jernart", "abm", "kjerne", "satellitt", "icbm"]: Motor.TECHS.erase(t)
	Motor.PORT = { hit = 0.0, dmg = 1, own = 99 }
	Motor.faser = false
	Motor.byskade = false
	var pris := { "fly": 45, "stal": 45, "fort": 60, "ubat": 95, "bombe": 110, "sam": 100, "radar": 95, "masse": 130, "motor": 150, "hangar": 150, "artilleri": 180, "rekk3": 80, "rekk4": 160 }
	for t: String in pris: Motor.TECHS[t].cost = pris[t]
	o.jevnt = false
	o.myr = false
	o.elver = false
	o["høyder"] = false
	Motor.create(o)
	var verst := 0
	var t0 := Time.get_ticks_msec()
	var brukt := 0
	for k in fasit.size():
		var s := linje()
		if s[0] != fasit[k]:
			print("AVVIK parti %s linje %d\n  fasit %s\n  her   %s" % [o, k, fasit[k], s[0]])
			return
		if k == fasit.size() - 1: break
		var p := Motor.cur
		var t := Time.get_ticks_usec()
		if Motor.players[p].human: bot(p)
		else: KI.run(p)
		var d := Time.get_ticks_usec() - t
		if not Motor.players[p].human:
			verst = maxi(verst, d)
			brukt += d
		if not Motor.over: Motor.pass_turn()
		Motor.fx.clear()
	print("LIKT parti %d %s: %d trekk, runde %d, %s, KI %.1f ms i snitt, tregeste %d ms, i alt %d s" % [o.seed, o.size, fasit.size() - 1, Motor.turn, "vunnet" if Motor.over else "pågår", brukt / 1000.0 / fasit.size(), verst / 1000, (Time.get_ticks_msec() - t0) / 1000])
