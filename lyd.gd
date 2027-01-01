extends Node
## Lydeffekter og musikk. Filene ligger i lyd/ og er laget med lydverktoy/. Mangler en fil, er spillet bare stille.

static var INNSTILLINGER := "user://innstillinger.cfg" ## testene bytter denne

## Sekunder fra lyden starter til det smeller, så eksplosjonen på kartet kommer samtidig
const TREFF := { "panser": 0.4, "skipskanon": 0.7, "torpedo": 1.0, "bomber": 0.8, "luftvern": 0.8, "missil": 1.0, "styrt": 1.1, "kanon": 0.34 }
const FLYTT := { "army": "marsj", "spy": "marsj", "general": "marsj", "artillery": "stridsvogn", "tank": "stridsvogn", "fighter": "jagerfly", "jet": "jetfly", "strike": "jetfly", "rocket": "stridsvogn", "pioneer": "marsj", "railgun": "tog", "torpedo": "jagerfly", "bomber": "bombefly", "recon": "storfly" }
const PAUSE := 25.0        ## Stille mellom hver gang marsjen spilles
const STEMMER := 14        ## Så mange effekter kan høres samtidig

var musikk := 0.55         ## Styrke fra 0 til 1
var effekter := 0.8
var dempet := false

var _lyder := {}
var _spillere: Array[AudioStreamPlayer2D] = []
var _gang := AudioStreamPlayer.new()    ## Enheter som flytter seg. Bare én om gangen.
var _musikk := AudioStreamPlayer.new()
var _pause := Timer.new()


func _ready() -> void:
	for n: String in ["Musikk", "Effekter"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	var demp := AudioEffectCompressor.new() # musikken viker for kamplyder
	demp.sidechain = &"Effekter"
	demp.threshold = -24
	demp.ratio = 3
	demp.release_ms = 900
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Musikk"), demp)
	for k in STEMMER:
		var s := AudioStreamPlayer2D.new()
		s.bus = &"Effekter"
		s.max_distance = 100000 # styrken regnes ut fra kartet, her brukes bare retningen
		s.attenuation = 0.001
		s.panning_strength = 0.7
		_spillere.append(s)
		add_child(s)
	_gang.bus = &"Effekter"
	add_child(_gang)
	_musikk.bus = &"Musikk"
	_musikk.finished.connect(func() -> void: _pause.start(PAUSE))
	add_child(_musikk)
	_pause.one_shot = true
	_pause.timeout.connect(marsj)
	add_child(_pause)
	var f := ConfigFile.new()
	if f.load(INNSTILLINGER) == OK:
		musikk = clampf(f.get_value("lyd", "musikk", musikk), 0, 1)
		effekter = clampf(f.get_value("lyd", "effekter", effekter), 0, 1)
		dempet = f.get_value("lyd", "dempet", dempet)
	bruk()

## Setter styrkene. Øret hører kvadratet som jevnt.
func bruk() -> void:
	AudioServer.set_bus_mute(0, dempet)
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index("Musikk"), musikk * musikk)
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index("Effekter"), effekter * effekter)

func lagre() -> void:
	bruk()
	var f := ConfigFile.new()
	f.load(INNSTILLINGER)
	for k: String in ["musikk", "effekter", "dempet"]: f.set_value("lyd", k, get(k))
	f.save(INNSTILLINGER)

func _hent(navn: String) -> AudioStream:
	if not _lyder.has(navn):
		_lyder[navn] = null
		for slutt: String in [".wav", ".mp3"]:
			if ResourceLoader.exists("res://lyd/" + navn + slutt): _lyder[navn] = load("res://lyd/" + navn + slutt)
	return _lyder[navn]


# ---------- Effekter ----------
## db er styrken, sted er punktet på skjermen lyden kommer fra, vent er sekunder før den starter
func spill(navn: String, db := 0.0, sted = null, vent := 0.0) -> void:
	if vent > 0:
		get_tree().create_timer(vent).timeout.connect(spill.bind(navn, db, sted))
		return
	var lyd := _hent(navn)
	if not lyd: return
	var s := _spillere[0] # en ledig spiller, ellers den som er kommet lengst
	for q in _spillere:
		if not q.playing:
			s = q
			break
		if q.get_playback_position() > s.get_playback_position(): s = q
	s.stream = lyd
	s.volume_db = db
	s.pitch_scale = 1.0 if navn in ["klikk", "sirene", "erobret", "runde"] else randf_range(0.94, 1.05)
	s.global_position = sted if sted != null else get_viewport().get_visible_rect().size / 2
	s.play()

## Hvilken lyd en hendelse i Motor.fx har. a er typen som angriper, d typen som blir angrepet.
func velg(f: Dictionary) -> String:
	var a: String = f.get("a", "")
	if a in ["styrt", "sam", "missile"]: return { "styrt": "styrt", "sam": "luftvern" }.get(a, "missil")
	if a == "atom": return "atom"
	if a == "launch": return "oppskyting"
	if a == "mine": return "nedslag%d" % randi_range(1, 2)
	if a == "railgun": return "skipskanon"
	var T: Dictionary = Motor.TYPES
	var i_lufta: bool = f.get("d", "") != "" and T[f.d].dom == Enhetstype.AIR
	if a in ["fighter", "jet"] or i_lufta: return "luftkamp"
	if a == "strike": return "bomber"
	if a == "bomber" or a == "torpedo": return a
	if a == "artillery": return "kanon"
	if a == "spy" and not f.get("d", ""): return "nedslag%d" % randi_range(1, 2) # sprengladning
	if a == "tank": return "panser"
	if a and T[a].dom == Enhetstype.SEA: return "skipskanon"
	return "storm" if f.get("storm", false) else "gevaer%d" % randi_range(1, 2)

## Spiller lyden til en kamp og returnerer sekunder til treffet
func kamp(f: Dictionary, sted: Vector2, vent: float) -> float:
	var navn := velg(f)
	var flate := get_viewport().get_visible_rect().size
	var db := -minf(16, maxf(0, (sted - flate / 2).length() / flate.length() - 0.35) * 14) # svakere utenfor kartutsnittet
	spill(navn, db, sted, vent)
	var treff: float = TREFF.get(navn, 0.05)
	if navn == "kanon": spill("nedslag%d" % randi_range(1, 2), db, sted, vent + treff)
	return treff

## Motor, føtter eller propeller når en enhet flytter seg. Går den videre straks, fortsetter samme lyd.
func flytt(t: String) -> void:
	var lyd := _hent(FLYTT.get(t, "skip"))
	if not lyd or (_gang.playing and _gang.stream == lyd and _gang.get_playback_position() < lyd.get_length() * 0.55): return
	_gang.stream = lyd
	_gang.volume_db = -7
	_gang.pitch_scale = randf_range(0.95, 1.04)
	_gang.play()


# ---------- Musikk ----------
func marsj() -> void:
	_pause.stop()
	_musikk.stream = _hent("krigsmarsj")
	_musikk.volume_db = 0
	if _musikk.stream: _musikk.play()

## Fanfaren når spillet er slutt. Marsjen kommer tilbake etter pausen.
func slutt(vant: bool) -> void:
	_pause.stop()
	_musikk.stream = _hent("seier" if vant else "nederlag")
	_musikk.volume_db = 3
	if _musikk.stream: _musikk.play()
