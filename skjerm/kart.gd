class_name Kart extends Control
## Kartvisningen. Bakken, figurene og tåka ligger i verden, som bare flyttes og skaleres når kartet dras.
## Merker, rammer, navn og eksplosjoner tegnes i skjermens egne koordinater, så tekst og streker er skarpe.

signal klikket(rute: Vector2i, tving: bool)
signal pekt(rute: Vector2i)
signal visning_endret

const RUTE := 64.0
const MIN_ZOOM := 10.0
const MAKS_ZOOM := 72.0
const RØD := Color("#ff5a45")
const GUL := Color("#ffd84a")
const GRØNN := Color("#7be06a")

var spill: Spill
var zoom := 40.0                ## Piksler per rute
var hjørne := Vector2.ZERO      ## Kartpunktet øverst til venstre, i ruter
var smell: Array[Dictionary] = []
var laast := false              ## Motstanderne regner. Tilstanden kan ikke leses.

var verden := Node2D.new()
var land_stoff := ShaderMaterial.new()
var taake_stoff := ShaderMaterial.new()
var _land := ColorRect.new()
var _taake := ColorRect.new()
var _pynt := Node2D.new()
var _elv := Node2D.new()
var _vei := Node2D.new()
var _byer := Node2D.new()
var _enheter := Node2D.new()
var _merker := Control.new()
var _smell := Control.new()
var _syn_bilde: Image
var _syn: ImageTexture
var _dra := {}
var _boks := StyleBoxFlat.new()


func _init() -> void:
	clip_contents = true
	focus_mode = Control.FOCUS_CLICK
	mouse_default_cursor_shape = Control.CURSOR_CROSS
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(verden)
	_land.material = land_stoff
	_taake.material = taake_stoff
	for n: CanvasItem in [_land, _pynt, _elv, _vei, _byer, _taake, _enheter]: verden.add_child(n)
	for n: Control in [_land, _taake, _merker, _smell]: n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for n: Control in [_merker, _smell]:
		add_child(n)
		n.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pynt.draw.connect(_tegn_pynt)
	_elv.draw.connect(_tegn_elv)
	_vei.draw.connect(_tegn_vei)
	_byer.draw.connect(_tegn_byer)
	_enheter.draw.connect(_tegn_enheter)
	_merker.draw.connect(_tegn_merker)
	_smell.draw.connect(_tegn_smell)

func _ready() -> void:
	land_stoff.shader = load("res://skjerm/land.gdshader")
	taake_stoff.shader = load("res://skjerm/taake.gdshader")
	var stoy: Image = (load("res://grafikk/stoy.png") as Texture2D).get_image()
	stoy.generate_mipmaps()
	land_stoff.set_shader_parameter("stoy", ImageTexture.create_from_image(stoy))
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0, 0.16, 0.32, 0.43, 0.458, 0.475, 0.49, 0.54, 0.585, 0.625, 0.72, 1])
	g.colors = PackedColorArray(["#2450b8", "#2b62ca", "#3d8bdc", "#6fc3ea", "#e2f6fa", "#d6eef0", "#cdb06c", "#efdca0", "#e0d088", "#7dbb58", "#5cb04c", "#55a948"].map(func(c: String) -> Color: return Color(c)))
	var r := GradientTexture1D.new()
	r.width = 1024
	r.gradient = g
	land_stoff.set_shader_parameter("rampe", r)
	resized.connect(_tilpass)

