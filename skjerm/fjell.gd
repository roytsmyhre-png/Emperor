class_name Fjelltegner extends RefCounted
## Slår sammen naboruter med like høyt fjell til blokker, og tegner hver blokk som ett fjellmassiv.

const R := 64.0
const BLOKKER: Array[Vector2i] = [Vector2i(3, 3), Vector2i(4, 2), Vector2i(3, 2), Vector2i(2, 3), Vector2i(2, 2), Vector2i(3, 1), Vector2i(2, 1), Vector2i(1, 2), Vector2i(1, 1)]
const STREK := Color("#2c2730")
## Farger etter høyde: lys side øverst og nederst, mørk side øverst og nederst
const FARGER := [
	[Color("#c3b98c"), Color("#98a066"), Color("#8f8761"), Color("#67753f")],
	[Color("#d8cfcb"), Color("#978d78"), Color("#8d8391"), Color("#5e5a4c")],
	[Color("#c5cbdb"), Color("#7f8496"), Color("#6b7086"), Color("#3f4252")],
]
const SNØ := [0.0, 0.0, 0.5]      ## Hvor langt ned snøen går. Bare topper som ikke kan passeres, har snø.
const RUVER := [0.58, 0.84, 1.0]  ## Hvor høyt fjellet tegnes i forhold til plassen

## Blokkene som ordbok fra ruten nederst til venstre, så de kan tegnes ovenfra og ned: { x, y, w, h }
static func blokker() -> Dictionary:
	var W := Motor.W
	var brukt := PackedByteArray()
	brukt.resize(W * Motor.H)
	var ut := {}
	for b in BLOKKER:
		for y in Motor.H - b.y + 1: for x in W - b.x + 1:
			if _passer(x, y, b, brukt):
				for v in b.y: for u in b.x: brukt[(y + v) * W + x + u] = 1
				ut[(y + b.y - 1) * W + x] = Rect2i(Vector2i(x, y), b)
	return ut

static func _passer(x: int, y: int, b: Vector2i, brukt: PackedByteArray) -> bool:
	var h := Motor.high[y * Motor.W + x]
	if not h: return false
	for v in b.y: for u in b.x:
		var i := (y + v) * Motor.W + x + u
		if brukt[i] or Motor.high[i] != h: return false
		if (u < b.x - 1 and Motor.river[i] & 1) or (v < b.y - 1 and Motor.river[i] & 2): return false # elva skal ikke gå gjennom fjellet
	return true

static func tegn(n: CanvasItem, b: Rect2i) -> void:
	var W := Motor.W
	var nivå := Motor.high[b.position.y * W + b.position.x] - 1
	var o := Vector2(b.position) * R
	var frø := b.position.y * W + b.position.x
	var t := [0]
	var tilf := func(a: float, c: float) -> float:
		t[0] += 1
		return lerpf(a, c, Figurer.hash2(frø, 300 + t[0]))
	var w := b.size.x
	var h := b.size.y
	var over := 20.0 # hvor langt toppen kan stikke opp i ruten over
	for u in w:
		if b.position.y and Motor.river[frø - W + u] & 2: over = -4.0
	var bunn := o.y + h * R
	n.draw_set_transform(Vector2(o.x + w * R / 2, bunn - 7), 0, Vector2(1, 0.17))
	n.draw_circle(Vector2.ZERO, w * R * 0.5, Color(0.05, 0.06, 0.11, 0.3), true, -1, true)
	n.draw_set_transform(Vector2.ZERO)
	var ruver: float = RUVER[nivå]
	for r in h - 1: # rekker bak
		for u in w:
			var høy: float = ((R - 8 + over) if r == 0 else R * 1.1) * ruver * tilf.call(0.78, 0.98)
			_topp(n, Vector2(o.x + (u + 0.5) * R + tilf.call(-7, 7), o.y + (r + 1) * R + 6), tilf.call(34, 42), høy, nivå, frø * 7 + r * 5 + u)
	var plass := h * R - 10 + over
	var høyde: float = minf(plass, (w * 0.5 + 0.75) * R) * ruver * tilf.call(0.93, 1.0)
	for u in w: # skuldrene på hver side av hovedtoppen
		if w == 1 or (w % 2 and u == w / 2): continue
		_topp(n, Vector2(o.x + (u + 0.5) * R + tilf.call(-5, 5), bunn - 9), tilf.call(33, 39), minf(høyde * 0.78, R * 1.15 * ruver) * tilf.call(0.8, 1.0), nivå, frø * 7 + 40 + u)
	_topp(n, Vector2(o.x + w * R / 2 + tilf.call(-5, 5), bunn - 6), minf(w * R * 0.47, maxf(høyde * 0.72, 30)), høyde, nivå, frø * 7 + 60)
	for u in w + 1: # små knauser foran
		if w > 1 or u == 1: _topp(n, Vector2(clampf(o.x + u * R, o.x + 15, o.x + w * R - 15) + tilf.call(-4, 4), bunn - 3), tilf.call(11, 17), R * ruver * tilf.call(0.26, 0.38), nivå, frø * 7 + 80 + u, false)

