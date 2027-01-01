class_name Spill extends Control
## Styring: mus, tastatur, valg, lagring og rundegang. Paneler og dialoger ligger i skjerm/.

const ME := 0
static var LAGRING := "user://lagring.json" ## testene bytter denne, så de ikke rører spillet ditt

# ---------- Det spilleren holder på med ----------
var valgt: Enhet
var by: By
var bygd := ""             ## Det den viste byen nettopp ble ferdig med
var vei := {}              ## Valg av trasé: slag ("road" eller "rail"), legger, plan, goal
var plass := {}            ## Valg av plass til en stasjon: t, goal
var sikte := false         ## Neste klikk på kartet er et mål
var atommål := -1          ## Ruten valgt som mål for missilet i siloen som er valgt
var sti: Array = []        ## Ruter som vises med prikker
var blink := false
var alt := false           ## Hele kartet vises
var opptatt := false       ## Motstanderne trekker
var oppsett := { size = "middels", rivals = 2, diff = "normal", eras = [1, 2, 3, 4] }

var kart := Kart.new()
var mini := Minikart.new()
var panel := Sidepanel.new()
var dialog := Dialogvindu.new()
var _info: Label
var _toast: PanelContainer
var _toast_tekst: Label
var _toast_ur := Timer.new()
var _tall: Array[Label] = []
var _b_slutt: Button
var _b_full: Button
var _spurt := false
var _pekt := Vector2i(-1, -1)
var _besøkt := {}          ## Enheter N har vært innom i denne omgangen, så ingen blir hoppet over
var _etterpå := Callable() ## Kjøres når kamprapporten lukkes
var _tråd: Thread


# ---------- Småhjelpere ----------
static func pct(n: float) -> String:
	return "%d %%" % roundi(n * 100)

## Hva én runde med skudd kan gjøre: sjansen for å slå ut målet, eller største skade når det er for sterkt
static func skudd(u: Enhet, foe: Enhet, i: int) -> String:
	var skade := Motor.damage(u, foe, i) * u.T.shots
	return "slår ut %s" % pct(Motor.kill_chance(u, foe, i)) if skade >= foe.hp else "inntil %d i skade" % skade

static func tall(n: float) -> String:
	return str(int(n)) if n == floorf(n) else ("%.2f" % n).rstrip("0").replace(".", ",")

static func stor(t: String) -> String:
	return t[0].to_upper() + t.substr(1) if t else t

static func runder(n: int) -> String:
	return "%d %s" % [n, "runde" if n == 1 else "runder"]

static func navn(p: String) -> String:
	return { "road": "Vei", "rail": "Jernbane", "research": "Forskning", "industry": "Industri", "wall": "Forsvarsverk", "barracks": "Kaserne", "satellite": "Satellitt" }.get(p, "") if not Motor.TYPES.has(p) else Motor.TYPES[p].n

func mine() -> Array[Enhet]:
	return Motor.units.filter(func(u: Enhet) -> bool: return u.o == ME)

func byer() -> Array[By]:
	return Motor.cities.filter(func(c: By) -> bool: return c.owner == ME)

## Om spilleren kan se at byen er skadet nå
func synlig_skade(c: By) -> bool:
	return c.dmg > 0 and (alt or c.owner == ME or Motor.look(ME)[Motor.idx(c.x, c.y)] > 0)

func ferdige() -> Array[By]: ## byer som nettopp er ferdige og ikke er vist ennå
	return byer().filter(func(c: By) -> bool: return c.done != "")

func ledig(u: Enhet) -> bool: ## venter på ordre
	if u.mv <= 0 or u.ord or (u.T.fuel and u.fuel <= 0): return false
	if u.on and u.T.dom == Enhetstype.LAND:
		var i := Motor.idx(u.x, u.y)
		if Motor.city[i]: return false
		for j in Motor.neigh(i):
			if Motor.walkable(j): return true
		return false
	return true

func venter() -> bool:
	return not ferdige().is_empty() or mine().any(ledig)

func om_bord(v: Enhet) -> String:
	return "på flyplass" if Motor.by_id(v.on).T.fixed else "om bord"

func befesting(u: Enhet) -> String:
	return "Befestet" if u.dug else "Befester seg" if u.ord == "fort" else ""

func kjent_eier(c: By) -> int:
	return c.owner if alt else Motor.players[ME].mem.get(c.id, -1)

func kjent_mur(c: By) -> int:
	return c.wall if alt else Motor.players[ME].wall.get(c.id, 0)


# ---------- Oppstart ----------
func _ready() -> void:
	get_window().content_scale_factor = maxf(1, DisplayServer.screen_get_dpi() / 96.0)
	get_window().min_size = Vector2i(Vector2(960, 600) * get_window().content_scale_factor)
	theme = Stil.tema()
	for n in [kart, panel, dialog]: n.set("spill" if n is Kart else "s", self)
	_bygg_vindu()
	mini.koble(kart)
	kart.klikket.connect(_klikk)
	kart.pekt.connect(_pek)
	mini.valgt.connect(kart.sentrer)
	dialog.lukket.connect(func() -> void:
		var f := _etterpå
		_etterpå = Callable()
		if f.is_valid(): f.call())
	var ur := Timer.new()
	ur.wait_time = 0.45
	ur.autostart = true
	ur.timeout.connect(func() -> void:
		if valgt:
			blink = not blink
			kart.merk())
	add_child(ur)
	_toast_ur.one_shot = true
	_toast_ur.timeout.connect(func() -> void: _toast.hide())
	add_child(_toast_ur)
	await get_tree().process_frame # størrelsen på kartet må være klar før det sentreres
	if last(): inn()
	dialog.start()
	Lyd.marsj()