## Kalles når et nytt kart er laget eller lastet
func nytt_kart() -> void:
	var W := Motor.W
	var H := Motor.H
	var b := Image.create_empty(W, H, false, Image.FORMAT_RG8)
	for y in H: for x in W:
		var s := 0
		var n := 0
		for v in range(maxi(0, y - 2), mini(H, y + 3)): for u in range(maxi(0, x - 2), mini(W, x + 3)):
			n += 1
			if Motor.ter[v * W + u]: s += 1
		b.set_pixel(x, y, Color8(Motor.ter[y * W + x], roundi(255.0 * s / n), 0))
	var felt := Vector2(W, H)
	land_stoff.set_shader_parameter("terreng", ImageTexture.create_from_image(b))
	land_stoff.set_shader_parameter("felt", felt)
	_syn_bilde = Image.create_empty(W, H, false, Image.FORMAT_RG8)
	_syn = ImageTexture.create_from_image(_syn_bilde)
	taake_stoff.set_shader_parameter("syn", _syn)
	taake_stoff.set_shader_parameter("syn_myk", _syn)
	taake_stoff.set_shader_parameter("felt", felt)
	_land.size = felt * RUTE
	_taake.size = felt * RUTE
	_pynt.queue_redraw()
	_elv.queue_redraw()


# ---------- Visning ----------
func _tilpass() -> void:
	if Motor.klar: _flytt(hjørne)

func _flytt(p: Vector2) -> void:
	var s := size / zoom
	for k in 2:
		var n: float = [Motor.W, Motor.H][k]
		p[k] = (n - s[k]) / 2 if s[k] >= n else clampf(p[k], -1, n - s[k] + 1)
	hjørne = p
	verden.scale = Vector2.ONE * zoom / RUTE
	verden.position = -(hjørne * zoom).round()
	if not laast:
		_merker.queue_redraw()
		_smell.queue_redraw()
	visning_endret.emit()

func sentrer(p: Vector2) -> void:
	_flytt(p + Vector2(0.5, 0.5) - size / zoom / 2)

## Flytt bare hvis ruten er nær kanten eller utenfor
func vis(p: Vector2) -> void:
	var s := size / zoom
	var m := minf(3, minf(s.x, s.y) / 4)
	if not Rect2(hjørne, s).grow(-m).encloses(Rect2(p, Vector2.ONE)): sentrer(p)

func skyv(d: Vector2) -> void:
	_flytt(hjørne + d)

func zoom_inn(f: float, ved := size / 2) -> void:
	var p := hjørne + ved / zoom
	zoom = clampf(zoom * f, MIN_ZOOM, MAKS_ZOOM)
	_flytt(p - ved / zoom)
	oppdater()

## Tegner alt som avhenger av spillets tilstand på nytt
func oppdater() -> void:
	if not Motor.klar or laast: return
	_taake.visible = not spill.alt
	if not spill.alt:
		var vis_nå := Motor.look(Spill.ME)
		var seen := Motor.players[Spill.ME].seen
		var d := PackedByteArray()
		d.resize(seen.size() * 2)
		for i in seen.size():
			d[i * 2] = 255 if seen[i] else 0
			d[i * 2 + 1] = 255 if vis_nå[i] else 0
		_syn_bilde.set_data(Motor.W, Motor.H, false, Image.FORMAT_RG8, d)
		_syn.update(_syn_bilde)
	for n: CanvasItem in [_vei, _byer, _enheter, _merker, _smell]: n.queue_redraw()

func merk() -> void:
	if not laast: _merker.queue_redraw()


# ---------- Mus ----------
func rute(p: Vector2) -> Vector2i:
	return Vector2i((hjørne + p / zoom).floor())

func _gui_input(e: InputEvent) -> void:
	if not Motor.klar or laast: return
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed: zoom_inn(1.15, e.position)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed: zoom_inn(1 / 1.15, e.position)
		elif e.button_index == MOUSE_BUTTON_LEFT or e.button_index == MOUSE_BUTTON_RIGHT:
			if e.pressed: _dra = { fra = e.position, hjørne = hjørne, flyttet = false }
			elif _dra:
				var flyttet: bool = _dra.flyttet
				var fra: Vector2 = _dra.fra
				_dra = {}
				if not flyttet: klikket.emit(rute(fra), e.button_index == MOUSE_BUTTON_RIGHT)
		accept_event()
	elif e is InputEventMouseMotion:
		if not _dra: pekt.emit(rute(e.position))
		else:
			var d: Vector2 = e.position - _dra.fra
			if d.length() > 7: _dra.flyttet = true
			if _dra.flyttet: _flytt(_dra.hjørne - d / zoom)
	elif e is InputEventMagnifyGesture: zoom_inn(e.factor, e.position)
	elif e is InputEventPanGesture: skyv(e.delta * 20 / zoom)


