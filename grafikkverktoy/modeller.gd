class_name Modeller extends Bygg
## Én funksjon per figur. Navnene er de samme som i spillet.

const SKRÅ := -0.55 ## Kjøretøy og skip er vridd litt mot kameraet


func bygg(navn: String) -> void:
	rng.seed = hash(navn)
	her = self
	call("_" + navn)

func skrått(f: Callable, vri := SKRÅ, p := Vector3.ZERO) -> void: i_gruppe(p, vri, f)


# ---------- Land ----------
func soldat(p: Vector3, vri: float, sikter := false) -> void:
	i_gruppe(p, vri, func() -> void:
		var tøy := lakk(Color("#84805f"), 0.42)
		var bukse := stoff(Color("#6b6a53"), 0.95)
		var hud := stoff(Color("#a67c5e"), 0.8)
		stang(Vector3(1.6, 1, -1.8), Vector3(0, 13, -1.4), 1.5, bukse, 2.0)
		stang(Vector3(-1.8, 1, 1.8), Vector3(0, 13, 1.4), 1.5, bukse, 2.0)
		boks(Vector3(4.6, 2, 2.6), Vector3(2.2, 0, -1.8), gummi())
		boks(Vector3(4.6, 2, 2.6), Vector3(-1.2, 0, 1.8), gummi())
		loft([ellv(12, 2.6, 3.6), ellv(17, 2.5, 3.6), ellv(22, 2.9, 4.4), ellv(24.2, 1.6, 2.4)], tøy, true)
		søyle(2.9, 2.9, 1.2, Vector3(0, 13.2, 0), stoff(Color("#2a2118"), 0.7))
		kule(2.1, Vector3(0.3, 26.4, 0), hud)
		kule(3.0, Vector3(0, 27.2, 0), lakk(Color("#3b3f33"), 0.6), Vector3(1.1, 0.82, 1.0))
		søyle(3.5, 3.1, 0.6, Vector3(0, 26.6, 0), lakk(Color("#3b3f33"), 0.6))
		boks(Vector3(3, 7, 6), Vector3(-3.8, 14.5, 0), stoff(Color("#5a5038"), 0.95))
		rør(1.3, 1.3, 6.6, Vector3(-3.8, 22.4, 0), stoff(Color("#4c4a3a"), 0.95), Vector3(PI / 2, 0, 0))
		var h1 := Vector3(6.2, 19.5, -1) if sikter else Vector3(4.2, 16.5, -2)
		var h2 := Vector3(3.6, 19, 2.2) if sikter else Vector3(3.6, 14, 2.4)
		stang(Vector3(0, 22, -4), h1, 1.25, tøy)
		stang(Vector3(0, 22, 4), h2, 1.25, tøy)
		kule(1.1, h1, hud)
		kule(1.1, h2, hud)
		var r := (h1 - h2).normalized() if not sikter else Vector3(1, 0.05, -0.15).normalized()
		stang(h2 - r * 4, h2 + r * 4, 0.85, tre())
		stang(h2 + r * 3, h2 + r * 14, 0.42, stål()))

func ellv(y: float, rx: float, rz: float) -> PackedVector3Array:
	var r := PackedVector3Array()
	for i in 14: r.append(Vector3(cos(TAU * i / 14) * rx, y, sin(TAU * i / 14) * rz))
	return r

func _army() -> void:
	i_gruppe(Vector3(0, 0, 4), 0, func() -> void:
		her.scale = Vector3.ONE * 1.6
		soldat(Vector3(-8, 0, -4), -0.5)
		soldat(Vector3(6, 0, 3), -0.7, true))

func _spy() -> void: ## mann i mørk frakk og hatt, med pistol og koffert
	i_gruppe(Vector3(-2, 0, 4), -0.55, func() -> void:
		her.scale = Vector3.ONE * 1.62
		var frakk := lakk(Color("#34363a"), 0.4)
		var bukse := stoff(Color("#1d1e21"), 0.95)
		var hud := stoff(Color("#a67c5e"), 0.8)
		stang(Vector3(2.4, 1, -1.8), Vector3(0, 12, -1.2), 1.3, bukse, 1.7)
		stang(Vector3(-2.6, 1, 1.8), Vector3(0, 12, 1.2), 1.3, bukse, 1.7)
		boks(Vector3(4.4, 1.8, 2.4), Vector3(3.0, 0, -1.8), gummi())
		boks(Vector3(4.4, 1.8, 2.4), Vector3(-2.0, 0, 1.8), gummi())
		loft([ellv(5.5, 4.3, 5.0), ellv(12, 3.0, 3.8), ellv(17, 2.7, 3.7), ellv(22, 3.1, 4.6), ellv(24.4, 1.9, 2.6)], frakk, true)
		søyle(3.15, 3.15, 1.0, Vector3(0, 13, 0), stoff(Color("#0f0f10"), 0.6)) # belte
		loft([ellv(22.6, 3.3, 3.9), ellv(25.4, 2.5, 2.9)], frakk, true) # oppslått krage
		loft([ellv(23.4, 2.7, 3.2), ellv(24.8, 2.5, 3.0)], merke(), true) # skjerf i spillerens farge
		kule(2.1, Vector3(0.4, 26.8, 0), hud)
		søyle(4.3, 4.1, 0.5, Vector3(0.3, 28.0, 0), stoff(Color("#1a1b1e"), 0.9)) # hatt
		søyle(2.7, 2.3, 2.7, Vector3(0.1, 28.4, 0), stoff(Color("#1a1b1e"), 0.9))
		søyle(2.76, 2.7, 0.8, Vector3(0.1, 28.5, 0), merke())
		var h1 := Vector3(5.6, 18.2, -2.4)
		var h2 := Vector3(1.6, 10.6, 6.0)
		stang(Vector3(0, 21.8, -4.2), h1, 1.3, frakk)
		stang(Vector3(0, 21.8, 4.2), h2, 1.3, frakk)
		kule(1.0, h1, hud)
		kule(1.0, h2, hud)
		stang(h1, h1 + Vector3(4.6, 0.4, 0), 0.5, stål()) # pistol med lyddemper
		stang(h1 + Vector3(4.2, 0.4, 0), h1 + Vector3(7.4, 0.6, 0), 0.75, gummi())
		boks(Vector3(6.4, 4.6, 2.4), h2 + Vector3(0, -5.6, 0), stoff(Color("#4a2f1c"), 0.6)) # koffert
		boks(Vector3(1.4, 0.7, 2.6), h2 + Vector3(1.8, -2.6, 0), stål(Color("#9a8a55"))))

func belte(z: float, L: float, h: float, b: float) -> void:
	var p := []
	for k in 9: p.append(Vector2(L / 2 - h / 2 + sin(PI * k / 8) * h / 2, h / 2 + cos(PI * k / 8) * h / 2))
	for k in 9: p.append(Vector2(-L / 2 + h / 2 - sin(PI * k / 8) * h / 2, h / 2 - cos(PI * k / 8) * h / 2))
	plate(p, z - b / 2, z + b / 2, stoff(Color("#26241f"), 0.85, 0.3))
	var n := 6
	for k in n:
		var x := lerpf(-L / 2 + h / 2, L / 2 - h / 2, k / (n - 1.0))
		rør(h * 0.36, h * 0.36, b + 0.8, Vector3(x, h * 0.45, z), lakk(Color("#3c3e31"), 0.35), Vector3(PI / 2, 0, 0))
		rør(h * 0.13, h * 0.13, b + 1.6, Vector3(x, h * 0.45, z), stål(), Vector3(PI / 2, 0, 0))
	for k in 22: boks(Vector3(0.7, 0.5, b), Vector3(-L / 2 + h / 2 + k * (L - h) / 21.0, h - 0.1, z), stoff(Color("#171613"), 0.9))

func _tank() -> void:
	skrått(func() -> void:
		var m := lakk()
		for z in [-12.5, 12.5]:
			belte(z, 46, 10.5, 7)
			boks(Vector3(42, 0.9, 8), Vector3(-1, 11.2, z), m)
		plate([Vector2(-22, 6), Vector2(-23, 12), Vector2(-20, 15), Vector2(10, 15), Vector2(23, 9.5), Vector2(19, 4.5)], -10, 10, m)
		boks(Vector3(9, 1.2, 14), Vector3(-15, 15, 0), stoff(Color("#25261f"), 0.9))
		loft([ellv(15, 11, 10), ellv(19, 11.5, 9.5), ellv(22.5, 8.5, 7), ellv(23.4, 5, 4)], m, true, Vector3(-1, 0, 0))
		boks(Vector3(9, 5, 11), Vector3(-12, 16.5, 0), m)
		boks(Vector3(9.3, 1.6, 11.3), Vector3(-12, 18.4, 0), merke())
		boks(Vector3(4, 5, 7.5), Vector3(9.5, 16.2, 0), stål())
		stang(Vector3(10, 18.8, 0), Vector3(36, 20.4, 0), 1.25, stål())
		stang(Vector3(33.5, 20.2, 0), Vector3(37.5, 20.5, 0), 1.9, stål())
		søyle(3.3, 3, 1.8, Vector3(-3, 23, 3), m)
		søyle(2.6, 2.6, 0.5, Vector3(-3, 24.8, 3), stål())
		stang(Vector3(-13, 21, -4), Vector3(-15, 38, -4), 0.25, stål())
		for z in [-7.5, 7.5]: rør(1.4, 1.4, 1, Vector3(19.5, 11.8, z), lys(), Vector3(0, 0, PI / 2))
		rør(1.4, 1.4, 9, Vector3(-22, 13.5, 5), stoff(Color("#4a3324"), 0.9, 0.3), Vector3(PI / 2, 0, 0)))

func hjul(p: Vector3, r: float, b := 2.6) -> void:
	rør(r, r, b, p, gummi(), Vector3(PI / 2, 0, 0))
	rør(r * 0.62, r * 0.62, b + 0.5, p, lakk(), Vector3(PI / 2, 0, 0))
	rør(r * 0.2, r * 0.2, b + 1.4, p, stål(), Vector3(PI / 2, 0, 0))

func _artillery() -> void:
	skrått(func() -> void:
		var m := lakk()
		for z in [-9.5, 9.5]: hjul(Vector3(2, 8, z), 8, 3)
		stang(Vector3(2, 8, -9), Vector3(2, 8, 9), 1.4, m)
		for z in [-1.0, 1.0]:
			stang(Vector3(2, 8, z * 3), Vector3(-26, 1.5, z * 13), 1.5, m)
			boks(Vector3(2, 5, 5), Vector3(-26.5, -1, z * 13), stål())
		boks(Vector3(11, 6, 6), Vector3(1, 8, 0), m)
		loft([PackedVector3Array([Vector3(7, 5, -11), Vector3(7, 5, 11), Vector3(4, 21, 9), Vector3(4, 21, -9)]), PackedVector3Array([Vector3(7.8, 5, -11), Vector3(7.8, 5, 11), Vector3(4.8, 21, 9), Vector3(4.8, 21, -9)])], m)
		boks(Vector3(0.6, 2.2, 20), Vector3(5.6, 14, 0), merke(), Vector3(0, 0, 0.19))
		stang(Vector3(-8, 10, 0), Vector3(4, 15.5, 0), 2.6, stål())
		stang(Vector3(4, 15.5, 0), Vector3(33, 29, 0), 1.7, stål(), 1.35)
		stang(Vector3(30.5, 27.8, 0), Vector3(34, 29.4, 0), 2.3, stål())
		stang(Vector3(-2, 10, 0), Vector3(16, 18.4, 0), 1.2, m), SKRÅ + 0.05, Vector3(-3, 0, 2))
	i_gruppe(Vector3(-13, 0, 17), 0, func() -> void:
		boks(Vector3(8, 4, 5), Vector3.ZERO, tre())
		for k in 3: stang(Vector3(-2.4 + k * 2.4, 5, -2), Vector3(-2.4 + k * 2.4, 5, 3), 0.9, stoff(Color("#7d6530"), 0.4, 0.7)))

