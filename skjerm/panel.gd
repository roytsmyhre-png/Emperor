class_name Sidepanel extends ScrollContainer
## Panelet til høyre: valgt enhet, valgt by, valg på kartet eller oversikten.

var s: Spill
var boks := VBoxContainer.new()
var _venter := false
var _til_topps := false


func _init() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for k in ["left", "right", "top", "bottom"]: m.add_theme_constant_override("margin_" + k, 12)
	m.add_child(boks)
	add_child(m)

## Bygger panelet på nytt etter at pågående knappetrykk er ferdig behandlet
func oppdater(til_topps := false) -> void:
	_til_topps = _til_topps or til_topps
	if _venter: return
	_venter = true
	_bygg.call_deferred()

func legg(n: Control) -> void:
	boks.add_child(n)

func _bygg() -> void:
	_venter = false
	if s.opptatt and boks.get_child_count(): return # motstanderne regner
	for n in boks.get_children():
		boks.remove_child(n)
		n.queue_free()
	if _til_topps:
		_til_topps = false
		scroll_vertical = 0
	if s.valgt: _enhet(s.valgt)
	elif s.by and s.plass: _stasjon(s.by)
	elif s.by and s.vei: _vei(s.by)
	elif s.by and s.by.owner == Spill.ME: _by(s.by)
	else:
		_oversikt()
		return
	legg(Stil.knapp("Oversikt (Esc)", s.utfør.bind("overview")))

func _hode(t: String, størrelse: int, navn: String, under: String) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.add_child(Stil.ikon(t, Spill.ME, størrelse))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(Stil.tittel(navn))
	if under: v.add_child(Stil.tekst(under))
	h.add_child(v)
	legg(h)