# ---------- Tegning i verden, 64 enheter per rute ----------
func _nivå(skala := 1.0) -> float:
	return zoom * skala * get_window().content_scale_factor

func _figur(n: CanvasItem, t: String, o: int, x: int, y: int, skala := 1.0, løft := 0.0, farge := Color.WHITE) -> void:
	var s := RUTE * skala
	n.draw_texture_rect(Figurer.sprite(t, o, _nivå(skala)), Rect2(x * RUTE + (RUTE - s) / 2, y * RUTE + (RUTE - s) / 2 - løft * RUTE, s, s), false, farge)

func _tegn_pynt() -> void:
	if not Motor.klar: return
	var tavle := Figurer.pynt()
	var fjell := Fjelltegner.blokker()
	for i in Motor.W * Motor.H:
		if fjell.has(i): Fjelltegner.tegn(_pynt, fjell[i])
		if Motor.ter[i] == Motor.FJELL: continue
		var navn: String = ["krus", "gress", "skog"][Motor.ter[i]]
		_pynt.draw_texture_rect_region(tavle, Rect2(i % Motor.W * RUTE - 16, i / Motor.W * RUTE - 16, 96, 96), Figurer.celle(navn, int(Figurer.hash2(i, 77) * 24)))

## Elvene bukter seg mellom rutene. Kurvene går fra midten av én kant til midten av den neste, med hjørnet som styrepunkt.
func _tegn_elv() -> void:
	if not Motor.klar: return
	var W := Motor.W
	var naboer := {} # hjørne -> hjørnene det er elv til
	var kant := func(a: Vector2i, b: Vector2i) -> void:
		for q: Array in [[a, b], [b, a]]:
			if not naboer.has(q[0]): naboer[q[0]] = []
			naboer[q[0]].append(q[1])
	for i in W * Motor.H:
		var h := Vector2i(i % W + 1, i / W + 1)
		if Motor.river[i] & 1: kant.call(h - Vector2i(0, 1), h)
		if Motor.river[i] & 2: kant.call(h - Vector2i(1, 0), h)
	var punkt := {}
	var kilde := {}
	var munning := {}
	for v: Vector2i in naboer:
		var hav := Vector2.ZERO
		var ruter := 0
		for q: Vector2i in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 0)]:
			var t := v + q
			if not Motor.inside(t.x, t.y) or not Motor.ter[Motor.idx(t.x, t.y)]:
				hav += Vector2(q) + Vector2(0.5, 0.5)
				ruter += 1
		var sving := Vector2(Figurer.hash2(v.x * 97 + v.y, 5) - 0.5, Figurer.hash2(v.x * 97 + v.y, 6) - 0.5) * 32
		punkt[v] = Vector2(v) * RUTE + (hav.normalized() * [0, 26, 14, 4, 0][ruter] if ruter else sving)
		munning[v] = ruter > 0
		kilde[v] = naboer[v].size() == 1 and not ruter
	var linjer: Array[PackedVector2Array] = []
	var ut: Array[PackedVector2Array] = [] # siste stykke mot havet, som blekner
	for v: Vector2i in naboer:
		var l: Array = naboer[v]
		var p: Vector2 = punkt[v]
		if munning[v]:
			for a: Vector2i in l: ut.append(PackedVector2Array([(p + punkt[a]) / 2, p]))
			continue
		if l.size() == 1: linjer.append(PackedVector2Array([p, (p + punkt[l[0]]) / 2]))
		for a in l.size(): for b in range(a + 1, l.size()):
			var fra: Vector2 = (p + punkt[l[a]]) / 2
			var til: Vector2 = (p + punkt[l[b]]) / 2
			var bue := PackedVector2Array()
			for k in 9: bue.append(fra.bezier_interpolate(fra.lerp(p, 0.667), til.lerp(p, 0.667), til, k / 8.0))
			linjer.append(bue)
	for lag: Array in [[17.0, Color("#d9c98f")], [13.0, Color("#23539f")], [10.0, Color("#3f8fdd")], [3.0, Color("#8fd0f3")]]:
		for l in linjer:
			_elv.draw_polyline(l, lag[1], lag[0], true)
			_elv.draw_circle(l[0], lag[0] / 2, lag[1], true, -1, true)
			_elv.draw_circle(l[-1], lag[0] / 2, lag[1], true, -1, true)
		for l in ut: _elv.draw_polyline_colors(PackedVector2Array([l[0], l[0].lerp(l[1], 0.35), l[1]]), PackedColorArray([lag[1], lag[1], Color(lag[1], 0)]), lag[0], true)
	for v: Vector2i in kilde:
		if kilde[v]: _elv.draw_circle(punkt[v], 3.5, Color("#c4e8fa"), true, -1, true)

