class_name Dialogvindu extends Control
## Startskjerm, kamprapport, forskning, rikene og hjelp. Ligger over hele vinduet og stenger for kartet.

signal lukket

var s: Spill
var _ramme := PanelContainer.new()
var _rull := ScrollContainer.new()
var _innhold := VBoxContainer.new()
var _bunn := HFlowContainer.new()
var _kan_lukkes := true


func _init() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var slør := ColorRect.new()
	slør.color = Color(0.02, 0.025, 0.03, 0.72)
	slør.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(slør)
	var midt := CenterContainer.new()
	midt.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(midt)
	var b := Stil.fyll(Stil.PANEL)
	b.set_border_width_all(1)
	b.border_color = Stil.KANT
	b.shadow_color = Color(0, 0, 0, 0.55)
	b.shadow_size = 24
	b.set_content_margin_all(1)
	_ramme.add_theme_stylebox_override("panel", b)
	midt.add_child(_ramme)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	_ramme.add_child(v)
	_rull.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(_rull)
	_innhold.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_innhold.add_theme_constant_override("separation", 8)
	_rull.add_child(_innhold)
	var m := MarginContainer.new()
	for k in ["left", "right"]: m.add_theme_constant_override("margin_" + k, 20)
	for k in ["top", "bottom"]: m.add_theme_constant_override("margin_" + k, 14)
	m.add_child(_bunn)
	v.add_child(m)
	_innhold.minimum_size_changed.connect(_mål)
	resized.connect(_mål)

func _mål() -> void: # så høyt som innholdet, men aldri høyere enn vinduet
	_rull.custom_minimum_size = Vector2(minf(700, size.x - 40), minf(_innhold.get_combined_minimum_size().y, size.y - 120))

func _åpne(deler: Array, knapper: Array, plakat := false, kan_lukkes := true) -> void:
	_kan_lukkes = kan_lukkes
	for n in _innhold.get_children() + _bunn.get_children():
		n.get_parent().remove_child(n)
		n.queue_free()
	if plakat:
		var r := TextureRect.new()
		r.texture = load("res://grafikk/plakat.png")
		r.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		r.custom_minimum_size.y = 255
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_innhold.add_child(r)
	var m := MarginContainer.new()
	for l: Array in [["left", 20], ["right", 20], ["top", 16]]: m.add_theme_constant_override("margin_" + l[0], l[1])
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	for n: Control in deler: v.add_child(n)
	m.add_child(v)
	_innhold.add_child(m)
	for k: Button in knapper: _bunn.add_child(k)
	visible = true
	_mål()
	_rull.set_deferred("scroll_vertical", 0)
	var første: Button = knapper[0]
	(func() -> void: if første.is_inside_tree(): første.grab_focus()).call_deferred()

func lukk() -> void:
	if not visible or not _kan_lukkes: return
	visible = false
	lukket.emit()

func _lukkeknapp() -> Button:
	return Stil.knapp("Lukk", lukk)


# ---------- Start og slutt ----------
func start() -> void:
	var valg := VBoxContainer.new()
	for g: Array in [["størrelse", "size", "Verden", { "liten": "Liten", "middels": "Middels", "stor": "Stor" }], ["antall", "rivals", "Motstandere", { 1: "1", 2: "2", 3: "3" }], ["grad", "diff", "Motstand", { "lett": "Lett", "normal": "Normal", "hard": "Hard", "brutal": "Brutal" }]]:
		var h := HBoxContainer.new()
		var t := Stil.tekst(g[2], 15, true)
		t.custom_minimum_size.x = 120
		t.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		h.add_child(t)
		var gruppe := ButtonGroup.new()
		for k in g[3]:
			var b := Stil.knapp(g[3][k], func() -> void: s.oppsett[g[1]] = k)
			b.toggle_mode = true
			b.button_group = gruppe
			b.custom_minimum_size.x = 80
			b.set_pressed_no_signal(s.oppsett[g[1]] == k)
			h.add_child(b)
		valg.add_child(h)
	valg.add_child(_fasevalg())
	var knapper := [Stil.knapp("Start nytt spill", s.nytt_spill, "Viktig")]
	if Motor.klar:
		var fortsett := Stil.knapp("Fortsett spillet", lukk)
		knapper.insert(0 if not Motor.over else 1, fortsett)
	knapper.append(Stil.knapp("Lyd", lyd.bind(true)))
	knapper.append(Stil.knapp("Avslutt", s.avslutt))
	_åpne([Stil.tittel("Emperor", 60), Stil.tekst("Én by, to infanterienheter og et mørkt kart. Utforsk, innta byer, bygg flåten og ta verden før de andre gjør det.", 15), valg], knapper, true, Motor.klar)

