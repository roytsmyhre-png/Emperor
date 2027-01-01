extends Node
## Bygger 3D-modellene, tar bilde av dem og lagrer resultatet i ../grafikk. Kjøres slik:
## godot --path grafikkverktoy --rendering-method forward_plus -- [enheter] [skog] [fjell] [plakat] [bare=navn,navn] [ut=mappe]

const REKKEFØLGE := ["army", "tank", "artillery", "general", "radar", "airfield", "sam", "fortress", "fortress2", "fortress3", "fighter", "bomber", "patrol", "transport", "destroyer", "sub", "carrier", "battleship", "by1", "by2", "by3", "mur1", "mur2", "mur3", "wall", "bags", "barracks", "industry", "road", "rail", "obs", "jern", "olje", "torpedo", "recon", "cruiser", "spy", "by4", "by5", "jet", "strike", "rocket", "coastal", "railgun", "pioneer", "minelayer", "mine", "seamine", "nsub", "silo", "abm", "satellite", "uran"]
const KOLONNER := 7   ## Som i figurer.gd
const CELLE := 192
const FARGER := ["#6f6d68", "#a02a1f", "#c1932a", "#6d3492", "#c4ccd2"] ## Nøytral og de fire rikene, dempet
const BLOKKER: Array[Vector2i] = [Vector2i(3, 3), Vector2i(4, 2), Vector2i(3, 2), Vector2i(2, 3), Vector2i(2, 2), Vector2i(3, 1), Vector2i(2, 1), Vector2i(1, 2), Vector2i(1, 1)] ## Som i skjerm/fjell.gd
const FJELL_PX := 1.5 ## Piksler per enhet
const LUFT := 24      ## Enheter over og på sidene av fjellblokken
const VINKEL := deg_to_rad(42)

var ut := "res://../grafikk/"
var port := SubViewport.new()
var kam := Camera3D.new()
var verden := Node3D.new()
var gulv := MeshInstance3D.new()
var sol := DirectionalLight3D.new()
var fyll_lys := DirectionalLight3D.new()
var miljø := Environment.new()


func _ready() -> void:
	OS.low_processor_usage_mode = false
	var a := OS.get_cmdline_user_args()
	var bare: PackedStringArray = []
	for s in a:
		if s.begins_with("bare="): bare = s.substr(5).split(",")
		if s.begins_with("ut="): ut = s.substr(3) + "/"
	_scene()
	for l: Array in [["enheter", enheter.bind(bare)], ["skog", skog], ["fjell", fjell], ["plakat", plakat]]:
		if l[0] in a:
			var t := Time.get_ticks_msec()
			await l[1].call()
			print("%s ferdig på %d s" % [l[0], (Time.get_ticks_msec() - t) / 1000])
	get_tree().quit()

func _scene() -> void:
	port.transparent_bg = true
	port.msaa_3d = Viewport.MSAA_4X
	port.own_world_3d = true
	port.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(port)
	miljø.background_mode = Environment.BG_CLEAR_COLOR
	miljø.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	miljø.ambient_light_color = Color("#8fa0b8")
	miljø.ambient_light_energy = 0.75
	miljø.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	miljø.tonemap_white = 1.6
	miljø.ssao_enabled = true
	miljø.ssao_radius = 6.0
	miljø.ssao_intensity = 3.0
	miljø.ssao_light_affect = 0.35
	var w := WorldEnvironment.new()
	w.environment = miljø
	port.add_child(w)
	sol.light_color = Color("#ffe6c4")
	sol.light_energy = 1.95
	sol.shadow_enabled = true
	sol.light_angular_distance = 1.6
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sol.directional_shadow_max_distance = 900
	sol.shadow_bias = 0.06
	sol.shadow_normal_bias = 0.8
	port.add_child(sol)
	sol.look_at_from_position(Vector3(-50, 62, 34), Vector3.ZERO)
	kam.projection = Camera3D.PROJECTION_ORTHOGONAL
	kam.near = 1
	kam.far = 1200
	port.add_child(kam)
	port.add_child(verden)
	var m := PlaneMesh.new()
	m.size = Vector2(1200, 1200)
	gulv.mesh = m
	var s := StandardMaterial3D.new()
	s.albedo_color = Color(0.7, 0.7, 0.7)
	s.roughness = 1
	s.metallic_specular = 0
	gulv.material_override = s
	gulv.visible = false
	gulv.position.y = -0.02
	port.add_child(gulv)