func _har_vei(i: int) -> bool:
	return Motor.road[i] != 0 if spill.alt else Motor.road_known(Spill.ME, i)

func _har_bane(i: int) -> bool:
	return Motor.rail[i] != 0 if spill.alt else Motor.rail_known(Spill.ME, i)

func _tegn_vei() -> void:
	if not Motor.klar or laast: return
	var biter: Array[PackedVector2Array] = []
	var spor: Array[PackedVector2Array] = []
	var broer: Array[PackedVector2Array] = []
	for i in Motor.roads:
		if not _har_vei(i): continue
		var x := i % Motor.W
		var y := i / Motor.W
		var bane := _har_bane(i)
		var har := func(a: int, b: int, hva: Callable) -> bool: return Motor.inside(x + a, y + b) and (hva.call(i + a + b * Motor.W) or Motor.city[i + a + b * Motor.W] != null)
		var på := func(d: Vector2i, hva: Callable) -> bool: # skrå forbindelser sløyfes der veien uansett går rundt hjørnet
			return har.call(d.x, d.y, hva) and not (d.x and d.y and (har.call(d.x, 0, hva) or har.call(0, d.y, hva)))
		var m := Vector2(x + 0.5, y + 0.5) * RUTE
		var n := 0
		for d in Motor.D8:
			var bit := PackedVector2Array([m, m + Vector2(d) * RUTE / 2])
			var j := i + d.x + d.y * Motor.W
			var bro := Motor.by_river[i] and Motor.crosses(i, j)
			if bro and Motor.city[j]: bit[1] += Vector2(d).normalized() * 14 # byen tegner ingen vei fra sin side
			if bane and på.call(d, _har_bane): spor.append(bit)
			elif på.call(d, _har_vei) and not (bane and har.call(d.x, d.y, _har_bane)): biter.append(bit)
			else: continue
			n += 1
			if bro: broer.append(PackedVector2Array([m + Vector2(d) * RUTE / 2, Vector2(d).normalized()]))
		if not n: (spor if bane else biter).append(PackedVector2Array([m - Vector2(8, 0), m + Vector2(8, 0)]))
	for l: Array in [[0.31, Color("#4b3a22")], [0.245, Color("#b9935a")], [0.19, Color("#e8cd97")], [0.03, Color("#a5824d")]]:
		var w: float = l[0] * RUTE
		for b in biter:
			_vei.draw_line(b[0], b[1], l[1], w, true)
			if w > 3:
				_vei.draw_circle(b[0], w / 2, l[1], true, -1, true)
				_vei.draw_circle(b[1], w / 2, l[1], true, -1, true)
	for b in broer: # brokar under kjørebanen og rekkverk på begge sider
		for s: float in [-1.0, 1.0]:
			var ut := b[1].orthogonal() * 11.5 * s
			for l: Array in [[7.0, Color("#23222b")], [3.6, Color("#cfc7b8")]]: _vei.draw_line(b[0] + ut - b[1] * (13 + l[0] / 4), b[0] + ut + b[1] * (13 + l[0] / 4), l[1], l[0], true)
	# Jernbane: pukk, så sviller, så to skinner
	for l: Array in [[0.33, Color("#2b2a33")], [0.27, Color("#8f8a86")]]:
		for b in spor:
			_vei.draw_line(b[0], b[1], l[1], l[0] * RUTE, true)
			_vei.draw_circle(b[0], l[0] * RUTE / 2, l[1], true, -1, true)
			_vei.draw_circle(b[1], l[0] * RUTE / 2, l[1], true, -1, true)
	for b in spor:
		var r := (b[1] - b[0]).normalized()
		var antall := roundi((b[1] - b[0]).length() / 8)
		for k in antall:
			var q := b[0].lerp(b[1], (k + 0.5) / antall)
			_vei.draw_line(q - r.orthogonal() * 7.5, q + r.orthogonal() * 7.5, Color("#54351d"), 3, true)
	for l: Array in [[3.6, Color("#23222b")], [1.8, Color("#dfe5ec")]]:
		for b in spor:
			var ut := (b[1] - b[0]).normalized().orthogonal() * 4.2
			for s: Vector2 in [ut, -ut]: _vei.draw_line(b[0] + s, b[1] + s, l[1], l[0], true)

