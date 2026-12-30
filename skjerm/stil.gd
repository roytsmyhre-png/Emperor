class_name Stil extends RefCounted
## Farger, skrifter, tema og små byggeklosser for paneler og dialoger.

const TEKST := Color("#d8d4c8")
const BLEKK := Color("#0b0d0f")   ## Ytterkanter og mørke felt
const PANEL := Color("#1d2124")
const LYS := Color("#2c3236")     ## Under musepekeren
const KANT := Color("#4a5257")    ## Lys kant øverst på knapper
const MØRK := Color("#14171a")
const RØD := Color("#8c2a1c")
const TOPP := Color("#14181b")
const GRØNN := Color("#66853f")
const GULL := Color("#b98f3a")
const FLATE := Color("#282d31")   ## Knapper
const OVER := Color("#343b40")
const VALGT := Color("#3b3625")

static var _titt: Font
static var _brød: Font
static var _fet: Font
static var _tema: Theme

static func _skrift(navn: PackedStringArray, vekt: int, bredde := 100) -> SystemFont:
	var f := SystemFont.new()
	f.font_names = navn
	f.font_weight = vekt
	f.font_stretch = bredde
	return f

## Skriftene hentes fra maskinen. Bahnschrift og Verdana følger med Windows.
static func tittelfont() -> Font:
	if not _titt: _titt = _skrift(["Barlow Condensed", "Bahnschrift", "Arial Narrow", "sans-serif"], 600, 75)
	return _titt

static func brødfont() -> Font:
	if not _brød: _brød = _skrift(["Atkinson Hyperlegible", "Verdana", "sans-serif"], 400)
	return _brød

static func fetfont() -> Font:
	if not _fet: _fet = _skrift(["Atkinson Hyperlegible", "Verdana", "sans-serif"], 700)
	return _fet

static func fyll(c: Color, marg := 0) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = c
	b.set_content_margin_all(marg)
	return b

static func tema() -> Theme:
	if _tema: return _tema
	var t := Theme.new()
	t.default_font = brødfont()
	t.default_font_size = 14
	t.set_color("font_color", "Label", TEKST)
	t.set_color("default_color", "RichTextLabel", TEKST)
	t.set_font("bold_font", "RichTextLabel", fetfont())
	t.set_constant("line_separation", "RichTextLabel", 3)
	t.set_font("font", "Button", tittelfont())
	t.set_font_size("font_size", "Button", 20)
	t.set_constant("separation", "VBoxContainer", 6)
	var fokus := StyleBoxFlat.new()
	fokus.draw_center = false
	fokus.set_border_width_all(2)
	fokus.border_color = GULL
	t.set_stylebox("focus", "Button", fokus)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: t.set_color(k, "Button", TEKST)
	t.set_color("font_disabled_color", "Button", Color("#73756f"))
	t.set_stylebox("normal", "Button", Kantboks.lag(FLATE, KANT, MØRK))
	t.set_stylebox("hover", "Button", Kantboks.lag(OVER, KANT, MØRK))
	t.set_stylebox("pressed", "Button", Kantboks.lag(VALGT, MØRK, GULL))
	t.set_stylebox("hover_pressed", "Button", Kantboks.lag(VALGT, MØRK, GULL))
	t.set_stylebox("disabled", "Button", Kantboks.lag(PANEL, LYS, MØRK))
	_variant(t, "Viktig", RØD, Color("#a5351f"), Color("#c0604a"), Color("#4e140c"))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: t.set_color(k, "Viktig", Color.WHITE)
	t.set_color("font_disabled_color", "Viktig", Color("#b98f86"))
	t.set_font_size("font_size", "Viktig", 24)
	_variant(t, "Ferdig", Color("#36461f"), Color("#36461f"), Color("#66853f"), MØRK)
	_variant(t, "Aktiv", VALGT, VALGT, GULL, GULL)
	_variant(t, "God", FLATE, OVER, KANT, MØRK, GRØNN)
	_variant(t, "Tap", FLATE, OVER, KANT, MØRK, Color("#a5351f"))
	_variant(t, "Andre", FLATE, OVER, KANT, MØRK, KANT)
	t.set_type_variation("Logg", "Button")
	for k in ["normal", "disabled"]: t.set_stylebox(k, "Logg", StyleBoxEmpty.new())
	for k in ["hover", "pressed"]: t.set_stylebox(k, "Logg", fyll(LYS))
	for l: Array in [["VScrollBar", 12], ["HScrollBar", 12]]:
		t.set_stylebox("scroll", l[0], fyll(MØRK, 5))
		t.set_stylebox("grabber", l[0], fyll(KANT))
		t.set_stylebox("grabber_highlight", l[0], fyll(Color("#69737a")))
		t.set_stylebox("grabber_pressed", l[0], fyll(GULL))
	_tema = t
	return t

