extends Node
## Gjør SVG-figurene i grafikk/ om til teksturer med spillerens farger. Lastes som autoload under navnet Figurer.
## I filene er #010203 spillerens farge, #040506 den lyse, #070809 den mørke og #0d0c11 den mørkeste.

const MØRK := Color("#15131c")
const NØYTRAL := { color = "#8b8792", light = "#c3bfca" }
const NIVÅER := [32, 64, 128, 256] ## Piksler per figur
const PYNT := { "skog": [0, 12], "fjell": [12, 12], "gress": [24, 8], "krus": [32, 8] } ## Første celle og antall i pyntetavlen
const CELLE := 192   ## Piksler per celle. Cellene dekker 96 x 96 enheter: ruten på 64 og 16 utenfor på hver side.
const KOLONNER := 8

var _tekst := {}
var _teksturer := {}
var _pynt: ImageTexture


func farge(o: int) -> Color:
	return Color(NØYTRAL.color if o < 0 else Motor.PLAYERS[o].color)

func lys(o: int) -> Color:
	return Color(NØYTRAL.light if o < 0 else Motor.PLAYERS[o].light)

func _svg(navn: String) -> String:
	if not _tekst.has(navn): _tekst[navn] = FileAccess.get_file_as_string("res://grafikk/%s.svg" % navn)
	return _tekst[navn]

func _bilde(tekst: String, skala: float) -> Image:
	var b := Image.new()
	var feil := b.load_svg_from_string(tekst, skala)
	if feil: push_error("Kunne ikke tegne figuren: %s" % error_string(feil))
	return b

## Figuren t i fargene til spiller o, minst px piksler bred
func sprite(t: String, o: int, px: float) -> ImageTexture:
	var nivå: int = NIVÅER[-1]
	for n: int in NIVÅER:
		if n >= px * 0.95:
			nivå = n
			break
	var nøkkel := "%s %d %d" % [t, o, nivå]
	if not _teksturer.has(nøkkel):
		var f := farge(o)
		var d := f.lerp(MØRK, 0.42)
		var s := _svg(t).replace("#010203", "#" + f.to_html(false)).replace("#040506", "#" + lys(o).to_html(false)).replace("#070809", "#" + d.to_html(false)).replace("#0d0c11", "#" + d.lerp(MØRK, 0.4).to_html(false))
		var b := _bilde(s, nivå / 64.0)
		b.generate_mipmaps()
		_teksturer[nøkkel] = ImageTexture.create_from_image(b)
	return _teksturer[nøkkel]

## Trær, fjell, gress og bølger samlet i én tekstur, så hele kartet tegnes i én omgang
func pynt() -> ImageTexture:
	if _pynt: return _pynt
	var tavle := Image.create_empty(CELLE * KOLONNER, CELLE * 5, false, Image.FORMAT_RGBA8)
	for navn: String in PYNT:
		for k: int in PYNT[navn][1]:
			var b := _bilde(_svg(navn + str(k)), CELLE / 96.0)
			b.convert(Image.FORMAT_RGBA8)
			var c := celle(navn, k)
			var inn := 0 if b.get_width() == CELLE else CELLE / 6
			tavle.blit_rect(b, Rect2i(Vector2i.ZERO, b.get_size()), Vector2i(c.position) + Vector2i(inn, inn))
	tavle.generate_mipmaps()
	_pynt = ImageTexture.create_from_image(tavle)
	return _pynt

func celle(navn: String, k: int) -> Rect2:
	var n: int = PYNT[navn][0] + k % PYNT[navn][1]
	return Rect2(n % KOLONNER * CELLE, n / KOLONNER * CELLE, CELLE, CELLE)

## Fast, tilfeldig tall mellom 0 og 1 for en rute
func hash2(x: int, y: int) -> float:
	var h := (x * 374761393 + y * 668265263) & 0xffffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0xffffffff
	return (h ^ (h >> 16)) / 4294967296.0