# ---------- Enhet ----------
func _enhet(u: Enhet) -> void:
	var M := Motor
	var i := M.idx(u.x, u.y)
	var her := M.city_at(i)
	var hvor := s.om_bord(u) if u.on else "i " + her.name if her else ""
	_hode(u.figur(), 60, u.navn(), ", ".join([M.title(u), hvor].filter(func(q: String) -> bool: return q != "")))
	legg(Stil.tekst(u.T.d))
	legg(Stil.tekst("Styrke %d av %d%s" % [u.hp, M.max_hp(u), ", trent i kaserne" if u.drill else ""]))
	legg(Stil.måler(float(u.hp) / M.max_hp(u)))
	var l := "Bevegelse %s av %d" % [Spill.tall(maxf(0, u.mv)), M.max_mv(u)]
	if u.mv < 0: l += ". Krevende terreng tar %s av neste runde" % Spill.tall(-u.mv)
	if u.T.aa or u.T.coast:
		var V: Dictionary = M.SAM if u.T.aa else M.COAST
		var skudd := "%d av %d. Rekkevidde %d felt" % [u.sh, V.shots, V.range]
		l = l + ". Skudd igjen mot fly: " + skudd if u.T.missile else "Skudd igjen denne runden: " + skudd
	elif u.T.fixed: l = "Ser %d felt" % M.sight(u)
	if u.T.rounds:
		if u.on or her: l += ", klar for %d runder i luften" % u.T.fuel
		elif u.fuel > 1: l += ". Kan være i luften i %d runder, medregnet denne" % u.fuel
		else: l += ". Må lande før runden avsluttes"
		l += ". Ser %d felt" % M.sight(u)
	elif u.T.fuel: l += ", drivstoff %d av %d" % [u.fuel, u.T.fuel]
	if u.T.cap: l += ", %s %d av %d" % ["fly" if u.T.fixed else "last", u.hold.size(), u.T.cap]
	if u.ord == "goto": l += ". Har marsjordre"
	legg(Stil.tekst(l))
	if u.t == "fortress":
		legg(Stil.melding("Den som angriper ruten, treffer %d prosentpoeng dårligere." % roundi(M.FORTRESS_HIT * 100 * u.lvl)))
		legg(Stil.tekst("Velg Festning i en by innen %d felt og klikk her for å utvide til nivå %d. Det koster %d poeng." % [M.SITE, u.lvl + 1, M.FORTRESS[u.lvl]] if u.lvl < M.FORTRESS.size() else "Høyeste nivå."))
	if M.unsupplied(u.o).has(u.id): legg(Stil.melding("Mangler forsyning av %s, og blir ikke reparert." % M.res_names(u.T.krev.filter(func(k: String) -> bool: return M.used(u.o, k, false) > M.capacity(u.o, k)))))
	_erfaring(u)
	if u.dug: legg(Stil.melding("Befestet. Stillingen gjelder til enheten flytter eller angriper."))
	elif u.ord == "fort": legg(Stil.melding("Befester seg, klar %s." % ("om to runder" if u.ord_n > 1 else "neste runde")))
	if u.ord == "intercept": legg(Stil.melding("Klar til å avskjære. Rykker ut mot fiendtlige fly du kan se innen %d felt, én gang per runde." % u.T.guard))
	if u.t == "abm": legg(Stil.melding("Stanser atommissiler mot mål innen %d felt med %s sjanse." % [M.ABM.range, Spill.pct(M.ABM.hit)]))
	if u.T.nuke: _atommål(u)
	if u.T.stealth: _sabotasje(u)
	if u.T.mines: _miner(u)
	if u.T.once: _bombemål(u)
	elif M.gun_range(u) and not u.on: _skuddmål(u)
	if not u.T.fixed:
		var g := GridContainer.new()
		g.columns = 2
		var valg := [["Gå til (G)", "goto"], ["Utforsk (U)", "explore"], ["Vakt (V)", "sentry"], ["Hopp over (O)", "skip"]]
		valg.append(["Til nærmeste %s (H)" % ("havn" if u.T.dom == Enhetstype.SEA else "by"), "home"])
		if u.T.troop and not u.on and not s.befesting(u): valg.append(["Befest (B)", "fort"])
		if u.T.mines and not u.on:
			valg.append(["Legg mine (K)", "lay"])
			if M.sweeps(u): valg.append(["Rydd mine (R)", "sweep"])
		if M.can_guard(u): valg.append(["Avskjær (J)", "intercept"])
		if u.T.cap and her: valg.append(["Last om bord (L)", "load"])
		if not u.T.cap and not u.on and M.ship_with_room(i, Spill.ME, u.T): valg.append(["Gå om bord (L)", "board"])
		for v: Array in valg:
			var b := Stil.knapp(v[0], s.utfør.bind(v[1]))
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.add_theme_font_size_override("font_size", 18)
			if v[1] == "goto" and s.sikte:
				b.toggle_mode = true
				b.set_pressed_no_signal(true)
			g.add_child(b)
		legg(g)
	var andre := []
	for v: Enhet in M.at(i):
		andre.append(v)
		andre.append_array(v.hold)
	andre = andre.filter(func(v: Enhet) -> bool: return v != u and v.o == Spill.ME)
	if andre:
		legg(Stil.undertittel("På samme felt"))
		_enhetsliste(andre)
	if her: legg(Stil.knapp("Åpne " + her.name, s.velg_by.bind(her)))

func _erfaring(u: Enhet) -> void:
	var M := Motor
	var n := M.level(u)
	var siste := n == M.RANKS.size() - 1
	var fra: int = M.RANKS[n].xp
	legg(Stil.tekst("Erfaring %d poeng%s" % [u.xp, ", høyeste %s" % ("grad" if u.t == "general" else "rang") if siste else ", %s ved %d" % [M.title(u, n + 1).to_lower(), M.RANKS[n + 1].xp]]))
	legg(Stil.måler(1.0 if siste else float(u.xp - fra) / (M.RANKS[n + 1].xp - fra), Kart.GUL))
	if M.power(u): legg(Stil.tekst("Kampkraft: %+d prosentpoeng treffsjanse" % roundi(M.power(u) * 100)))
	var bonus := roundi(M.GENERAL.hit * 100)
	if u.t == "general":
		var støttet := s.mine().filter(func(v: Enhet) -> bool: return v != u and not v.on and M.dist(u, v) <= M.command(u)).size()
		legg(Stil.melding("Gir ingen støtte før generalen er i land." if u.on else "+%d prosentpoeng til andre enheter innen %d felt. Støtter %d nå." % [bonus, M.command(u), støttet]))
	var g := M.leader(u)
	if g: legg(Stil.melding("Støttes av %s, +%d prosentpoeng treffsjanse" % [M.title(g).to_lower(), bonus]))