func _general() -> void:
	skrått(func() -> void:
		var m := lakk(Color("#45473a"), 0.45)
		for x in [-13, 13]: for z in [-9, 9]: hjul(Vector3(x, 5, z), 5, 3.4)
		plate([Vector2(-20, 5), Vector2(-20.5, 12), Vector2(-9, 13), Vector2(6, 13), Vector2(8, 13.5), Vector2(21, 11), Vector2(21.5, 5)], -8.5, 8.5, m)
		boks(Vector3(13, 1, 13), Vector3(-2, 12.6, 0), stoff(Color("#1d1913"), 0.9))
		for z in [-9, 9]:
			plate([Vector2(6, 8), Vector2(9, 11.5), Vector2(17, 11.5), Vector2(20.5, 7)], z - 2.2, z + 2.2, m)
			kule(1.7, Vector3(21, 10.4, z * 0.62), lys())
		boks(Vector3(0.7, 6, 14), Vector3(6.5, 13, 0), stoff(Color("#56646c"), 0.1, 0.4), Vector3(0, 0, 0.25))
		boks(Vector3(4, 6, 13), Vector3(-9, 11, 0), stoff(Color("#4b2f1d"), 0.7))
		for q: Array in [[Vector3(-5, 12, 3.6), 1.0], [Vector3(2, 12, -3.6), 0.0]]:
			i_gruppe(q[0], 0, func() -> void:
				loft([ellv(0, 2.4, 3), ellv(6, 2.7, 3.9), ellv(8, 1.4, 2)], stoff(Color("#33362c"), 0.9), true)
				kule(2, Vector3(0, 10, 0), stoff(Color("#a67c5e"), 0.8))
				søyle(2.2, 3.3, 1.8, Vector3(0, 11, 0), merke())
				søyle(2.8, 2.6, 0.5, Vector3(0.8, 10.9, 0), gummi()))
		rør(4.6, 4.6, 2.6, Vector3(-21.5, 10, 0), gummi(), Vector3(0, 0, PI / 2))
		flagg(Vector3(18, 11, -8), 17, 11))

func _radar() -> void:
	hus(Vector3(13, 0, -4), Vector3(18, 9, 14), 0.25, betong(), stoff(Color("#33352f"), 0.9), 3)
	skrått(func() -> void:
		boks(Vector3(19, 3, 19), Vector3.ZERO, betong())
		søyle(5.5, 4.5, 14, Vector3(0, 3, 0), lakk(Color("#4d5148"), 0.35), 8)
		søyle(5, 5, 2, Vector3(0, 17, 0), merke()), 0.3, Vector3(-9, 0, 3))
	i_gruppe(Vector3(-9, 27, 3), -0.7, func() -> void:
		var n := stål(Color("#8b9094"))
		var r: Array = []
		for k in 6:
			var a := k / 5.0
			r.append(ell(-4 + a * a * 5, 0, maxf(0.2, a * 11), maxf(0.2, a * 19), 28))
		var ut: Array = r.duplicate()
		loft(ut, n, true)
		for k in 9: stang(Vector3(1.2, -10.5 * sqrt(1 - pow((k - 4) / 4.6, 2)), (k - 4) * 4.4), Vector3(1.2, 10.5 * sqrt(1 - pow((k - 4) / 4.6, 2)), (k - 4) * 4.4), 0.3, stål())
		stang(Vector3(-3, 0, 0), Vector3(12, 0, 0), 0.6, stål())
		boks(Vector3(3, 3, 3), Vector3(12, -1.5, 0), merke())
		stang(Vector3(-4, -9, 0), Vector3(-4, 3, 0), 1.6, stål()))

func _airfield() -> void:
	her.scale = Vector3.ONE * 0.88
	i_gruppe(Vector3(0, 0, 5), 0.3, func() -> void:
		boks(Vector3(62, 0.5, 21), Vector3(0, 0, 6), stoff(Color("#35363a"), 0.95))
		for k in 7: boks(Vector3(4.5, 0.2, 1), Vector3(-25 + k * 8.4, 0.5, 6), stoff(Color("#b9b7ad"), 0.9))
		for s in [-1, 1]: for k in 4: boks(Vector3(5, 0.2, 1), Vector3(s * 27, 0.5, -0.5 + k * 4.2), stoff(Color("#b9b7ad"), 0.9))
		for k in 8: for z in [-5, 17]: kule(0.6, Vector3(-28 + k * 8, 0.9, z), lys()))
	for q in [Vector3(-17, 0, -17), Vector3(3, 0, -23)]:
		i_gruppe(q, 0.3, func() -> void:
			var p := []
			for k in 13: p.append(Vector2(-cos(PI * k / 12) * 9, sin(PI * k / 12) * 9.5))
			plate(p, -9, 9, lakk(Color("#4c5147"), 0.4))
			var d := []
			for k in 13: d.append(Vector2(-cos(PI * k / 12) * 7.4, sin(PI * k / 12) * 7.8))
			plate(d, 9, 9.3, stoff(Color("#17191b"), 0.9)))
	i_gruppe(Vector3(22, 0, -20), 0.3, func() -> void:
		søyle(4, 3.4, 17, Vector3.ZERO, betong(), 8)
		søyle(4.6, 5.8, 4.5, Vector3(0, 17, 0), stoff(Color("#27343b"), 0.15, 0.4), 8)
		søyle(6.2, 5.4, 1.4, Vector3(0, 21.5, 0), merke(), 8)
		flagg(Vector3(0, 22, 0), 13, 9))

func rakett(a: Vector3, d: Vector3, L: float) -> void:
	stang(a, a + d * L * 0.8, 1.55, stoff(Color("#b8b8b0"), 0.5, 0.2))
	stang(a + d * L * 0.8, a + d * L, 1.55, merke(), 0.1)
	for v in [Vector3(0, 0, 3.6), Vector3(0, 0, -3.6), d.cross(Vector3(0, 0, 1)) * 3.6, d.cross(Vector3(0, 0, -1)) * 3.6]:
		vinge_fri(a + d * 1, a + d * 6, v)

func vinge_fri(a: Vector3, b: Vector3, ut: Vector3) -> void:
	loft([PackedVector3Array([a, b, b + Vector3(0.2, 0.2, 0.2), a + Vector3(0.2, 0.2, 0.2)]), PackedVector3Array([a + ut, a + ut + (b - a) * 0.4, a + ut + (b - a) * 0.4 + Vector3(0.2, 0.2, 0.2), a + ut + Vector3(0.2, 0.2, 0.2)])], stål(Color("#4b4d50")))

func _sam() -> void:
	skrått(func() -> void:
		var m := lakk()
		for x in [-17, -8, 6, 17]: for z in [-9, 9]: hjul(Vector3(x, 4.6, z), 4.6, 3.6)
		boks(Vector3(46, 4, 15), Vector3(0, 6, 0), m)
		boks(Vector3(11, 9, 16), Vector3(17.5, 10, 0), m)
		boks(Vector3(0.5, 4.5, 13), Vector3(23, 13.4, 0), stoff(Color("#1d262b"), 0.1, 0.4))
		boks(Vector3(7, 4, 0.5), Vector3(17.5, 13.6, 8), stoff(Color("#1d262b"), 0.1, 0.4))
		boks(Vector3(11.3, 1.6, 16.3), Vector3(17.5, 10.6, 0), merke())
		søyle(7, 6, 4, Vector3(-7, 10, 0), stål())
		var d := Vector3(0.74, 0.67, 0)
		for z in [-6.6, 0.0, 6.6]:
			stang(Vector3(-17, 9, z), Vector3(-17, 9, z) + d * 27, 0.9, stål())
			rakett(Vector3(-20, 11.5, z), d, 38), SKRÅ, Vector3(-1, 0, 2))

func festning(n: int) -> void:
	var s := stein()
	var b := betong()
	var R: float = [21, 24, 27][n - 1]
	var h: float = [8, 10, 12][n - 1]
	var hj := []
	for k in 6: hj.append(Vector3(cos(TAU * k / 6 + 0.26) * R, 0, sin(TAU * k / 6 + 0.26) * R * 1.05))
	søyle(R * 0.97, R * 0.97, 1, Vector3.ZERO, stoff(Color("#57503f"), 1.0), 6)
	her.get_child(-1).rotation.y = -0.26 + PI / 6
	for k in 6:
		var a: Vector3 = hj[k]
		var c: Vector3 = hj[(k + 1) % 6]
		var vri := -atan2(c.z - a.z, c.x - a.x)
		i_gruppe((a + c) / 2, vri, func() -> void:
			var L := a.distance_to(c)
			plate([Vector2(-3.4, 0), Vector2(-2.2, h), Vector2(2.2, h), Vector2(3.4, 0)], -L / 2, L / 2, s)
			her.get_child(-1).rotation.y = PI / 2
			for i in int(L / 4): for z in [-1.8, 1.8]: boks(Vector3(2.2, 1.8, 1), Vector3(-L / 2 + 2 + i * 4, h, z), s))
		if n > 1 or k % 2 == 0:
			søyle(5 + n * 0.5, 4.2 + n * 0.5, h + 3 + n, a, s, 12)
			søyle(4.9 + n * 0.5, 4.9 + n * 0.5, 1.4, a + Vector3(0, h + 3 + n, 0), b, 12)
			if n == 3: søyle(5, 0.2, 7, a + Vector3(0, h + 7.4, 0), stoff(Color("#33363b"), 0.8), 12)
	var kjerne: float = [11, 19, 27][n - 1]
	boks(Vector3(17 + n, kjerne, 15 + n), Vector3(0, 0, -3), b, Vector3(0, 0.26, 0))
	boks(Vector3(19 + n, 1.6, 17 + n), Vector3(0, kjerne, -3), s, Vector3(0, 0.26, 0))
	i_gruppe(Vector3(0, 0, -3), 0.26, func() -> void:
		for e in n: for x in [-5, 0, 5]: boks(Vector3(2.6, 1.6, 0.4), Vector3(x, 5 + e * 8, 7.6 + n / 2.0), stoff(Color("#0f1012"), 0.9))
		if n > 1:
			søyle(5.5, 4.6, 4, Vector3(-3, kjerne + 1.6, 1), stål(), 14)
			for z in [-1.4, 1.4]: stang(Vector3(0, kjerne + 4, 1 + z), Vector3(17, kjerne + 6, 7 + z), 0.8, stål())
		flagg(Vector3(6, kjerne + 1.5, -3), 17, 12))

func _fortress() -> void: festning(1)
func _fortress2() -> void: festning(2)
func _fortress3() -> void: festning(3)