func _bygg_vindu() -> void:
	var bak := ColorRect.new()
	bak.color = Stil.PANEL
	bak.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bak)
	var alt_ := VBoxContainer.new()
	alt_.set_anchors_preset(Control.PRESET_FULL_RECT)
	alt_.add_theme_constant_override("separation", 0)
	add_child(alt_)
	# Topplinje
	var topp := PanelContainer.new()
	var blå := Stil.fyll(Stil.TOPP, 6)
	blå.border_width_bottom = 1
	blå.border_color = Stil.KANT
	blå.content_margin_left = 12
	topp.add_theme_stylebox_override("panel", blå)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	var t := Stil.tittel("Emperor", 32, false)
	t.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	t.add_theme_color_override("font_color", Stil.TEKST)
	h.add_child(t)
	for k in 4:
		var l := Stil.tittel("", 21, false)
		l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		l.add_theme_color_override("font_color", Stil.TEKST)
		h.add_child(l)
		_tall.append(l)
	var luft := Control.new()
	luft.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(luft)
	var knapper := HBoxContainer.new()
	knapper.add_theme_constant_override("separation", 6)
	for l: Array in [["Forskning", dialog.forskning], ["Rikene", dialog.rikene], ["Hjelp", dialog.hjelp], ["Lyd", dialog.lyd], ["Nytt", dialog.start]]:
		knapper.add_child(Stil.knapp(l[0], func() -> void: if not opptatt and (Motor.klar or l[0] == "Nytt"): l[1].call()))
	_b_full = Stil.knapp("Fullskjerm", fullskjerm)
	knapper.add_child(_b_full)
	h.add_child(knapper)
	topp.add_child(h)
	alt_.add_child(topp)
	# Kart og sidepanel
	var midt := HBoxContainer.new()
	midt.size_flags_vertical = Control.SIZE_EXPAND_FILL
	midt.add_theme_constant_override("separation", 0)
	alt_.add_child(midt)
	var ramme := PanelContainer.new()
	ramme.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ramme.add_theme_stylebox_override("panel", Kantboks.lag(Stil.BLEKK, Stil.MØRK, Stil.LYS, Vector2(2, 2), 0))
	midt.add_child(ramme)
	ramme.add_child(kart)
	var over := Control.new() # det som ligger oppå kartet
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ramme.add_child(over)
	var z := VBoxContainer.new()
	z.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	z.offset_left = -54
	z.offset_top = 10
	z.add_child(Stil.knapp("+", func() -> void: kart.zoom_inn(1.3)))
	z.add_child(Stil.knapp("−", func() -> void: kart.zoom_inn(1 / 1.3)))
	for b: Button in z.get_children(): b.custom_minimum_size = Vector2(44, 44)
	over.add_child(z)
	var infoboks := PanelContainer.new()
	var mørk := Stil.fyll(Stil.BLEKK, 5)
	mørk.content_margin_left = 12
	mørk.content_margin_right = 12
	infoboks.add_theme_stylebox_override("panel", mørk)
	infoboks.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	infoboks.grow_vertical = Control.GROW_DIRECTION_BEGIN
	infoboks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info = Stil.tekst("")
	_info.autowrap_mode = TextServer.AUTOWRAP_OFF
	_info.add_theme_color_override("font_color", Stil.TEKST)
	infoboks.add_child(_info)
	infoboks.hide()
	over.add_child(infoboks)
	_toast = PanelContainer.new()
	var lys := Stil.fyll(Stil.LYS, 9)
	lys.set_border_width_all(1)
	lys.border_color = Stil.GULL
	_toast.add_theme_stylebox_override("panel", lys)
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast.offset_top = 12
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.hide()
	_toast_tekst = Stil.tekst("", 15)
	_toast_tekst.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_child(_toast_tekst)
	over.add_child(_toast)
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 340
	side.add_theme_constant_override("separation", 0)
	midt.add_child(side)
	var miniramme := PanelContainer.new()
	miniramme.add_theme_stylebox_override("panel", Kantboks.lag(Stil.BLEKK, Stil.MØRK, Stil.LYS, Vector2(2, 2), 0))
	mini.custom_minimum_size.y = 212
	miniramme.add_child(mini)
	side.add_child(miniramme)
	side.add_child(panel)
	var fot := MarginContainer.new()
	for k in ["left", "right", "top", "bottom"]: fot.add_theme_constant_override("margin_" + k, 9)
	_b_slutt = Stil.knapp("Avslutt runde", avslutt_runde, "Viktig")
	_b_slutt.custom_minimum_size.y = 52
	fot.add_child(_b_slutt)
	side.add_child(fot)
	add_child(dialog)

func inn() -> void: ## viser et nytt eller lastet spill
	valgt = null
	by = null
	vei = {}
	plass = {}
	sti = []
	bygd = ""
	sikte = false
	_besøkt.clear()
	kart.smell.clear()
	alt = not Motor.over.is_empty()
	_spurt = false
	kart.nytt_kart()
	mini.nytt_kart()
	kart.zoom = 40
	var b := byer()
	kart.sentrer(Vector2(b[0].x, b[0].y) if b else Vector2(Motor.W, Motor.H) / 2)
	kart.oppdater()
	if not Motor.over and venter(): neste()
	else: velg(null)

