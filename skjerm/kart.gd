class_name Kart extends Control
## Kartvisningen. Bakken, figurene og tåka ligger i verden, som bare flyttes og skaleres når kartet dras.
## Merker, rammer, navn og eksplosjoner tegnes i skjermens egne koordinater, så tekst og streker er skarpe.

signal klikket(rute: Vector2i, tving: bool)
signal pekt(rute: Vector2i)
signal visning_endret

const RUTE := 64.0
const MIN_ZOOM := 10.0
const MAKS_ZOOM := 72.0
const RØD := Color("#e0452f")
const GUL := Color("#e3b23c")
const GRØNN := Color("#86b558")

var spill: Spill
var zoom := 40.0                ## Piksler per rute
var hjørne := Vector2.ZERO      ## Kartpunktet øverst til venstre, i ruter
var smell: Array[Dictionary] = []
var laast := false              ## Motstanderne regner. Tilstanden kan ikke leses.

var verden := Node2D.new()
var land_stoff := ShaderMaterial.new()
var taake_stoff := ShaderMaterial.new()
var vei_stoff := ShaderMaterial.new()
var elv_stoff := ShaderMaterial.new()
var _land := ColorRect.new()
var _taake := ColorRect.new()
var _pynt := Node2D.new()
var _elv := Node2D.new()
var _vei := Node2D.new()
var _veidekke := Node2D.new()
var _rekkverk := Node2D.new()
var _elvenett: Elvetegner
var _veinett: Veitegner
var _veinøkkel := 0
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
	for n: CanvasItem in [_land, _pynt, _elv, _vei, _veidekke, _rekkverk, _byer, _taake, _enheter]: verden.add_child(n)
	for n: Control in [_land, _taake, _merker, _smell]: n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for n: Control in [_merker, _smell]:
		add_child(n)
		n.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pynt.draw.connect(_tegn_pynt)
	_elv.draw.connect(_tegn_elv)
	_vei.draw.connect(_tegn_vei)
	_veidekke.draw.connect(_tegn_veidekke)
	_rekkverk.draw.connect(_tegn_rekkverk)
	_veidekke.material = vei_stoff
	_elv.material = elv_stoff
	_byer.draw.connect(_tegn_byer)
	_enheter.draw.connect(_tegn_enheter)
	_merker.draw.connect(_tegn_merker)
	_smell.draw.connect(_tegn_smell)

func _ready() -> void:
	land_stoff.shader = load("res://skjerm/land.gdshader")
	taake_stoff.shader = load("res://skjerm/taake.gdshader")
	var stoy: Image = (load("res://grafikk/stoy.png") as Texture2D).get_image()
	stoy.generate_mipmaps()
	vei_stoff.shader = load("res://skjerm/vei.gdshader")
	elv_stoff.shader = load("res://skjerm/elv.gdshader")
	for s: ShaderMaterial in [land_stoff, vei_stoff, elv_stoff]: s.set_shader_parameter("stoy", ImageTexture.create_from_image(stoy))
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0, 0.16, 0.32, 0.43, 0.458, 0.475, 0.49, 0.54, 0.585, 0.625, 0.72, 1])
	g.colors = PackedColorArray(["#10232b", "#132b33", "#18353b", "#254245", "#6d7a74", "#5a5f53", "#51483a", "#857555", "#776c49", "#565634", "#454a2b", "#40462a"].map(func(c: String) -> Color: return Color(c)))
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
	for n: CanvasItem in [_vei, _rekkverk, _byer, _enheter, _merker, _smell]: n.queue_redraw()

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
func _figur(n: CanvasItem, t: String, o: int, x: int, y: int, skala := 1.0, løft := 0.0, farge := Color.WHITE) -> void:
	var s := RUTE * skala
	n.draw_texture_rect(Figurer.sprite(t, o), Rect2(x * RUTE + (RUTE - s) / 2, y * RUTE + (RUTE - s) / 2 - løft * RUTE, s, s), false, farge)