## Hvilke faser spillet skal inneholde. Minst én må være med.
func _fasevalg() -> Control:
	var h := HBoxContainer.new()
	var t := Stil.tekst("Faser", 15, true)
	t.custom_minimum_size.x = 120
	t.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	h.add_child(t)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var g := GridContainer.new()
	g.columns = 2
	v.add_child(g)
	var om := Stil.tekst("", 13)
	var vis := func() -> void:
		var valgt: Array = s.oppsett.eras
		om.text = "Spillet inneholder alle fasene." if valgt.size() == Motor.ERAS.size() else "Teknologi og enheter fra fasene du har slått av, finnes ikke i spillet%s. Det gjelder også motstanderne." % ("" if valgt.has(4) else ", og heller ikke uran")
	for e in range(1, Motor.ERAS.size() + 1):
		var b := Stil.knapp("%d. %s" % [e, Motor.ERAS[e - 1].n], func() -> void: pass)
		b.toggle_mode = true
		b.custom_minimum_size.x = 170
		b.set_pressed_no_signal(s.oppsett.eras.has(e))
		b.toggled.connect(func(på: bool) -> void:
			var l: Array = s.oppsett.eras
			if på and not l.has(e): l.append(e)
			elif not på and l.size() > 1: l.erase(e)
			elif not på: b.set_pressed_no_signal(true)
			l.sort()
			vis.call())
		g.add_child(b)
	vis.call()
	v.add_child(om)
	h.add_child(v)
	return h

func slutt() -> void:
	var O := Motor.over
	var vant: bool = O.winner == Spill.ME
	var hva := "%s dominerer verden" % Motor.players[O.winner].name
	if vant: hva = "Alle rivaler er knust" if O.how == "erobring" else "Du kontrollerer minst %s av byene" % Spill.pct(Motor.WIN_SHARE)
	_åpne([Stil.tittel("Verden er din" if vant else "Riket ditt har falt"), Stil.tekst("%s etter %s." % [hva, Spill.runder(Motor.turn)]), _riketabell()], [Stil.knapp("Nytt spill", start, "Viktig"), _lukkeknapp()])


# ---------- Kamprapport ----------
func kamper() -> void:
	var ME := Spill.ME
	var egne := Motor.battles.filter(func(b: Dictionary) -> bool: return b.a == ME or b.d == ME)
	var andre := Motor.battles.filter(func(b: Dictionary) -> bool: return b.a != ME and b.d != ME)
	var n := egne.filter(func(b: Dictionary) -> bool: return b.a != ME).size()
	var l: Array = [Stil.tittel("Kamper siden sist"), Stil.tekst("%s Klikk en kamp for å se stedet på kartet." % ("Du ble angrepet %d %s." % [n, "gang" if n == 1 else "ganger"] if n else "Ingen angrep på deg."))]
	for g: Array in [["Dine kamper", egne], ["Andre kamper du har sett", andre]]:
		if not g[1]: continue
		l.append(Stil.undertittel(g[0]))
		for b: Dictionary in g[1]: l.append(_kamp(b, g[1] == egne))
	_åpne(l, [_lukkeknapp()])

func _side(o: int, t: String, by: String) -> Control:
	var h := HBoxContainer.new()
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.size_flags_stretch_ratio = 1
	if t or by: h.add_child(Stil.ikon(t if t else "by", o, 32))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(Stil.tittel(("Nøytral" if t or by else "Ukjent") if o < 0 else "Du" if o == Spill.ME else Motor.players[o].name, 20))
	v.add_child(Stil.tekst(Motor.TYPES[t].n if t else by if by else "Ukjent enhet", 13))
	h.add_child(v)
	return h

func _kamp(b: Dictionary, egen: bool) -> Control:
	var by := Motor.cities[b.city].name if b.city >= 0 else ""
	var v := VBoxContainer.new()
	var h := HBoxContainer.new()
	h.add_child(_side(b.a, b.at, ""))
	var mot := Stil.tekst("mot", 15)
	mot.autowrap_mode = TextServer.AUTOWRAP_OFF
	mot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	h.add_child(mot)
	h.add_child(_side(b.d, b.dt, "" if b.dt else by))
	v.add_child(h)
	v.add_child(Stil.tekst(("I %s. " % by if b.dt and by else "") + b.text, 13))
	var bra: bool = (b.a if b.win == "a" else b.d) == Spill.ME
	return Stil.innholdsknapp(v, func() -> void: s.vis_kamp(Vector2(b.x, b.y)), "Andre" if not egen else "God" if bra else "Tap")


