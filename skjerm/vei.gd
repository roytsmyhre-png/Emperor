class_name Veitegner extends RefCounted
## Legger vei og jernbane som myke bånd gjennom landskapet. Utseendet ligger i vei.gdshader.
## Hver rute får et punkt litt til side for midten. Båndet går fra midten av én forbindelse til midten av den neste
## med punktet som styrepunkt, så retningen er den samme på begge sider av skjøten.

const R := 64.0
const BREDDE := 15.0  ## Halve båndet i shaderens mål, med plass til myke kanter
const SMAL := 0.64    ## Hvor bredt båndet tegnes i forhold til målene i shaderen
const DELER := 10     ## Rette stykker i hver kurve
const SVILLE := 4.6   ## Avstand mellom svillene
enum { KANT, VEI, PUKK, SVILLER, SKINNER }

var broer: Array[PackedVector2Array] = [] ## Midtpunkt og retning
var nett: ArrayMesh

var _har_vei: Callable
var _har_bane: Callable
var _elvepunkt: Callable
var _naboer: Array[Dictionary] = [{}, {}] # vei og bane: rute -> { naborute: punktet der de møtes }
var _punkt := {}
var _spor_midt := {}
var _hjørner := PackedVector2Array()
var _mål := PackedVector2Array()
var _farger := PackedColorArray()


func _init(har_vei: Callable, har_bane: Callable, elvepunkt: Callable) -> void:
	_har_vei = har_vei
	_har_bane = har_bane
	_elvepunkt = elvepunkt
	_finn_forbindelser()
	_legg_punkter()
	_finn_møter()
	var spor := _kurver(1)
	var veier := _kurver(0)
	for lag: int in [KANT, VEI]: for k in veier: _bånd(k, lag)
	for lag: int in [PUKK, SVILLER, SKINNER]: for k in spor: _bånd(k, lag)
	if _hjørner:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = _hjørner
		a[Mesh.ARRAY_TEX_UV] = _mål
		a[Mesh.ARRAY_COLOR] = _farger
		nett = ArrayMesh.new()
		nett.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)

func _finn_forbindelser() -> void:
	for i in Motor.roads:
		if not _har_vei.call(i): continue
		var x := i % Motor.W
		var y := i / Motor.W
		var bane: bool = _har_bane.call(i)
		_naboer[1 if bane else 0].get_or_add(i, {})
		var har := func(a: int, b: int, hva: Callable) -> bool: return Motor.inside(x + a, y + b) and (hva.call(i + a + b * Motor.W) or Motor.city[i + a + b * Motor.W] != null)
		var på := func(d: Vector2i, hva: Callable) -> bool: # skrå forbindelser sløyfes der veien uansett går rundt hjørnet
			return har.call(d.x, d.y, hva) and not (d.x and d.y and (har.call(d.x, 0, hva) or har.call(0, d.y, hva)))
		for d: Vector2i in Motor.D8:
			var slag := -1
			if bane and på.call(d, _har_bane): slag = 1
			elif på.call(d, _har_vei) and not (bane and har.call(d.x, d.y, _har_bane)): slag = 0
			if slag < 0: continue
			var j := i + d.x + d.y * Motor.W
			_naboer[slag].get_or_add(i, {})[j] = Vector2.ZERO
			_naboer[slag].get_or_add(j, {})[i] = Vector2.ZERO

func _midte(i: int) -> Vector2:
	return Vector2(i % Motor.W + 0.5, i / Motor.W + 0.5) * R

func _legg_punkter() -> void:
	var alle := {}
	for slag in 2: for i: int in _naboer[slag]:
		_punkt[i] = _midte(i)
		alle.get_or_add(i, {}).merge(_naboer[slag][i])
	for runde in 2: # retter ut trappetrinn
		var ny := {}
		for i: int in alle:
			var l: Array = alle[i].keys()
			ny[i] = _punkt[i] if l.size() != 2 or Motor.city[i] else _midte(i) + (_punkt[i] * 0.4 + (_punkt[l[0]] + _punkt[l[1]]) * 0.3 - _midte(i)).limit_length(15)
		_punkt = ny
	for i: int in alle: # slake svinger over flere ruter
		if Motor.city[i]: continue
		var x := float(i % Motor.W)
		var y := float(i / Motor.W)
		_punkt[i] += Vector2(sin(y * 1.25 + x * 0.55 + 1.0), sin(x * 1.25 - y * 0.55)) * 14 + Vector2(Figurer.hash2(i, 411) - 0.5, Figurer.hash2(i, 412) - 0.5) * 7