func _tegn_byer() -> void:
	if not Motor.klar or laast: return
	var P := Motor.players[Spill.ME]
	for r in Motor.res:
		if not spill.alt and not P.seen[Motor.idx(r.x, r.y)]: continue
		_figur(_byer, r.k, -1, r.x, r.y, 0.8)
		if r.owner >= 0: # vimpel i eierens farge
			var a := Vector2(r.x * RUTE + 50, r.y * RUTE + 4)
			_byer.draw_rect(Rect2(a - Vector2(1.6, 0), Vector2(3.2, 26)), Figurer.MØRK)
			var v := PackedVector2Array([a, a + Vector2(13, 5), a + Vector2(0, 11)])
			_byer.draw_colored_polygon(v, Figurer.farge(r.owner))
			v.append(a)
			_byer.draw_polyline(v, Figurer.MØRK, 2.4, true)
	for c in Motor.cities:
		if not spill.alt and not P.seen[Motor.idx(c.x, c.y)]: continue
		_figur(_byer, "by%d" % c.size, spill.kjent_eier(c), c.x, c.y, 1.12)
		var mur := spill.kjent_mur(c)
		if mur: _figur(_byer, "mur%d" % mur, -1, c.x, c.y)

## Enhetene som synes i ruten, og den som skal vises: valgt enhet, ellers den som forsvarer
func _synlige(i: int) -> Array:
	return Motor.at(i).filter(func(u: Enhet) -> bool: return spill.alt or Motor.sees(Spill.ME, u))

func _valgt_i(us: Array) -> Enhet:
	var s := spill.valgt
	if s:
		for u: Enhet in us:
			if u == s or u.id == s.on: return u
	return null

func _hver_rute(f: Callable) -> void: # ruter med enheter, ovenfra og ned
	for i in Motor.grid.size():
		if Motor.grid[i]:
			var us := _synlige(i)
			if us: f.call(i, us)