func _tegn_pynt() -> void:
	if not Motor.klar: return
	var tavle := Figurer.tavle("skog")
	var fjell := Fjelltegner.blokker()
	for i in Motor.W * Motor.H:
		if fjell.has(i): Fjelltegner.tegn(_pynt, fjell[i])
		if not Motor.ter[i] or Motor.ter[i] == Motor.FJELL: continue
		var navn: String = { Motor.SKOG: "skog", Motor.MYR: "myr" }.get(Motor.ter[i], "kratt")
		_pynt.draw_texture_rect_region(tavle, Rect2(i % Motor.W * RUTE - 16, i / Motor.W * RUTE - 16, 96, 96), Figurer.celle(navn, int(Figurer.hash2(i, 77) * 24)))

func _tegn_elv() -> void:
	if not Motor.klar: return
	_elvenett = Elvetegner.new()
	if _elvenett.nett: _elv.draw_mesh(_elvenett.nett, null)

func _har_vei(i: int) -> bool:
	return Motor.road[i] != 0 if spill.alt else Motor.road_known(Spill.ME, i)

func _har_bane(i: int) -> bool:
	return Motor.rail[i] != 0 if spill.alt else Motor.rail_known(Spill.ME, i)

func _tegn_vei() -> void:
	if not Motor.klar or laast: return
	var nøkkel := hash([spill.alt, Motor.W, Motor.road, Motor.rail, Motor.river])
	if not _veinett or nøkkel != _veinøkkel:
		_veinøkkel = nøkkel
		_veinett = Veitegner.new(_har_vei, _har_bane)
	_veidekke.queue_redraw()
	for b in _veinett.broer: # brokar og dekke under kjørebanen
		var ut := b[1].orthogonal()
		for l: Array in [[1.6, 9.5, 16.6, Color(0, 0, 0, 0.3)], [0.0, 9.0, 14.6, Color("#23211d")], [0.0, 8.3, 13.2, Color("#454036")]]:
			var m := b[0] + Vector2(l[0], l[0])
			_vei.draw_line(m - b[1] * l[1], m + b[1] * l[1], l[3], l[2], true)

func _tegn_veidekke() -> void:
	if not Motor.klar or laast or not _veinett or not _veinett.nett: return
	_veidekke.draw_mesh(_veinett.nett, null)

## Rekkverk på bruene, over kjørebanen
func _tegn_rekkverk() -> void:
	if not Motor.klar or laast or not _veinett: return
	for b in _veinett.broer:
		for s: float in [-6.3, 6.3]:
			var m := b[0] + b[1].orthogonal() * s
			_rekkverk.draw_line(m - b[1] * 9, m + b[1] * 9, Color("#1b1916"), 2.4, true)
			_rekkverk.draw_line(m - b[1] * 8.6, m + b[1] * 8.6, Color("#68624f"), 1.1, true)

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
	_tegn_miner()
	for c in Motor.cities:
		if not spill.alt and not P.seen[Motor.idx(c.x, c.y)]: continue
		_figur(_byer, "by%d" % c.size, spill.kjent_eier(c), c.x, c.y, 1.12)
		var mur := spill.kjent_mur(c)
		if mur: _figur(_byer, "mur%d" % mur, -1, c.x, c.y)
		if spill.synlig_skade(c): _brann(c)

## Miner du kjenner til, med vimpel i eierens farge
func _tegn_miner() -> void:
	for i: int in Motor.mines:
		if spill.alt or Motor.mine_known(Spill.ME, i): _figur(_byer, "mine" if Motor.ter[i] else "seamine", Motor.mines[i].o, i % Motor.W, i / Motor.W, 0.72)

## Branner og røyk over en skadet by, flere jo større skaden er
func _brann(c: By) -> void:
	for k in ceili(c.dmg / float(Motor.SHELL.dmg)):
		var p := Vector2(c.x + [0.42, 0.68, 0.25][k % 3], c.y + [0.62, 0.45, 0.4][k % 3]) * RUTE
		for n in 9: # røyken driver opp og til høyre
			_byer.draw_circle(p + Vector2(n * n * 0.28, -n * 4.6), 3.5 + n * 1.15, Color(0.09, 0.085, 0.08, 0.5 - n * 0.05), true, -1, true)
		for l: Array in [[7.0, Color(0.75, 0.24, 0.06, 0.35)], [4.2, Color("#e2701f")], [2.0, Color("#ffd27a")]]: _byer.draw_circle(p, l[0], l[1], true, -1, true)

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

