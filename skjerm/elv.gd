class_name Elvetegner extends RefCounted
## Legger elvene som smale, buktende bånd langs kantene mellom rutene. Utseendet ligger i elv.gdshader.
## Hver kant har et punkt og en retning elva går gjennom. Retningen svinger annenhver vei, så elva slynger seg.
## Elva er smal ved kilden og blir bredere for hvert stykke nedover mot havet.

const R := 64.0
const BREDDE := 15.0       ## Halve båndet, med plass til breddene
const SMAL := 1.5          ## Halve vannbredden ved kilden
const BRED := 4.3          ## Halve vannbredden på det bredeste
const DELER := 12          ## Rette stykker i hver kurve
enum { KANT, VANN }

var nett: ArrayMesh

var _naboer := {}  # hjørne -> hjørnene det er elv til
var _nedover := {} # hjørne -> neste hjørne på vei mot havet
var _lengde := {}  # hjørne -> hvor mange kanter som renner hit
var _hjørner := PackedVector2Array()
var _mål := PackedVector2Array()
var _farger := PackedColorArray()


func _init() -> void:
	for i in Motor.W * Motor.H:
		var h := Vector2i(i % Motor.W + 1, i / Motor.W + 1)
		if Motor.river[i] & 1: _kant(h - Vector2i(0, 1), h)
		if Motor.river[i] & 2: _kant(h - Vector2i(1, 0), h)
	_finn_løp()
	var kurver := _kurver()
	for lag: int in [KANT, VANN]: for k in kurver: _bånd(k, lag)
	if _hjørner:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = _hjørner
		a[Mesh.ARRAY_TEX_UV] = _mål
		a[Mesh.ARRAY_COLOR] = _farger
		nett = ArrayMesh.new()
		nett.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)

func _kant(a: Vector2i, b: Vector2i) -> void:
	_naboer.get_or_add(a, []).append(b)
	_naboer.get_or_add(b, []).append(a)


# ---------- Hvor elva går. Brukes også av bruene. ----------
## Retningene fra et rutehjørne til havrutene rundt det
static func havruter(v: Vector2i) -> Array[Vector2]:
	var ut: Array[Vector2] = []
	for q: Vector2i in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 0)]:
		var t := v + q
		if not Motor.inside(t.x, t.y) or not Motor.ter[Motor.idx(t.x, t.y)]: ut.append(Vector2(q) + Vector2(0.5, 0.5))
	return ut

## Omtrent der elva svinger ved et rutehjørne. Ved havet ligger punktet et stykke ute i vannet.
static func punkt(v: Vector2i) -> Vector2:
	var hav := havruter(v)
	if not hav: return Vector2(v) * R + Vector2(_tall(v, 5) - 0.5, _tall(v, 6) - 0.5) * 26
	var sum := Vector2.ZERO
	for q in hav: sum += q
	return Vector2(v) * R + sum.normalized() * [0, 26, 14, 4, 0][hav.size()]

static func _tall(v: Vector2i, n: int) -> float:
	return Figurer.hash2(v.x * 97 + v.y, n)

## Punktet elva går gjennom på kanten mellom to hjørner, og retningen fra a mot b der
static func midt(a: Vector2i, b: Vector2i) -> PackedVector2Array:
	var snudd := b < a
	var fra := b if snudd else a
	var til := a if snudd else b
	var langs := punkt(til) - punkt(fra)
	var side := 1.0 if (fra.x + fra.y) % 2 else -1.0
	var retning := langs.normalized().rotated(side * lerpf(0.45, 0.85, _tall(fra, 7 + til.x - fra.x)))
	var p := (punkt(fra) + punkt(til)) / 2 + langs.normalized().orthogonal() * (_tall(fra, 9 + til.x - fra.x) - 0.5) * 14
	return PackedVector2Array([p, -retning if snudd else retning])

## Styrepunktene for elva fra kanten a–v til kanten v–b
static func sving(a: Vector2i, v: Vector2i, b: Vector2i) -> PackedVector2Array:
	var inn := midt(a, v)
	var ut := midt(v, b)
	var l := inn[0].distance_to(ut[0]) * 0.42
	return PackedVector2Array([inn[0], inn[0] + inn[1] * l, ut[0] - ut[1] * l, ut[0]])