func nytt_spill() -> void:
	Motor.create(oppsett)
	dialog._kan_lukkes = true
	dialog.lukk()
	inn()
	var c := byer()[0]
	kart.sentrer(Vector2(c.x, c.y))
	lagre()
	toast("Velg Utforsk (U) for å sende infanteriet ut i mørket.")


# ---------- Lagring ----------
func lagre() -> void:
	var f := FileAccess.open(LAGRING + ".ny", FileAccess.WRITE)
	if not f:
		push_warning("Kunne ikke lagre: %s" % error_string(FileAccess.get_open_error()))
		return
	f.store_string(JSON.stringify(Motor.til_ordbok()))
	f.close()
	DirAccess.rename_absolute(LAGRING + ".ny", LAGRING) # bytter fil til slutt, så et avbrudd ikke ødelegger lagringen

func last() -> bool:
	if not FileAccess.file_exists(LAGRING): return false
	var q = JSON.parse_string(FileAccess.get_file_as_string(LAGRING))
	if not q is Dictionary or q.get("v") != 1: return false
	Motor.fra_ordbok(q)
	return true

func _notification(hva: int) -> void:
	if hva == NOTIFICATION_WM_CLOSE_REQUEST and Motor.klar and not opptatt: lagre()

func avslutt() -> void:
	if Motor.klar and not opptatt: lagre()
	get_tree().quit()

func _exit_tree() -> void:
	if _tråd: _tråd.wait_to_finish()


# ---------- Visning ----------
func toast(t: String) -> void:
	_toast.visible = t != ""
	_toast_tekst.text = t
	_toast_tekst.custom_minimum_size.x = 0
	if not t: return
	# Linjen brytes når den er bredere enn det er plass til
	_toast_tekst.custom_minimum_size.x = minf(kart.size.x - 170, Stil.brødfont().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 8)
	_toast.reset_size.call_deferred()
	_toast_ur.start(3.2)

func effekter() -> void:
	var l := Motor.fx.filter(func(f: Dictionary) -> bool: return f.seen[ME])
	Motor.fx.clear()
	if not l: return
	var rolig := DisplayServer.accessibility_should_reduce_animation() == 1
	var ser := Motor.look(ME)
	if l.any(func(f: Dictionary) -> bool: return f.mot == ME and Motor.city[Motor.idx(f.x, f.y)] != null): Lyd.spill("sirene", -8)
	for k in l.size(): # flere kamper kommer etter hverandre, så de kan skilles fra hverandre
		var f: Dictionary = l[k]
		var fra = f.get("from")
		var start := minf(k, 7) * 0.4
		var treff := 0.05
		if k < 8: treff = Lyd.kamp(f, kart.skjermpunkt(f.x, f.y), start)
		if not rolig: kart.ny_smell(f, fra if fra != null and ser[Motor.idx(fra.x, fra.y)] else null, start, treff)

func _flyttlyd(u: Enhet, fra: Vector2i) -> void:
	if Motor.by_id(u.id) and Vector2i(u.x, u.y) != fra and not Motor.fx: Lyd.flytt(u.t)

func topptall() -> void:
	var P := Motor.players[ME]
	var sc := Motor.science(ME)
	_tall[0].text = "Runde %d, fase %d" % [Motor.turn, Motor.era(ME)]
	_tall[3].text = "   ".join(["jern", "olje", "uran"].filter(func(k: String) -> bool: return Motor.needed(k) and (k != "uran" or Motor.era(ME) >= 3 or Motor.capacity(ME, k))).map(func(k: String) -> String: return "%s %d/%d" % [Motor.RES[k].n, Motor.used(ME, k), Motor.capacity(ME, k)]))
	_tall[3].tooltip_text = "Enheter som bruker forsyningen, medregnet dem som bygges, og hvor mange den rekker til"
	_tall[3].mouse_filter = Control.MOUSE_FILTER_STOP
	_tall[1].text = "%d av %d byer" % [byer().size(), Motor.cities.size()]
	_tall[2].text = "Forskning +%d" % sc
	if P.goal:
		var pris: int = Motor.TECHS[P.goal].cost
		_tall[2].text = "%s %d/%d (+%d)" % [Motor.TECHS[P.goal].n, mini(P.rp, pris), pris, sc]

func oppdater(til_topps := false) -> void: ## alt som viser spillets tilstand
	_b_slutt.disabled = opptatt or not Motor.over.is_empty()
	if opptatt: return
	topptall()
	panel.oppdater(til_topps)
	kart.oppdater()
	mini.oppdater()

func fullskjerm() -> void:
	var w := get_window()
	var på := w.mode != Window.MODE_FULLSCREEN and w.mode != Window.MODE_EXCLUSIVE_FULLSCREEN
	w.mode = Window.MODE_FULLSCREEN if på else Window.MODE_MAXIMIZED
	_b_full.text = "Avslutt fullskjerm" if på else "Fullskjerm"


# ---------- Valg ----------
func velg(u: Enhet, flytt_kart := true) -> void:
	valgt = u
	atommål = -1
	by = null
	vei = {}
	plass = {}
	bygd = ""
	sikte = false
	sti = []
	if u and flytt_kart: kart.vis(Vector2(u.x, u.y))
	oppdater(true)

func hent_enhet(u: Enhet) -> void: ## valgt fra en liste: enheten får nye ordrer
	if not Motor.by_id(u.id): return
	if u.ord != "fort": u.ord = ""
	velg(u)