func _tegn_enheter() -> void:
	if not Motor.klar or laast: return
	_hver_rute(func(i: int, us: Array) -> void:
		if Motor.city[i] and not us.has(spill.valgt): return
		var valgt := _valgt_i(us)
		var u: Enhet = valgt if valgt else Motor.defender(i)
		var luft := u.T.dom == Enhetstype.AIR
		if luft:
			_enheter.draw_set_transform(Vector2(u.x + 0.54, u.y + 0.88) * RUTE, 0, Vector2(1, 0.3))
			_enheter.draw_circle(Vector2.ZERO, RUTE * 0.27, Color(0.05, 0.06, 0.11, 0.36), true, -1, true)
			_enheter.draw_set_transform(Vector2.ZERO)
		var brukt := u.o == Spill.ME and u.mv <= 0 and not u.T.fixed
		var fort := Motor.fort_at(i)
		if fort and fort != u: # festningen bak, enheten foran i mindre størrelse
			_figur(_enheter, fort.figur(), fort.o, fort.x, fort.y, 1.0, 0.04)
			_figur(_enheter, u.t, u.o, u.x, u.y, 0.62, -0.17, Color(0.64, 0.63, 0.69) if brukt else Color.WHITE)
			return
		_figur(_enheter, u.figur(), u.o, u.x, u.y, 0.92 if luft else 0.96, 0.06 if luft else 0.0, Color(0.64, 0.63, 0.69) if brukt else Color.WHITE)
		if u.dug: _figur(_enheter, "bags", -1, u.x, u.y))


# ---------- Tegning i skjermkoordinater ----------
func _p(x: float, y: float) -> Vector2:
	return Vector2(x, y) * zoom + verden.position

func _avrundet(r: Rect2, farge: Color, radius: float, kant := 0.0, kantfarge := Figurer.MØRK) -> void:
	_boks.bg_color = farge
	_boks.set_corner_radius_all(roundi(radius))
	_boks.set_border_width_all(roundi(kant))
	_boks.border_color = kantfarge
	_boks.draw(_merker.get_canvas_item(), r)

func _merke(p: Vector2, s: float, tekst: String, bak: Color, fram: Color) -> void:
	_avrundet(Rect2(p, Vector2(s, s)), bak, s * 0.28, 1, Color.WHITE if bak == Figurer.MØRK else Figurer.MØRK)
	var f := Stil.tittelfont()
	var h := roundi(s * 0.85)
	var b := f.get_string_size(tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, h).x
	_merker.draw_string(f, p + Vector2((s - b) / 2, s / 2 + (f.get_ascent(h) - f.get_descent(h)) / 2), tekst, HORIZONTAL_ALIGNMENT_LEFT, -1, h, fram)

func _hjørner(x: int, y: int, farge: Color) -> void:
	var l := maxf(2, zoom * 0.06)
	var n := zoom * 0.26
	var r := Rect2(_p(x, y), Vector2(zoom, zoom)).grow(-l / 2)
	for w: Array in [[l * 1.9, Figurer.MØRK], [l, farge]]:
		for h: Array in [[r.position, 1, 1], [Vector2(r.end.x, r.position.y), -1, 1], [Vector2(r.position.x, r.end.y), 1, -1], [r.end, -1, -1]]:
			var p: Vector2 = h[0]
			_merker.draw_polyline(PackedVector2Array([p + Vector2(0, h[2] * n), p, p + Vector2(h[1] * n, 0)]), w[1], w[0], true)

func _sone(x: int, y: int, r: int, farge: Color) -> void:
	var l := maxf(2, zoom * 0.045)
	var q := Rect2(_p(x - r, y - r), Vector2.ONE * (r * 2 + 1) * zoom)
	var k := [q.position, Vector2(q.end.x, q.position.y), q.end, Vector2(q.position.x, q.end.y)]
	for w: Array in [[l * 2.2, Figurer.MØRK], [l, farge]]:
		for i in 4: _merker.draw_dashed_line(k[i], k[(i + 1) % 4], w[1], w[0], zoom * 0.2, true, true)