func _målinfo(foe: Enhet, i: int) -> String:
	var c := Motor.city_at(i)
	return ", ".join(["Styrke %d/%d" % [foe.hp, Motor.max_hp(foe)], s.befesting(foe).to_lower(), "i " + c.name if c else ""].filter(func(q: String) -> bool: return q != ""))

func _bombemål(u: Enhet) -> void:
	var torpedo := u.t == "torpedo"
	legg(Stil.undertittel("Torpedomål" if torpedo else "Bombemål"))
	var l := Motor.strikes(u)
	if u.bombed: legg(Stil.tekst("%s er sluppet for denne runden. Fly hjem." % ("Torpedoen" if torpedo else "Bombene")))
	elif not l and torpedo: legg(Stil.tekst("Fly helt inntil et fiendtlig skip til havs."))
	elif not l: legg(Stil.tekst("Fly helt inntil en fiende eller en fiendtlig by."))
	else:
		for t: Dictionary in l:
			if t.has("what"):
				if t.what == "fortress":
					var f := Motor.fort_at(t.i)
					legg(Stil.linje(Stil.ikon(f.figur(), f.o, 32), "Bomb festning", Spill.pct(t.chance), "Ta ett nivå, nå %d" % f.lvl, s.bomb.bind(u, t.i, t.what)))
					continue
				var c: By = t.city
				if t.what == "city":
					legg(Stil.linje(Stil.ikon("by%d" % c.size, c.owner, 32), "Bomb byen", Spill.pct(t.chance), "%s, stanser produksjonen%s" % [c.name, ". Er alt skadet" if c.dmg else ""], s.bomb.bind(u, t.i, t.what)))
					continue
				var nivå := "gir +%d styrke" % Motor.DRILL if t.what == "barracks" else "nivå %d" % c.wall if t.what == "wall" else "trinn %d" % c.ind
				legg(Stil.linje(Stil.ikon(t.what, c.owner, 32), "Bomb " + Spill.navn(t.what).to_lower(), Spill.pct(t.chance), "%s, %s" % [c.name, nivå], s.bomb.bind(u, t.i, t.what)))
			else: legg(Stil.linje(Stil.ikon(t.foe.t, t.foe.o, 32), ("Angrip " if torpedo else "Bomb ") + Motor.low(t.foe.T.n), Spill.pct(t.chance), _målinfo(t.foe, t.i), s.flytt.bind(u, t.i % Motor.W, t.i / Motor.W, true)))

func _sabotasje(u: Enhet) -> void:
	if u.expo: legg(Stil.melding("Avslørt. Fienden kan se infiltratøren til neste runde."))
	legg(Stil.tekst("Sjanse for å forbli skjult %s, for å lykkes med sabotasje %s" % [Spill.pct(Motor.hide_chance(u)), Spill.pct(Motor.sabotage_chance(u))]))
	legg(Stil.undertittel("Sabotasjemål"))
	var l := Motor.sabotages(u)
	if u.bombed: legg(Stil.tekst("Har alt forsøkt sabotasje denne runden."))
	elif not l: legg(Stil.tekst("Gå helt inntil en fiendtlig radarstasjon, flyplass, festning eller et SAM-batteri."))
	for t: Dictionary in l:
		legg(Stil.linje(Stil.ikon(t.foe.figur(), t.foe.o, 32), "Saboter " + Motor.low(t.foe.T.n), Spill.pct(t.chance), "Ta ett nivå, nå %d" % t.foe.lvl if t.foe.lvl > 1 else "Ødelegges hvis det lykkes", s.saboter.bind(u, t.i)))

