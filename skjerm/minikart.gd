class_name Minikart extends Control
## Hele verden i miniatyr. Klikk eller dra for å flytte kartutsnittet.

signal valgt(p: Vector2)

var kart: Kart
var _land := ColorRect.new()
var _taake := ColorRect.new()
var _prikker := Control.new()


func _init() -> void:
	clip_contents = true
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for n: Control in [_land, _taake, _prikker]:
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(n)
	_prikker.draw.connect(_tegn)
	resized.connect(_tilpass)

func koble(k: Kart) -> void:
	kart = k
	_land.material = k.land_stoff
	kart.visning_endret.connect(func() -> void:
		if not kart.laast: _prikker.queue_redraw())

func nytt_kart() -> void:
	var m := kart.taake_stoff.duplicate() as ShaderMaterial
	m.set_shader_parameter("enkel", true)
	_taake.material = m
	_tilpass()

func _tilpass() -> void:
	if not Motor.klar: return
	var k := minf(size.x / Motor.W, size.y / Motor.H)
	var s := Vector2(Motor.W, Motor.H) * k
	for n: Control in [_land, _taake, _prikker]:
		n.size = s
		n.position = (size - s) / 2
	oppdater()

func oppdater() -> void:
	if not kart or kart.laast: return
	_taake.visible = not kart.spill.alt
	_prikker.queue_redraw()

func _tegn() -> void:
	if not Motor.klar or kart.laast: return
	var alt := kart.spill.alt
	var k := _prikker.size.x / Motor.W
	for i in Motor.W * Motor.H: # topper som ikke kan passeres
		if Motor.high[i] == Motor.PEAK and (alt or Motor.players[Spill.ME].seen[i]): _prikker.draw_rect(Rect2(i % Motor.W * k, i / Motor.W * k, k, k), Color("#8d949e"))
	for i in Motor.roads:
		if alt or Motor.road_known(Spill.ME, i): _prikker.draw_rect(Rect2(i % Motor.W * k + 1, i / Motor.W * k + 1, k - 2, k - 2), Color("#1d1d1e") if Motor.rail_known(Spill.ME, i) or (alt and Motor.rail[i]) else Color("#8d7b5a"))
	for i in Motor.W * Motor.H:
		var e := Motor.river[i]
		if not e or not (alt or Motor.players[Spill.ME].seen[i]): continue
		var h := Vector2(i % Motor.W + 1, i / Motor.W + 1) * k # hjørnet nederst til høyre
		if e & 1: _prikker.draw_line(h - Vector2(0, k), h, Color("#3b6f7d"), 1.5)
		if e & 2: _prikker.draw_line(h - Vector2(k, 0), h, Color("#3b6f7d"), 1.5)
	for u in Motor.units:
		if u.on or Motor.city[Motor.idx(u.x, u.y)] or not (alt or Motor.sees(Spill.ME, u)): continue
		var p := Vector2(u.x + 0.5, u.y + 0.5) * k
		_prikker.draw_circle(p, k * 0.5, Figurer.MØRK, true, -1, true)
		_prikker.draw_circle(p, k * 0.36, Figurer.farge(u.o), true, -1, true)
	for c in Motor.cities:
		if not alt and not Motor.known(Spill.ME, c): continue
		var r := Rect2(c.x * k - 1, c.y * k - 1, k + 2, k + 2)
		_prikker.draw_rect(r, Figurer.MØRK)
		_prikker.draw_rect(r.grow(-1), Figurer.farge(kart.spill.kjent_eier(c)))
	_prikker.draw_rect(Rect2(kart.hjørne * k, kart.size / kart.zoom * k), Color.WHITE, false, 2)

func _gui_input(e: InputEvent) -> void:
	if not Motor.klar or kart.laast: return
	if (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT):
		valgt.emit(Vector2(((e.position - _prikker.position) / _prikker.size * Vector2(Motor.W, Motor.H)).floor()))