func velg_by(c: By) -> void:
	by = c
	bygd = c.done
	if bygd: Lyd.spill("ferdig", -9)
	c.done = ""
	valgt = null
	vei = {}
	plass = {}
	sti = _bysti()
	sikte = false
	kart.vis(Vector2(c.x, c.y))
	oppdater(true)

func _bysti() -> Array:
	if vei: return vei.plan.get("route", [])
	if by and by.owner == ME:
		if by.road: return by.road.tiles
		if by.site: return [by.site.i]
	return []

func neste(nær = null) -> void:
	var fra = nær if nær else valgt if valgt else by if by else kart.hjørne + kart.size / kart.zoom / 2
	var avstand := func(q) -> float: return Motor.dist(q, fra) if not fra is Vector2 else (Vector2(q.x, q.y) - fra).length()
	var f := Motor.sortert(ferdige(), avstand)
	if f:
		velg_by(f[0]) # ferdige byer først, så enheter
		return
	var l := mine().filter(ledig)
	if valgt: _besøkt[valgt.id] = true
	if l.all(func(u: Enhet) -> bool: return _besøkt.has(u.id)):
		_besøkt.clear()
		if valgt: _besøkt[valgt.id] = true
	var andre := Motor.sortert(l.filter(func(u: Enhet) -> bool: return u != valgt and not _besøkt.has(u.id)), avstand)
	if andre: velg(andre[0])
	elif l: velg(l[0])
	else:
		velg(null)
		toast("Alle ordrer er gitt. Avslutt runden når du er klar.")

func velg_produksjon(t: String) -> void:
	if opptatt or not by: return
	var c := by
	var besøk := bygd != ""
	Motor.set_prod(c, t)
	sti = _bysti()
	lagre()
	if besøk:
		neste(c)
		return
	oppdater()
	if mine().any(ledig): toast("%s er oppdatert. Trykk N for neste enhet." % c.name)

func velg_forskning(k: String) -> void:
	Motor.players[ME].goal = k
	lagre()
	topptall()
	dialog.lukk()

func vis_kamp(p: Vector2) -> void:
	_etterpå = Callable()
	dialog.lukk()
	kart.sentrer(p)


# ---------- Vei og stasjoner ----------
func veitekst(c: By, p: Dictionary) -> String:
	var n := ceili(maxf(1, p.cost - (c.work if c.prod == vei.slag else floorf(c.work / 2))) / Motor.output(c, vei.slag))
	return "%d %s %s, %d poeng, ferdig om %s" % [p.tiles.size(), "rute" if p.tiles.size() == 1 else "ruter", Motor.low(navn(vei.slag)), p.cost, runder(n)]

func _velg_vei(i: int) -> void: # første klikk viser traseen, klikk på samme rute igjen bygger den
	if vei.plan and vei.goal == i:
		_bygg_vei()
		return
	var p: Dictionary = vei.legger.find(i)
	var hva := Motor.low(navn(vei.slag))
	if not p: toast("Dit går det ikke an å bygge %s. Målet må være utforsket og ligge på samme landmasse." % hva)
	elif not p.tiles: toast("Det går alt %s dit." % hva)
	else:
		vei.plan = p
		vei.goal = i
		sti = p.route
		toast("")
		oppdater(true)

func _bygg_vei() -> void:
	if not vei or not vei.plan: return
	var c := by
	var slag: String = vei.slag
	Motor.start_road(c, vei.plan.tiles, slag)
	vei = {}
	_ferdig_valgt(c, "%s bygger %s." % [c.name, Motor.low(navn(slag))])

func _velg_plass(i: int) -> void:
	if plass.goal == i: _bygg_stasjon()
	elif not Motor.site_ok(by, i, plass.t): toast("Festningen er alt på høyeste nivå." if plass.t == "fortress" and Motor.fort_at(i) and Motor.fort_at(i).o == ME else "Der kan den ikke stå. Velg en ledig, utforsket landrute innenfor den hvite rammen.")
	else:
		plass.goal = i
		toast("")
		oppdater(true)

func _bygg_stasjon() -> void:
	if not plass or plass.goal < 0: return
	var c := by
	var t: String = plass.t
	if not Motor.start_site(c, t, plass.goal):
		toast("Ruten er ikke ledig lenger.")
		return
	plass = {}
	_ferdig_valgt(c, "%s bygger %s." % [c.name, Motor.low(Motor.TYPES[t].n)])

func _ferdig_valgt(c: By, melding: String) -> void:
	sti = _bysti()
	lagre()
	if bygd: neste(c)
	else: oppdater(true)
	toast(melding)


# ---------- Ordrer ----------
## Etter en handling: behold enheten hvis den kan gjøre mer, ellers gå til nærmeste enhet som kan flyttes.
## inntatt er en by som nettopp ble tatt. Den åpnes bare når ingen enheter venter.
func _etter(u: Enhet, inntatt: By = null) -> void:
	effekter()
	_spurt = false
	if Motor.over: _slutt()
	elif Motor.by_id(u.id) and ledig(u): velg(u)
	else:
		valgt = null
		by = null
		if venter(): neste(u)
		elif inntatt: velg_by(inntatt)
		else: velg(null)

func _siste_hendelse() -> Dictionary:
	return Motor.hendelser[-1] if Motor.hendelser else {}