## Ring på bakken i eierens farge, siden figurene selv er mørke
func _ring(u: Enhet, styrke: float) -> void:
	var f := Figurer.farge(u.o)
	_enheter.draw_set_transform(Vector2(u.x + 0.5, u.y + 0.66) * RUTE, 0, Vector2(1, 0.62))
	_enheter.draw_circle(Vector2.ZERO, RUTE * 0.43, Color(f, styrke * 0.2), true, -1, true)
	_enheter.draw_circle(Vector2.ZERO, RUTE * 0.43, Color(f, styrke), false, 2.2, true)
	_enheter.draw_set_transform(Vector2.ZERO)

func _tegn_enheter() -> void:
	if not Motor.klar or laast: return
	_hver_rute(func(i: int, us: Array) -> void:
		if Motor.city[i] and not us.has(spill.valgt): return
		var valgt := _valgt_i(us)
		var u: Enhet = valgt if valgt else Motor.strongest(us)
		var luft := u.T.dom == Enhetstype.AIR
		if luft:
			_enheter.draw_set_transform(Vector2(u.x + 0.54, u.y + 0.88) * RUTE, 0, Vector2(1, 0.3))
			_enheter.draw_circle(Vector2.ZERO, RUTE * 0.27, Color(0.05, 0.06, 0.11, 0.36), true, -1, true)
			_enheter.draw_set_transform(Vector2.ZERO)
		else: _ring(u, 0.55 if u.T.dom == Enhetstype.SEA else 0.8)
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
	var l := maxf(2, zoom * 0.045)
	var n := zoom * 0.26
	var r := Rect2(_p(x, y), Vector2(zoom, zoom)).grow(-l / 2)
	for w: Array in [[l * 1.6, Color(Figurer.MØRK, 0.7)], [l, farge]]:
		for h: Array in [[r.position, 1, 1], [Vector2(r.end.x, r.position.y), -1, 1], [Vector2(r.position.x, r.end.y), 1, -1], [r.end, -1, -1]]:
			var p: Vector2 = h[0]
			_merker.draw_polyline(PackedVector2Array([p + Vector2(0, h[2] * n), p, p + Vector2(h[1] * n, 0)]), w[1], w[0], true)

func _sone(x: int, y: int, r: int, farge: Color) -> void:
	var l := maxf(1.5, zoom * 0.032)
	var q := Rect2(_p(x - r, y - r), Vector2.ONE * (r * 2 + 1) * zoom)
	var k := [q.position, Vector2(q.end.x, q.position.y), q.end, Vector2(q.position.x, q.end.y)]
	for w: Array in [[l * 1.8, Color(Figurer.MØRK, 0.6)], [l, farge]]:
		for i in 4: _merker.draw_dashed_line(k[i], k[(i + 1) % 4], w[1], w[0], zoom * 0.2, true, true)

## Båndet en satellitt ser denne runden. Det fortsetter på den andre siden av kartet.
func _bånd(x0: int) -> void:
	var farge := Color("#8fc7e8")
	for d: int in [0, Motor.SAT.width]:
		var x := posmod(x0 + d, Motor.W)
		_merker.draw_dashed_line(_p(x, 0), _p(x, Motor.H), Color(farge, 0.55), maxf(1.5, zoom * 0.03), zoom * 0.35, true, true)
	for d: int in Motor.SAT.width: _merker.draw_rect(Rect2(_p(posmod(x0 + d, Motor.W), 0), Vector2(zoom, zoom * Motor.H)), Color(farge, 0.05))

## Sikte over ruten et atommissil skal treffe
func _atommål(i: int) -> void:
	if not spill.alt and not Motor.players[Spill.ME].seen[i]: return
	var q := Motor.pos(i)
	_sone(q.x, q.y, Motor.NUKE.radius, RØD)
	var m := _p(q.x + 0.5, q.y + 0.5)
	for w: Array in [[maxf(3, zoom * 0.1), Color(Figurer.MØRK, 0.7)], [maxf(1.5, zoom * 0.05), RØD]]:
		_merker.draw_arc(m, zoom * 0.55, 0, TAU, 40, w[1], w[0], true)
		for v: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]: _merker.draw_line(m + v * zoom * 0.3, m + v * zoom * 0.8, w[1], w[0], true)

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
	for s: Array in Motor.players[Spill.ME].sats: _bånd(Motor.sat_start(s))
	for f: Dictionary in Motor.flights: _atommål(f.i)
	if spill.atommål >= 0: _atommål(spill.atommål)
	if spill.plass and c: # hvor stasjonen kan stå, og hva den dekker fra valgt rute
		_sone(c.x, c.y, Motor.SITE, Color.WHITE)
		if spill.plass.goal >= 0:
			var q := Motor.pos(spill.plass.goal)
			var t: String = spill.plass.t
			_sone(q.x, q.y, Motor.cover(t, Spill.ME), GUL)
			_merker.draw_texture_rect(Figurer.sprite(t, Spill.ME), Rect2(_p(q.x, q.y), Vector2(z, z)), false, Color(1, 1, 1, 0.75))
	if u:
		var g: Enhet = (null if u.on else u) if u.t == "general" else Motor.leader(u)
		if g: _sone(g.x, g.y, Motor.command(g), GRØNN) # dekningen til generalen
		for t: Dictionary in Motor.sabotages(u): _hjørner(t.i % Motor.W, t.i / Motor.W, GUL)
		for i: int in Motor.sweeps(u): _hjørner(i % Motor.W, i / Motor.W, GUL)
		if u.T.fixed: _sone(u.x, u.y, Motor.cover(u.t, u.o), GUL)
		if u.T.rounds: _sone(u.x, u.y, Motor.sight(u), GUL) # synsfeltet
		if u.ord == "intercept": _sone(u.x, u.y, u.T.guard, GUL)
		if u.T.dom == Enhetstype.SEA:
			for v in Motor.units:
				if v.T.coast and v.o != Spill.ME and Motor.sees(Spill.ME, v): _sone(v.x, v.y, Motor.COAST.range, RØD)
		if u.T.dom == Enhetstype.AIR:
			for v in Motor.units:
				if v.T.aa and not v.on and v.o != Spill.ME and Motor.sees(Spill.ME, v): _sone(v.x, v.y, Motor.SAM.range, RØD)
			for t: Dictionary in Motor.strikes(u): _hjørner(t.i % Motor.W, t.i / Motor.W, GUL)
		if Motor.can_shoot(u): # skuddhold og mål
			_sone(u.x, u.y, Motor.gun_range(u), GUL)
			for t: Dictionary in Motor.targets(u) + Motor.breaches(u): _hjørner(t.i % Motor.W, t.i / Motor.W, GUL)
	if c: _hjørner(c.x, c.y, Color.WHITE)
	if u: _hjørner(u.x, u.y, Color.WHITE if spill.blink else RØD)
	if z >= 26:
		var f := Stil.tittelfont()
		var h := roundi(maxf(14, z * 0.29))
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
	var u: Enhet = valgt if valgt else Motor.strongest(us)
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
		var t: String = { "sentry": "V", "goto": "G", "explore": "U", "fort": "" if u.dug else "B", "intercept": "J" }.get(u.ord, "")
		if t: _merke(_p(x + 1, y + 1) - Vector2(s, s) * 0.9, s * 0.85, t, GUL, Figurer.MØRK)