func _atommål(u: Enhet) -> void:
	var M := Motor
	legg(Stil.undertittel("Mål"))
	if s.atommål < 0:
		legg(Stil.tekst("Velg en utforsket rute på kartet. Alle enheter i ruten går tapt, og de på naborutene tar %d i skade. En by mister %d størrelser, all industri, forsvarsverk og kaserne." % [M.NUKE.dmg, M.NUKE.size]))
	else:
		var b := M.blast(s.atommål, Spill.ME)
		legg(Stil.tekst(Spill.stor(M.place_name(s.atommål, Spill.ME)) + ".", 16, true))
		var l: Array = b.byer.map(func(c: By) -> String: return c.name)
		if b.fiender: l.append("%d %s" % [b.fiender.size(), "synlig fiende" if b.fiender.size() == 1 else "synlige fiender"])
		legg(Stil.tekst("Rammer " + ", ".join(l) + "." if l else "Ingen kjente mål der."))
		if b.egne or b.byer.any(func(c: By) -> bool: return c.owner == Spill.ME): legg(Stil.melding("Rammer også egne enheter eller byer!"))
		legg(Stil.knapp("Skyt opp", s.utfør.bind("launch"), "Viktig"))
	legg(Stil.knapp("Velg mål (S)" if s.atommål < 0 else "Velg et annet mål (S)", s.utfør.bind("shoot")))

func _miner(u: Enhet) -> void:
	var l := Motor.sweeps(u)
	legg(Stil.tekst("Miner igjen: %d av %d. Fyller opp ved rundestart i en egen %s." % [u.sh, u.T.mines, "havneby" if u.T.dom == Enhetstype.SEA else "by"]))
	if l: legg(Stil.undertittel("Miner å rydde"))
	for i: int in l:
		var o: int = Motor.mines[i].o
		legg(Stil.linje(Stil.ikon("seamine" if u.T.dom == Enhetstype.SEA else "mine", o, 32), "Rydd mine", "", "Fra %s. Tar resten av runden" % Motor.players[o].name, s.rydd.bind(u, i)))

func _skuddmål(u: Enhet) -> void:
	legg(Stil.undertittel("%s innen %d felt" % ["Missilmål" if u.T.missile else "Mål", Motor.gun_range(u)]))
	var l := Motor.targets(u)
	var w := Motor.breaches(u)
	if not Motor.can_shoot(u): legg(Stil.tekst("Kan ikke skyte mer denne runden."))
	elif not l and not w: legg(Stil.tekst("Ingen synlige fiender. Andre enheter kan speide for %s." % ("ubåten" if u.T.silent else "krysseren" if u.T.missile else "batteriet" if u.t == "rocket" else "artilleriet")))
	else:
		for t: Dictionary in w: legg(Stil.linje(Stil.ikon(t.what, t.o, 32), "Skyt på forsvarsverk" if t.what == "wall" else "Ta ett nivå av festning", Spill.pct(t.chance), "%s, nivå %d" % [t.sted, t.lvl] if t.sted else "Nivå %d" % t.lvl, s.beleir.bind(u, t.i)))
		for t: Dictionary in l: legg(Stil.linje(Stil.ikon(t.foe.t, t.foe.o, 32), "Skyt på " + Motor.low(t.foe.T.n), Spill.pct(t.kill) if t.kill > 0 else "", _målinfo(t.foe, t.i) + ("" if t.kill > 0 else ". " + Spill.stor(Spill.skudd(u, t.foe, t.i))), s.skyt.bind(u, t.i)))

