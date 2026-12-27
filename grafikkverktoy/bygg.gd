class_name Bygg extends Node3D
## Byggeklosser for modellene. 64 enheter er en rute. +x er høyre, +y opp og +z mot kameraet. Kjøretøy, skip og fly peker mot +x.

static var _støy: ImageTexture
var lag_farge := Color.GRAY   ## Spillerens farge, dempet
var lakkmengde := 0.85        ## Hvor mye av spillerens farge lakken får
var rng := RandomNumberGenerator.new()
var her: Node3D = self        ## Noden nye deler legges i
var _stoff := {}


func gruppe(p := Vector3.ZERO, vri := 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = p
	n.rotation.y = vri
	her.add_child(n)
	return n

func i_gruppe(p: Vector3, vri: float, f: Callable) -> void:
	var før := her
	her = gruppe(p, vri)
	f.call()
	her = før

static func støy() -> ImageTexture:
	if not _støy:
		var f := FastNoiseLite.new()
		f.frequency = 0.012
		f.fractal_octaves = 6
		f.fractal_gain = 0.62
		var b := f.get_seamless_image(512, 512)
		b.convert(Image.FORMAT_RGB8)
		for y in 512: for x in 512:
			var v := 0.74 + 0.26 * smoothstep(0.2, 0.75, b.get_pixel(x, y).r)
			b.set_pixel(x, y, Color(v, v, v))
		b.generate_mipmaps()
		_støy = ImageTexture.create_from_image(b)
	return _støy

func stoff(c: Color, ru := 0.8, metall := 0.0, lyser := 0.0) -> StandardMaterial3D:
	var k := [c, ru, metall, lyser]
	if not _stoff.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = ru
		m.metallic = metall
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_texture = støy()
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 0.05
		if lyser:
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = lyser
		_stoff[k] = m
	return _stoff[k]

func lakk(c := Color("#43463a"), andel := 0.5) -> StandardMaterial3D: ## militær maling med et drag av spillerens farge
	return stoff(c.lerp(lag_farge.darkened(0.25), andel * lakkmengde), 0.6, 0.2)
func merke() -> StandardMaterial3D: return stoff(lag_farge, 0.75)
func stål(c := Color("#3a3d42")) -> StandardMaterial3D: return stoff(c, 0.42, 0.55)
func gummi() -> StandardMaterial3D: return stoff(Color("#191919"), 0.95)
func betong() -> StandardMaterial3D: return stoff(Color("#85827a"), 0.95)
func stein() -> StandardMaterial3D: return stoff(Color("#6d675c"), 0.95)
func tre() -> StandardMaterial3D: return stoff(Color("#54402b"), 0.9)
func sekk() -> StandardMaterial3D: return stoff(Color("#8a7a58"), 1.0)
func lys() -> StandardMaterial3D: return stoff(Color("#ffb95e"), 0.8, 0.0, 1.5)

func del(m: Mesh, p: Vector3, s: Material, rot := Vector3.ZERO, skala := Vector3.ONE) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = s
	n.position = p
	n.rotation = rot
	n.scale = skala
	her.add_child(n)
	return n

func boks(s: Vector3, p: Vector3, m: Material, rot := Vector3.ZERO) -> void: ## p er midt i bunnen
	var b := BoxMesh.new()
	b.size = s
	del(b, p + Vector3(0, s.y / 2, 0), m, rot)

func rør(r1: float, r2: float, h: float, p: Vector3, m: Material, rot := Vector3.ZERO, n := 20) -> void: ## r1 nederst, p er midten
	var b := CylinderMesh.new()
	b.bottom_radius = r1
	b.top_radius = r2
	b.height = h
	b.radial_segments = n
	del(b, p, m, rot)

func søyle(r1: float, r2: float, h: float, p: Vector3, m: Material, n := 20) -> void: ## p er midt i bunnen
	rør(r1, r2, h, p + Vector3(0, h / 2, 0), m, Vector3.ZERO, n)

func stang(a: Vector3, b: Vector3, r: float, m: Material, r2 := -1.0) -> void: ## rør fra a til b
	var d := b - a
	var s := CylinderMesh.new()
	s.bottom_radius = r
	s.top_radius = r if r2 < 0 else r2
	s.height = d.length()
	s.radial_segments = 10
	var n := del(s, (a + b) / 2, m)
	if absf(d.normalized().y) < 0.9999: n.quaternion = Quaternion(Vector3.UP, d.normalized())

func kule(r: float, p: Vector3, m: Material, skala := Vector3.ONE) -> void:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2
	s.radial_segments = 24
	s.rings = 12
	del(s, p, m, Vector3.ZERO, skala)

## Flate mellom ringer av punkter. Brukes til skrog, vinger, tak og andre former som ikke er bokser.
func loft(ringer: Array, m: Material, glatt := false, p := Vector3.ZERO) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0 if glatt else -1)
	var n: int = ringer[0].size()
	for k in ringer.size() - 1:
		for i in n:
			var a: Vector3 = ringer[k][i]
			var b: Vector3 = ringer[k][(i + 1) % n]
			var c: Vector3 = ringer[k + 1][(i + 1) % n]
			var d: Vector3 = ringer[k + 1][i]
			for v: Vector3 in [a, b, c, a, c, d]: st.add_vertex(v)
	st.set_smooth_group(-1)
	for e in [0, -1]:
		var r: PackedVector3Array = ringer[e]
		for i in range(1, n - 1):
			for v: Vector3 in ([r[0], r[i + 1], r[i]] if e == 0 else [r[0], r[i], r[i + 1]]): st.add_vertex(v)
	st.generate_normals()
	return del(st.commit(), p, m)