# ---------- Luft ----------
func propell(p: Vector3, r: float) -> void:
	rør(r, r, 0.3, p, skive(), Vector3(0, 0, PI / 2), 28)
	for a in [0.6, 0.6 + PI / 2]:
		var d := Vector3(0, cos(a), sin(a)) * r
		stang(p - d, p + d, 0.45, stoff(Color("#17171a"), 0.6))
	stang(p - Vector3(0.5, 0, 0), p + Vector3(2.2, 0, 0), 1.3, merke(), 0.2)

func skive() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.6, 0.62, 0.65, 0.12)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

func _fighter() -> void:
	i_gruppe(Vector3(0, 9, 0), 0.62, func() -> void:
		var m := lakk(Color("#50564c"), 0.5)
		loft([ell(24, 0, 2.6, 2.6), ell(21, 0, 3.5, 3.4), ell(10, 0.2, 3.9, 3.5), ell(-4, 0.4, 3.5, 3), ell(-18, 0.9, 1.9, 1.5), ell(-26, 1.3, 0.7, 0.4)], m, true)
		loft([ell(20.9, 0, 3.6, 3.5), ell(18.2, 0, 3.75, 3.6)], merke(), true)
		for s in [-1.0, 1.0]:
			vinge(Vector3(6, -1.4, 0), Vector3(3.5, 0.4, s * 27), 13, 5.5, 1.3, m)
			vinge(Vector3(4.6, -0.75, s * 14), Vector3(4, -0.15, s * 19), 9.6, 8, 1.35, merke())
			vinge(Vector3(-22, 1.2, 0), Vector3(-23, 1.4, s * 9.5), 7, 3.6, 0.6, m)
			stang(Vector3(8, -0.8, s * 9), Vector3(16, -0.8, s * 9), 0.45, stål())
		loft([PackedVector3Array([Vector3(-18, 1.6, -0.4), Vector3(-18, 1.6, 0.4), Vector3(-26, 1.6, 0.4), Vector3(-26, 1.6, -0.4)]), PackedVector3Array([Vector3(-23, 9.5, -0.2), Vector3(-23, 9.5, 0.2), Vector3(-27, 9.5, 0.2), Vector3(-27, 9.5, -0.2)])], merke())
		loft([ell(7, 3, 0.3, 0.8), ell(4, 3.4, 2.4, 1.9), ell(-1, 3.4, 2.4, 1.8), ell(-6, 3, 0.5, 0.8)], stoff(Color("#22323b"), 0.06, 0.5), true)
		propell(Vector3(24.8, 0, 0), 8.5))

func _bomber() -> void:
	i_gruppe(Vector3(0, 9, 0), 0.62, func() -> void:
		var m := lakk(Color("#474a48"), 0.42)
		loft([ell(29, -0.4, 0.6, 0.6), ell(27, -0.3, 2.6, 2.5), ell(20, 0, 3.8, 3.5), ell(4, 0.2, 4, 3.6), ell(-14, 0.8, 3, 2.6), ell(-28, 1.8, 0.9, 0.8)], m, true)
		loft([ell(29.2, -0.4, 0.4, 0.4), ell(27.5, -0.3, 2.4, 2.3), ell(24, -0.1, 3.4, 3.2)], stoff(Color("#25343c"), 0.06, 0.5), true)
		for s in [-1.0, 1.0]:
			vinge(Vector3(5, 0.6, 0), Vector3(1.5, 2, s * 31), 14, 5, 1.6, m)
			vinge(Vector3(3, 1.45, s * 18), Vector3(2.5, 1.65, s * 23), 9, 7.4, 1.4, merke())
			vinge(Vector3(-24, 2, 0), Vector3(-25, 2.4, s * 11.5), 7.5, 4, 0.7, m)
			for z in [9.0, 17.5]:
				var x: float = 10.5 - z * 0.1
				loft([ell(x + 4, 0.8, 1.9, 1.9), ell(x, 0.8, 2.2, 2.2), ell(x - 9, 1.2, 0.8, 0.9)], stål(Color("#34363a")), true)
				i_gruppe(Vector3(x + 4.4, 0.8, s * z), 0, func() -> void: propell(Vector3.ZERO, 5.4))
				for n in her.get_children().slice(-2, -1): n.position.z = s * z
			loft([PackedVector3Array([Vector3(-22, 2, s * 9.6), Vector3(-22, 2, s * 9.6 + 0.6), Vector3(-29, 2, s * 9.6 + 0.6), Vector3(-29, 2, s * 9.6)]), PackedVector3Array([Vector3(-25, 9, s * 9.6), Vector3(-25, 9, s * 9.6 + 0.4), Vector3(-29.5, 9, s * 9.6 + 0.4), Vector3(-29.5, 9, s * 9.6)])], merke())
		kule(2.4, Vector3(-4, 4, 0), stoff(Color("#25343c"), 0.06, 0.5))
		loft([ell(19, 3, 0.3, 1), ell(16, 3.6, 2, 2), ell(11, 3.4, 0.8, 1.4)], stoff(Color("#25343c"), 0.06, 0.5), true))


## Jetfly med pilvinger: L er halve lengden, V er vingespennet, last er bomber under vingene
func jetfly(L: float, V: float, farge: Color, last: bool) -> void:
	i_gruppe(Vector3(0, 10, 0), 0.62, func() -> void:
		var m := lakk(farge, 0.42)
		var glass := stoff(Color("#1e2c35"), 0.05, 0.6)
		loft([ell(L + 3, -0.2, 0.3, 0.3), ell(L - 4, 0, 1.9, 1.8), ell(L * 0.45, 0.3, 3.3, 3.1), ell(-L * 0.3, 0.4, 3.9, 3.3), ell(-L * 0.8, 0.5, 2.9, 2.7), ell(-L, 0.5, 2.3, 2.2)], m, true)
		loft([ell(-L + 0.2, 0.5, 2.2, 2.1), ell(-L - 2, 0.5, 1.8, 1.7)], stål(Color("#1f2023")), true)
		loft([ell(-L - 1.9, 0.5, 1.3, 1.2), ell(-L - 2.3, 0.5, 1.1, 1)], stoff(Color("#ff9a3c"), 0.7, 0.0, 1.6), true)
		loft([ell(L * 0.62, 2.4, 0.3, 0.6), ell(L * 0.48, 3.6, 1.7, 1.7), ell(L * 0.22, 3.7, 1.8, 1.6), ell(0, 2.9, 0.4, 0.6)], glass, true)
		for s in [-1.0, 1.0]:
			boks(Vector3(9, 4, 2.4), Vector3(L * 0.12, -2, s * 3.9), m) # luftinntak
			boks(Vector3(0.5, 3.2, 1.9), Vector3(L * 0.12 + 4.7, -1.6, s * 3.9), stål(Color("#17181a")))
			vinge(Vector3(0, 0, s * 2), Vector3(-L * 0.52, 0.2, s * V), 17, 5.5, 1.1, m)
			vinge(Vector3(-L * 0.3, 0.35, s * V * 0.6), Vector3(-L * 0.41, 0.4, s * V * 0.8), 9.6, 7.4, 1.2, merke())
			vinge(Vector3(-L * 0.78, 0.8, 0), Vector3(-L * 1.05, 1, s * 10.5), 8, 3.4, 0.6, m)
			if last:
				for z in [8.5, 13.5]:
					stang(Vector3(-L * 0.12 - z * 0.45 - 5, -2.4, s * z), Vector3(-L * 0.12 - z * 0.45 + 6, -2.4, s * z), 1.25, stoff(Color("#5b5f45"), 0.6), 0.7)
			else: stang(Vector3(-L * 0.52 - 6, 0.2, s * V), Vector3(-L * 0.52 + 7, 0.2, s * V), 0.8, stoff(Color("#c9c8c0"), 0.5), 0.3)
		loft([PackedVector3Array([Vector3(-L * 0.55, 2.5, -0.5), Vector3(-L * 0.55, 2.5, 0.5), Vector3(-L * 0.98, 2.5, 0.5), Vector3(-L * 0.98, 2.5, -0.5)]), PackedVector3Array([Vector3(-L * 0.92, 12.5, -0.2), Vector3(-L * 0.92, 12.5, 0.2), Vector3(-L * 1.12, 12.5, 0.2), Vector3(-L * 1.12, 12.5, -0.2)])], merke()))

func _jet() -> void: jetfly(27, 21, Color("#686d70"), false)
func _strike() -> void: jetfly(29, 24, Color("#4a5140"), true)

func _rocket() -> void: ## lastebil med rakettrør
	skrått(func() -> void:
		var m := lakk()
		for x in [-17, -8, 15]: for z in [-8.5, 8.5]: hjul(Vector3(x, 4.8, z), 4.8, 3.4)
		boks(Vector3(46, 3.4, 13), Vector3(0, 6, 0), m)
		boks(Vector3(11, 11, 15), Vector3(15.5, 9, 0), m)
		boks(Vector3(0.5, 4.8, 12.5), Vector3(21.1, 13.6, 0), stoff(Color("#1d262b"), 0.1, 0.4))
		boks(Vector3(6, 4, 0.5), Vector3(16, 14, 7.5), stoff(Color("#1d262b"), 0.1, 0.4))
		boks(Vector3(11.3, 1.6, 15.3), Vector3(15.5, 11, 0), merke())
		søyle(6, 5, 5, Vector3(-9, 9, 0), stål())
		var d := Vector3(0.87, 0.5, 0)
		var opp := Vector3(-0.5, 0.87, 0)
		for rad in 3: for z in 5:
			var a := Vector3(-22, 11.5, (z - 2) * 3.5) + opp * (rad * 3.5)
			stang(a, a + d * 31, 1.6, stål(Color("#4b4e48")))
			stang(a + d * 30.6, a + d * 31.4, 1.15, stoff(Color("#121212"), 0.9))
		for k in [8.0, 23.0]: boks(Vector3(1.6, 11.5, 18.5), Vector3(-22, 11.5, 0) + d * k - opp * 2, m, Vector3(0, 0, 0.52)), SKRÅ, Vector3(-1, 0, 2))

func _coastal() -> void: ## betongstilling med to store sjømålsmissiler
	skrått(func() -> void:
		søyle(25, 24, 2.5, Vector3.ZERO, betong(), 8)
		sekker(Vector3(19, 2.5, -14), Vector3(19, 2.5, 14), 2)
		boks(Vector3(15, 9, 13), Vector3(-13, 2.5, -9), betong())
		boks(Vector3(16, 1.8, 14), Vector3(-13, 11.5, -9), merke())
		boks(Vector3(0.5, 2.2, 8), Vector3(-5.4, 7.5, -9), stoff(Color("#14181a"), 0.3))
		søyle(8, 7, 4, Vector3(2, 2.5, 3), stål())
		var d := Vector3(0.9, 0.44, 0)
		for z in [-2.0, 8.0]:
			boks(Vector3(4, 7, 3), Vector3(-2, 5, z), stål())
			stang(Vector3(-13, 7.5, z), Vector3(-13, 7.5, z) + d * 30, 1.3, stål())
			rakett(Vector3(-15, 11, z), d, 42)
		stang(Vector3(-15, 13, -11), Vector3(-15, 25, -11), 0.7, stål())
		boks(Vector3(1.2, 5, 9), Vector3(-15, 23, -11), stål(Color("#5b5f60")), Vector3(0, 0.5, 0.15)), SKRÅ, Vector3(0, 0, 2))

