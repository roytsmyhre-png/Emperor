extends Node
## Henter figurene fra bildetavlene i grafikk/. Lastes som autoload under navnet Figurer.
## Tavlene er laget av 3D-modellene i grafikkverktoy/, én tavle for hver spillerfarge.

const MØRK := Color("#0c0e10")
const NØYTRAL := { color = "#8a8780", light = "#c9c5ba" }
const REKKEFØLGE := ["army", "tank", "artillery", "general", "radar", "airfield", "sam", "fortress", "fortress2", "fortress3", "fighter", "bomber", "patrol", "transport", "destroyer", "sub", "carrier", "battleship", "by1", "by2", "by3", "mur1", "mur2", "mur3", "wall", "bags", "barracks", "industry", "road", "rail", "obs", "jern", "olje", "torpedo", "recon", "cruiser", "spy", "by4", "by5", "jet", "strike", "rocket", "coastal", "railgun", "pioneer", "minelayer", "mine", "seamine", "nsub", "silo", "abm", "satellite", "uran"] ## Som i grafikkverktoy/lag.gd
const KOLONNER := 7
const CELLE := 192  ## Piksler per figur
const PYNT := { "skog": [0, 12], "kratt": [12, 8], "myr": [20, 4] } ## Første celle og antall i skog.webp. Cellene dekker 96 x 96 enheter: ruten på 64 og 16 utenfor på hver side.

var _bilder := {}
var _teksturer := {}


func farge(o: int) -> Color:
	return Color(NØYTRAL.color if o < 0 else Motor.PLAYERS[o].color)

func lys(o: int) -> Color:
	return Color(NØYTRAL.light if o < 0 else Motor.PLAYERS[o].light)

func _bilde(navn: String) -> Image:
	if not _bilder.has(navn): _bilder[navn] = (load("res://grafikk/%s.webp" % navn) as Texture2D).get_image()
	return _bilder[navn]

func _tekstur(b: Image) -> ImageTexture:
	b.generate_mipmaps()
	return ImageTexture.create_from_image(b)

## Hele bildet som tekstur som kan forminskes pent
func tavle(navn: String) -> ImageTexture:
	if not _teksturer.has(navn): _teksturer[navn] = _tekstur(_bilde(navn).duplicate())
	return _teksturer[navn]

## Figuren t i fargene til spiller o
func sprite(t: String, o: int) -> ImageTexture:
	var nøkkel := "%s %d" % [t, o]
	if not _teksturer.has(nøkkel):
		var n := REKKEFØLGE.find(t)
		if n < 0: push_error("Figuren finnes ikke: " + t)
		_teksturer[nøkkel] = _tekstur(_bilde("figurer%d" % (o + 1)).get_region(Rect2i(n % KOLONNER * CELLE, n / KOLONNER * CELLE, CELLE, CELLE)))
	return _teksturer[nøkkel]

func celle(navn: String, k: int) -> Rect2:
	var n: int = PYNT[navn][0] + k % PYNT[navn][1]
	return Rect2(n % 8 * CELLE, n / 8 * CELLE, CELLE, CELLE)

## Fast, tilfeldig tall mellom 0 og 1 for en rute
func hash2(x: int, y: int) -> float:
	var h := (x * 374761393 + y * 668265263) & 0xffffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0xffffffff
	return (h ^ (h >> 16)) / 4294967296.0