static func _variant(t: Theme, navn: String, flate: Color, over: Color, lys: Color, skygge: Color, stripe := Color.TRANSPARENT) -> void:
	t.set_type_variation(navn, "Button")
	for l: Array in [["normal", flate, lys, skygge], ["hover", over, lys, skygge], ["pressed", over, skygge, lys], ["disabled", flate, lys, skygge]]:
		var b := Kantboks.lag(l[1], l[2], l[3])
		b.venstre = stripe
		t.set_stylebox(l[0], navn, b)


# ---------- Byggeklosser ----------
static func tekst(s: String, størrelse := 14, fet := false) -> Label:
	var l := Label.new()
	l.text = s
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", størrelse)
	if fet: l.add_theme_font_override("font", fetfont())
	return l

static func tittel(s: String, størrelse := 27, bryt := true) -> Label:
	var l := tekst(s, størrelse)
	if not bryt: l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.add_theme_font_override("font", tittelfont())
	l.add_theme_constant_override("line_spacing", 0)
	return l

static func undertittel(s: String) -> Label:
	return tittel(s, 21)

## Tekst med [b]fet[/b] skrift
static func rik(s: String) -> RichTextLabel:
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.fit_content = true
	l.scroll_active = false
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.text = s
	return l

## Lys tekst på mørkere bunn
static func melding(s: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", fyll(BLEKK, 8))
	var l := tekst(s)
	l.add_theme_color_override("font_color", Color.WHITE)
	p.add_child(l)
	return p

static func knapp(s: String, gjør: Callable, variant := "") -> Button:
	var b := Button.new()
	b.text = s
	b.theme_type_variation = variant
	b.custom_minimum_size.y = 40
	b.pressed.connect(Lyd.spill.bind("klikk", -6.0))
	b.pressed.connect(gjør)
	return b

static func ikon(t: String, o: int, størrelse: int) -> TextureRect:
	var r := TextureRect.new()
	r.texture = Figurer.sprite("by3" if t == "by" else t, o)
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(størrelse, størrelse)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

static func måler(andel: float, farge := GRØNN) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", fyll(BLEKK, 2))
	p.custom_minimum_size.y = 12
	var f := ColorRect.new()
	f.color = farge
	f.custom_minimum_size.y = 8
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 0)
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	f.size_flags_stretch_ratio = maxf(0.001, clampf(andel, 0, 1))
	var tom := Control.new()
	tom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tom.size_flags_stretch_ratio = maxf(0.001, 1 - clampf(andel, 0, 1))
	h.add_child(f)
	h.add_child(tom)
	p.add_child(h)
	return p

## Knapp med fritt innhold. Knappen ligger under og tar imot klikk, mens innholdet bestemmer størrelsen.
static func innholdsknapp(innhold: Control, gjør: Callable, variant := "", valgt := false) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b := Button.new()
	b.theme_type_variation = variant
	b.toggle_mode = valgt
	b.button_pressed = valgt
	b.pressed.connect(gjør)
	p.add_child(b)
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for s: Array in [["left", 16 if variant in ["God", "Tap", "Andre"] else 10], ["right", 10], ["top", 7], ["bottom", 7]]: m.add_theme_constant_override("margin_" + s[0], s[1])
	m.add_child(innhold)
	p.add_child(m)
	_slipp_gjennom(innhold)
	return p

static func _slipp_gjennom(n: Control) -> void:
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children(): _slipp_gjennom(c)

## Vanlig linje i en liste: ikon, navn, tall til høyre og en forklaring under
static func linje(ikonet: Control, navn: String, til_høyre: String, liten: String, gjør: Callable, valgt := false) -> PanelContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 9)
	if ikonet: h.add_child(ikonet)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var topp := HBoxContainer.new()
	topp.add_child(tittel(navn, 20))
	if til_høyre: topp.add_child(_høyre(til_høyre))
	v.add_child(topp)
	if liten: v.add_child(tekst(liten, 13))
	h.add_child(v)
	return innholdsknapp(h, gjør, "", valgt)

static func _høyre(s: String) -> Label:
	var l := tittel(s, 20, false)
	l.size_flags_horizontal = Control.SIZE_SHRINK_END
	l.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return l