func _railgun() -> void: ## svær kanon på jernbanevogn
	i_gruppe(Vector3(-1, 0, 2), 0.6, func() -> void:
		var m := lakk()
		boks(Vector3(62, 0.8, 15), Vector3.ZERO, stoff(Color("#4e4a45"), 1.0))
		for k in 13: boks(Vector3(2, 0.7, 13), Vector3(-29 + k * 4.8, 0.8, 0), stoff(Color("#33261b"), 1.0))
		for z in [-4.5, 4.5]: boks(Vector3(62, 1, 0.8), Vector3(0, 1.5, z), stål(Color("#80858a")))
		for x in [-23, -17, -11, 11, 17, 23]: for z in [-5, 5]: rør(2.7, 2.7, 1.2, Vector3(x, 5.2, z), stål(Color("#2b2d2f")), Vector3(PI / 2, 0, 0))
		for x in [-17, 17]: boks(Vector3(19, 3, 9), Vector3(x, 6, 0), stål())
		boks(Vector3(53, 4, 11), Vector3(0, 9, 0), m)
		boks(Vector3(53.3, 1.3, 11.4), Vector3(0, 10.4, 0), merke())
		boks(Vector3(13, 9, 10), Vector3(-19, 13, 0), m)
		boks(Vector3(13.4, 1, 10.6), Vector3(-19, 22, 0), stål())
		for z in [-4.2, 4.2]: plate([Vector2(-9, 13), Vector2(-2, 23), Vector2(4, 23), Vector2(11, 13)], z - 0.7, z + 0.7, m)
		var d := Vector3(0.87, 0.49, 0)
		var a := Vector3(-8, 16, 0)
		stang(a, a + d * 17, 3.6, stål(Color("#3d4043")), 3.1)
		stang(a + d * 17, a + d * 45, 2.3, stål(Color("#4a4d50")), 1.7)
		stang(a + d * 43, a + d * 46, 2.3, stål())
		stang(a + d * 3 + Vector3(0, 4, 0), a + d * 20 + Vector3(0, 4, 0), 1.2, m))

func _pioneer() -> void: ## soldat som søker etter miner, og en som graver ned en
	i_gruppe(Vector3(0, 0, 4), 0, func() -> void:
		her.scale = Vector3.ONE * 1.6
		soldat(Vector3(-7, 0, -4), -0.5)
		i_gruppe(Vector3(5, 0, 2), -0.7, func() -> void:
			stang(Vector3(3, 15, 0), Vector3(13, 1.4, 0), 0.5, stål())
			rør(3.6, 3.6, 0.7, Vector3(14, 1, 0), stål(Color("#2c2f31")))
			rør(3.7, 3.7, 0.3, Vector3(14, 1.5, 0), merke()))
		soldat(Vector3(5, 0, 2), -0.7))
	i_gruppe(Vector3(-16, 0, 15), 0, func() -> void:
		rør(5, 5, 2.2, Vector3(0, 1.2, 0), lakk(Color("#4b4d38"), 0.5))
		rør(2, 2, 1, Vector3(0, 2.8, 0), merke()))

func _minelayer() -> void: ## lavt skip med miner på skinner akterut
	til_sjøs(func() -> void:
		skrog(52, 8, 6, grå(), stoff(Color("#494b4d"), 0.9), 0.9)
		bro(Vector3(7, 6, 0), Vector3(12, 6, 9))
		bro(Vector3(8, 12, 0), Vector3(7, 4, 7))
		skorstein(Vector3(-1, 6, 0), 2.3, 9)
		mast(Vector3(5, 16, 0), 12)
		skipstårn(Vector3(18, 7, 0), 2.4, 1, 6)
		for z in [-4.2, 4.2]:
			stang(Vector3(-25, 6.8, z), Vector3(-5, 6.8, z), 0.4, stål(Color("#80858a")))
			for k in 4: kule(2.3, Vector3(-22.5 + k * 5, 9, z), stål(Color("#26282a")))
		flagg(Vector3(-25.5, 6, 0), 10, 6))

func _mine() -> void: ## tre miner halvt nede i jorda, og et flagg
	for v: Vector3 in [Vector3(-13, 0, 6), Vector3(12, 0, 11), Vector3(3, 0, -10)]:
		i_gruppe(v, 0, func() -> void:
			søyle(10.5, 8, 1.6, Vector3.ZERO, stoff(Color("#453826"), 1.0), 11)
			rør(6.6, 6.6, 3.4, Vector3(0, 2.6, 0), lakk(Color("#4b4d38"), 0.5))
			rør(2.6, 2.6, 1.6, Vector3(0, 5, 0), merke()))
	stang(Vector3(-3, 0, 0), Vector3(-3, 25, 0), 0.8, tre())
	plate([Vector2(-3, 14), Vector2(-3, 25), Vector2(13, 19.5)], -0.4, 0.4, merke())

func _seamine() -> void: ## hornmine som flyter halvt under vann
	for v: Array in [[Vector3(-9, 0, 4), 9.5], [Vector3(13, 0, -6), 7.0]]:
		i_gruppe(v[0], 0.4, func() -> void:
			var r: float = v[1]
			kule(r, Vector3(0, r * 0.35, 0), stål(Color("#2b2e30")))
			rør(r * 1.02, r * 1.02, r * 0.22, Vector3(0, r * 0.5, 0), merke())
			for h: Vector3 in [Vector3(0, 1, 0), Vector3(0.75, 0.66, 0), Vector3(-0.75, 0.66, 0), Vector3(0, 0.66, 0.75), Vector3(0, 0.66, -0.75), Vector3(0.9, 0.1, 0.45), Vector3(-0.9, 0.1, 0.45)]:
				var p := Vector3(0, r * 0.35, 0) + h.normalized() * r
				stang(p, p + h.normalized() * r * 0.36, r * 0.13, stål(Color("#8a8d8f"))))

func _silo() -> void: ## åpen silo i betong med missilet på vei ut
	skrått(func() -> void:
		søyle(26, 25, 2.5, Vector3.ZERO, betong(), 8)
		søyle(13, 12.5, 3, Vector3(2, 2.5, 0), stål(Color("#4b4f52")), 24)
		søyle(10, 10, 0.4, Vector3(2, 5.4, 0), stoff(Color("#0c0d0e"), 1.0), 24)
		for s in [-1.0, 1.0]: boks(Vector3(20, 2.4, 9), Vector3(2, 4.6, s * 17.5), stål(Color("#5e6265")), Vector3(s * 0.5, 0, 0))
		søyle(5, 5, 21, Vector3(2, 3, 0), stoff(Color("#c4c4bb"), 0.45, 0.2), 20)
		søyle(5.1, 5.1, 2.4, Vector3(2, 17, 0), merke(), 20)
		søyle(5, 2.6, 7, Vector3(2, 24, 0), stoff(Color("#c4c4bb"), 0.45, 0.2), 20)
		søyle(2.6, 0.3, 5, Vector3(2, 31, 0), stoff(Color("#25282a"), 0.5), 20)
		boks(Vector3(9, 7, 10), Vector3(-19, 2.5, 0), betong())
		boks(Vector3(9.6, 1.5, 10.6), Vector3(-19, 9.5, 0), merke())
		stang(Vector3(-20, 10, 3), Vector3(-20, 21, 3), 0.5, stål()), SKRÅ, Vector3(0, 0, 3))

func _abm() -> void: ## loddrette rakettrør og en stor radarflate
	skrått(func() -> void:
		søyle(25, 24, 2.5, Vector3.ZERO, betong(), 8)
		boks(Vector3(17, 11, 17), Vector3(9, 2.5, 2), lakk())
		boks(Vector3(17.4, 1.6, 17.4), Vector3(9, 9.5, 2), merke())
		for x in 3: for z in 3:
			søyle(2.2, 2.2, 4, Vector3(4 + x * 5, 13.5, -3 + z * 5), stål(Color("#3a3d3f")), 12)
			søyle(1.5, 0.2, 3.4, Vector3(4 + x * 5, 17.2, -3 + z * 5), stoff(Color("#c4c4bb"), 0.5), 12)
		boks(Vector3(9, 8, 12), Vector3(-13, 2.5, 0), betong())
		boks(Vector3(2.4, 19, 17), Vector3(-12, 10, 0), stål(Color("#565b5e")), Vector3(0, 0, 0.3))
		boks(Vector3(0.6, 16, 14), Vector3(-10.9, 11.6, 0), stoff(Color("#23282b"), 0.5), Vector3(0, 0, 0.3)), SKRÅ, Vector3(0, 0, 2))

func _satellite() -> void:
	i_gruppe(Vector3(0, 17, 0), 0.5, func() -> void:
		her.rotation.z = 0.25
		var gull := stoff(Color("#9a7a35"), 0.35, 0.8)
		boks(Vector3(11, 13, 11), Vector3(0, -6.5, 0), gull)
		boks(Vector3(11.4, 2, 11.4), Vector3(0, 0, 0), merke())
		for s in [-1.0, 1.0]:
			stang(Vector3(0, 0, s * 5), Vector3(0, 0, s * 10), 0.7, stål())
			boks(Vector3(12, 0.6, 20), Vector3(0, -0.3, s * 20), stoff(Color("#1b2b4a"), 0.25, 0.5))
			for k in 5: boks(Vector3(12.3, 0.8, 0.4), Vector3(0, -0.4, s * (10.2 + k * 4.9)), stål(Color("#9a9da0")))
		loft([ellv(7, 0.8, 0.8), ellv(9, 4.5, 4.5), ellv(11.5, 7, 7)], stoff(Color("#d5d5cf"), 0.5), true)
		stang(Vector3(0, 7, 0), Vector3(0, 16, 0), 0.4, stål()))

func _uran() -> void: ## steinbrudd med gulgrønn malm og tønner
	var berg := stoff(Color("#45423f"), 0.95)
	var malm := stoff(Color("#8fa82e"), 0.6, 0.0, 0.35)
	for q: Array in [[-12, -9, 14], [9, -12, 15], [-1, -16, 12]]: stein_haug(Vector3(q[0], 0, q[1]), q[2], berg)
	for q: Array in [[-17, 8, 5], [4, 2, 6], [-5, 7, 4.5], [20, -2, 5], [-4, -3, 5]]: stein_haug(Vector3(q[0], 0, q[1]), q[2], malm)
	for q: Array in [[12, 11], [18, 9], [15, 15]]:
		søyle(3, 3, 7.5, Vector3(q[0], 0, q[1]), stoff(Color("#b59a1e"), 0.5, 0.2))
		søyle(3.1, 3.1, 1.4, Vector3(q[0], 3, q[1]), stoff(Color("#161616"), 0.7))