# ---------- Forskning ----------
func forskning() -> void:
	var P := Motor.players[Spill.ME]
	var fri := Motor.open(Spill.ME)
	var nåfase := Motor.era(Spill.ME)
	var l: Array = [Stil.tittel("Forskning"), Stil.tekst("%d poeng spart, +%d per runde. Byer gir ett poeng hver, observatorier gir to." % [P.rp, Motor.science(Spill.ME)])]
	var ruter := {}
	for k in Motor.eras.size():
		var e: int = Motor.eras[k]
		var før: int = Motor.eras[k - 1] if k else 0
		var E: Dictionary = Motor.ERAS[e - 1]
		var igjen: int = Motor.ERAS[før - 1].need - Motor.known_in(Spill.ME, før) if k else 0
		l.append(Stil.undertittel("Fase %d: %s" % [e, E.n]))
		if e > nåfase: l.append(Stil.tekst("Åpnes med %d %s fra fase %d." % [igjen, "teknologi til" if igjen == 1 else "teknologier til", før] if før == nåfase else "Åpnes etter fase %d." % før))
		var g := GridContainer.new()
		g.columns = 3
		g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ruter[e] = g
		l.append(g)
	for k: String in Motor.TECHS:
		var t: Dictionary = Motor.TECHS[k]
		if not ruter.has(t.era): continue
		var ferdig := P.tech.has(k)
		var nå := P.goal == k
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 2)
		v.add_child(Stil.tittel(t.n, 20))
		v.add_child(Stil.tekst(t.d, 13))
		var status := "Ferdig" if ferdig else "Forskes på nå" if nå else "%d poeng" % t.cost
		v.add_child(Stil.tekst(status, 13, true))
		if not ferdig and not fri.has(k):
			var mangler: Array = Motor.reqs(k).filter(func(r: String) -> bool: return not P.tech.has(r)).map(func(r: String) -> String: return Motor.TECHS[r].n.to_lower())
			if mangler: v.add_child(Stil.tekst("Krever " + " og ".join(mangler), 13))
		var p := Stil.innholdsknapp(v, s.velg_forskning.bind(k), "Ferdig" if ferdig else "Aktiv" if nå else "")
		p.size_flags_vertical = Control.SIZE_FILL
		(p.get_child(0) as Button).disabled = not fri.has(k)
		ruter[t.era].add_child(p)
	_åpne(l, [_lukkeknapp()])


## Enhetene som krever en forekomst, som tekst
func _brukere(k: String) -> String:
	var l := Motor.TYPES.keys().filter(func(t: String) -> bool: return Motor.TYPES[t].krev.has(k) and Motor.in_game(t)).map(func(t: String) -> String: return Motor.low(Motor.TYPES[t].n))
	return ", ".join(l) if l else "ingen i dette spillet"

# ---------- Rikene ----------
func _tabell(hode: Array, rader: Array) -> GridContainer:
	var g := GridContainer.new()
	g.columns = hode.size()
	g.add_theme_constant_override("h_separation", 18)
	for q: String in hode: g.add_child(Stil.tekst(q, 14, true))
	for r: Array in rader:
		for q in r: g.add_child(q if q is Control else Stil.tekst(str(q)))
	for k in g.get_child_count():
		(g.get_child(k) as Control).size_flags_stretch_ratio = 2.4 if k % hode.size() == 0 else 1.0
	return g

func _med_ikon(t: String, o: int, navn: String) -> Control:
	var h := HBoxContainer.new()
	h.custom_minimum_size.x = 190
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(Stil.ikon(t, o, 26))
	h.add_child(Stil.tekst(navn))
	return h

func _riketabell() -> Control:
	var jeg := Motor.players[Spill.ME]
	var rader := []
	for p in Motor.players.size():
		var P := Motor.players[p]
		var åpen := p == Spill.ME or not Motor.over.is_empty()
		var n := Motor.city_count(p) if åpen else jeg.mem.values().count(p)
		rader.append([_med_ikon("army", p, P.name + ("" if P.alive else " (knust)")), str(n) if åpen else "%d kjente" % n, P.kills if åpen else "?", P.lost if åpen else "?"])
	return _tabell(["Rike", "Byer", "Felt i kamp", "Tapt"], rader)

func rikene() -> void:
	var l := ["\n".join(Motor.RES.keys().map(func(k: String) -> String: return "[b]%s: %d[/b] (%s for hver)" % [Motor.RES[k].n, Motor.res_count(Spill.ME, k), Motor.RES[k].d]))]
	_åpne([Stil.tittel("Rikene"), _riketabell(), Stil.undertittel("Forekomster"), Stil.rik(l[0]),
		Stil.tekst("Du vinner når alle rivaler er knust, eller når du har %d av %d byer." % [ceili(Motor.cities.size() * Motor.WIN_SHARE), Motor.cities.size()])], [_lukkeknapp()])


# ---------- Lyd ----------
var _lydvalg: Control

func lyd_åpen() -> bool:
	return visible and is_instance_valid(_lydvalg) and _lydvalg.is_inside_tree()