func _finn_møter() -> void:
	var over := [] # [rute, naborute, der elva ligger]
	for slag in 2: for i: int in _naboer[slag]: for j: int in _naboer[slag][i]:
		if j < i or not Motor.by_river[i] or not Motor.crosses(i, j): continue
		var a := Vector2i(i % Motor.W, i / Motor.W)
		var d := Vector2i(j % Motor.W, j / Motor.W) - a
		var m: Vector2
		if not d.x: m = (_elvepunkt.call(a + Vector2i(0, 1)) + _elvepunkt.call(a + Vector2i(1, 1))) / 2
		elif not d.y: m = (_elvepunkt.call(a + Vector2i(1, 0)) + _elvepunkt.call(a + Vector2i(1, 1))) / 2
		else: m = _elv_ved(Vector2i(maxi(a.x, a.x + d.x), maxi(a.y, a.y + d.y)))
		over.append([i, j, m])
	# Bruene skal ligge over elva. Punktene på begge sider flyttes, så kurven fortsatt er myk.
	for runde in 4: for o: Array in over:
		var skift: Vector2 = o[2] - (_punkt[o[0]] + _punkt[o[1]]) / 2
		if Motor.city[o[0]] or Motor.city[o[1]]: skift *= 2
		for k in 2:
			var i: int = o[k]
			if not Motor.city[i]: _punkt[i] = _midte(i) + (_punkt[i] + skift - _midte(i)).limit_length(26)
	for o: Array in over: broer.append(PackedVector2Array([(_punkt[o[0]] + _punkt[o[1]]) / 2, (_punkt[o[1]] - _punkt[o[0]]).normalized()]))
	for slag in 2: for i: int in _naboer[slag]: for j: int in _naboer[slag][i]: _naboer[slag][i][j] = (_punkt[i] + _punkt[j]) / 2

## Der elva faktisk går forbi et rutehjørne. Den runder hjørnet på innsiden av punktet sitt.
func _elv_ved(v: Vector2i) -> Vector2:
	var p: Vector2 = _elvepunkt.call(v)
	var naboer: Array[Vector2] = []
	for q: Array in [[Vector2i(-1, -1), 1, Vector2i(0, -1)], [Vector2i(-1, 0), 1, Vector2i(0, 1)], [Vector2i(-1, -1), 2, Vector2i(-1, 0)], [Vector2i(0, -1), 2, Vector2i(1, 0)]]:
		var t: Vector2i = v + q[0]
		if Motor.inside(t.x, t.y) and Motor.river[Motor.idx(t.x, t.y)] & q[1]: naboer.append(_elvepunkt.call(v + q[2]))
	return p * 0.75 + (naboer[0] + naboer[1]) * 0.125 if naboer.size() == 2 else p

## Kurvene som [fra, styrepunkt, til, blekner i enden]
func _kurver(slag: int) -> Array[Array]:
	var ut: Array[Array] = []
	for i: int in _naboer[slag]:
		var p: Vector2 = _punkt[i]
		var møter: Array = _naboer[slag][i].values()
		if Motor.city[i]:
			for m: Vector2 in møter: ut.append([m, (m + p) / 2, p, false])
			continue
		if møter.is_empty(): # en enslig rute
			for s: float in [-1.0, 1.0]: ut.append([p, p + Vector2(9 * s, 0), p + Vector2(18 * s, 2), true])
			continue
		if møter.size() == 1:
			var slutt: Vector2 = _spor_midt.get(i, p) if not slag else p
			ut.append([møter[0], (møter[0] + p) / 2, slutt, slutt == p])
			continue
		# De som ligger rettest overfor hverandre, går rett gjennom. Resten svinger inn på dem som i et sporskifte.
		var igjen := range(møter.size())
		var rett := func(a: int, b: int) -> float: return (møter[a] - p).normalized().dot((møter[b] - p).normalized())
		while igjen:
			var beste := []
			var minst := 2.0
			for a: int in igjen: for b in møter.size():
				if a == b or (igjen.size() == møter.size() and not b in igjen): continue
				var v: float = rett.call(a, b) - (0.2 if b in igjen else 0.0)
				if v < minst:
					minst = v
					beste = [a, b]
			var fra: Vector2 = møter[beste[0]]
			var til: Vector2 = møter[beste[1]]
			if not _spor_midt.has(i) and slag: _spor_midt[i] = fra * 0.25 + p * 0.5 + til * 0.25
			ut.append([fra, p, til, false])
			for a: int in beste: igjen.erase(a)
	return ut

func _bånd(k: Array, lag: int) -> void:
	var a: Vector2 = k[0]
	var b: Vector2 = k[1]
	var c: Vector2 = k[2]
	var punkter := PackedVector2Array()
	for n in DELER + 1: punkter.append(a.lerp(b, n / float(DELER)).lerp(b.lerp(c, n / float(DELER)), n / float(DELER)))
	var lengde := 0.0
	for n in DELER: lengde += punkter[n].distance_to(punkter[n + 1])
	var skala := maxf(1, roundf(lengde / SVILLE)) / maxf(lengde, 0.01) # et helt antall sviller, så de går opp i skjøten
	var gått := 0.0
	var forrige := []
	# Hjørnene rundes av, så båndene møtes nøyaktig uten sprekker i skjøten
	for n in DELER + 1:
		var t := n / float(DELER)
		var retning := (b - a).lerp(c - b, t).normalized()
		if n: gått += punkter[n].distance_to(punkter[n - 1])
		var ut := retning.orthogonal() * BREDDE * SMAL
		var farge := Color(lag / 8.0, 0, 0, clampf((lengde - gått) / 9, 0, 1) if k[3] else 1.0)
		var nå := [(punkter[n] - ut).snappedf(0.05), (punkter[n] + ut).snappedf(0.05), gått * skala, farge]
		if n:
			_hjørner.append_array([forrige[0], forrige[1], nå[1], forrige[0], nå[1], nå[0]])
			var u: float = forrige[2]
			var v: float = nå[2]
			_mål.append_array([Vector2(u, -BREDDE), Vector2(u, BREDDE), Vector2(v, BREDDE), Vector2(u, -BREDDE), Vector2(v, BREDDE), Vector2(v, -BREDDE)])
			var f: Color = forrige[3]
			_farger.append_array([f, f, farge, f, farge, farge])
		forrige = nå