## Der elva går forbi et rutehjørne
static func ved(v: Vector2i) -> Vector2:
	var naboer: Array[Vector2i] = []
	for q: Array in [[Vector2i(-1, -1), 1, Vector2i(0, -1)], [Vector2i(-1, 0), 1, Vector2i(0, 1)], [Vector2i(-1, -1), 2, Vector2i(-1, 0)], [Vector2i(0, -1), 2, Vector2i(1, 0)]]:
		var t: Vector2i = v + q[0]
		if Motor.inside(t.x, t.y) and Motor.river[Motor.idx(t.x, t.y)] & q[1]: naboer.append(v + q[2])
	if naboer.size() < 2 or havruter(v): return punkt(v)
	var k := sving(naboer[0], v, naboer[1])
	return k[0].bezier_interpolate(k[1], k[2], k[3], 0.5)


# ---------- Løp og bånd ----------
## Følger elvene fra havet og oppover, så hvert hjørne vet hvilken vei vannet renner og hvor mye som kommer ovenfra
func _finn_løp() -> void:
	var kø: Array[Vector2i] = []
	var sett := {}
	for v: Vector2i in _naboer:
		if havruter(v):
			kø.append(v)
			sett[v] = true
	var alle: Array = _naboer.keys()
	var k := 0
	while sett.size() < alle.size() or k < kø.size():
		if k == kø.size(): # et løp uten munning
			var v: Vector2i = alle.filter(func(q: Vector2i) -> bool: return not sett.has(q))[0]
			kø.append(v)
			sett[v] = true
		var her := kø[k]
		k += 1
		for n: Vector2i in _naboer[her]:
			if sett.has(n): continue
			sett[n] = true
			_nedover[n] = her
			kø.append(n)
	kø.reverse()
	for v in kø:
		if _nedover.has(v): _lengde[_nedover[v]] = _lengde.get(_nedover[v], 0) + _lengde.get(v, 0) + 1

## Halve vannbredden på en kant
func _vannbredde(a: Vector2i, b: Vector2i) -> float:
	return lerpf(SMAL + 0.5, BRED, minf(1, maxi(_lengde.get(a, 0), _lengde.get(b, 0)) / 9.0))

## Kurvene som [styrepunkter, bredde i starten, bredde i enden, dekning i starten, dekning i enden]
func _kurver() -> Array[Array]:
	var ut: Array[Array] = []
	for v: Vector2i in _naboer:
		var p := punkt(v)
		if havruter(v): # munningen vider seg ut og går over i havet
			for a: Vector2i in _naboer[v]:
				var m := midt(a, v)
				var b := _vannbredde(a, v)
				ut.append([PackedVector2Array([m[0], m[0] + m[1] * 14, m[0].lerp(p, 0.65), p]), b, b * 1.9, 1.0, 0.0])
			continue
		var ned: Vector2i = _nedover.get(v, _naboer[v][0])
		for a: Vector2i in _naboer[v]:
			if a != ned: ut.append([sving(a, v, ned), _vannbredde(a, v), _vannbredde(v, ned), 1.0, 1.0])
		if _naboer[v].size() == 1: # kilden
			var m := midt(v, ned)
			ut.append([PackedVector2Array([p, p.lerp(m[0], 0.4), m[0] - m[1] * 12, m[0]]), SMAL * 0.5, _vannbredde(v, ned), 0.0, 1.0])
	return ut

func _bånd(k: Array, lag: int) -> void:
	var s: PackedVector2Array = k[0]
	var gått := 0.0
	var før := Vector2.ZERO
	var forrige := []
	for n in DELER + 1:
		var t := n / float(DELER)
		var p := s[0].bezier_interpolate(s[1], s[2], s[3], t)
		var retning := (s[1] - s[0] if n == 0 else s[3] - s[2] if n == DELER else s[0].bezier_derivative(s[1], s[2], s[3], t)).normalized()
		if n: gått += p.distance_to(før)
		før = p
		var ut := retning.orthogonal() * BREDDE
		var dekning := lerpf(k[3], k[4], smoothstep(0.35, 1.0, t) if k[4] < 1 else smoothstep(0.0, 0.5, t))
		var farge := Color(lag, lerpf(k[1], k[2], smoothstep(0.0, 1.0, t)) / 16, 0, dekning)
		# Hjørnene rundes av, så båndene møtes uten sprekker
		var nå := [(p - ut).snappedf(0.05), (p + ut).snappedf(0.05), gått, farge]
		if n:
			_hjørner.append_array([forrige[0], forrige[1], nå[1], forrige[0], nå[1], nå[0]])
			var u: float = forrige[2]
			_mål.append_array([Vector2(u, -BREDDE), Vector2(u, BREDDE), Vector2(gått, BREDDE), Vector2(u, -BREDDE), Vector2(gått, BREDDE), Vector2(gått, -BREDDE)])
			var f: Color = forrige[3]
			_farger.append_array([f, f, farge, f, farge, farge])
		forrige = nå