func skyt(u: Enhet, i: int) -> void:
	if opptatt or not Motor.by_id(u.id): return
	var før := _siste_hendelse()
	var r := Motor.shoot(u, i)
	if not r.ok:
		toast(r.why)
		return
	var nye := []
	for k in range(Motor.hendelser.size() - 1, -1, -1):
		if is_same(Motor.hendelser[k], før): break
		nye.push_front(Motor.hendelser[k].text)
	toast(" ".join(nye))
	_etter(u)

func beleir(u: Enhet, i: int) -> void:
	if opptatt or not Motor.by_id(u.id): return
	var r := Motor.shoot_wall(u, i)
	if not r.ok:
		toast(r.why)
		return
	for k in range(Motor.hendelser.size() - 1, -1, -1):
		var l := Motor.hendelser[k]
		if l.x == i % Motor.W and l.y == i / Motor.W:
			toast(l.text)
			break
	_etter(u)

func bomb(u: Enhet, i: int, hva: String) -> void:
	if opptatt or not Motor.by_id(u.id): return
	var r := Motor.bomb_city(u, i, hva)
	toast(r.why if not r.ok else _siste_hendelse().text)
	if r.ok: _etter(u)

func saboter(u: Enhet, i: int) -> void:
	if opptatt or not Motor.by_id(u.id): return
	var r := Motor.sabotage(u, i)
	toast(r.why if not r.ok else _siste_hendelse().text)
	if r.ok: _etter(u)

func rydd(u: Enhet, i: int) -> void:
	if opptatt or not Motor.by_id(u.id): return
	var r := Motor.sweep(u, i)
	toast(r.why if not r.ok else "Minen er ryddet.")
	if r.ok:
		Lyd.spill("graving", -5)
		_etter(u)

## Artilleri mot en rute. Står både garnison og forsvarsverk der, må spilleren velge. Returnerer false uten mål.
func _sikt(u: Enhet, i: int) -> bool:
	if Motor.sabotage_target(u, i):
		saboter(u, i)
		return true
	if Motor.sweeps(u).has(i):
		rydd(u, i)
		return true
	var foe := Motor.target(u, i)
	var mur := Motor.breach(u, i)
	if foe and mur: toast("Velg i panelet om du vil skyte på %s." % ("garnisonen eller forsvarsverket" if mur is By else "enhetene eller festningen"))
	elif foe: skyt(u, i)
	elif mur: beleir(u, i)
	return foe != null or mur != null

func flytt(u: Enhet, x: int, y: int, sikker := false) -> void:
	if opptatt or not Motor.by_id(u.id): return
	if Motor.inside(x, y):
		var i := Motor.idx(x, y)
		if u.T.bomb and not sikker and Motor.strikes(u).filter(func(t: Dictionary) -> bool: return t.i == i).size() > 1:
			toast("Velg bombemål i panelet.")
			return
		if _sikt(u, i): return
		if u.T.gun and Motor.foes_seen(ME, i):
			skyt(u, i)
			return
	var før := _siste_hendelse()
	var fra := Vector2i(u.x, u.y)
	var r := Motor.step(u, x, y)
	if not r.ok:
		toast(r.why)
		return
	var l := _siste_hendelse()
	if l and not is_same(l, før): toast(l.text)
	_flyttlyd(u, fra)
	var inntatt: By = r.city if r.has("storm") and r.won else null
	if inntatt: _feir(inntatt)
	_etter(u, inntatt)

func _feir(c: By) -> void:
	toast("%s er inntatt! Byen bygger infanteri til du velger noe annet." % c.name)
	Lyd.spill("erobret", -3, null, 1.6)

func _send(u: Enhet, x: int, y: int) -> void:
	if opptatt or _sikt(u, Motor.idx(x, y)): return
	if Motor.dist(u, Vector2i(x, y)) == 1:
		flytt(u, x, y)
		return
	if u.x == x and u.y == y: return
	var antall := byer().size()
	u.ord = "goto"
	u.ord_x = x
	u.ord_y = y
	var fra := Vector2i(u.x, u.y)
	var hvorfor := Motor.follow(u)
	var l := _siste_hendelse()
	if hvorfor: toast(hvorfor)
	elif l and l.turn == Motor.turn and not Motor.by_id(u.id): toast(l.text)
	var c := Motor.city_at(Motor.idx(x, y))
	var inntatt: By = c if byer().size() > antall and c and c.owner == ME else null
	_flyttlyd(u, fra)
	if inntatt: _feir(c)
	_etter(u, inntatt)