# ---------- Eksplosjoner ----------
const SMELL := 0.48 # sekunder

## start er sekunder til hendelsen begynner, treff er sekunder fra den begynner til det smeller
func ny_smell(f: Dictionary, fra, start := 0.0, treff := 0.0) -> void:
	smell.append({ x = f.x, y = f.y, fra = fra, atom = f.get("a", "") == "atom", missil = f.get("a", "") in ["missile", "sam"], vent = maxf(0.01, treff) / SMELL, t = -(start + treff) / SMELL })

## Midten av en rute, målt i vinduet
func skjermpunkt(x: int, y: int) -> Vector2:
	return get_global_transform() * _p(x + 0.5, y + 0.5)

func _process(dt: float) -> void:
	if not smell: return
	for b in smell: b.t += dt / SMELL * (0.16 if b.atom and b.t >= 0 else 1.0)
	smell = smell.filter(func(b: Dictionary) -> bool: return b.t < 1)
	_smell.queue_redraw()

func _kule(p: Vector2, r: float, farge: Color) -> void:
	for k in 4: _smell.draw_circle(p, r * (1 - k * 0.2), Color(farge, farge.a * 0.4), true, -1, true)

## Atomeksplosjon: et glimt, en trykkbølge langs bakken og en sopp som stiger
func _tegn_atom(b: Dictionary) -> void:
	var t: float = b.t
	var z := zoom * 1.5
	var p := _p(b.x + 0.5, b.y + 0.6)
	var a := minf(1, (1 - t) * 2.2)
	if t < 0.12: _smell.draw_circle(p, z * (1.5 + t * 22), Color(1, 0.97, 0.88, 0.85 * (1 - t / 0.12)), true, -1, true)
	_smell.draw_set_transform(p, 0, Vector2(1, 0.45))
	_smell.draw_arc(Vector2.ZERO, z * (0.4 + 2.6 * sqrt(t)), 0, TAU, 60, Color(0.85, 0.78, 0.66, 0.5 * a), z * 0.22 * (1 - t), true)
	_smell.draw_set_transform(Vector2.ZERO)
	var h := z * (0.5 + 2.0 * (1 - pow(1 - t, 2)))
	var glo := maxf(0, 1 - t * 1.7)
	for k in 9: # støv ved foten
		var v := k * TAU / 9
		_kule(p + Vector2(cos(v) * z * (0.35 + t * 0.9), sin(v) * z * 0.22), z * (0.24 + t * 0.2), Color(0.2, 0.17, 0.14, 0.75 * a))
	for k in 12: # stilken
		var s := k / 11.0
		_kule(p - Vector2(0, h * s), z * (0.24 - 0.08 * sin(s * PI)), Color(Color(0.24, 0.2, 0.17).lerp(Color("#d8641e"), glo * 0.8), 0.9 * a))
	for k in 14: # hatten
		var v := k * TAU / 14
		var r := z * (0.3 + 0.5 * sqrt(t))
		_kule(p - Vector2(0, h) + Vector2(cos(v) * r, sin(v) * r * 0.42), z * (0.28 + t * 0.2), Color(Color(0.28, 0.23, 0.2).lerp(Color("#f08a2c"), glo), 0.9 * a))
	_kule(p - Vector2(0, h), z * (0.42 + t * 0.2), Color(Color(0.3, 0.25, 0.21).lerp(Color("#ffd07a"), glo), a))