func _enhetsliste(l: Array) -> void:
	for v: Enhet in l:
		var hva: String = "Stasjon" if v.T.fixed else s.befesting(v)
		if not hva: hva = Spill.stor(s.om_bord(v)) if v.on else "På vakt" if v.ord == "sentry" else "Klar til å avskjære" if v.ord == "intercept" else "Klar" if v.mv > 0 else "Ferdig for runden"
		legg(Stil.linje(Stil.ikon(v.figur(), Spill.ME, 32), v.navn(), "%d/%d" % [v.hp, Motor.max_hp(v)], "%s, %d p. %s" % [Motor.title(v), v.xp, hva], s.hent_enhet.bind(v)))


# ---------- Valg på kartet ----------
func _stasjon(c: By) -> void:
	var t: String = s.plass.t
	var T := Motor.TYPES[t]
	_hode(t, 54, T.n, "Fra " + c.name)
	legg(Stil.tekst("Klikk på ruten der den skal stå. Den må være utforsket, ligge på samme landmasse og være høyst %d felt fra byen." % Motor.SITE))
	var hva := "Skyter på fly innen %d felt." % Motor.SAM.range if t == "sam" else "Skyter på skip innen %d felt." % Motor.COAST.range if t == "coastal" else "Stanser atommissiler mot mål innen %d felt med %s sjanse." % [Motor.ABM.range, Spill.pct(Motor.ABM.hit)] if t == "abm" else "Ser %d felt i alle retninger." % Motor.sight_type(t, Spill.ME)
	if t == "airfield": hva = "Plass til %d fly. %s" % [T.cap, hva]
	legg(Stil.tekst(hva + " Den gule rammen viser dekningen."))
	var f: Enhet = null
	if t == "fortress":
		legg(Stil.tekst("Angripere treffer %d prosentpoeng dårligere for hvert nivå. Klikk på en festning du alt har, for å utvide den. Nivåene koster %s poeng." % [roundi(Motor.FORTRESS_HIT * 100), ", ".join(Motor.FORTRESS.map(str))]))
		if s.plass.goal >= 0: f = Motor.fort_at(s.plass.goal)
	if s.plass.goal >= 0:
		var pris := Motor.site_cost(c, t, s.plass.goal)
		var n := ceili(maxf(1, pris - (c.work if c.prod == t else floorf(c.work / 2))) / Motor.output(c, t))
		legg(Stil.melding("%s%d poeng, ferdig om %s" % ["Utvides til nivå %d. " % (f.lvl + 1) if f else "", pris, Spill.runder(n)]))
		legg(Stil.knapp("Utvid" if f else "Bygg her", s.utfør.bind("site-ok"), "Viktig"))
	legg(Stil.knapp("Avbryt", s.utfør.bind("site-no")))

func _vei(c: By) -> void:
	var p: Dictionary = s.vei.plan
	var slag: String = s.vei.slag
	var bane := slag == "rail"
	var den := "jernbanen" if bane else "veien"
	_hode(slag, 50, "%s fra %s" % [Spill.navn(slag), c.name], "" if p else "Velg ruten på kartet")
	legg(Stil.tekst("Klikk på ruten eller byen %s skal gå til. Spillet finner billigste trasé og bruker %s som alt finnes." % [den, Motor.low(Spill.navn(slag))]))
	if p:
		legg(Stil.melding(s.veitekst(c, p)))
		legg(Stil.knapp("Bygg " + den, s.utfør.bind("road-ok"), "Viktig"))
	legg(Stil.undertittel("Pris per rute"))
	var f := Motor.RAIL if bane else 1
	legg(Stil.tekst("Slette %d, skog %d, myr %d, fjell %d%s" % [Motor.ROAD[1] * f, Motor.ROAD[2] * f, Motor.ROAD[4] * f, Motor.ROAD[3] * f, ". Prisen er den samme der det alt går vei." if bane else ""]))
	legg(Stil.knapp("Avbryt", s.utfør.bind("road-no")))