func _nsub() -> void: ## bredt, rundt skrog med tårn og missilluker
	til_sjøs(func() -> void:
		var m := lakk(Color("#23282c"), 0.3)
		skrog(64, 6.2, 3.4, m, stoff(Color("#1d2022"), 0.9), 0.3)
		loft([_t(10, 3.2, 6.5, 2.4), _t(10, 9, 6, 2.2), _t(10, 14, 5.2, 1.9)], m, true)
		loft([_t(10, 11.2, 5.7, 2.15), _t(10, 13, 5.4, 2.05)], merke(), true)
		boks(Vector3(4, 0.7, 15), Vector3(11, 10, 0), m)
		for k in 5: for z in [-2.0, 2.0]: søyle(1.5, 1.5, 0.7, Vector3(-1 - k * 4, 3.6, z), stål(Color("#5d6265")), 12)
		stang(Vector3(9, 13, 0), Vector3(9, 21, 0), 0.5, stål())
		vinge(Vector3(-27, 3, 0), Vector3(-30, 12, 0), 6, 4, 0.9, m))

func _torpedo() -> void:
	i_gruppe(Vector3(0, 10, 0), 0.62, func() -> void:
		var m := lakk(Color("#3f4a52"), 0.45)
		var glass := stoff(Color("#25343c"), 0.06, 0.5)
		loft([ell(23, 0, 3.2, 3.2), ell(20, 0, 4.4, 4.2), ell(8, 0, 4.8, 4.2), ell(-5, 0.4, 4.1, 3.4), ell(-19, 1.2, 2, 1.6), ell(-28, 1.8, 0.8, 0.5)], m, true)
		loft([ell(19.9, 0, 4.5, 4.3), ell(17, 0, 4.65, 4.4)], merke(), true)
		for s in [-1.0, 1.0]:
			vinge(Vector3(5, -0.6, 0), Vector3(3, 1.4, s * 31), 15, 7.5, 1.6, m)
			vinge(Vector3(3.9, 0.45, s * 17), Vector3(3.5, 0.75, s * 23), 11.4, 9.8, 1.5, merke())
			vinge(Vector3(-24, 2, 0), Vector3(-25, 2.2, s * 11.5), 8, 4.5, 0.7, m)
		loft([PackedVector3Array([Vector3(-18, 2, -0.5), Vector3(-18, 2, 0.5), Vector3(-28, 2, 0.5), Vector3(-28, 2, -0.5)]), PackedVector3Array([Vector3(-24, 11.5, -0.2), Vector3(-24, 11.5, 0.2), Vector3(-29, 11.5, 0.2), Vector3(-29, 11.5, -0.2)])], merke())
		loft([ell(11, 4, 0.3, 0.8), ell(8, 4.6, 2.6, 2.2), ell(-6, 4.6, 2.5, 2), ell(-10, 4, 0.5, 0.8)], glass, true)
		for x in [6.0, 2.0, -2.0, -6.0]: rør(2.75, 2.75, 0.5, Vector3(x, 4.5, 0), m, Vector3(0, 0, PI / 2))
		kule(2, Vector3(-11.5, 4.6, 0), glass)
		loft([ell(19, -7, 0.5, 0.5), ell(17.5, -7, 1.9, 1.9), ell(-9, -7, 1.9, 1.9), ell(-14, -7, 0.6, 0.6)], stål(Color("#8f9294")), true)
		loft([ell(19.4, -7, 0.4, 0.4), ell(17.6, -7, 1.95, 1.95), ell(14.5, -7, 2, 2)], merke(), true)
		propell(Vector3(24.2, 0, 0), 9))

func _recon() -> void:
	i_gruppe(Vector3(0, 9, 0), 0.62, func() -> void:
		var m := lakk(Color("#6b7073"), 0.36)
		var glass := stoff(Color("#25343c"), 0.06, 0.5)
		loft([ell(31, -0.3, 0.8, 0.8), ell(28.5, 0, 2.8, 2.7), ell(21, 0.2, 3.9, 3.7), ell(-6, 0.4, 3.9, 3.6), ell(-22, 1.6, 2.1, 1.8), ell(-32, 2.6, 0.8, 0.6)], m, true)
		loft([ell(28, 1.6, 0.3, 1.4), ell(25.5, 2.8, 1.2, 2.3), ell(21, 3.4, 0.6, 1.6)], glass, true)
		for s in [-1.0, 1.0]:
			vinge(Vector3(6, 2.2, 0), Vector3(4.5, 3, s * 35), 11, 4.5, 1.4, m)
			vinge(Vector3(5, 3, s * 27), Vector3(4.8, 3.1, s * 31.5), 6.6, 5.6, 1, merke())
			vinge(Vector3(-27, 2.8, 0), Vector3(-28, 3.2, s * 12.5), 7.5, 4, 0.7, m)
			for z in [10.0, 20.0]:
				var x: float = 9.5 - z * 0.05
				i_gruppe(Vector3(0, 0, s * z), 0, func() -> void:
					loft([ell(x + 4, 1.9, 1.5, 1.5), ell(x, 1.9, 1.8, 1.8), ell(x - 9, 2.2, 0.6, 0.7)], stål(Color("#3a3d41")), true)
					propell(Vector3(x + 4.4, 1.9, 0), 4.6))
			loft([PackedVector3Array([Vector3(-25, 3, s * 10.5), Vector3(-25, 3, s * 10.5 + 0.6), Vector3(-32, 3, s * 10.5 + 0.6), Vector3(-32, 3, s * 10.5)]), PackedVector3Array([Vector3(-28, 9.5, s * 10.5), Vector3(-28, 9.5, s * 10.5 + 0.4), Vector3(-32.5, 9.5, s * 10.5 + 0.4), Vector3(-32.5, 9.5, s * 10.5)])], merke())
		for z in [-1.8, 1.8]: stang(Vector3(-6, 3, z), Vector3(-7, 10, z * 0.5), 0.6, m)
		rør(11, 11, 1.5, Vector3(-7, 10.8, 0), stoff(Color("#2b2f33"), 0.5)) # radarkuppel
		rør(11, 8.5, 0.8, Vector3(-7, 11.9, 0), stoff(Color("#3b4045"), 0.5))
		boks(Vector3(21, 0.5, 3), Vector3(-7, 12.2, 0), merke()))