func _tegn_smell() -> void:
	for b in smell:
		if b.atom and b.t >= 0:
			_tegn_atom(b)
			continue
		var z := zoom
		var mål := Vector2(b.x + 0.5, b.y + 0.5)
		if b.t < 0: # granat på vei
			var k: float = 1 + b.t / b.vent
			if b.fra == null or k < 0: continue
			var fra := Vector2(b.fra) + Vector2(0.5, 0.5)
			var q := fra.lerp(mål, k)
			var g := _p(q.x, q.y) - Vector2(0, sin(k * PI) * z * 0.7)
			if b.missil: # røykstripe bak missilet
				for n in range(1, 9):
					var s := k - n * 0.045
					if s < 0: break
					var h := fra.lerp(mål, s)
					_kule(_p(h.x, h.y) - Vector2(0, sin(s * PI) * z * 0.7), z * (0.08 + n * 0.012), Color(0.75, 0.73, 0.7, 0.55 - n * 0.055))
			_kule(g, z * 0.24, Color("#ffaa32"))
			_smell.draw_circle(g, z * 0.08, Figurer.MØRK, true, -1, true)
			continue
		var t: float = b.t
		var a := minf(1, (1 - t) * 1.8)
		var p := _p(mål.x, mål.y)
		for k in 7:
			var v: float = k * 0.9 + b.x
			_kule(p + Vector2(cos(v), sin(v)) * z * (0.1 + t * 0.42) - Vector2(0, t * z * 0.12), z * (0.16 + t * 0.16), Color(0.1, 0.095, 0.09, 0.75 * a))
		_kule(p, z * (0.2 + t * 0.36), Color(Color("#c4501c"), a))
		_kule(p, z * (0.13 + t * 0.2), Color(Color("#ffc163"), a))
		if t < 0.45: _kule(p, z * 0.14, Color(1, 1, 1, a))
		for k in 10:
			var v: float = k * 0.63 + b.y
			var d := Vector2(cos(v), sin(v))
			var r := z * (0.15 + t * 0.6)
			_smell.draw_line(p + d * r, p + d * (r + z * 0.1 * (1 - t)), Color(Color("#ffe98a"), a), maxf(1, z * 0.035), true)