func utfør(a: String) -> void:
	if opptatt or not Motor.klar: return
	if not by and (a.begins_with("site:") or a == "road" or a == "rail"): return # panelet er ikke tegnet på nytt ennå
	if a == "overview" and vei: a = "road-no" # Esc avbryter først valget på kartet
	if a == "overview" and plass: a = "site-no"
	if a.begins_with("site:"):
		plass = { t = a.substr(5), goal = -1 }
		sti = []
		kart.vis(Vector2(by.x, by.y))
		toast("Velg på kartet hvor den skal stå.")
		oppdater(true)
		return
	match a:
		"next":
			neste()
			return
		"battles":
			dialog.kamper()
			return
		"overview":
			velg(null)
			return
		"site-ok":
			_bygg_stasjon()
			return
		"road-ok":
			_bygg_vei()
			return
		"site-no", "road-no":
			plass = {}
			vei = {}
			sti = _bysti()
			toast("")
			oppdater()
			return
		"road", "rail":
			vei = { slag = a, legger = Motor.road_planner(by, a), plan = {}, goal = -1 }
			sti = []
			toast("Velg på kartet hvor %s skal gå." % ("jernbanen" if a == "rail" else "veien"))
			oppdater(true)
			return
	var u := valgt
	if u and u.T.nuke:
		if a == "shoot":
			sikte = true
			toast("Velg målet på kartet.")
			oppdater()
		elif a == "launch": _skyt_opp()
	if not u or u.T.fixed: return
	match a:
		"goto":
			sikte = not sikte
			toast("Velg målet på kartet." if sikte else "")
			oppdater()
		"sentry", "skip":
			u.ord = a
			_etter(u)
		"intercept":
			var r := Motor.guard(u)
			if not r.ok: toast(r.why)
			else:
				toast("%s står klar til å avskjære fly innen %d felt." % [u.T.n, u.T.guard])
				_etter(u)
		"fort":
			var r := Motor.fortify(u)
			if not r.ok: toast(r.why)
			else:
				toast("%s holder stillingen." % u.T.n if u.dug else "%s befester seg, klar %s." % [u.T.n, "om to runder" if u.ord_n > 1 else "neste runde"])
				Lyd.spill("graving", -4)
				_etter(u)
		"shoot":
			var t := Motor.targets(u)
			var w := Motor.breaches(u)
			var sab := Motor.sabotages(u)
			if sab: saboter(u, sab[0].i)
			elif t: skyt(u, t[0].i)
			elif w: beleir(u, w[0].i)
			else: toast("Ingen installasjon å sabotere på naborutene." if u.T.stealth else "Ingen mål innen skuddhold." if u.T.gun else "Missilene er brukt, eller målet er for langt unna." if u.T.missile else "Bare artilleri, jernbaneartilleri, rakettbatterier, missilkryssere og atomubåter kan skyte på avstand.")
		"lay":
			var r := Motor.lay(u)
			toast(r.why if not r.ok else "Minen er lagt. %d igjen." % u.sh)
			if r.ok:
				Lyd.spill("graving" if u.T.dom == Enhetstype.LAND else "skip", -5)
				_etter(u)
		"sweep":
			var l := Motor.sweeps(u)
			rydd(u, l[0] if l else -1)
		"explore":
			u.ord = "explore"
			var fra := Vector2i(u.x, u.y)
			var w := Motor.follow(u)
			if w: toast(w)
			_flyttlyd(u, fra)
			_etter(u)
		"load":
			var n := Motor.load_all(u)
			toast("%d om bord." % n if n else "Ingen å laste her.")
			oppdater()
		"home":
			_hjem(u)
		"board":
			Motor.board(u)
			_etter(u)


## Første klikk velger målet for missilet, klikk på samme rute igjen skyter det opp
func _velg_atommål(i: int) -> void:
	if atommål == i:
		_skyt_opp()
		return
	if not Motor.players[ME].seen[i]: toast("Målet må være utforsket.")
	elif Motor.dist(valgt, Motor.pos(i)) <= Motor.NUKE.radius + 1: toast("Målet er for nær siloen.")
	else:
		atommål = i
		toast("")
		oppdater(true)

func _skyt_opp() -> void:
	if atommål < 0 or not valgt or not valgt.T.nuke: return
	var r := Motor.launch(valgt, atommål)
	if not r.ok:
		toast(r.why)
		return
	var hvor := Motor.place_name(atommål, ME)
	atommål = -1
	sikte = false
	velg(null)
	effekter()
	lagre()
	toast("Atommissilet er på vei mot %s. Det treffer når neste runde begynner." % hvor)

## Sender enheten til nærmeste egne by. Fly kan også lande på flyplass og hangarskip, og skip trenger en havneby.
func _hjem(u: Enhet) -> void:
	var i := Motor.nearest_home(u)
	if i < 0: toast("Finner ingen vei til en egen %s." % ("havneby" if u.T.dom == Enhetstype.SEA else "by"))
	elif i == Motor.idx(u.x, u.y): toast("%s er alt framme." % u.T.n)
	elif u.T.fuel and Motor.home(u).d > Motor.reach(u): toast("Drivstoffet rekker ikke til nærmeste landingsplass.")
	else: _send(u, i % Motor.W, i / Motor.W)

func _vis_info(t: String) -> void:
	_info.text = t
	_info.get_parent().visible = t != ""