func plate(profil: Array, z0: float, z1: float, m: Material) -> void: ## profil i x og y, trukket ut langs z
	var a := PackedVector3Array()
	var b := PackedVector3Array()
	for q: Vector2 in profil:
		a.append(Vector3(q.x, q.y, z0))
		b.append(Vector3(q.x, q.y, z1))
	loft([a, b], m)

static func ell(x: float, y: float, ry: float, rz: float, n := 16) -> PackedVector3Array:
	var r := PackedVector3Array()
	for i in n: r.append(Vector3(x, y + cos(TAU * i / n) * ry, sin(TAU * i / n) * rz))
	return r

func vinge(rot: Vector3, tupp: Vector3, k1: float, k2: float, t: float, m: Material) -> void: ## k er bredden langs x
	var f := func(p: Vector3, k: float, tt: float) -> PackedVector3Array:
		return PackedVector3Array([p + Vector3(k / 2, 0, 0), p + Vector3(k * 0.2, tt, 0), p + Vector3(-k / 2, 0, 0), p + Vector3(k * 0.2, -tt * 0.5, 0)])
	loft([f.call(rot, k1, t), f.call(tupp, k2, t * 0.4)], m)

func flagg(p: Vector3, h: float, b := 9.0) -> void:
	stang(p, p + Vector3(0, h, 0), 0.45, stål(Color("#77787a")))
	var st: Array = []
	for k in 7:
		var x := b * k / 6.0
		var z := sin(k * 1.1) * 0.9
		var y := h - 0.3 - k * 0.18
		st.append(PackedVector3Array([Vector3(x, y, z), Vector3(x, y, z + 0.15), Vector3(x, y - b * 0.6, z + 0.15), Vector3(x, y - b * 0.6, z)]))
	loft(st, stoff(lag_farge * 1.15, 0.9), true, p)

func hus(p: Vector3, s: Vector3, vri: float, vegg: Material, tak: Material, takh := 0.0, vinduer := true) -> void: ## s = bredde, høyde, dybde
	i_gruppe(p, vri, func() -> void:
		boks(s, Vector3.ZERO, vegg)
		var th := takh if takh else s.z * 0.42
		var u := 0.6
		plate([Vector2(-s.z / 2 - u, 0), Vector2(0, th), Vector2(s.z / 2 + u, 0)], -s.x / 2 - u, s.x / 2 + u, tak)
		var t: Node3D = her.get_child(-1)
		t.position.y = s.y
		t.rotation.y = PI / 2
		if rng.randf() < 0.6: boks(Vector3(1.3, th * 0.9 + 1.5, 1.3), Vector3(s.x * rng.randf_range(-0.3, 0.3), s.y + th * 0.35, -s.z * 0.12), stoff(Color("#4d3a31"), 0.95))
		if vinduer: _vinduer(s))

func _vinduer(s: Vector3) -> void:
	var mørk := stoff(Color("#15181d"), 0.25, 0.3)
	for e in maxi(1, int(s.y / 4.2)):
		var y := 1.6 + e * 4.2
		if y + 1.8 > s.y: continue
		var n := maxi(1, int(s.x / 3.4))
		for k in n: boks(Vector3(1.2, 1.8, 0.3), Vector3((k + 0.5) / n * s.x - s.x / 2, y, s.z / 2), lys() if rng.randf() < 0.22 else mørk)
		n = maxi(1, int(s.z / 3.4))
		for k in n: boks(Vector3(0.3, 1.8, 1.2), Vector3(-s.x / 2, y, (k + 0.5) / n * s.z - s.z / 2), lys() if rng.randf() < 0.22 else mørk)
		for k in n: boks(Vector3(0.3, 1.8, 1.2), Vector3(s.x / 2, y, (k + 0.5) / n * s.z - s.z / 2), mørk)

func sekker(a: Vector3, b: Vector3, rader := 3) -> void: ## sandsekker fra a til b
	var l := a.distance_to(b)
	var vri := -atan2(b.z - a.z, b.x - a.x)
	for r in rader:
		var n := maxi(1, roundi(l / 4.2))
		for k in n:
			var p := a.lerp(b, (k + 0.5 + (0.25 if r % 2 else -0.1)) / n) + Vector3(0, 0.9 + r * 1.65, 0)
			var s := SphereMesh.new()
			s.radius = 1
			s.height = 2
			del(s, p, sekk(), Vector3(0, vri + rng.randf_range(-0.1, 0.1), 0), Vector3(2.45, 1.05, 1.55))