## Ett fjell med lys venstreside, mørk høyreside og snø. p er midt på foten.
static func _topp(n: CanvasItem, p: Vector2, hw: float, h: float, nivå: int, frø: int, snø := true) -> void:
	var t := [0]
	var j := func(s: float) -> float:
		t[0] += 1
		return (Figurer.hash2(frø, t[0]) - 0.5) * 2 * s
	var ax: float = j.call(hw * 0.16)
	var topp := p + Vector2(ax, -h)
	# Høyde 1 er rundere, de andre er bratte øverst
	var k: Array = [[0.44, 0.84], [0.36, 0.7], [0.3, 0.66]][nivå]
	var side := func(s: float) -> PackedVector2Array: # fra toppen og ned
		return PackedVector2Array([topp,
			p + Vector2(ax + (s * hw - ax) * k[0] + j.call(hw * 0.05), -h * (0.68 + j.call(0.04))),
			p + Vector2(ax + (s * hw - ax) * k[1] + j.call(hw * 0.05), -h * (0.34 + j.call(0.04))),
			p + Vector2(s * hw, 0)])
	var v: PackedVector2Array = side.call(-1.0)
	var g: PackedVector2Array = side.call(1.0)
	var rygg := PackedVector2Array([topp, p + Vector2(ax + hw * (0.03 + j.call(0.05)), -h * 0.68), p + Vector2(ax + hw * (0.12 + j.call(0.06)), -h * 0.34), p + Vector2(ax * 0.5 + hw * 0.16, 0)])
	var f: Array = FARGER[nivå]
	for l: Array in [[v, f[0], f[1]], [g, f[2], f[3]]]:
		var q := (l[0] as PackedVector2Array).duplicate()
		for i in [3, 2, 1]: q.append(rygg[i])
		var c := PackedColorArray()
		for a in q: c.append((l[1] as Color).lerp(l[2], clampf((a.y - topp.y) / h, 0, 1)))
		n.draw_polygon(q, c)
	var s: float = SNØ[nivå] * (1 + j.call(0.12)) if snø else 0.0
	if s > 0:
		for l: Array in [[v, Color.WHITE], [g, Color("#b9c8dc")]]:
			var q := PackedVector2Array([topp])
			if s > 0.4: q.append(l[0][1])
			var a := _ved(l[0], s)
			var b := _ved(rygg, s * 1.1)
			q.append(a)
			q.append(a.lerp(b, 0.3) - Vector2(0, h * 0.09))
			q.append(a.lerp(b, 0.55) + Vector2(0, h * 0.05))
			q.append(a.lerp(b, 0.78) - Vector2(0, h * 0.05))
			q.append(b)
			if s > 0.4: q.append(rygg[1])
			if Geometry2D.triangulate_polygon(q): n.draw_colored_polygon(q, l[1])
	var svak := Color(STREK, 0.38)
	n.draw_polyline(PackedVector2Array([v[2], v[2] + Vector2(hw * 0.2, h * 0.05), v[2] + Vector2(hw * 0.14, h * 0.2)]), svak, 1.1, true)
	n.draw_polyline(PackedVector2Array([g[2], g[2] + Vector2(-hw * 0.18, h * 0.09), g[2] + Vector2(-hw * 0.1, h * 0.22)]), svak, 1.1, true)
	var kant := v.duplicate()
	kant.reverse()
	for i in [1, 2, 3]: kant.append(g[i])
	kant.append(kant[0])
	n.draw_polyline(kant, STREK, 1.8, true)

## Punktet andelen s ned langs linjen fra toppen
static func _ved(l: PackedVector2Array, s: float) -> Vector2:
	var y := lerpf(l[0].y, l[3].y, s)
	for i in 3:
		if y <= l[i + 1].y: return l[i].lerp(l[i + 1], (y - l[i].y) / maxf(0.01, l[i + 1].y - l[i].y))
	return l[3]