## fra_start gir vei tilbake til startskjermen
var _fra_start := false
func lyd(fra_start := _fra_start and lyd_åpen()) -> void:
	_fra_start = fra_start
	_lydvalg = VBoxContainer.new()
	_lydvalg.add_theme_constant_override("separation", 14)
	for g: Array in [["Musikk", "musikk"], ["Lydeffekter", "effekter"]]:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		var t := Stil.tekst(g[0], 15, true)
		t.custom_minimum_size.x = 120
		t.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		h.add_child(t)
		var r := HSlider.new()
		r.max_value = 1
		r.step = 0.05
		r.value = Lyd.get(g[1])
		r.custom_minimum_size = Vector2(320, 32)
		r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var tall := Stil.tekst(Spill.pct(r.value), 15)
		tall.custom_minimum_size.x = 60
		tall.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		r.value_changed.connect(func(v: float) -> void:
			Lyd.set(g[1], v)
			Lyd.bruk()
			tall.text = Spill.pct(v))
		r.drag_ended.connect(func(_endret: bool) -> void:
			Lyd.lagre()
			if g[1] == "effekter": Lyd.spill("gevaer1"))
		r.focus_exited.connect(Lyd.lagre) # endret med piltastene
		h.add_child(r)
		h.add_child(tall)
		_lydvalg.add_child(h)
	var bryter := Stil.knapp("Slå på lyden" if Lyd.dempet else "Slå av lyden", func() -> void:
		Lyd.dempet = not Lyd.dempet
		Lyd.lagre()
		lyd())
	var tilbake := Stil.knapp("Tilbake", start) if fra_start else _lukkeknapp()
	_åpne([Stil.tittel("Lyd"), Stil.tekst("Lyden er slått av." if Lyd.dempet else "Valgene huskes til neste gang. Tasten M slår all lyd av og på."), _lydvalg], [tilbake, bryter], false, not fra_start or Motor.klar)


# ---------- Hjelp ----------
## Avsnitt i hjelpen som bare vises når fasen er med i spillet
const FASEHJELP := { "Missilkryssere": 3, "Jetjagere": 3, "Jagerbombere": 3, "Rakettbatterier": 3, "Kystbatterier": 3, "Miner": 2, "Minerydding.": 2, "Jernbaneartilleri": 2, "Torpedobombere": 2, "Overvåkingsfly": 2, "Uran": 4, "Atomubåter": 4, "Satellitter": 4, "Atommissiler": 4, "Missilforsvar": 4 }