func _tegn_merker() -> void:
	if not Motor.klar or laast: return
	var u := spill.valgt
	var c := spill.by
	var z := zoom
	for k in spill.sti.size():
		var i: int = spill.sti[k]
		var sist := k == spill.sti.size() - 1
		var p := _p(i % Motor.W + 0.5, i / Motor.W + 0.5)
		var r := z * (0.15 if sist else 0.1)
		_merker.draw_circle(p, r + maxf(1, z * 0.03), Figurer.MØRK, true, -1, true)
		_merker.draw_circle(p, r, RØD if sist else Color.WHITE, true, -1, true)
	_hver_rute(_enhetsmerker)
	if spill.plass and c: # hvor stasjonen kan stå, og hva den dekker fra valgt rute
		_sone(c.x, c.y, Motor.SITE, Color.WHITE)
		if spill.plass.goal >= 0:
			var q := Motor.pos(spill.plass.goal)
			var t: String = spill.plass.t
			_sone(q.x, q.y, Motor.SAM.range if t == "sam" else Motor.sight_type(t, Spill.ME), GUL)
			_merker.draw_texture_rect(Figurer.sprite(t, Spill.ME, _nivå()), Rect2(_p(q.x, q.y), Vector2(z, z)), false, Color(1, 1, 1, 0.75))
	if u:
		var g: Enhet = (null if u.on else u) if u.t == "general" else Motor.leader(u)
		if g: _sone(g.x, g.y, Motor.command(g), GRØNN) # dekningen til generalen
		if u.T.fixed: _sone(u.x, u.y, Motor.SAM.range if u.t == "sam" else Motor.sight(u), GUL)
		if u.T.dom == Enhetstype.AIR:
			for v in Motor.units:
				if v.t == "sam" and v.o != Spill.ME and Motor.sees(Spill.ME, v): _sone(v.x, v.y, Motor.SAM.range, RØD)
			for t: Dictionary in Motor.strikes(u): _hjørner(t.i % Motor.W, t.i / Motor.W, GUL)
		if u.t == "artillery" and not u.on and u.mv >= Motor.max_mv(u): # skuddhold og mål
			_sone(u.x, u.y, Motor.gun_range(u), GUL)
			for t: Dictionary in Motor.targets(u) + Motor.breaches(u): _hjørner(t.i % Motor.W, t.i / Motor.W, GUL)
	if c: _hjørner(c.x, c.y, Color.WHITE)
	if u: _hjørner(u.x, u.y, Color.WHITE if spill.blink else RØD)
	if z >= 26:
		var f := Stil.tittelfont()
		var h := roundi(maxf(15, z * 0.34))
		for b in Motor.cities:
			if not spill.alt and not Motor.players[Spill.ME].seen[Motor.idx(b.x, b.y)]: continue
			var p := _p(b.x + 0.5, b.y + 1.04) + Vector2(-f.get_string_size(b.name, HORIZONTAL_ALIGNMENT_LEFT, -1, h).x / 2, f.get_ascent(h))
			_merker.draw_string_outline(f, p, b.name, HORIZONTAL_ALIGNMENT_LEFT, -1, h, 5, Figurer.MØRK)
			_merker.draw_string(f, p, b.name, HORIZONTAL_ALIGNMENT_LEFT, -1, h, Figurer.lys(spill.kjent_eier(b)))