## Kameraet ser mot punktet som havner midt i bildet. høyde er bildets høyde i enheter.
func sikt(midt: Vector3, høyde: float, px: Vector2i) -> void:
	kam.size = høyde
	var d := Vector3(0, sin(VINKEL), cos(VINKEL))
	kam.look_at_from_position(midt + d * 500, midt)
	port.size = px

func knips() -> Image:
	port.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	return port.get_texture().get_image()

func tøm() -> void:
	for n in verden.get_children(): n.free()

func alle(n: Node, f: Callable) -> void:
	if n is MeshInstance3D: f.call(n)
	for c in n.get_children(): alle(c, f)

## Skyggen på bakken alene, som svart med gjennomsiktighet
func skygge(px: Vector2i) -> Image:
	alle(verden, func(n: MeshInstance3D) -> void:
		if n.has_meta("flat"): n.visible = false
		else: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	gulv.visible = true
	miljø.ssao_enabled = false
	var b := await knips()
	verden.visible = false
	var tom := (await knips()).get_pixel(8, 8).get_luminance()
	verden.visible = true
	gulv.visible = false
	miljø.ssao_enabled = true
	alle(verden, func(n: MeshInstance3D) -> void:
		n.visible = true
		if not n.has_meta("flat"): n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	b.resize(px.x, px.y, Image.INTERPOLATE_LANCZOS)
	var r := Image.create_empty(px.x, px.y, false, Image.FORMAT_RGBA8)
	for y in px.y: for x in px.x: 
		var kant := clampf(mini(mini(x, y), mini(px.x - 1 - x, px.y - 1 - y)) / 14.0, 0, 1) # skyggen blekner mot kanten av bildet
		r.set_pixel(x, y, Color(0, 0, 0, clampf(1 - b.get_pixel(x, y).get_luminance() / tom, 0, 1) * 0.85 * kant))
	return r

## Fargene i bildet er ganget med dekningen. Resultatet er vanlig gjennomsiktighet, med skyggen under.
func sett_sammen(farge: Image, sk: Image, maske: Image = null) -> Image:
	var r := Image.create_empty(farge.get_width(), farge.get_height(), false, Image.FORMAT_RGBA8)
	for y in r.get_height(): for x in r.get_width():
		var c := farge.get_pixel(x, y)
		var a := clampf(c.a, 0, 1)
		var d := a
		if maske: d *= clampf(maske.get_pixel(x, y).r / maxf(a, 0.01), 0, 1)
		var s := sk.get_pixel(x, y).a if sk else 0.0
		var u := d + s * (1 - d)
		if u < 0.004: continue
		var k := d / maxf(a, 0.01) / u
		r.set_pixel(x, y, Color(minf(1, c.r * k), minf(1, c.g * k), minf(1, c.b * k), u))
	return r

func enheter(bare: PackedStringArray) -> void:
	var rader := ceili(REKKEFØLGE.size() / float(KOLONNER))
	var tavler: Array[Image] = []
	for o in 5: tavler.append(Image.create_empty(CELLE * KOLONNER, CELLE * rader, false, Image.FORMAT_RGBA8))
	sikt(Vector3(0, 8 / cos(VINKEL), 0), 64, Vector2i.ONE * CELLE * 4)
	for k in REKKEFØLGE.size():
		var navn: String = REKKEFØLGE[k]
		if bare and not navn in bare: continue
		var sk: Image = null
		for o in 5:
			if bare and o > 2: continue
			tøm()
			var m := Modeller.new()
			m.lag_farge = Color(FARGER[o])
			verden.add_child(m)
			m.bygg(navn)
			var b := await knips()
			b.convert(Image.FORMAT_RGBA8)
			b.resize(CELLE, CELLE, Image.INTERPOLATE_LANCZOS)
			if o == 0 and not navn in ["fighter", "bomber", "torpedo", "recon", "jet", "strike"]: sk = await skygge(Vector2i(CELLE, CELLE)) # flyene får skygge i spillet
			tavler[o].blit_rect(sett_sammen(b, sk), Rect2i(0, 0, CELLE, CELLE), Vector2i(k % KOLONNER, k / KOLONNER) * CELLE)
	for o in 5: tavler[o].save_webp(ut + "figurer%d.webp" % o, true, 0.92)

func skog() -> void: ## 12 ruter med skog, 8 med kratt og 4 med myr, 96 x 96 enheter hver
	var tavle := Image.create_empty(CELLE * 8, CELLE * 3, false, Image.FORMAT_RGBA8)
	sikt(Vector3.ZERO, 96, Vector2i.ONE * CELLE * 4)
	kam.position.y += 0
	for k in 24:
		tøm()
		var m := Modeller.new()
		verden.add_child(m)
		if k < 12: m.skog(k)
		elif k < 20: m.kratt(k - 12)
		else: m.myr(k - 20)
		var b := await knips()
		b.convert(Image.FORMAT_RGBA8)
		b.resize(CELLE, CELLE, Image.INTERPOLATE_LANCZOS)
		tavle.blit_rect(sett_sammen(b, await skygge(Vector2i(CELLE, CELLE))), Rect2i(0, 0, CELLE, CELLE), Vector2i(k % 8, k / 8) * CELLE)
	tavle.save_webp(ut + "skog.webp", true, 0.92)

## Ett fjellmassiv som dekker b ruter. Bakken er strukket i dybden, så den dekker rutene på skjermen.
func _massiv(b: Vector2i, nivå: int, frø: int) -> MeshInstance3D:
	var D := 64 / sin(VINKEL)
	var L := Vector2(b.x * 64, b.y * D)
	var maks := (b.y * 32 + 20) / cos(VINKEL) # toppen skal ikke stikke langt opp i ruten over
	var topp: float = minf(maks * 0.96, [40, 64, 100][nivå] * (1 + 0.22 * (mini(b.x, b.y) - 1)) * (0.8 if b == Vector2i.ONE else 1.0))
	var f := FastNoiseLite.new()
	f.seed = frø
	f.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	f.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	f.frequency = [0.011, 0.0095, 0.0085][nivå]
	f.fractal_octaves = 5
	f.fractal_gain = 0.46
	f.domain_warp_enabled = true
	f.domain_warp_amplitude = 22
	f.domain_warp_frequency = 0.012
	var g := FastNoiseLite.new()
	g.seed = frø + 7
	g.frequency = 0.03
	g.fractal_octaves = 4
	var r := RandomNumberGenerator.new()
	r.seed = frø
	var topper := [[Vector2(r.randf_range(-0.12, 0.12), r.randf_range(-0.12, 0.05)) * L, 1.0]]
	for y in b.y: for x in b.x: # én topp for hver rute, lavere mot kanten
		topper.append([Vector2((x + 0.5 + r.randf_range(-0.2, 0.2)) * 64 - L.x / 2, (y + 0.45 + r.randf_range(-0.2, 0.15)) * D - L.y / 2), r.randf_range(0.5, 0.74)])
	for q: Array in topper: # toppene bakerst må være lavere for å få plass i bildet
		var plass: float = ((q[0].y + L.y / 2) * sin(VINKEL) + 17) / cos(VINKEL)
		q[1] = minf(q[1], plass / topp)
	var steg := 1.25
	var n := Vector2i((L / steg).ceil()) + Vector2i(14, 14)
	var høy := PackedFloat32Array()
	var fast := PackedFloat32Array()
	for y in n.y: for x in n.x:
		var p := Vector2(x - (n.x - 1) / 2.0, y - (n.y - 1) / 2.0) * steg
		var u := Vector2(maxf(0, absf(p.x) - L.x / 2 + 30), maxf(0, absf(p.y) - L.y / 2 + 42) * 0.72) # avrundede hjørner
		var kant := 30 - u.length() + g.get_noise_2d(p.x, p.y) * 21
		var e := smoothstep(-6.0, 26.0, kant)
		var t := 0.0
		for q: Array in topper:
			var d := Vector2(p.x - q[0].x, (p.y - q[0].y) * 0.72).length() / (30.0 + 17 * mini(b.x, b.y) if q == topper[0] else 38.0)
			t = maxf(t, q[1] * exp(-d * d * 1.55) if nivå == 0 else q[1] * maxf(0, 1 - d * 0.8) ** 1.25)
		var rygg := (f.get_noise_2d(p.x, p.y) + 1) / 2
		var h := e * (t * lerpf([0.3, 0.55, 0.5][nivå], 1.0, rygg) + 0.16 * rygg * e + 0.035 * g.get_noise_2d(p.x * 3, p.y * 3) * t)
		høy.append(maxf(0, h) * topp)
		fast.append(smoothstep(0.03, 0.42, e))
	var v := PackedVector3Array()
	var no := PackedVector3Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	for y in n.y: for x in n.x:
		var i := y * n.x + x
		v.append(Vector3((x - (n.x - 1) / 2.0) * steg, høy[i], (y - (n.y - 1) / 2.0) * steg))
		var dx := høy[i + 1 if x < n.x - 1 else i] - høy[i - 1 if x else i]
		var dy := høy[i + n.x if y < n.y - 1 else i] - høy[i - n.x if y else i]
		no.append(Vector3(-dx, 2 * steg, -dy).normalized())
		c.append(Color(fast[i], 0, 0))
		if x < n.x - 1 and y < n.y - 1: ix.append_array([i, i + 1, i + n.x, i + 1, i + n.x + 1, i + n.x])
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = v
	A[Mesh.ARRAY_NORMAL] = no
	A[Mesh.ARRAY_COLOR] = c
	A[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
	var s := ShaderMaterial.new()
	s.shader = load("res://fjell.gdshader")
	s.set_shader_parameter("stoy", Bygg.støy())
	s.set_shader_parameter("niva", nivå)
	s.set_shader_parameter("topp", topp)
	var u := MeshInstance3D.new()
	u.mesh = m
	u.material_override = s
	return u

func fjell() -> void:
	var bredde := 0
	var høyde := 0
	for b in BLOKKER:
		bredde = maxi(bredde, roundi((b.x * 64 + LUFT * 2) * FJELL_PX) * 6)
		høyde += roundi((b.y * 64 + LUFT * 2) * FJELL_PX)
	var tavle := Image.create_empty(bredde, høyde, false, Image.FORMAT_RGBA8)
	var y := 0
	miljø.ssao_radius = 14
	for b in BLOKKER:
		var px := Vector2i((Vector2(b * 64 + Vector2i.ONE * LUFT * 2) * FJELL_PX).round())
		for k in 6: # tre høyder i to utgaver
			tøm()
			sikt(Vector3.ZERO, px.y / FJELL_PX, px * 3)
			var m := _massiv(b, k % 3, 100 + k * 31 + b.x * 7 + b.y * 53)
			verden.add_child(m)
			var a := await knips()
			var s := m.material_override as ShaderMaterial
			s.set_shader_parameter("maske", true)
			var før := [sol.visible, miljø.ambient_light_energy, miljø.tonemap_mode]
			sol.visible = false
			miljø.ambient_light_energy = 0
			miljø.tonemap_mode = Environment.TONE_MAPPER_LINEAR
			var w := await knips()
			sol.visible = før[0]
			miljø.ambient_light_energy = før[1]
			miljø.tonemap_mode = før[2]
			s.set_shader_parameter("maske", false)
			for q: Image in [a, w]:
				q.convert(Image.FORMAT_RGBA8)
				q.resize(px.x, px.y, Image.INTERPOLATE_LANCZOS)
			tavle.blit_rect(sett_sammen(a, await skygge(px), w), Rect2i(Vector2i.ZERO, px), Vector2i(k * px.x, y))
		y += px.y
	miljø.ssao_radius = 6
	print("fjelltavle ", tavle.get_size())
	tavle.save_webp(ut + "fjell.webp", true, 0.9)

## Tittelbildet: en flåte i skumringen, og ikonet: en panser
func plakat() -> void:
	tøm()
	var m := Modeller.new()
	m.lakkmengde = 0.12
	m.lag_farge = Color(FARGER[1])
	verden.add_child(m)
	m.rng.seed = 4
	for q: Array in [["_battleship", Vector3(-26, 0, 0), 0.25, 1.0], ["_destroyer", Vector3(52, 0, -75), 0.35, 0.95], ["_carrier", Vector3(-95, 0, -170), 0.2, 1.3], ["_destroyer", Vector3(150, 0, -210), 0.3, 1.0]]:
		m.her = m
		m.i_gruppe(q[1], q[2], func() -> void:
			m.her.scale = Vector3.ONE * q[3]
			m.call(q[0]))
	for q: Array in [[Vector3(20, 33, -30), 0.35], [Vector3(46, 40, -52), 0.35], [Vector3(75, 36, -75), 0.35]]:
		m.her = m
		var n := m.gruppe(q[0], q[1])
		n.scale = Vector3.ONE * 0.36
		n.rotation.x = -0.35
		m.her = n
		m._fighter()
	var hav := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(6000, 6000)
	hav.mesh = p
	var s := ShaderMaterial.new()
	s.shader = load("res://hav.gdshader")
	s.set_shader_parameter("stoy", Bygg.støy())
	hav.material_override = s
	verden.add_child(hav)
	var himmel := Sky.new()
	var hs := ShaderMaterial.new()
	hs.shader = load("res://himmel.gdshader")
	hs.set_shader_parameter("stoy", Bygg.støy())
	himmel.sky_material = hs
	miljø.sky = himmel
	miljø.background_mode = Environment.BG_SKY
	miljø.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	miljø.ambient_light_energy = 1.0
	miljø.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	miljø.fog_enabled = true
	miljø.fog_light_color = Color("#4a3a35")
	miljø.fog_density = 0.0011
	miljø.fog_sky_affect = 0.0
	port.transparent_bg = false
	sol.light_color = Color("#ff9e5c")
	sol.light_energy = 1.6
	sol.look_at_from_position(Vector3(-60, 26, 45), Vector3.ZERO)
	kam.projection = Camera3D.PROJECTION_PERSPECTIVE
	kam.fov = 24
	kam.far = 5000
	kam.look_at_from_position(Vector3(14, 12, 150), Vector3(14, 15, 0))
	port.size = Vector2i(3200, 1200)
	var b := await knips()
	b.convert(Image.FORMAT_RGB8)
	b.resize(1600, 600, Image.INTERPOLATE_LANCZOS)
	b.save_png(ut + "plakat.png")
	tøm()
	m = Modeller.new()
	m.lag_farge = Color(FARGER[1])
	verden.add_child(m)
	m.bygg("tank")
	miljø.fog_enabled = false
	miljø.background_mode = Environment.BG_CLEAR_COLOR
	miljø.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	port.transparent_bg = true
	sol.light_color = Color("#ffe6c4")
	sol.light_energy = 2.4
	sol.look_at_from_position(Vector3(-50, 62, 34), Vector3.ZERO)
	kam.projection = Camera3D.PROJECTION_ORTHOGONAL
	sikt(Vector3(3, 14, 0), 60, Vector2i(1024, 1024))
	b = await knips()
	b.convert(Image.FORMAT_RGBA8)
	b.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	b = sett_sammen(b, null)
	var i := Image.create_empty(256, 256, false, Image.FORMAT_RGBA8)
	for y in 256: for x in 256: # mørk, avrundet bunn
		var d := Vector2(maxf(0, absf(x - 127.5) - 90), maxf(0, absf(y - 127.5) - 90)).length()
		i.set_pixel(x, y, Color(Color("#3b4149").lerp(Color("#14171a"), y / 255.0), clampf(37 - d, 0, 1)))
	i.blend_rect(b, Rect2i(0, 0, 256, 256), Vector2i.ZERO)
	i.save_png(ut + "ikon.png")