# ---------- Rundegang ----------
func avslutt_runde() -> void:
	if opptatt or not Motor.klar or Motor.over: return
	var venter_n := mine().filter(ledig).size()
	var tørre := mine().any(Motor.dry)
	if not _spurt and (venter_n or tørre):
		_spurt = true
		toast("Et fly styrter uten drivstoff. Trykk igjen for å avslutte likevel." if tørre else "%d %s venter. Trykk igjen for å avslutte likevel." % [venter_n, "enhet" if venter_n == 1 else "enheter"])
		return
	_spurt = false
	toast("")
	Lyd.spill("runde", -2)
	_følg_ordrer()
	for c in ferdige(): c.done = ""
	velg(null)
	opptatt = true
	_b_slutt.text = "Motstanderne trekker …"
	_b_slutt.disabled = true
	await get_tree().process_frame
	while not Motor.over:
		Motor.pass_turn()
		if Motor.over or Motor.players[Motor.cur].human: break
		# Motstanderen regner i en egen tråd, så vinduet ikke fryser. Kartet leser ikke tilstanden imens.
		kart.laast = true
		_tråd = Thread.new()
		_tråd.start(KI.run.bind(Motor.cur))
		while _tråd.is_alive(): await get_tree().process_frame
		_tråd.wait_to_finish()
		_tråd = null
		kart.laast = false
		effekter()
		kart.oppdater()
		mini.oppdater()
	opptatt = false
	_b_slutt.text = "Avslutt runde"
	if Motor.over:
		_slutt()
		return
	var nytt := _følg_ordrer()
	effekter()
	if Motor.over:
		_slutt()
		return
	lagre()
	var ille := ""
	for l in Motor.hendelser:
		if l.kind == "bad" and l.turn >= Motor.turn - 1: ille = l.text
	var forsk: bool = not Motor.players[ME].goal and not Motor.open(ME).is_empty()
	if forsk or venter(): neste()
	else: velg(null)
	if Motor.battles:
		dialog.kamper()
		if forsk: _etterpå = dialog.forskning # forskningen velges etter rapporten
		return
	if forsk: dialog.forskning()
	if ille: toast(ille)
	elif nytt: toast(nytt)

## Enheter med marsjordre går videre. Returnerer den første meldingen om en ordre som stanset.
func _følg_ordrer() -> String:
	var melding := ""
	for u in mine():
		if Motor.by_id(u.id) and u.mv > 0 and (u.ord == "goto" or u.ord == "explore"):
			var w := Motor.follow(u)
			if not melding: melding = w
	return melding

func _slutt() -> void:
	alt = true
	valgt = null
	by = null
	opptatt = false
	_b_slutt.text = "Avslutt runde"
	lagre()
	velg(null)
	Lyd.slutt(Motor.over.winner == ME)
	dialog.slutt()


# ---------- Mus og tastatur ----------
func beskriv(x: int, y: int) -> String:
	if not Motor.inside(x, y): return ""
	var i := Motor.idx(x, y)
	var P := Motor.players[ME]
	if not P.seen[i] and not alt: return "Ukjent område"
	var c := Motor.city_at(i)
	var u := valgt
	var ut: Array[String] = [["Hav", "Slette", "Skog", "Fjell", "Myr, stanser landenheter. Angripere treffer %d prosentpoeng bedre" % roundi(Motor.BOG_HIT * 100)][Motor.ter[i]]]
	if Motor.high[i]: ut[0] = "Fjell, høyde %d%s" % [Motor.high[i], ", kan ikke passeres av landenheter" if Motor.high[i] == Motor.PEAK else ""]
	var r0 := Vector2i(x, y)
	var mur := 0
	if c:
		var o := kjent_eier(c)
		ut[0] = "%s (%s)" % [c.name, "nøytral" if o < 0 else Motor.players[o].name]
		mur = kjent_mur(c)
	if Motor.rail_known(ME, i): ut.append("Jernbane")
	elif Motor.road_known(ME, i): ut.append("Vei")
	if u and u.T.dom == Enhetstype.LAND and not u.on and Motor.crosses(Motor.idx(u.x, u.y), i):
		ut.append("Over elv" + (", angrep treffer %d prosentpoeng dårligere" % roundi(Motor.RIVER_HIT * 100) if u.T.troop else ""))
	elif Motor.by_river[i]: ut.append("Ved elv")
	var r = Motor.res_at[i]
	if r: ut.append("%s: %s" % [Motor.RES[r.k].n, Motor.RES[r.k].d])
	if Motor.flights.any(func(f: Dictionary) -> bool: return Motor.dist(Motor.pos(f.i), r0) <= Motor.NUKE.radius): ut.append("Atommissil treffer her før neste runde")
	if Motor.mines.has(i) and (alt or Motor.mine_known(ME, i)): ut.append("Mine fra %s" % Motor.players[Motor.mines[i].o].name if Motor.mines[i].o != ME else "Egen mine")
	if mur: ut.append("Forsvarsverk nivå %d" % mur)
	if c and synlig_skade(c): ut.append("Skadet, reparasjonen koster %d poeng" % c.dmg)
	if u:
		for w: String in Motor.PARTS:
			if Motor.can_bomb(u, i, w): ut.append("Sjanse for å bombe %s%s %s" % ["" if w in ["barracks", "city"] else "bort ett trinn av ", Motor.PARTS[w].all, pct(Motor.bomb_chance(u))])
		if Motor.breach(u, i): ut.append("Sjanse for å skyte bort ett nivå %s" % pct(Motor.siege_chance(u)))
	var us := Motor.at(i).filter(func(v: Enhet) -> bool: return alt or Motor.sees(ME, v))
	if us:
		var fremmed: bool = us[0].o != ME
		var fort := Motor.fort_at(i)
		if fort: ut.append("Angripere treffer %d prosentpoeng dårligere" % roundi(Motor.FORTRESS_HIT * 100 * fort.lvl))
		var l := us.slice(0, 4).map(func(v: Enhet) -> String: return "%s %d/%d%s%s" % [v.navn(), v.hp, Motor.max_hp(v), " " + Motor.title(v).to_lower() if Motor.level(v) else "", " befestet" if v.dug else ""])
		ut.append(", ".join(l) + (", " + Motor.players[us[0].o].name if fremmed else ""))
		if us.size() > 1 and fremmed: ut.append("Alle %d går tapt hvis forsvareren taper" % us.size())
		if u and fremmed:
			var f := Motor.strongest(us, u, i)
			var m := Motor.target(u, i)
			if Motor.in_port(u, f, i): ut.append("Skip i by er svake mot landenheter")
			if m: ut.append("%s: %s" % ["Missiler" if u.T.missile else u.T.n, skudd(u, m, i)])
			elif u.T.gun: ut.append("Ikke innen skuddhold")
			if Motor.sabotage_target(u, i): ut.append("Sjanse for sabotasje %s" % pct(Motor.sabotage_chance(u)))
			elif not u.T.gun: ut.append("Vinnersjanse %s" % pct(Motor.odds(u, f, i)) if Motor.can_hit(u, f, i) else "Kan ikke angripes av denne enheten")
			return " · ".join(ut)
	if u and u.T.troop and c and c.owner != ME and P.mem.get(c.id, -1) != ME: ut.append("Sjanse for å innta %s" % pct(Motor.storm_chance(c, u, mur)))
	return " · ".join(ut)