func _enhetsmerker(i: int, us: Array) -> void:
	var z := zoom
	var s := maxf(11, z * 0.32)
	var valgt := _valgt_i(us)
	var x := i % Motor.W
	var y := i / Motor.W
	if Motor.city[i] and not us.has(spill.valgt): # garnison vises som et lite merke
		_merke(_p(x + 1, y) - Vector2(s, 0), s, str(us.size()), Figurer.MØRK, Color.WHITE)
		return
	var u: Enhet = valgt if valgt else Motor.defender(i)
	for k in Motor.level(u):
		var a := _p(x + 0.72, y + 0.05 + k * 0.115)
		var w := z * 0.23
		var v := PackedVector2Array([a + Vector2(0, w / 2), a + Vector2(w / 2, 0), a + Vector2(w, w / 2)])
		_merker.draw_polyline(v, Figurer.MØRK, z * 0.115, true)
		_merker.draw_polyline(v, GUL, z * 0.06, true)
	var full := Motor.max_hp(u)
	if u.hp < full:
		var r := Rect2(_p(x + 0.12, y + 0.89), Vector2(z * 0.76, maxf(4, z * 0.095)))
		_avrundet(r, Figurer.MØRK, r.size.y / 2)
		r = r.grow(-maxf(1, z * 0.02))
		r.size.x = maxf(r.size.y, r.size.x * u.hp / full)
		_avrundet(r, GRØNN if u.hp * 2 > full else RØD, r.size.y / 2)
	if us.size() > 1: _merke(_p(x, y), s, str(us.size()), Figurer.MØRK, Color.WHITE)
	elif u.hold: _merke(_p(x, y), s, str(u.hold.size()), Color.WHITE, Figurer.MØRK)
	if u.o == Spill.ME and z > 20:
		var t: String = { "sentry": "V", "goto": "G", "explore": "U", "fort": "" if u.dug else "B" }.get(u.ord, "")
		if t: _merke(_p(x + 1, y + 1) - Vector2(s, s) * 0.9, s * 0.85, t, GUL, Figurer.MØRK)


# ---------- Eksplosjoner ----------
func ny_smell(f: Dictionary, fra) -> void:
	var vent := 0.7 if fra != null else 0.0
	smell.append({ x = f.x, y = f.y, fra = fra, vent = vent, t = -vent })

func _process(dt: float) -> void:
	if not smell: return
	for b in smell: b.t += dt / 0.48
	smell = smell.filter(func(b: Dictionary) -> bool: return b.t < 1)
	_smell.queue_redraw()

func _kule(p: Vector2, r: float, farge: Color) -> void:
	for k in 4: _smell.draw_circle(p, r * (1 - k * 0.2), Color(farge, farge.a * 0.4), true, -1, true)

func _tegn_smell() -> void:
	var z := zoom
	for b in smell:
		var mål := Vector2(b.x + 0.5, b.y + 0.5)
		if b.t < 0: # granat på vei
			var k: float = 1 + b.t / b.vent
			var fra := Vector2(b.fra) + Vector2(0.5, 0.5)
			var q := fra.lerp(mål, k)
			var g := _p(q.x, q.y) - Vector2(0, sin(k * PI) * z * 0.7)
			_kule(g, z * 0.24, Color("#ffaa32"))
			_smell.draw_circle(g, z * 0.08, Figurer.MØRK, true, -1, true)
			continue
		var t: float = b.t
		var a := minf(1, (1 - t) * 1.8)
		var p := _p(mål.x, mål.y)
		for k in 7:
			var v: float = k * 0.9 + b.x
			_kule(p + Vector2(cos(v), sin(v)) * z * (0.1 + t * 0.42) - Vector2(0, t * z * 0.12), z * (0.16 + t * 0.16), Color(0.27, 0.24, 0.26, 0.6 * a))
		_kule(p, z * (0.22 + t * 0.42), Color(Color("#ff7a2e"), a))
		_kule(p, z * (0.15 + t * 0.25), Color(Color("#ffe98a"), a))
		if t < 0.45: _kule(p, z * 0.14, Color(1, 1, 1, a))
		for k in 10:
			var v: float = k * 0.63 + b.y
			var d := Vector2(cos(v), sin(v))
			var r := z * (0.15 + t * 0.6)
			_smell.draw_line(p + d * r, p + d * (r + z * 0.1 * (1 - t)), Color(Color("#ffe98a"), a), maxf(1, z * 0.035), true)