func hjelp() -> void:
	var M := Motor
	var T := M.TYPES
	var pp := func(n: float) -> String: return "%d prosentpoeng" % roundi(n * 100)
	var grader := []
	for k in M.GRADES.size(): grader.append("%s (%d)" % [M.GRADES[k].to_lower(), M.RANKS[k].xp])
	var ranger := M.RANKS.map(func(r: Dictionary) -> String: return "%s (%d)" % [r.n.to_lower(), r.xp])
	var avsnitt := [
		"[b]Utforsk.[/b] Kartet er mørkt til enhetene dine har vært der. Velg en enhet og trykk Utforsk, så går den selv.",
		"[b]Infanteri og panser[/b] er de eneste som kan innta byer, sikre forekomster og befeste seg. Panser går dobbelt så langt, har styrke %d mot %d og %s bedre treffsjanse, og er like mye vanskeligere å treffe. Til gjengjeld koster det %d poeng mot %d." % [T.tank.hp, T.army.hp, pp.call(T.tank.pow), T.tank.cost, T.army.cost],
		"[b]Innta byer.[/b] Er byen forsvart, må forsvarerne slås ut først. Lykkes stormingen, overlever enheten, får 3 erfaringspoeng og blir garnison. Mislykkes den, går enheten tapt.",
		"[b]Forsvarsverk[/b] bygges i byen i inntil %d nivåer, til %s poeng. Hvert nivå gir angriperne %s dårligere treffsjanse mot garnisonen og gjør stormingen %s vanskeligere. På nivå %d er sjansen for å storme byen bare en firedel. Artilleri og bombefly kan ødelegge ett nivå per runde. Faller byen, går ett nivå tapt." % [M.WALL.size(), ", ".join(M.WALL.map(str)), pp.call(M.WALL_HIT), Spill.pct(M.WALL_STORM), M.WALL.size()],
		"[b]Flere i samme rute.[/b] Utenfor byer er det plass til %d enheter i hver rute. Last om bord i skip teller ikke. Den sterkeste forsvarer ruten, men taper den, går alle enhetene i ruten tapt. Det gjelder også i byer og når artilleri skyter." % M.STACK,
		"[b]Bygg.[/b] Klikk en by for å velge produksjon. Byen fortsetter å bygge det samme. Bytter du, mister du halve framdriften.",
		"[b]Industri[/b] er et eget byggevalg i byen. Hvert trinn gir %s mer produksjon, men koster mer enn det forrige. Byen fortsetter til trinn %d eller til du velger noe annet. Faller byen, går ett trinn tapt." % [Spill.pct(M.IND_GAIN), M.INDUSTRY.size()],
		"[b]Kaserne[/b] bygges én gang i en by og koster %d poeng. Infanteri, panser og artilleri som byen bygger etterpå, får %d høyere styrke. Enheter du alt har, endres ikke. Faller byen, går kasernen tapt." % [M.BARRACKS, M.DRILL],
		"[b]Generaler[/b] rekrutteres i byer med kaserne og koster %d poeng. De gir %s bedre treffsjanse til alle andre enheter du har i nærheten, og gjør dem like mye vanskeligere å treffe. Støtten når %d felt og øker med ett felt per grad: %s. Tallene i parentes er erfaringspoeng. Generalen får poeng når enheter den støtter, er i kamp: 3 for seier, ellers 1. Flere generaler på samme sted gir ikke mer. En general kan ikke angripe, innta byer eller gi støtte fra et skip, og går tapt som andre enheter." % [T.general.cost, pp.call(M.GENERAL.hit), M.GENERAL.range, ", ".join(grader)],
		"[b]Vei.[/b] Velg Vei i en by og klikk på ruten eller byen den skal gå til. Klikk én gang til, eller trykk Bygg veien, for å bekrefte. Slette koster %d poeng per rute, skog %d, myr %d og fjell %d. Byen bygger rute for rute og går så tilbake til det den bygget før. Landenheter går dobbelt så langt mellom ruter med vei som på slette, også gjennom skog, myr og fjell. Fiender kan bruke veiene dine." % [M.ROAD[1], M.ROAD[2], M.ROAD[4], M.ROAD[3]],
		"[b]Jernbane[/b] bygges på samme måte som vei, men koster %d ganger så mye: slette %d, skog %d, myr %d og fjell %d. Landenheter går dobbelt så langt mellom ruter med jernbane som på vei, altså %d ruter for hvert bevegelsespoeng. Jernbane kan legges der det alt går vei, og ruten virker da som begge deler. Byer knytter sammen både veier og jernbaner. Fiender kan bruke jernbanen din." % [M.RAIL, M.ROAD[1] * M.RAIL, M.ROAD[2] * M.RAIL, M.ROAD[4] * M.RAIL, M.ROAD[3] * M.RAIL, roundi(1 / M.RAIL_MV)],
		"[b]Fjell[/b] har tre høyder. Lave, grønne fjell gir forsvareren %s fordel. Brune fjell på høyde 2 gir %s, men koster %d ekstra bevegelsespoeng. Har enheten for lite igjen, trekkes resten fra neste runde. Fjell med snø er for høye: Bare fly kan passere, og der kan det verken bygges vei, jernbane eller stasjoner. Vei og jernbane over høyde 1 og 2 gir vanlig fart." % [pp.call(M.HILL_HIT[1]), pp.call(M.HILL_HIT[2]), M.HIGH_MV],
		"[b]Myr[/b] stanser alle landenheter: Den som går inn i en myr, har brukt opp bevegelsen for runden. Den som står der, er lettere å treffe, og angriperen får %s bedre treffsjanse. Med vei eller jernbane gjennom myra går enhetene med vanlig fart, men er like utsatt." % pp.call(M.BOG_HIT),
		"[b]Elver[/b] går mellom rutene. Å krysse en elv koster landenheter %d ekstra bevegelsespoeng. Har enheten for lite igjen, trekkes resten fra neste runde. Landenheter som angriper over en elv, treffer %s dårligere. Det gjelder også når de stormer byer, men ikke artilleri, fly og skip. Går det vei eller jernbane på begge sider, er det bro der. Da koster kryssingen ikke noe ekstra, men forsvareren beholder fordelen." % [M.RIVER_MV, pp.call(M.RIVER_HIT)],
		"[b]Festninger[/b] bygges i en by og plasseres på kartet som en radarstasjon. Alle enhetene i ruten blir vanskeligere å treffe: %s for hvert nivå, i tillegg til terrenget. Velg Festning på nytt og klikk på en du har, for å utvide den til nivå 2 og 3. Nivåene koster %s poeng. Artilleri og bombefly kan ta ett nivå per runde. Det siste nivået forsvinner først når festningen slås ut." % [pp.call(M.FORTRESS_HIT), ", ".join(M.FORTRESS.map(str))],
		"[b]Befest.[/b] Infanteri og panser bruker én hel runde på å grave seg ned. Har enheten alt gått, starter arbeidet neste runde. Angripere treffer da %s sjeldnere. Stillingen forlates når enheten flytter eller angriper." % pp.call(M.DUG),
		"[b]Artilleri[/b] skyter to salver hvis det ikke har flyttet i runden, og blir aldri truffet tilbake. Rekkevidden er to felt, og forskning gir tre og fire. Målet må være synlig for en av enhetene dine. I stedet for garnisonen kan artilleriet skyte på byens forsvarsverk. Artilleri kan ikke innta byer.",
		"[b]Erfaring.[/b] Å delta i kamp gir 1 poeng, seier gir 3. Rangene er %s. Hver rang over rekrutt gir %s bedre treffsjanse og gjør enheten like mye vanskeligere å treffe. Gule merker på kartet viser rangen." % [", ".join(ranger), pp.call(M.RANK_HIT)],
		"[b]Kryss havet.[/b] Bygg transportskip i en havneby, trykk Last om bord, seil til kysten og gå i land fra skipet.",
		"[b]Skip i havn[/b] er svært sårbare når landenheter angriper byen. Angriperen treffer %s oftere, hvert treff gir %d ganger så mye skade, og skipet gjør bare %d i skade tilbake. Er garnisonen sterkere enn skipet, er det den som forsvarer byen. Angrep fra skip og fly påvirkes ikke." % [pp.call(M.PORT.hit), M.PORT.dmg, M.PORT.own],
		"[b]Missilkryssere[/b] krever Styrte missiler, som krever Masseproduksjon og Luftvernraketter. De koster %d poeng og er sterkere enn slagskip. Én gang per runde sender de %d missiler mot et synlig mål på land eller sjø inntil %d felt unna, med %d i skade per treff og uten å bli truffet tilbake. Det koster to felt bevegelse, og krysseren kan flytte seg før og etter. Den skyter også på fiendtlige fly som et SAM-batteri og oppdager ubåter som en destroyer." % [T.cruiser.cost, T.cruiser.shots, T.cruiser.missile, T.cruiser.dmg],
		"[b]Fly[/b] må lande i egen by, på flyplass eller på hangarskip før drivstoffet er slutt. Bombefly og overvåkingsfly kan ikke lande på hangarskip.",
		"[b]Flyplass[/b] krever Flyvning. Den bygges i en by og plasseres på kartet som en radarstasjon, og har plass til %d fly. Fly som lander der, får fylt drivstoff. Ødelegges flyplassen, går flyene på den tapt." % T.airfield.cap,
		"[b]Bombefly[/b] krever forskning. De bomber fra naboruten, én gang per runde: enheter, stasjoner, selve byen, forsvarsverket eller kasernen. Et treff på forsvarsverket ødelegger ett nivå, mens kasernen går tapt og må bygges på nytt. Enheter som alt er trent der, beholder styrken. Bombeflyet har bare halv risiko for å bli truffet når det angriper. Møter det jagerfly, gjelder vanlige regler begge veier. Det kan lande på flyplass, men ikke på hangarskip.",
		"[b]Avskjæring.[/b] Jagerfly og jetjagere i en by, på flyplass eller på hangarskip kan settes til å avskjære med J. Da rykker de ut av seg selv mot fiendtlige fly du kan se, innen %d felt for jagerfly og %d for jetjagere, én gang per runde, og kampen går til ett av flyene er skutt ned. Mot bombefly, torpedobombere og overvåkingsfly treffer de %s bedre. Ordren gjelder til du flytter flyet. Radarstasjoner gjør at du ser flyene tidligere." % [T.fighter.guard, T.jet.guard, pp.call(M.SCRAMBLE.hit)],
		"[b]Jetjagere[/b] krever Jetmotorer. De har styrke %d mot jagerflyets %d, %s bedre treffsjanse, og flyr %d felt per runde." % [T.jet.hp, T.fighter.hp, pp.call(T.jet.pow), T.jet.mv],
		"[b]Jagerbombere[/b] krever Jagerbombere i forskningen. De bomber det samme som bombefly, kan angripe fly i lufta og kan lande på hangarskip. Jagerfly har ingen fordel når de avskjærer dem. Også de har ett angrep per runde.",
		"[b]Rakettbatterier[/b] krever Rakettartilleri. De sender %d raketter inntil %d felt, og blir aldri truffet tilbake. Hver rakett treffer %s sjeldnere enn en salve fra artilleriet, og de kan ikke skyte på forsvarsverk eller festninger. Som artilleri må de stå stille i runden de skyter." % [T.rocket.shots, T.rocket.gun, pp.call(-T.rocket.pow)],
		"[b]Kystbatterier[/b] krever Kystmissiler og plasseres som en radarstasjon. De skyter av seg selv på fiendtlige skip som seiler eller angriper innen %d felt, inntil %d ganger per runde. Hvert skudd treffer med %s sjanse og gjør %d i skade. De kan ikke treffe skip i havn eller ubåter du ikke ser. Røde rammer viser kjente batterier når du har valgt et skip." % [M.COAST.range, M.COAST.shots, Spill.pct(M.COAST.hit), M.COAST.dmg],
		"[b]Miner[/b] krever Minekrig. Pionerer legger dem på land og minefartøy til havs, med Legg mine (K) i ruten de står på. De har med %d miner og fyller opp ved rundestart i en egen by eller havneby. Miner er skjult for fienden. Går en fiende inn i ruten, går minen av med %s sjanse, gjør %d i skade på land og %d til havs, og stanser enheten for runden. Går den ikke av, blir den liggende, men er oppdaget. Egne enheter og fly går trygt." % [T.pioneer.mines, Spill.pct(M.MINE.hit), M.MINE.land, M.MINE.sea],
		"[b]Minerydding.[/b] Pionerer og minefartøy ser skjulte miner innen %d felt. Stå på naboruten og velg Rydd mine (R), eller klikk på minen. Det lykkes alltid, men tar resten av runden. Veivalget går utenom kjente miner der det finnes en rimelig omvei, og marsjordrer stanser foran dem." % M.MINE.see,
		"[b]Jernbaneartilleri[/b] krever Jernbaneartilleri i forskningen og bygges i byer der det går jernbane ut fra byen. Det skyter %d granater inntil %d felt med %d i skade per treff, og kan også skyte på forsvarsverk. Det kan bare flytte langs jernbane, kan ikke lastes på skip og må stå stille i runden det skyter." % [T.railgun.shots, T.railgun.gun, T.railgun.dmg],
		"[b]Byskade.[/b] Bombefly kan bombe selve byen. Hvert treff koster %d produksjonspoeng å reparere, opp til %d. Produksjon, forskning og vekst står til skaden er reparert, og det skjer av seg selv. Røyk og branner viser at en by er skadet." % [M.SHELL.dmg, M.SHELL.max],
		"[b]Byer vokser[/b] ett trinn hver %d. runde, til %s. Større byer produserer mer." % [M.GROW, ", ".join(M.eras.map(func(e: int) -> String: return "størrelse %d i fase %d" % [M.CITY_MAX[e - 1], e]))],
		"[b]Torpedobombere[/b] krever Flytorpedoer. De angriper skip til havs fra naboruten, én gang per runde, og gjør %d i skade per treff. Som bombefly har de halv risiko for å bli truffet når de angriper. De kan ikke angripe noe på land, i byer eller i luften." % T.torpedo.sea_dmg,
		"[b]Overvåkingsfly[/b] krever Langdistansefly. De ser %d felt og kan være i luften i inntil %d runder på rad, uansett hvor langt de flyr. Flyet må ha landet i egen by eller på flyplass før den siste runden avsluttes, ellers styrter det. Setter du det på vakt, får du beskjed når det må snu. Flyet er ubevæpnet." % [T.recon.sight, T.recon.fuel],
		"[b]Radarstasjoner og SAM-batterier[/b] bygges i en by og plasseres på en rute inntil %d felt unna. De kan ikke flyttes, forsvarer seg som infanteri og teller som en enhet i ruten. Radaren ser dobbelt så langt som vanlige enheter. SAM krever forskning og skyter av seg selv på fiendtlige fly som flyr innen %d felt, inntil %d ganger per runde med %s treffsjanse. Røde rammer viser kjente fiendtlige batterier når du har valgt et fly." % [M.SITE, M.SAM.range, M.SAM.shots, Spill.pct(M.SAM.hit)],
		"[b]Infiltratører[/b] er usynlige for alle andre enn fiendens egne infiltratører, som ser dem innen %d felt. De avdekker kartet og kan sabotere én installasjon på naboruten per runde: radarstasjoner, SAM-batterier og flyplasser ødelegges, mens festninger mister ett nivå. En fersk infiltratør lykkes i %s av forsøkene, og hver rang gir %s mer." % [T.spy.sight, Spill.pct(M.SPY.sab), pp.call(M.SPY.rank)],
		"[b]Å bli oppdaget.[/b] Står infiltratøren innen %d felt fra en fiendtlig enhet eller by når du avslutter runden, eller saboterer den noe, er sjansen for å forbli skjult %s, og %s mer for hver rang. Mislykkes det, kan fienden se og angripe den til neste runde. Å holde seg skjult nær fienden gir 1 erfaringspoeng, og vellykket sabotasje gir 3. Går en fiende inn i ruten, prøver infiltratøren å trekke seg unna." % [M.SPY.near, Spill.pct(M.SPY.hide), pp.call(M.SPY.rank)],
		"[b]Faser.[/b] Ved start velger du hvilke faser spillet skal inneholde. I dette spillet: %s. %sMotstanderne følger de samme fasene." % [", ".join(M.eras.map(func(e: int) -> String: return "%d %s" % [e, M.ERAS[e - 1].n])), "Den neste åpnes når du har forsket fram nok teknologier i den du er i: %s. " % ", ".join(M.eras.slice(0, -1).map(func(e: int) -> String: return "%d i fase %d" % [M.ERAS[e - 1].need, e])) if M.eras.size() > 1 else ""],
		"[b]Jern og olje[/b] er nødvendige for de beste enhetene. Hver forekomst forsyner %d enheter. Jern: %s. Olje: %s. Øverst i vinduet ser du hvor mange som er i bruk, og hvor mange du har forsyning til. Er det brukt opp, kan du ikke bygge flere. Mister du en forekomst, får de nyeste enhetene ikke forsyning, og de blir da ikke reparert. Hver hovedstad har begge deler i nærheten." % [M.SUPPLY, _brukere("jern"), _brukere("olje")],
		"[b]Uran[/b] trengs i siste fase og er sjeldent: én forekomst i nærheten av hver hovedstad og én til et annet sted. Hver forsyner %d enheter: %s. Med Kjernefysikk gir hver også 10 %% mer produksjon i alle byer." % [M.SUPPLY_URAN, _brukere("uran")],
		"[b]Atomubåter[/b] krever Kjernefysikk. De er skjult som vanlige ubåter, går %d felt og sender %d missiler per runde inntil %d felt, på samme måte som missilkryssere." % [T.nsub.mv, T.nsub.shots, T.nsub.missile],
		"[b]Satellitter[/b] krever Satellitter i forskningen og bygges i en by. Hver ser alt i et bånd på %d felt fra nord til sør, og båndet flytter seg %d felt østover hver runde. Ubåter og infiltratører er fortsatt skjult. En satellitt virker i %d runder, og du kan ha %d om gangen. Stiplede linjer viser båndet." % [M.SAT.width, M.SAT.step, M.SAT.rounds, M.SAT.max],
		"[b]Atommissiler[/b] krever Kjernefysikk og Satellitter først. Missilet bygges som en missilsilo og plasseres på kartet. Velg siloen, trykk Velg mål (S), klikk på en utforsket rute, og klikk på den igjen for å skyte. Missilet treffer når runden kommer tilbake til den som skjøt, så alle får en runde på å flytte seg unna. Alt i ruten går tapt, enheter på naborutene tar %d i skade, og en by mister %d størrelser, industri, forsvarsverk og kaserne. Byen bytter ikke eier. Siloen er brukt opp, og kan ødelegges før den skyter." % [M.NUKE.dmg, M.NUKE.size],
		"[b]Missilforsvar[/b] plasseres på kartet og prøver å stanse hvert fiendtlige atommissil som skal treffe innen %d felt. Sjansen er %s for hvert batteri, så flere batterier gir bedre vern." % [M.ABM.range, Spill.pct(M.ABM.hit)],
		"[b]Forekomster[/b] sikres ved at infanteri eller panser går over dem. [b]Skog, fjell og byer[/b] gir forsvareren en fordel. Skadde enheter repareres raskest i byer.",
		"[b]Motstand.[/b] Byene til motstanderne produserer %s på lett, %s på normal, %s på hard og %s på brutal. På lett spiller de også enklere. På brutal forsker de %s raskere og starter med to infanterienheter og en panser ekstra." % [Spill.pct(M.DIFF.lett), Spill.pct(M.DIFF.normal), Spill.pct(M.DIFF.hard), Spill.pct(M.DIFF.brutal), Spill.pct(M.BRUTAL.science - 1)],
		"[b]Ny runde.[/b] Har de andre angrepet deg, eller har du sett dem kjempe, får du først en liste over kampene med resultat. Du finner den igjen i oversikten (Esc). Byer som nettopp er ferdige, vises først, én om gangen. Velg ny produksjon eller fortsett med den samme. Deretter får enhetene fokus.",
	]
	var l: Array = [Stil.tittel("Slik spiller du")]
	for a: String in avsnitt:
		if M.eras.has(FASEHJELP.get(a.get_slice("]", 1).get_slice("[", 0), M.eras[0])): l.append(Stil.rik(a))
	l.append(Stil.undertittel("Styring"))
	l.append(Stil.rik("Klikk en enhet for å velge den, klikk et felt for å sende den dit. Bruk Gå til eller høyreklikk når målet er en egen by eller enhet. Dra for å flytte kartet, rull for å zoome."))
	l.append(Stil.rik("[b]Piltaster[/b] og [b]numerisk[/b] flytt, [b]N[/b] neste, [b]G[/b] gå til, [b]U[/b] utforsk, [b]V[/b] vakt, [b]B[/b] befest, [b]S[/b] skyt på beste mål eller saboter, [b]O[/b] hopp over, [b]L[/b] last, [b]H[/b] til nærmeste by, [b]J[/b] avskjær, [b]K[/b] legg mine, [b]R[/b] rydd mine, [b]C[/b] sentrer, [b]F[/b] fullskjerm, [b]M[/b] lyd av og på, [b]Esc[/b] oversikt, [b]Enter[/b] avslutt runde"))
	l.append(Stil.undertittel("Enheter"))
	l.append(_tabell(["Enhet", "Pris", "Styrke", "Skade", "Fart"], T.keys().filter(M.in_game).map(func(k: String) -> Array: return [_med_ikon(k, Spill.ME, T[k].n), T[k].cost, T[k].hp, T[k].dmg, T[k].mv])))
	_åpne(l, [_lukkeknapp()])