# ---------- Sjø ----------
func skrog(L: float, B: float, H: float, m: Material, dekk: Material, hekk := 0.75) -> void:
	var r: Array = []
	var d: Array = []
	var skum := PackedVector3Array()
	var skum2 := PackedVector3Array()
	for k in 17:
		var t := k / 8.0 - 1
		var b := B * (1 - pow(maxf(0, (t - 0.15) / 0.85), 2.1) * 0.985) * lerpf(hekk, 1, smoothstep(-1, -0.5, t))
		var h := H * (1 + 0.42 * pow(maxf(0, t), 2))
		var x := t * L / 2
		var fram := maxf(0, t) * maxf(0, t) * L * 0.045
		r.append(PackedVector3Array([Vector3(x + fram, h, -b), Vector3(x + fram, h, b), Vector3(x, 0, b * 0.8), Vector3(x, 0, -b * 0.8)]))
		d.append(PackedVector3Array([Vector3(x + fram * 0.9, h + 0.25, -b * 0.93), Vector3(x + fram * 0.9, h + 0.25, b * 0.93), Vector3(x + fram, h - 0.5, b * 0.93), Vector3(x + fram, h - 0.5, -b * 0.93)]))
		var u := b * 0.8 + 1.1 + (1 - t) * 1.3
		skum.append(Vector3(x + (1.5 if k == 16 else 0.0), 0.05, u))
		skum2.append(Vector3(x + (1.5 if k == 16 else 0.0), 0.05, -u))
	loft(r, m)
	loft(d, dekk)
	for k in 7: # kjølvann
		var a := k / 6.0
		skum.insert(0, Vector3(-L / 2 - k * 2.4, 0.05, (B * 0.8 * hekk + 3.7) * (1 - a * 0.75)))
		skum2.insert(0, Vector3(-L / 2 - k * 2.4, 0.05, -(B * 0.8 * hekk + 3.7) * (1 - a * 0.75)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in skum.size() - 1:
		for v: Array in [[skum[k], 0.0], [skum[k + 1], 0.0], [skum2[k + 1], 1.0], [skum[k], 0.0], [skum2[k + 1], 1.0], [skum2[k], 1.0]]:
			st.set_uv(Vector2(v[0].x / L, v[1]))
			st.set_normal(Vector3.UP)
			st.add_vertex(v[0])
	var sm := ShaderMaterial.new()
	sm.shader = load("res://skum.gdshader")
	sm.set_shader_parameter("stoy", støy())
	var n := del(st.commit(), Vector3.ZERO, sm)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.set_meta("flat", true)

func grå() -> StandardMaterial3D: return lakk(Color("#4f565e"), 0.42)
func dekk_tre() -> StandardMaterial3D: return stoff(Color("#5d4f3c"), 0.9)

func skipstårn(p: Vector3, r: float, n: int, L: float, vri := 0.0, kr := 0.6) -> void:
	i_gruppe(p, vri, func() -> void:
		søyle(r * 0.9, r * 0.9, r * 0.35, Vector3.ZERO, stål())
		plate([Vector2(-r * 1.1, r * 0.3), Vector2(-r * 1.1, r * 1.15), Vector2(r * 0.5, r * 1.15), Vector2(r * 1.2, r * 0.75), Vector2(r * 1.2, r * 0.3)], -r * 0.85, r * 0.85, grå())
		for k in n:
			var z := (k - (n - 1) / 2.0) * r * 0.55
			stang(Vector3(r, r * 0.8, z), Vector3(r + L, r * 0.8 + L * 0.14, z), kr, stål()))

func mast(p: Vector3, h: float) -> void:
	stang(p, p + Vector3(0, h, 0), 0.55, stål(), 0.25)
	stang(p + Vector3(0, h * 0.62, -3.4), p + Vector3(0, h * 0.62, 3.4), 0.3, stål())
	stang(p + Vector3(0, h * 0.82, -2.2), p + Vector3(0, h * 0.82, 2.2), 0.3, stål())

func skorstein(p: Vector3, r: float, h: float) -> void:
	i_gruppe(p, 0, func() -> void:
		loft([_o(0, r * 1.35, r), _o(h * 0.6, r * 1.25, r * 0.92)], grå(), true)
		loft([_o(h * 0.6, r * 1.27, r * 0.94), _o(h * 0.84, r * 1.23, r * 0.9)], merke(), true)
		loft([_o(h * 0.84, r * 1.23, r * 0.9), _o(h, r * 1.2, r * 0.88)], stoff(Color("#141416"), 0.9), true))
func _o(y: float, rx: float, rz: float) -> PackedVector3Array: return ellv(y, rx, rz)

func bro(p: Vector3, s: Vector3) -> void:
	boks(s, p, grå())
	boks(Vector3(s.x + 0.4, 1.3, s.z + 0.4), p + Vector3(0, s.y * 0.62, 0), stoff(Color("#141b20"), 0.12, 0.4))

func til_sjøs(f: Callable) -> void:
	i_gruppe(Vector3(2.5, 0, 1), SKRÅ + 0.05, func() -> void:
		her.scale = Vector3.ONE * 0.9
		f.call())

func _patrol() -> void:
	til_sjøs(func() -> void:
		skrog(42, 6, 5, grå(), stoff(Color("#494b4d"), 0.9))
		bro(Vector3(-2, 5, 0), Vector3(12, 5.5, 7.5))
		bro(Vector3(-1, 10.5, 0), Vector3(7, 3.4, 5.5))
		mast(Vector3(-4, 13, 0), 13)
		skipstårn(Vector3(11.5, 6, 0), 2.6, 1, 7)
		skipstårn(Vector3(-13.5, 5.2, 0), 2.2, 2, 5, PI, 0.4)
		flagg(Vector3(-20, 5, 0), 10, 6))

func _transport() -> void:
	til_sjøs(func() -> void:
		skrog(58, 9.5, 8.5, lakk(Color("#4a4740"), 0.42), dekk_tre(), 0.85)
		for x in [-3, 7.5, 18]:
			boks(Vector3(7.5, 1.8, 10), Vector3(x, 8.8, 0), stoff(Color("#5f5b4a"), 0.95))
		for x in [2.3, 13]:
			stang(Vector3(x, 8, 0), Vector3(x, 27, 0), 0.8, stål())
			for d in [-9, 9]: stang(Vector3(x, 11, 0), Vector3(x + d * 0.8, 23, d * 0.35), 0.4, stål())
		bro(Vector3(-15.5, 8.6, 0), Vector3(11, 7, 14))
		bro(Vector3(-14.5, 15.6, 0), Vector3(7, 4, 11))
		skorstein(Vector3(-17.5, 15.6, 0), 2.7, 9)
		for z in [-7, 7]: kule(1.6, Vector3(-9, 10.5, z), stoff(Color("#b5b0a2"), 0.8), Vector3(2, 0.8, 0.8))
		flagg(Vector3(-28, 8.5, 0), 11, 7))

func _destroyer() -> void:
	til_sjøs(func() -> void:
		skrog(62, 6.2, 5.5, grå(), stoff(Color("#45484b"), 0.9))
		skipstårn(Vector3(19, 6.6, 0), 3, 1, 8)
		skipstårn(Vector3(13, 8, 0), 3, 1, 8)
		boks(Vector3(6, 2.4, 6), Vector3(13, 5.6, 0), grå())
		bro(Vector3(6, 5.5, 0), Vector3(8, 7.5, 8))
		bro(Vector3(6, 13, 0), Vector3(5, 3.2, 6.5))
		mast(Vector3(2.5, 12, 0), 17)
		skorstein(Vector3(-2, 5.5, 0), 2.4, 10)
		skorstein(Vector3(-9.5, 5.5, 0), 2.4, 9)
		for z in [-1.2, 0.0, 1.2]: stang(Vector3(-17.5, 7.2, z - 0.5), Vector3(-12.5, 7.2, z + 0.5), 0.6, stål())
		skipstårn(Vector3(-21, 6, 0), 3, 1, 7, PI)
		flagg(Vector3(-30, 5.5, 0), 10, 6))

func _sub() -> void:
	til_sjøs(func() -> void:
		var m := lakk(Color("#33393e"), 0.36)
		skrog(56, 4.6, 2.4, m, stoff(Color("#2a2d2f"), 0.9), 0.35)
		loft([_t(-1, 2.4, 6.5, 2.6), _t(-1, 7, 6, 2.4), _t(-1, 11.5, 5.4, 2.2)], m, true)
		loft([_t(-1, 9.2, 5.8, 2.45), _t(-1, 11, 5.6, 2.35)], merke(), true)
		stang(Vector3(-2, 11, 0), Vector3(-2, 21, 0), 0.6, stål())
		stang(Vector3(0.6, 11, 0), Vector3(0.6, 17.5, 0), 0.45, stål())
		stang(Vector3(9, 4.2, 0), Vector3(16, 4.8, 0), 0.6, stål())
		boks(Vector3(3, 2, 2), Vector3(9, 2.4, 0), stål())
		stang(Vector3(27, 3.5, 0), Vector3(3, 11.5, 0), 0.14, stål())
		stang(Vector3(-26, 2.6, 0), Vector3(-5, 11.5, 0), 0.14, stål()))
func _t(x: float, y: float, rx: float, rz: float) -> PackedVector3Array:
	var r := PackedVector3Array()
	for i in 18: r.append(Vector3(x + cos(TAU * i / 18) * rx, y, sin(TAU * i / 18) * rz))
	return r

func _carrier() -> void:
	til_sjøs(func() -> void:
		skrog(62, 8.4, 8, grå(), stoff(Color("#3b3d40"), 0.95), 0.9)
		loft([PackedVector3Array([Vector3(-33, 9.8, -11), Vector3(24, 9.8, -11), Vector3(33, 9.8, -6), Vector3(33, 9.8, 6), Vector3(24, 9.8, 10.5), Vector3(-33, 9.8, 10.5)]), PackedVector3Array([Vector3(-33, 11.4, -11), Vector3(24, 11.4, -11), Vector3(33, 11.4, -6), Vector3(33, 11.4, 6), Vector3(24, 11.4, 10.5), Vector3(-33, 11.4, 10.5)])], stoff(Color("#44443f"), 0.95))
		for k in 8: boks(Vector3(4, 0.15, 0.7), Vector3(-28 + k * 7.6, 11.4, 2), stoff(Color("#bdbab0"), 0.9))
		boks(Vector3(4, 0.15, 19), Vector3(-29.5, 11.4, 0), merke())
		bro(Vector3(3, 11.4, -8), Vector3(12, 6.5, 4.6))
		bro(Vector3(4, 17.9, -8), Vector3(6, 3.5, 3.8))
		skorstein(Vector3(-2, 17.5, -8), 1.6, 6)
		mast(Vector3(5, 21, -8), 13)
		for q: Array in [[-20.0, 5.0], [-12.0, 6.0], [-21.0, -4.0], [14.0, 5.5]]:
			i_gruppe(Vector3(q[0], 12.6, q[1]), 0.5, func() -> void:
				loft([ell(3.6, 0, 0.8, 0.8, 8), ell(-3.8, 0.3, 0.2, 0.2, 8)], lakk(), true)
				for s in [-1, 1]: vinge(Vector3(1, 0, 0), Vector3(0.6, 0.2, s * 4.2), 2.2, 1.2, 0.25, lakk())
				boks(Vector3(1, 1.6, 0.2), Vector3(-3.4, 0, 0), merke()))
		flagg(Vector3(-32, 11, 8), 9, 6))

func _cruiser() -> void: ## moderne skrog med rutekastere, skrå rakettramper og stor radar
	til_sjøs(func() -> void:
		var mørk := stoff(Color("#1b1e21"), 0.8)
		skrog(67, 8, 7, grå(), stoff(Color("#3d4043"), 0.92))
		skipstårn(Vector3(24, 8.4, 0), 2.9, 1, 9)
		boks(Vector3(9, 1.6, 9), Vector3(15.5, 7.2, 0), grå()) # luker for utskyting rett opp
		for x in 3: for z in 3: boks(Vector3(2.1, 0.3, 2.1), Vector3(12.8 + x * 2.7, 8.8, -2.7 + z * 2.7), mørk)
		bro(Vector3(4.5, 7, 0), Vector3(12, 7, 12))
		bro(Vector3(4, 14, 0), Vector3(8, 5.5, 9))
		for z in [-4.6, 4.6]: boks(Vector3(4.4, 3.6, 0.4), Vector3(4, 15, z), stoff(Color("#8b9196"), 0.5)) # faste radarflater
		plate([Vector2(-2.4, 0), Vector2(-0.9, 13), Vector2(0.9, 13), Vector2(2.4, 0)], -1.4, 1.4, grå())
		mast(Vector3(2.5, 19, 0), 16)
		boks(Vector3(1, 3.6, 9), Vector3(2.5, 27, 0), stål(), Vector3(0, 0.5, 0.12))
		skorstein(Vector3(-5.5, 7, 0), 3, 11)
		for z in [-1, 1]: # to ramper med store missiler på hver side
			for x in [-10.5, -17.5]:
				i_gruppe(Vector3(x, 7.4, z * 4.4), 0, func() -> void:
					stang(Vector3(-1, 0, 0), Vector3(2.6, 4.6, 0), 0.9, stål())
					rakett(Vector3(-4.5, 1.8, 0), Vector3(0.84, 0.54, 0), 15))
		boks(Vector3(7, 4.5, 8), Vector3(-24, 7, 0), grå())
		skipstårn(Vector3(-24, 11.5, 0), 1.9, 2, 4, PI, 0.4)
		flagg(Vector3(-33, 7, 0), 12, 8))

func _battleship() -> void:
	til_sjøs(func() -> void:
		skrog(65, 9, 7.5, grå(), dekk_tre())
		skipstårn(Vector3(20, 8.6, 0), 4.4, 3, 11, 0.12, 0.85)
		søyle(4.6, 4.6, 3.2, Vector3(10.5, 7.5, 0), grå())
		skipstårn(Vector3(10.5, 10.8, 0), 4.4, 3, 11, 0.12, 0.85)
		boks(Vector3(23, 4, 12), Vector3(-6, 7.5, 0), grå())
		bro(Vector3(2, 11.5, 0), Vector3(6.5, 7, 9))
		bro(Vector3(1.6, 18.5, 0), Vector3(5, 5, 6.5))
		søyle(2.2, 1.8, 4, Vector3(1.4, 23.5, 0), stål())
		mast(Vector3(-0.6, 23, 0), 14)
		skorstein(Vector3(-5.5, 11.5, 0), 3, 10)
		skorstein(Vector3(-13, 11.5, 0), 2.6, 8.5)
		for z in [-7, 7]: for x in [-12, -5, 1]: skipstårn(Vector3(x, 8, z), 1.7, 2, 3.6, -PI / 2 * signf(z) * 0.7, 0.35)
		skipstårn(Vector3(-22, 7.8, 0), 4.4, 3, 11, PI - 0.1, 0.85)
		flagg(Vector3(-32, 7.5, 0), 12, 8))


# ---------- Byer og bygninger ----------
func by(n: int) -> void:
	var vegger := ["#8a8172", "#776a58", "#9a917f", "#6a5a4c", "#7f7f7c"].map(func(c: String) -> Material: return stoff(Color(c), 0.95))
	var tak := [stoff(Color("#3a3c41"), 0.8), stoff(Color("#54382b"), 0.9), stoff(Color("#463f38"), 0.9), stoff(Color("#5a3d2f").lerp(lag_farge, 0.5), 0.85), stoff(Color("#46362c").lerp(lag_farge, 0.45), 0.85)]
	var R: float = [17, 24, 29, 29, 29][n - 1]
	søyle(R + 3, R + 3, 0.3, Vector3.ZERO, stoff(Color("#4d473a"), 1.0), 30)
	var her_er: Array[Vector3] = [Vector3(0, 7.5, 0)] # x, radius, z
	var antall: int = [15, 30, 46, 58, 66][n - 1]
	for forsøk in 900:
		if antall <= 0: break
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * R
		var p := Vector3(cos(a) * d, 0, sin(a) * d * 1.05)
		var midt := 1 - d / R
		var r := rng.randf_range(3.2, 4.4)
		if her_er.any(func(q: Vector3) -> bool: return Vector2(q.x - p.x, q.z - p.z).length() < q.y + r * 0.86): continue
		her_er.append(Vector3(p.x, r, p.z))
		antall -= 1
		var h: float = rng.randf_range(4.5, 7) + midt * [2, 6, 12, 19, 26][n - 1]
		hus(p, Vector3(rng.randf_range(6, 8.5), h, rng.randf_range(5, 6.6)), 0.25 + (PI / 2 if rng.randf() < 0.4 else 0.0) + rng.randf_range(-0.08, 0.08), vegger[rng.randi() % 5], tak[rng.randi() % 5])
	i_gruppe(Vector3.ZERO, 0.25, func() -> void: # kirke eller rådhus i midten
		var s := stoff(Color("#8f897c"), 0.95)
		var hh: float = [9, 12, 15, 17, 19][n - 1]
		hus(Vector3(2, 0, 0), Vector3(12, hh, 7), 0, s, tak[0], 6)
		boks(Vector3(6, hh * 1.7, 6), Vector3(-6, 0, 0), s)
		søyle(4.4, 0.1, hh * 1.05, Vector3(-6, hh * 1.7, 0), tak[0], 4)
		her.get_child(-1).rotation.y = PI / 4
		boks(Vector3(1.6, 2.4, 0.4), Vector3(-6, hh * 1.3, 3), lys())
		flagg(Vector3(7, hh + 3, 0), 15 + n * 2, 11 + n))
	if n > 1:
		for k in n - 1:
			var p := Vector3([R * 0.72, -R * 0.7, R * 0.9, -R * 0.92][k], 0, [-R * 0.55, -R * 0.62, -R * 0.2, -R * 0.15][k])
			søyle(1.6, 1.1, 27, p, stoff(Color("#5b3f33"), 0.95), 12)
			søyle(1.3, 1.3, 1.4, p + Vector3(0, 25.5, 0), stoff(Color("#1a1716"), 0.95), 12)

func _by1() -> void: by(1)
func _by2() -> void: by(2)
func _by3() -> void: by(3)
func _by4() -> void: by(4)
func _by5() -> void: by(5)

func mur(n: int) -> void: ## bare den fremre halvdelen, siden den tegnes oppå byen
	var R := 28.0
	var h: float = [4, 6.5, 9][n - 1]
	var hj := []
	for k in 7: hj.append(Vector3(cos(PI * (k / 6.0) * 1.0) * R, 0, sin(PI * (k / 6.0)) * R * 0.98 + 1))
	for k in 6:
		var a: Vector3 = hj[k]
		var c: Vector3 = hj[k + 1]
		i_gruppe((a + c) / 2, -atan2(c.z - a.z, c.x - a.x), func() -> void:
			var L := a.distance_to(c) + 0.6
			boks(Vector3(L, h, 2.6), Vector3.ZERO, stein() if n < 3 else betong())
			for i in int(L / 3.4): boks(Vector3(1.7, 1.4, 2.7), Vector3(-L / 2 + 1.7 + i * 3.4, h, 0), stein()))
	if n > 1:
		for k in 7:
			søyle(3.4, 3, h + 3, hj[k], stein(), 10)
			søyle(3.5, 3.5, 1.2, hj[k] + Vector3(0, h + 3, 0), betong(), 10)
	if n > 2:
		for k in [1, 3, 5]:
			var d: Vector3 = (hj[k] as Vector3).normalized()
			søyle(2.4, 2, 2, hj[k] + Vector3(0, h + 4, 0), stål())
			stang(hj[k] + Vector3(0, h + 5.4, 0), hj[k] + Vector3(0, h + 6.6, 0) + d * 8, 0.7, stål())

func _mur1() -> void: mur(1)
func _mur2() -> void: mur(2)
func _mur3() -> void: mur(3)

func _wall() -> void:
	i_gruppe(Vector3(0, 0, -4), 0.35, func() -> void:
		boks(Vector3(46, 13, 5), Vector3.ZERO, stein())
		for k in 9: boks(Vector3(2.8, 3, 5.2), Vector3(-21 + k * 5.3, 13, 0), stein())
		for x in [-20, 20]:
			søyle(7.5, 6.6, 20, Vector3(x, 0, 0), stein(), 14)
			søyle(7.6, 7.6, 2, Vector3(x, 20, 0), betong(), 14)
			for k in 8: boks(Vector3(2.6, 2.6, 1.6), Vector3(x + sin(k * TAU / 8) * 6.6, 22, cos(k * TAU / 8) * 6.6), stein(), Vector3(0, k * TAU / 8, 0))
		boks(Vector3(9, 9, 0.6), Vector3(0, 0, 2.6), tre())
		flagg(Vector3(20, 22, 0), 14, 10))

func _bags() -> void:
	var R := 25.0
	for k in 5:
		var a := PI * (0.08 + k * 0.168)
		var b := PI * (0.08 + (k + 1) * 0.168)
		sekker(Vector3(cos(a) * R, 0, sin(a) * R * 0.95 + 1), Vector3(cos(b) * R, 0, sin(b) * R * 0.95 + 1), 3)

func _barracks() -> void:
	boks(Vector3(58, 0.4, 56), Vector3.ZERO, stoff(Color("#4f4838"), 1.0), Vector3(0, 0.3, 0))
	i_gruppe(Vector3.ZERO, 0.3, func() -> void:
		var t := lakk(Color("#3f4238"), 0.3)
		for z in [-17, -2]: hus(Vector3(-5, 0, z), Vector3(38, 8, 11), 0, stoff(Color("#7a6d56"), 0.95), t, 6)
		boks(Vector3(9, 14, 9), Vector3(21, 0, -12), stein())
		boks(Vector3(11, 1.5, 11), Vector3(21, 14, -12), betong())
		flagg(Vector3(21, 15, -12), 20, 13)
		for k in 3: hjul(Vector3(-12 + k * 9, 3, 23), 3, 2)
		boks(Vector3(24, 3, 7), Vector3(-3, 4, 19), lakk())
		boks(Vector3(14, 6, 7), Vector3(-7, 7, 19), stoff(Color("#5d5842"), 1.0))
		boks(Vector3(6, 5, 7), Vector3(6, 7, 19), lakk())
		sekker(Vector3(16, 0, 16), Vector3(26, 0, 16)))

func _industry() -> void:
	i_gruppe(Vector3(0, 0, 0), 0.3, func() -> void:
		boks(Vector3(56, 0.4, 50), Vector3.ZERO, stoff(Color("#3f3c37"), 1.0))
		var mur_ := stoff(Color("#5f4336"), 0.95)
		boks(Vector3(40, 12, 24), Vector3(-5, 0, 2), mur_)
		for k in 4: # sagtak
			plate([Vector2(-15 + k * 10 - 10, 12), Vector2(-15 + k * 10 - 10, 18), Vector2(-15 + k * 10, 12)], -10, 14, lakk(Color("#3d4044"), 0.35))
		for k in 7: boks(Vector3(3.2, 5, 0.5), Vector3(-22 + k * 5.7, 4, 14.1), lys() if k % 3 == 1 else stoff(Color("#1a2024"), 0.2, 0.3))
		for q: Array in [[12, -13, 40], [2, -15, 36], [-9, -15, 33]]:
			søyle(3, 2, q[2], Vector3(q[0], 0, q[1]), stoff(Color("#6b4a3b"), 0.95), 14)
			søyle(2.3, 2.2, 3, Vector3(q[0], q[2] - 5, q[1]), merke(), 14)
		for z in [-8, 4]:
			søyle(5.5, 5.5, 13, Vector3(22, 0, z), stål(Color("#6b6f72")))
			kule(5.5, Vector3(22, 13, z), stål(Color("#6b6f72")), Vector3(1, 0.4, 1))
		stang(Vector3(22, 10, 4), Vector3(8, 14, 8), 1, stål()))

func _road() -> void:
	i_gruppe(Vector3.ZERO, 0.6, func() -> void:
		boks(Vector3(60, 0.6, 19), Vector3.ZERO, stoff(Color("#5c513f"), 1.0))
		boks(Vector3(60, 0.9, 14), Vector3.ZERO, stoff(Color("#7d6f57"), 1.0))
		for z in [-3.6, 3.6]: boks(Vector3(60, 0.2, 1.8), Vector3(0, 0.85, z), stoff(Color("#4d4334"), 1.0))
		i_gruppe(Vector3(4, 1, 0), 0, func() -> void:
			for x in [-9, 9]: for z in [-6, 6]: hjul(Vector3(x, 3.4, z), 3.4, 2.4)
			boks(Vector3(26, 2.5, 11), Vector3(0, 4.5, 0), lakk())
			boks(Vector3(16, 8, 11.5), Vector3(-5, 7, 0), stoff(Color("#5d5842"), 1.0))
			boks(Vector3(7, 6.5, 10.5), Vector3(7.5, 7, 0), lakk())
			boks(Vector3(5, 3, 9), Vector3(12.5, 6, 0), lakk())
			boks(Vector3(0.4, 3, 9), Vector3(11, 10, 0), stoff(Color("#1a2024"), 0.1, 0.4))))

func _rail() -> void:
	i_gruppe(Vector3.ZERO, 0.6, func() -> void:
		boks(Vector3(64, 1, 18), Vector3.ZERO, stoff(Color("#4e4a45"), 1.0))
		for k in 14: boks(Vector3(2, 0.7, 14), Vector3(-30 + k * 4.6, 1, 0), stoff(Color("#33261b"), 1.0))
		for z in [-4.5, 4.5]: boks(Vector3(64, 1, 0.8), Vector3(0, 1.7, z), stål(Color("#80858a")))
		i_gruppe(Vector3(3, 2.6, 0), 0, func() -> void:
			var s := stoff(Color("#1f2123"), 0.4, 0.4)
			for x in [-14, -6, 2, 10, 17]: for z in [-5, 5]: rør(3.4 if x < 9 else 2.2, 3.4 if x < 9 else 2.2, 1.2, Vector3(x, 3.4 if x < 9 else 2.2, z), stoff(Color("#4a1f1a").lerp(lag_farge, 0.4), 0.6), Vector3(PI / 2, 0, 0))
			boks(Vector3(40, 2.4, 9), Vector3(0, 4.6, 0), s)
			stang(Vector3(-6, 11.5, 0), Vector3(20, 11.5, 0), 4.9, s)
			stang(Vector3(19.6, 11.5, 0), Vector3(20.6, 11.5, 0), 4.2, stål())
			søyle(1.5, 2, 6, Vector3(16, 15.5, 0), s)
			søyle(1.8, 1.4, 2.6, Vector3(7, 15.6, 0), stoff(Color("#8c6a2e"), 0.3, 0.8))
			boks(Vector3(11, 13, 11), Vector3(-12, 6, 0), lakk(Color("#25292a"), 0.45))
			boks(Vector3(13, 1.2, 12.6), Vector3(-12, 19, 0), s)
			boks(Vector3(5, 4.5, 11.3), Vector3(-12, 13, 0), stoff(Color("#c98c42"), 0.6, 0.0, 0.5))
			kule(1.5, Vector3(21, 16, 0), lys())))

func _obs() -> void:
	kule(20, Vector3(0, -14, 0), stoff(Color("#45432f"), 1.0), Vector3(1.25, 1, 1.05))
	i_gruppe(Vector3(0, 5, 0), -0.6, func() -> void:
		søyle(12, 12, 10, Vector3.ZERO, stoff(Color("#97928a"), 0.95), 28)
		søyle(12.8, 12.8, 1.2, Vector3(0, 10, 0), stein(), 28)
		kule(12, Vector3(0, 11, 0), stål(Color("#80868c")), Vector3(1, 0.95, 1))
		boks(Vector3(13, 0.6, 4.5), Vector3(5.6, 18, 0), stoff(Color("#101214"), 0.9), Vector3(0, 0, -0.75))
		stang(Vector3(2, 14, 0), Vector3(16.5, 26, 0), 2.1, stål(Color("#4a4d52")))
		boks(Vector3(3, 6, 4), Vector3(0, 0, 11.5), tre()))
	hus(Vector3(-20, 1, 8), Vector3(10, 6, 8), 0.3, stein(), stoff(Color("#3a3c41"), 0.8))

func stein_haug(p: Vector3, r: float, m: Material) -> void:
	var ri: Array = []
	for k in 5:
		var ring := PackedVector3Array()
		for i in 9:
			var a := TAU * i / 9 + k * 0.2
			var rr: float = r * [1.0, 0.92, 0.7, 0.4, 0.08][k] * rng.randf_range(0.82, 1.15)
			ring.append(Vector3(cos(a) * rr, r * [0, 0.3, 0.62, 0.85, 0.95][k], sin(a) * rr))
		ri.append(ring)
	loft(ri, m, false, p)

func _jern() -> void:
	var berg := stoff(Color("#4a433d"), 0.95)
	var rust := stoff(Color("#7a3f24"), 0.85, 0.2)
	for q: Array in [[-13, -8, 14], [9, -12, 16], [-2, -16, 13]]: stein_haug(Vector3(q[0], 0, q[1]), q[2], berg)
	for q: Array in [[-17, 9, 6], [15, 6, 7], [3, 12, 5], [-6, 10, 4], [22, -3, 6], [10, 14, 3]]: stein_haug(Vector3(q[0], 0, q[1]), q[2], rust)
	boks(Vector3(9, 9, 5), Vector3(-2, 0, 1), stoff(Color("#0d0c0b"), 1.0))
	for x in [-6.6, 2.6]: boks(Vector3(1.5, 10, 1.8), Vector3(x, 0, 3.8), tre())
	boks(Vector3(12, 1.8, 2), Vector3(-2, 9.6, 3.8), tre())
	i_gruppe(Vector3(-2, 0, 14), -PI / 2 + 0.2, func() -> void:
		for z in [-2, 2]: boks(Vector3(22, 0.5, 0.5), Vector3(0, 0.2, z), stål(Color("#80858a")))
		boks(Vector3(7, 4, 6), Vector3(-4, 1.8, 0), stål(Color("#4b4642")))
		stein_haug(Vector3(-4, 5, 0), 2.8, rust))
	for x in [-1.0, 1.0]: for z in [-1.0, 1.0]: stang(Vector3(17 + x * 5, 0, -8 + z * 5), Vector3(17 + x * 1.5, 30, -8 + z * 1.5), 0.7, tre())
	rør(3.6, 3.6, 1, Vector3(17, 31, -8), stål(), Vector3(PI / 2, 0.4, 0))

func _olje() -> void:
	søyle(25, 25, 0.3, Vector3.ZERO, stoff(Color("#2e2a22"), 1.0), 26)
	i_gruppe(Vector3(-6, 0, -6), 0.3, func() -> void:
		var m := stål(Color("#5a5148"))
		var f := func(y: float) -> float: return lerpf(9.5, 1.8, y / 46.0)
		for e in 6:
			var y0 := e * 7.6
			var y1 := y0 + 7.6
			for k in 4:
				var a := Vector2(1, 1).rotated(k * PI / 2)
				var b := Vector2(1, 1).rotated((k + 1) * PI / 2)
				var A := Vector3(a.x * f.call(y0), y0, a.y * f.call(y0))
				var B := Vector3(b.x * f.call(y0), y0, b.y * f.call(y0))
				var C := Vector3(a.x * f.call(y1), y1, a.y * f.call(y1))
				var D := Vector3(b.x * f.call(y1), y1, b.y * f.call(y1))
				stang(A, C, 0.75, m)
				stang(C, D, 0.5, m)
				stang(A, D, 0.35, m)
				stang(B, C, 0.35, m)
		boks(Vector3(6, 1.4, 6), Vector3(0, 45.6, 0), m)
		boks(Vector3(12, 5, 8), Vector3(0, 0, 0), stoff(Color("#3a2f27"), 0.9)))
	for q: Array in [[17, -10, 6.5], [19, 5, 5.5]]:
		søyle(q[2], q[2], 11, Vector3(q[0], 0, q[1]), stål(Color("#6a625a")))
		søyle(q[2], 0.5, 1.6, Vector3(q[0], 11, q[1]), stål(Color("#5a534c")))
	for q: Array in [[0, 15], [5, 17], [-5, 17]]:
		søyle(2.2, 2.2, 5.6, Vector3(q[0], 0, q[1]), stoff(Color("#5c3426"), 0.7, 0.3))
	kule(1, Vector3(-17, 0.4, 12), stoff(Color("#08080a"), 0.05, 0.6), Vector3(7, 0.2, 5))


# ---------- Skog og småkratt ----------
func løv(k: Array, m: Material) -> void: ## små blader. k er liste av { p, n, s, f }
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Array in k:
		var n: Vector3 = q[1]
		var t := n.cross(Vector3(rng.randf() - 0.5, rng.randf() - 0.5, rng.randf() - 0.5)).normalized()
		var b := n.cross(t)
		for v in [t, (-t * 0.5 + b * 0.87), (-t * 0.5 - b * 0.87)]:
			st.set_normal(q[4])
			st.set_color(q[3])
			st.add_vertex(q[0] + v * q[2])
	del(st.commit(), Vector3.ZERO, m)

func bladstoff() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.95
	m.disable_receive_shadows = true # bladene ville ellers skygget for seg selv
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func grantre(p: Vector3, h: float, l: Array) -> void:
	stang(p, p + Vector3(0, h * 0.3, 0), h * 0.035, tre())
	var c := Color("#2f3d24").lerp(Color("#475430"), rng.randf()).darkened(rng.randf() * 0.2)
	for k in 420:
		var a := rng.randf()
		a = 1 - sqrt(a) # mest nederst
		var v := rng.randf() * TAU
		var lag := fposmod(a * 7.0, 1.0)
		var r := h * 0.27 * (1 - a) * (0.62 + 0.42 * (1 - lag)) * rng.randf_range(0.65, 1.08)
		var n := Vector3(cos(v), 0.75, sin(v)).normalized()
		l.append([p + Vector3(cos(v) * r, h * (0.13 + 0.87 * a) - r * 0.18, sin(v) * r), (n + Vector3(rng.randf() - 0.5, rng.randf(), rng.randf() - 0.5) * 0.9).normalized(), h * 0.042 * (1.25 - a * 0.6), c.lightened(rng.randf() * 0.1 + a * 0.04), n])

func løvtre(p: Vector3, h: float, l: Array) -> void:
	stang(p, p + Vector3(0, h * 0.5, 0), h * 0.045, tre())
	var c := Color("#414b25").lerp(Color("#5d5b2e"), rng.randf())
	var klumper := [[Vector3(0, h * 0.66, 0), h * 0.3]]
	for k in 5: klumper.append([Vector3(rng.randf_range(-0.22, 0.22) * h, h * rng.randf_range(0.5, 0.78), rng.randf_range(-0.22, 0.22) * h), h * rng.randf_range(0.16, 0.24)])
	for q: Array in klumper:
		for k in 110:
			var n := Vector3(rng.randfn(), rng.randfn() + 0.3, rng.randfn()).normalized()
			l.append([p + q[0] + n * q[1] * rng.randf_range(0.8, 1.06), (n + Vector3(rng.randf() - 0.5, rng.randf() - 0.5, rng.randf() - 0.5)).normalized(), h * 0.05, c.lightened(rng.randf() * 0.12), n])

func skog(k: int) -> void: ## 64 x 64 på skjermen er 64 x 95 på bakken
	rng.seed = 900 + k
	her = self
	var l: Array = []
	var sted: Array[Vector2] = []
	for f in 400:
		if sted.size() >= 25: break
		var p := Vector2(rng.randf_range(-31, 31), rng.randf_range(-44, 44))
		if sted.any(func(q: Vector2) -> bool: return Vector2(q.x - p.x, (q.y - p.y) * 0.75).length() < 9.2): continue
		sted.append(p)
		if rng.randf() < [0.9, 0.75, 0.35][k % 3]: grantre(Vector3(p.x, 0, p.y), rng.randf_range(19, 28), l)
		else: løvtre(Vector3(p.x, 0, p.y), rng.randf_range(15, 20), l)
	løv(l, bladstoff())

func kratt(k: int) -> void:
	rng.seed = 1300 + k
	her = self
	var l: Array = []
	for f in [2, 3, 1, 4, 2, 3, 1, 2][k]:
		var p := Vector3(rng.randf_range(-27, 27), 0, rng.randf_range(-38, 38))
		if rng.randf() < 0.45: stein_haug(p, rng.randf_range(1, 2.2), stoff(Color("#57534a"), 0.95))
		elif rng.randf() < 0.25: løvtre(p, rng.randf_range(10, 14), l)
		else:
			for j in 90:
				var n := Vector3(rng.randfn(), absf(rng.randfn()), rng.randfn()).normalized()
				l.append([p + n * rng.randf_range(2.2, 3.4), n, 0.9, Color("#464c28").lightened(rng.randf() * 0.1), n])
	if l: løv(l, bladstoff())

func myr(k: int) -> void: ## siv, starr og et og annet dødt tre
	rng.seed = 1700 + k
	her = self
	var l: Array = []
	for f in 9 + k * 2:
		var p := Vector3(rng.randf_range(-28, 28), 0, rng.randf_range(-40, 40))
		var høy := rng.randf_range(3.5, 7.5)
		for j in rng.randi_range(9, 18):
			var a := p + Vector3(rng.randfn(), 0, rng.randfn()) * 1.5
			var b := a + Vector3(rng.randfn() * 0.9, høy * rng.randf_range(0.6, 1.0), rng.randfn() * 0.9)
			stang(a, b, 0.24, stoff([Color("#6b6338"), Color("#4d5129"), Color("#7a6c43")][j % 3], 0.95), 0.06)
			if j % 6 == 0: stang(b, b + Vector3(0, 1.5, 0), 0.42, stoff(Color("#3a2618"), 0.95))
		for j in 14:
			var n := Vector3(rng.randfn(), absf(rng.randfn()) * 0.6, rng.randfn()).normalized()
			l.append([p + n * rng.randf_range(1.2, 2.4), n, 0.8, Color("#4c4d25").lightened(rng.randf() * 0.08), n])
	if k % 2 == 0:
		var p := Vector3(rng.randf_range(-16, 16), 0, rng.randf_range(-12, 20))
		var ved := stoff(Color("#5d564b"), 0.95)
		stang(p, p + Vector3(1.5, 17, 0), 1.1, ved, 0.35)
		for q: Array in [[7, Vector3(6, 5, 2)], [10, Vector3(-5, 4.5, -1)], [12.5, Vector3(3.5, 4, -3)]]:
			var fra := p + Vector3(q[0] * 0.088, q[0], 0)
			stang(fra, fra + q[1], 0.5, ved, 0.12)
	løv(l, bladstoff())