# ---------- By ----------
func _by(c: By) -> void:
	var M := Motor
	var l := ["Størrelse %d av %d%s" % [c.size, maxi(c.size, M.max_size(c.owner)), ", havneby" if c.coastal else ""], "Industri %d av %d%s" % [c.ind, M.INDUSTRY.size(), ", +" + Spill.pct(M.IND_GAIN * c.ind) if c.ind else ""], "Forsvarsverk %d av %d" % [c.wall, M.WALL.size()]]
	if c.bar: l.append("Kaserne, nye landenheter +%d styrke" % M.DRILL)
	_hode("by", 56, c.name, "\n".join(l))
	if c.dmg: legg(Stil.melding("Byen er skadet. Produksjon, forskning og vekst står til den er reparert, om %s." % Spill.runder(M.repair_left(c))))
	if s.bygd:
		var hva := Spill.navn(s.bygd)
		match s.bygd:
			"road": hva = "Veien"
			"rail": hva = "Jernbanen"
			"wall": hva = "Forsvarsverk nivå %d" % c.wall
			"industry": hva = "Industri trinn %d" % c.ind
			"barracks": hva = "Kasernen"
		var n := s.ferdige().size()
		legg(Stil.melding("%s er ferdig bygget.%s" % [hva, " %d %s til." % [n, "by" if n == 1 else "byer"] if n else ""]))
	if c.prod == "research": legg(Stil.tekst("Forsker: +%d per runde" % floori(M.output(c) / 2)))
	else:
		var hva := M.low(Spill.navn(c.prod))
		match c.prod:
			"road", "rail": hva = "%s, %d %s igjen" % [hva, c.road.tiles.size(), "rute" if c.road.tiles.size() == 1 else "ruter"]
			"industry": hva = "industri trinn %d" % (c.ind + 1)
			"wall": hva = "forsvarsverk nivå %d" % (c.wall + 1)
		legg(Stil.tekst("Bygger %s, ferdig om %s" % [hva, Spill.runder(M.turns_left(c))]))
		legg(Stil.måler((c.road.total - M.cost(c) + c.work) / c.road.total if c.road else c.work / M.cost(c)))
	if s.bygd: legg(Stil.knapp("Fortsett med %s (N)" % M.low(Spill.navn(c.prod)), s.utfør.bind("next")))
	legg(Stil.undertittel("Velg produksjon"))
	if M.stuck(c): legg(Stil.melding("Venter på forsyning av %s." % M.res_names(M.lacking(c.owner, c.prod, c, false))))
	var uten := []
	var baneløs := false
	for t: String in M.TYPES.keys() + ["road", "rail", "wall", "barracks", "industry", "satellite", "research"]:
		if t == "research" and c.prod != t and not M.players[c.owner].goal and not M.open(c.owner): continue # alt er forsket fram
		if not M.can_build(c, t):
			var T: Enhetstype = M.TYPES.get(t)
			if T and T.krev and M.has(c.owner, T.tech) and (T.dom != Enhetstype.SEA or c.coastal):
				if M.lacking(c.owner, t, c): uten.append(t)
				elif T.track: baneløs = true
			continue
		var nå := c.prod == t
		var navn := Spill.navn(t)
		var pris := ""
		var info := ""
		var gjør := s.velg_produksjon.bind(t)
		match t:
			"road":
				pris = "fra %d p." % M.ROAD[1]
				info = "Velg en ny trasé." if nå else "Velg hvor den skal gå. Landenheter går dobbelt så fort på vei."
				gjør = s.utfør.bind("road")
			"rail":
				pris = "fra %d p." % (M.ROAD[1] * M.RAIL)
				info = "Velg en ny trasé." if nå else "Velg hvor den skal gå. Landenheter går dobbelt så fort som på vei."
				gjør = s.utfør.bind("rail")
			"wall":
				navn += " %d" % (c.wall + 1)
				info = "Gjør byen vanskeligere å angripe og storme. Fortsetter til nivå %d." % M.WALL.size()
			"barracks": info = "Infanteri, panser og artilleri som byen bygger etterpå, får %d høyere styrke." % M.DRILL
			"satellite": info = "Viser alt i et bånd på %d felt som flytter seg over kartet i %d runder. Ser ikke ubåter og infiltratører. Inntil %d om gangen." % [M.SAT.width, M.SAT.rounds, M.SAT.max]
			"industry":
				navn += " %d" % (c.ind + 1)
				info = "Øker byens produksjon med %s for hvert trinn. Fortsetter til trinn %d." % [Spill.pct(M.IND_GAIN), M.INDUSTRY.size()]
			"research":
				pris = "+%d" % floori(M.output(c, t) / 2)
				info = "Byen bidrar til teknologi i stedet for å bygge."
			_:
				info = M.TYPES[t].d
				if M.TYPES[t].krev: info += " Bruker %s." % M.res_names(M.TYPES[t].krev)
				if M.TYPES[t].fixed:
					if nå: info = "Velg en ny plassering."
					gjør = s.utfør.bind("site:" + t)
		if not pris: pris = "%d r." % ceili((M.TYPES[t].cost if M.TYPES.has(t) else M.cost(c, t)) / M.output(c, t))
		legg(Stil.linje(Stil.ikon("obs" if t == "research" else t, Spill.ME, 34), navn, pris, info, gjør, nå))
	if baneløs: legg(Stil.tekst("Jernbaneartilleri kan bygges når det går jernbane ut fra byen."))
	if uten:
		legg(Stil.undertittel("Mangler forsyning"))
		legg(Stil.tekst("\n".join(uten.map(func(t: String) -> String: return "%s: trenger mer %s" % [M.TYPES[t].n, M.res_names(M.lacking(c.owner, t, c))]))))
		legg(Stil.tekst("Sikre flere forekomster med infanteri eller panser. Hver forekomst rekker til %d enheter, uran til %d." % [M.SUPPLY, M.SUPPLY_URAN]))
	var g := M.at(M.idx(c.x, c.y))
	if g:
		legg(Stil.undertittel("Garnison"))
		_enhetsliste(g)