func _pek(r: Vector2i) -> void:
	if opptatt or dialog.visible or r == _pekt: return
	_pekt = r
	_vis_info(beskriv(r.x, r.y))
	var inne := Motor.inside(r.x, r.y)
	var i := Motor.idx(r.x, r.y)
	if not valgt:
		sti = _bysti()
		if vei and not vei.plan and inne:
			var p: Dictionary = vei.legger.find(i)
			if p:
				sti = p.route
				if p.tiles: _info.text += " · " + veitekst(by, p)
	else:
		var u := valgt
		sti = Array(Motor.path_to(u, r.x, r.y)) if not u.T.fixed and inne and (r.x != u.x or r.y != u.y) and not Motor.target(u, i) and not Motor.breach(u, i) else []
	kart.merk()

func _klikk(r: Vector2i, tving: bool) -> void:
	var x := r.x
	var y := r.y
	_pekt = Vector2i(-1, -1)
	if opptatt or not Motor.inside(x, y): return
	var i := Motor.idx(x, y)
	if vei:
		_velg_vei(i)
		return
	if plass:
		_velg_plass(i)
		return
	if sikte and valgt and valgt.T.nuke:
		_velg_atommål(i)
		return
	var her := Motor.at(i).filter(func(v: Enhet) -> bool: return v.o == ME)
	var c := Motor.city_at(i)
	var u: Enhet = null if valgt and valgt.T.fixed else valgt
	if u and (tving or sikte):
		sikte = false
		_send(u, x, y)
	elif u and not u.on and Motor.dist(u, r) == 1 and not c and Motor.ship_with_room(i, ME, u.T): flytt(u, x, y)
	elif c and c.owner == ME: velg_by(c)
	elif her:
		var alle := []
		for v: Enhet in her:
			alle.append(v)
			alle.append_array(v.hold)
		velg(alle[(alle.find(valgt) + 1) % alle.size()], false)
	elif u: _send(u, x, y)
	else: _vis_info(beskriv(x, y))

const PILER := { KEY_UP: Vector2i(0, -1), KEY_DOWN: Vector2i(0, 1), KEY_LEFT: Vector2i(-1, 0), KEY_RIGHT: Vector2i(1, 0), KEY_KP_8: Vector2i(0, -1), KEY_KP_2: Vector2i(0, 1), KEY_KP_4: Vector2i(-1, 0), KEY_KP_6: Vector2i(1, 0), KEY_KP_7: Vector2i(-1, -1), KEY_KP_9: Vector2i(1, -1), KEY_KP_1: Vector2i(-1, 1), KEY_KP_3: Vector2i(1, 1) }
const TASTER := { KEY_N: "next", KEY_G: "goto", KEY_U: "explore", KEY_V: "sentry", KEY_O: "skip", KEY_B: "fort", KEY_S: "shoot", KEY_H: "home", KEY_J: "intercept", KEY_K: "lay", KEY_R: "sweep", KEY_ESCAPE: "overview" }

func _input(e: InputEvent) -> void:
	if not e is InputEventKey or not e.pressed or e.ctrl_pressed or e.alt_pressed or e.meta_pressed: return
	var k: Key = e.keycode
	if k == KEY_F and not e.echo:
		fullskjerm()
		get_viewport().set_input_as_handled()
		return
	if k == KEY_M and not e.echo:
		Lyd.dempet = not Lyd.dempet
		Lyd.lagre()
		toast("Lyden er av. Trykk M for å slå den på." if Lyd.dempet else "Lyden er på.")
		if dialog.lyd_åpen(): dialog.lyd()
		get_viewport().set_input_as_handled()
		return
	if dialog.visible:
		if k == KEY_ESCAPE:
			dialog.lukk()
			get_viewport().set_input_as_handled()
		return
	if not Motor.klar: return
	if PILER.has(k):
		var d: Vector2i = PILER[k]
		if valgt:
			sti = []
			flytt(valgt, valgt.x + d.x, valgt.y + d.y)
		elif not opptatt: kart.skyv(Vector2(d) * 3)
	elif k == KEY_ENTER or k == KEY_KP_ENTER:
		if e.echo or get_viewport().gui_get_focus_owner() is Button: return
		avslutt_runde()
	elif TASTER.has(k): utfør(TASTER[k])
	elif k == KEY_L and valgt: utfør("load" if valgt.T.cap else "board")
	elif k == KEY_C and (valgt or by):
		var q = valgt if valgt else by
		kart.sentrer(Vector2(q.x, q.y))
	else: return
	get_viewport().set_input_as_handled()