# ---------- Oversikt ----------
func _oversikt() -> void:
	var n := s.mine().filter(s.ledig).size()
	legg(Stil.tittel("Spillet er slutt" if Motor.over else "%d %s på ordre" % [n, "enhet venter" if n == 1 else "enheter venter"] if n else "Alle ordrer er gitt"))
	if n and not Motor.over: legg(Stil.knapp("Neste enhet (N)", s.utfør.bind("next")))
	if Motor.battles: legg(Stil.knapp("Kamper siden sist (%d)" % Motor.battles.size(), s.utfør.bind("battles")))
	var byer := s.byer()
	var nye := byer.filter(func(c: By) -> bool: return c.fresh).size()
	if nye: legg(Stil.tekst("%d %s bygger infanteri til du velger noe annet." % [nye, "nyerobret by" if nye == 1 else "nyerobrede byer"]))
	legg(Stil.undertittel("Byene dine"))
	for c: By in byer:
		legg(Stil.linje(Stil.ikon("obs" if c.prod == "research" else c.prod, Spill.ME, 32), c.name, "forsker" if c.prod == "research" else "%d r." % Motor.turns_left(c), "", s.velg_by.bind(c)))
	legg(Stil.undertittel("Siste hendelser"))
	if not Motor.hendelser: legg(Stil.tekst("Ingenting ennå."))
	var siste := Motor.hendelser.slice(-30)
	siste.reverse()
	for h in siste:
		var t := Stil.tekst("%d: %s" % [h.turn, h.text], 14, h.kind != "")
		if h.kind == "bad": t.add_theme_color_override("font_color", Color("#e07a62"))
		legg(Stil.innholdsknapp(t, func() -> void: if h.x >= 0: s.kart.sentrer(Vector2(h.x, h.y)), "Logg"))
