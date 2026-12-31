extends Node
## Spillmotor: regler og tilstand, uten noe om skjerm eller mus. Lastes som autoload under navnet Motor.
## Feltene under «Lagret tilstand» skrives til fil. Feltene under «Avledet» bygges på nytt i index().

const HAV := 0
const SLETTE := 1
const SKOG := 2
const FJELL := 3
const MYR := 4
const LAND := Enhetstype.LAND
const SEA := Enhetstype.SEA
const AIR := Enhetstype.AIR

# ---------- Balanse ----------
var TYPES: Dictionary[String, Enhetstype] = {
	"army": Enhetstype.new({ n = "Infanteri", cost = 20, hp = 2, mv = 2, troop = true, d = "Billig. Kan innta byer, sikre forekomster og befeste seg." }),
	"tank": Enhetstype.new({ n = "Panser", cost = 45, hp = 3, mv = 4, troop = true, pow = 0.1, d = "Går dobbelt så langt som infanteri, tåler mer og treffer oftere. Kan innta byer, sikre forekomster og befeste seg." }),
	"artillery": Enhetstype.new({ n = "Artilleri", cost = 40, hp = 1, mv = 1, shots = 2, d = "Skyter to salver på avstand uten å bli truffet tilbake. Sårbart hvis fienden når fram." }),
	"general": Enhetstype.new({ n = "General", cost = 60, hp = 2, mv = 4, bar = true, d = "Rekrutteres i byer med kaserne. Gir alle andre vennlige enheter i nærheten økt kampkraft. Rekkevidden øker med graden. Kan ikke angripe selv." }),
	"spy": Enhetstype.new({ n = "Infiltratør", cost = 45, hp = 1, mv = 3, sight = 3, stealth = true, d = "Usynlig for alle andre enn fiendens infiltratører. Avdekker kartet og saboterer radarstasjoner, SAM-batterier, flyplasser og festninger fra naboruten. Kan bli oppdaget nær fienden. Blir bedre med erfaring." }),
	"patrol": Enhetstype.new({ n = "Patruljebåt", cost = 30, hp = 2, mv = 6, dom = SEA, sight = 3, d = "Rask speider til havs." }),
	"transport": Enhetstype.new({ n = "Transport", cost = 50, hp = 3, mv = 4, dom = SEA, cap = 6, carries = LAND, d = "Frakter 6 landenheter. Kan ikke angripe." }),
	"fighter": Enhetstype.new({ n = "Jagerfly", cost = 40, hp = 2, mv = 10, dom = AIR, sight = 3, fuel = 20, tech = "fly", d = "Drivstoff til 20 felt. Må lande i egen by, på flyplass eller på hangarskip." }),
	"bomber": Enhetstype.new({ n = "Bombefly", cost = 70, hp = 2, mv = 8, dom = AIR, fuel = 20, land_only = true, once = true, tech = "bombe", d = "Bomber enheter, stasjoner, industri, forsvarsverk og kaserner én gang per runde, med halv risiko for å bli truffet. Må lande i egen by eller på flyplass." }),
	"torpedo": Enhetstype.new({ n = "Torpedobomber", cost = 70, hp = 2, mv = 8, dom = AIR, fuel = 20, once = true, sea_dmg = 6, tech = "torpedo", d = "Sterk mot skip til havs, men kan ikke angripe annet. Ett angrep per runde, med halv risiko for å bli truffet. Må lande i egen by, på flyplass eller på hangarskip." }),
	"recon": Enhetstype.new({ n = "Overvåkingsfly", cost = 60, hp = 2, mv = 10, dom = AIR, sight = 6, fuel = 5, rounds = true, land_only = true, tech = "overvak", d = "Ser seks felt og kan være i luften i inntil fem runder. Ubevæpnet. Må lande i egen by eller på flyplass." }),
	"radar": Enhetstype.new({ n = "Radarstasjon", cost = 40, hp = 2, sight = 4, fixed = true, d = "Plasseres på kartet. Ser dobbelt så langt som vanlige enheter og forsvarer seg som infanteri." }),
	"sam": Enhetstype.new({ n = "SAM-batteri", cost = 60, hp = 2, sight = 3, fixed = true, aa = true, tech = "sam", d = "Plasseres på kartet. Skyter på fiendtlige fly innen tre felt, inntil tre ganger per runde. Forsvarer seg som infanteri." }),
	"airfield": Enhetstype.new({ n = "Flyplass", cost = 50, hp = 2, fixed = true, cap = 4, carries = AIR, tech = "fly", d = "Plasseres på kartet. Inntil fire fly kan lande og fylle drivstoff her. Forsvarer seg som infanteri." }),
	"fortress": Enhetstype.new({ n = "Festning", cost = 80, hp = 3, fixed = true, d = "Plasseres på kartet og kan utvides til nivå 3. Gjør alle enhetene i ruten vanskeligere å treffe, mer for hvert nivå." }),
	"destroyer": Enhetstype.new({ n = "Destroyer", cost = 60, hp = 5, mv = 5, dom = SEA, sonar = true, tech = "stal", d = "Allsidig. Oppdager ubåter på to felts avstand." }),
	"sub": Enhetstype.new({ n = "Ubåt", cost = 60, hp = 3, dmg = 3, mv = 4, dom = SEA, tech = "ubat", d = "Usynlig til den er nær. Treffer hardt, men bare skip." }),
	"carrier": Enhetstype.new({ n = "Hangarskip", cost = 100, hp = 8, mv = 4, dom = SEA, cap = 6, carries = AIR, tech = "hangar", d = "Flytende flyplass for 6 jagerfly og torpedobombere." }),
	"battleship": Enhetstype.new({ n = "Slagskip", cost = 140, hp = 12, dmg = 2, mv = 4, dom = SEA, tech = "artilleri", d = "Hersker til havs og bombarderer kysten." }),
	"cruiser": Enhetstype.new({ n = "Missilkrysser", cost = 240, hp = 14, dmg = 2, mv = 5, dom = SEA, sight = 3, pow = 0.05, shots = 2, missile = 4, sonar = true, aa = true, tech = "missil", d = "Sterkere enn slagskip. Sender to missiler per runde mot mål på land og sjø inntil fire felt unna, skyter ned fly som et SAM-batteri og oppdager ubåter på to felts avstand." }),
}

var TECHS := {
	"fly": { n = "Flyvning", cost = 45, req = [], d = "Åpner for jagerfly og flyplasser." },
	"stal": { n = "Stålskrog", cost = 45, req = [], d = "Åpner for destroyere." },
	"fort": { n = "Bunkerteknikk", cost = 60, req = [], d = "Alle byene dine blir vanskeligere å innta, med eller uten forsvarsverk." },
	"ubat": { n = "Dykkerteknikk", cost = 95, req = ["stal"], d = "Åpner for ubåter." },
	"bombe": { n = "Bombefly", cost = 110, req = ["fly"], d = "Åpner for bombefly." },
	"torpedo": { n = "Flytorpedoer", cost = 110, req = ["fly", "stal"], d = "Åpner for torpedobombere." },
	"overvak": { n = "Langdistansefly", cost = 90, req = ["fly"], d = "Åpner for overvåkingsfly." },
	"sam": { n = "Luftvernraketter", cost = 100, req = ["fly"], d = "Åpner for SAM-batterier." },
	"radar": { n = "Fjernoptikk", cost = 95, req = ["fly"], d = "Alle enheter og byer ser ett felt lenger." },
	"masse": { n = "Masseproduksjon", cost = 130, req = ["stal"], d = "Byene produserer 25 % mer." },
	"motor": { n = "Motorisering", cost = 150, req = ["masse"], d = "Infanteri går tre felt per runde, panser og generaler seks." },
	"hangar": { n = "Hangarskip", cost = 150, req = ["fly", "stal"], d = "Åpner for hangarskip." },
	"artilleri": { n = "Skipskanoner", cost = 180, req = ["masse"], d = "Åpner for slagskip." },
	"missil": { n = "Styrte missiler", cost = 240, req = ["masse", "sam"], d = "Åpner for missilkryssere." },
	"rekk3": { n = "Riflede løp", cost = 80, req = [], d = "Artilleri skyter tre felt." },
	"rekk4": { n = "Haubitser", cost = 160, req = ["rekk3"], d = "Artilleri skyter fire felt." },
}

## Erfaring: 1 poeng for å delta i kamp, 3 for seier. Hver rang over den første gir RANK_HIT på treffsjansen.
const RANKS := [{ n = "Rekrutt", xp = 0 }, { n = "Veteran", xp = 5 }, { n = "Elite", xp = 10 }, { n = "Legende", xp = 20 }]
const RANK_HIT := 0.06
const DUG := 0.15
const GUN := 0.6
## Pris for hvert industritrinn. Hvert trinn gir byen IND_GAIN mer produksjon.
const INDUSTRY := [25, 35, 45, 55, 65]
const IND_GAIN := 0.2
## Forsvarsverk: pris per nivå. Hvert nivå trekker WALL_HIT fra angripernes treffsjanse og WALL_STORM av sjansen for å storme.
const WALL := [30, 45, 60]
const WALL_HIT := 0.08
const WALL_STORM := 0.25
## Festning: pris per nivå. Hvert nivå trekker FORTRESS_HIT fra treffsjansen til den som angriper ruten. Prisene er høye fordi festninger kan låse fronten.
const FORTRESS := [80, 110, 140]
const FORTRESS_HIT := 0.12
## Kaserne: pris, og hvor mye styrke landenheter som bygges i byen etterpå får i tillegg. Gjelder ikke stasjoner.
const BARRACKS := 60
const DRILL := 1
## General: tillegg på kampkraften til andre vennlige enheter innen range felt pluss ett per grad. Flere generaler legges ikke sammen.
const GENERAL := { hit = 0.1, range = 2 }
const GRADES := ["Brigader", "Generalmajor", "Generalløytnant", "Feltmarskalk"]
## Deler av en by som kan ødelegges: felt i By, navn på ett trinn og navn på helheten
const PARTS := {
	"industry": { k = "ind", one = "et industritrinn", all = "industrien" },
	"wall": { k = "wall", one = "ett nivå av forsvarsverket", all = "forsvarsverket" },
	"barracks": { k = "bar", one = "kasernen", all = "kasernen" },
	"fortress": { k = "lvl", one = "ett nivå av festningen", all = "festningen" }, # står på kartet, ikke i en by
}
## SAM: rekkevidde, skudd per runde og treffsjanse. SITE er hvor langt fra byen en stasjon kan plasseres.
const SAM := { range = 3, shots = 3, hit = 0.5 }
const SITE := 8
const BOMB_HIT := 0.6
const BOMB_RISK := 0.5
## Infiltratør: sjansen for å forbli skjult og for å lykkes med sabotasje, og hva hver rang gir i tillegg. Den kan bli oppdaget når en fiende er innen near felt.
const SPY := { hide = 0.5, sab = 0.35, rank = 0.15, near = 2 }
## Pris per rute vei, etter terreng. Mellom to ruter med vei koster et steg ROAD_MV i stedet for 1.
const ROAD := [0, 4, 8, 16, 12]
const ROAD_MV := 0.5
## Jernbane koster RAIL ganger så mye som vei på samme rute, og et steg mellom to ruter med jernbane koster RAIL_MV.
const RAIL := 3
const RAIL_MV := 0.25
## Fjell har tre høyder. PEAK er for høyt for landenheter. HIGH_MV er ekstra bevegelse på høyde 2, og HILL_HIT er forsvarsfordelen etter høyde.
const PEAK := 3
const HIGH_MV := 1
const HILL_HIT := [0.0, 0.12, 0.2, 0.2]
## Elv: ekstra bevegelse for å krysse uten vei eller jernbane, og hvor mye dårligere landenheter treffer når de angriper over den.
const RIVER_MV := 1
const RIVER_HIT := 0.1
## Myr stanser alle landenheter, og den som angriper noen der, treffer BOG_HIT bedre. BOG er andelen av landet som blir myr.
const BOG_HIT := 0.1
const BOG := 0.07
## Skip i by som angripes av landenheter: angriperen treffer hit bedre og gjør dmg i skade per treff, mens skipet ikke gjør mer enn own.
var PORT := { hit = 0.2, dmg = 3, own = 1 }
## Utenfor byer er det plass til STACK enheter i samme rute. Last om bord teller ikke.
const STACK := 2

const RES := {
	"jern": { n = "Jern", d = "+6 % produksjon i alle byer" },
	"olje": { n = "Olje", d = "+15 % på skip og fly" },
	"obs": { n = "Observatorium", d = "+2 forskning per runde" },
}
const NAMES := "Ravnhavn Stormvik Jernby Gråfjord Solund Nordhamn Kongsnes Tårnby Skarvik Eldborg Havøy Vinterfoss Bronsund Ulvdal Falkenes Tordalen Sølvik Kråkstad Myrheim Klippevik Åsgard Lyngmo Fyrvik Steinsund Vargnes Hvalvik Brattås Dyphavn Morkved Rimstad Kvitøy Ormdal Saltnes Tindeby Varden Bølgen Furuset Isfoss Granheim Rødberg Svartvik Torshavn Hammerås Sandøy Elvestad Skogby Bergvik Holmgard Trollnes Ostby"
const PLAYERS := [
	{ name = "Keiseren", color = "#e23b2e", light = "#ff8a75" },
	{ name = "Gulriket", color = "#f0c419", light = "#fff09a" },
	{ name = "Purpurligaen", color = "#a743d6", light = "#dd9bff" },
	{ name = "Den hvite pakt", color = "#dfe7ee", light = "#ffffff" },
]
const SIZES := { "liten": [40, 28], "middels": [56, 36], "stor": [72, 46] }
## Produksjonen til motstanderne. På brutal forsker de også raskere og starter med flere enheter.
const DIFF := { "lett": 0.75, "normal": 1.0, "hard": 1.3, "brutal": 1.7 }
const BRUTAL := { science = 1.5, units = ["army", "army", "tank"] }
const WIN_SHARE := 0.7

# ---------- Lagret tilstand ----------
var klar := false      ## Det finnes et spill
var W := 0
var H := 0
var size := "middels"
var rivals := 2
var diff := "normal"
var frø := 0
var rng := 0
var turn := 1
var cur := 0
var next_id := 1
var ter := PackedByteArray()
var road := PackedInt32Array() ## 0 uten vei, ellers 1 pluss én bit for hver spiller som har sett veien
var high := PackedByteArray() ## Høyden på fjellet, 1 til 3, ellers 0
var river := PackedByteArray() ## Elv langs kantene av ruten: 1 mot øst, 2 mot sør
var rail := PackedInt32Array() ## Som road, men for jernbane. Ruter med jernbane har alltid vei også, så alt som virker på vei, virker her.
var cities: Array[By] = []
var res: Array[Dictionary] = []
var units: Array[Enhet] = []
var players: Array[Spiller] = []
var hendelser: Array[Dictionary] = []
var over := {}         ## Tom til spillet er slutt, så { winner, how }
var battles: Array[Dictionary] = [] ## Kampene i de andre spillernes trekk siden sist

# ---------- Avledet ----------
var roads: Array[int] = []
var by_river := PackedByteArray() ## 1 for ruter der minst én nabo ligger på den andre siden av en elv
var grid: Array = []   ## Enheter per rute, uten last
var ids := {}
var city: Array = []
var res_at: Array = []
var vis: Array = []
var dirty: Array[bool] = []
var comp := PackedInt32Array()
var nabo: Array[PackedInt32Array] = []
var fx: Array[Dictionary] = []
var versjon := 0       ## Øker når enheter eller synsfelt endres. Brukes av mellomlagre.

const D8: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(-1, -1)]
const M32 := 0xffffffff


func _init() -> void:
	for t in TYPES:
		assert(TYPES[t].n)

## Navn midt i en setning
func low(n: String) -> String:
	return n if n.begins_with("SAM") else n.to_lower()

func rnd() -> float:
	rng = (rng + 0x6D2B79F5) & M32
	var t := rng
	t = ((t ^ (t >> 15)) * (t | 1)) & M32
	t ^= (t + (((t ^ (t >> 7)) * (t | 61)) & M32)) & M32
	return (t ^ (t >> 14)) / 4294967296.0

func ri(n: int) -> int:
	return int(rnd() * n)

func idx(x: int, y: int) -> int:
	return y * W + x

func pos(i: int) -> Vector2i:
	return Vector2i(i % W, i / W)

func inside(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < W and y < H

## Avstand mellom to ting med x og y: enheter, byer eller Vector2i
func dist(a, b) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))

func city_at(i: int) -> By:
	return city[i]

func at(i: int) -> Array:
	return grid[i]

func by_id(id: int) -> Enhet:
	return ids.get(id)

func has(p: int, t: String) -> bool:
	return players[p].tech.has(t)

func neigh(i: int) -> PackedInt32Array:
	return nabo[i]


# ---------- Ny verden ----------
class Stoy:
	var step: float
	var gw: int
	var g := PackedFloat64Array()
	func _init(m: Node, w: int, h: int, steg: float) -> void:
		step = steg
		gw = ceili(w / step) + 2
		var n := gw * (ceili(h / step) + 2)
		g.resize(n)
		for i in n: g[i] = m.rnd()
	func v(x: int, y: int) -> float:
		var u := x / step
		var w := y / step
		var x0 := int(u)
		var y0 := int(w)
		var a := u - x0
		var b := w - y0
		a = a * a * (3 - 2 * a)
		b = b * b * (3 - 2 * b)
		var k := y0 * gw + x0
		return (g[k] * (1 - a) + g[k + 1] * a) * (1 - b) + (g[k + gw] * (1 - a) + g[k + gw + 1] * a) * b

func _make_terrain() -> void:
	var a := Stoy.new(self, W, H, 9)
	var b := Stoy.new(self, W, H, 4.5)
	var c := Stoy.new(self, W, H, 2)
	var wood := Stoy.new(self, W, H, 3)
	var hill := Stoy.new(self, W, H, 4)
	var h := PackedFloat64Array()
	for y in H: for x in W:
		var edge := mini(mini(x, y), mini(W - 1 - x, H - 1 - y))
		h.append(a.v(x, y) * 0.55 + b.v(x, y) * 0.32 + c.v(x, y) * 0.13 - (1.0 if edge < 1 else 0.12 if edge < 3 else 0.0))
	var s := h.duplicate()
	s.sort()
	var cut := s[s.size() - 1 - floori(W * H * 0.36)]
	ter = PackedByteArray()
	ter.resize(W * H)
	for i in W * H:
		if h[i] <= cut: ter[i] = HAV
		elif hill.v(i % W, i / W) > 0.7: ter[i] = FJELL
		else: ter[i] = SKOG if wood.v(i % W, i / W) > 0.6 else SLETTE

func _naboer() -> void:
	nabo.clear()
	for i in W * H:
		var l := PackedInt32Array()
		for d in D8:
			var x := i % W + d.x
			var y := i / W + d.y
			if inside(x, y): l.append(y * W + x)
		nabo.append(l)

## Nummererer sammenhengende landmasser
func _label() -> PackedInt32Array:
	var c := PackedInt32Array()
	c.resize(W * H)
	c.fill(-1)
	var n := 0
	for i in W * H:
		if ter[i] and c[i] < 0:
			var q: Array[int] = [i]
			c[i] = n
			while q:
				for j in nabo[q.pop_back()]:
					if ter[j] and c[j] < 0:
						c[j] = n
						q.append(j)
			n += 1
	return c

## Høydene på fjellene. Midten av et fjellområde blir høyest. Topper som ikke kan passeres, står aldri ved kysten og stenger aldri av en del av landet.
func _make_heights(heights: bool) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = rng + 1
	high = PackedByteArray()
	high.resize(W * H)
	var grupper := {} # ruter på 2 x 2 får felles høyde, så fjellene blir sammenhengende: [sum, antall, tilfeldig]
	var fjellnaboer := func(i: int) -> int: return Array(nabo[i]).filter(func(j: int) -> bool: return ter[j] == FJELL).size()
	for i in W * H:
		if ter[i] != FJELL: continue
		var g := Vector2i(i % W / 2, i / W / 2)
		if not grupper.has(g): grupper[g] = [0, 0, r.randf() * 3]
		grupper[g][0] += fjellnaboer.call(i)
		grupper[g][1] += 1
	var topper := []
	for i in W * H:
		if ter[i] != FJELL: continue
		high[i] = 1
		if not heights: continue
		var g: Array = grupper[Vector2i(i % W / 2, i / W / 2)]
		var n: float = float(g[0]) / g[1] + g[2]
		var kyst := Array(nabo[i]).any(func(j: int) -> bool: return not ter[j])
		if n > 5.7: high[i] = 2
		if n > 7.4 and not kyst and nabo[i].size() == 8 and not res.any(func(q: Dictionary) -> bool: return idx(q.x, q.y) == i): topper.append([n, i])
	topper.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for q in topper:
		if _can_block(q[1]): high[q[1]] = PEAK

## Om naborutene fortsatt henger sammen når ruten i ikke kan passeres
func _can_block(i: int) -> bool:
	var igjen: Array = Array(nabo[i]).filter(func(j: int) -> bool: return walkable(j))
	if not igjen: return false
	var q := [igjen.pop_back()]
	while q:
		var a := pos(q.pop_back())
		for j: int in igjen.duplicate():
			if dist(a, pos(j)) == 1:
				igjen.erase(j)
				q.append(j)
	return igjen.is_empty()

func walkable(i: int) -> bool:
	return ter[i] > 0 and high[i] < PEAK

## Myr ligger i små flekker på slette og i skog, helst ved elver og kyst, og aldri inntil en by. Egne tilfeldige tall, så resten av kartet blir likt med og uten.
func _make_bogs() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = rng + 2
	index_rivers()
	var fri := {}
	var antall := 0
	for i in W * H:
		if ter[i]: antall += 1
		if ter[i] == SLETTE or ter[i] == SKOG: fri[i] = true
	for q in res: fri.erase(idx(q.x, q.y))
	for c in cities:
		fri.erase(idx(c.x, c.y))
		for j in nabo[idx(c.x, c.y)]: fri.erase(j)
	var igjen := roundi(antall * BOG)
	for forsøk in 500:
		if igjen <= 0 or not fri: break
		var i: int = fri.keys()[r.randi() % fri.size()]
		var vått := by_river[i] or Array(nabo[i]).any(func(j: int) -> bool: return not ter[j])
		if not vått and r.randf() < 0.7: continue
		var kant := [i]
		for k in r.randi_range(2, 5):
			if not kant or igjen <= 0: break
			var j: int = kant.pop_at(r.randi() % kant.size())
			if not fri.has(j): continue
			fri.erase(j)
			ter[j] = MYR
			igjen -= 1
			for d in 4:
				var q := pos(j) + D8[d]
				if inside(q.x, q.y) and fri.has(idx(q.x, q.y)): kant.append(idx(q.x, q.y))

## Elver følger kantene mellom rutene, fra innlandet og ned til kysten. De har egne tilfeldige tall, så resten av kartet blir likt med og uten elver.
func _make_rivers() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = rng
	var w := W + 1 # hjørnene mellom rutene ligger i et eget rutenett
	var n := w * (H + 1)
	var land := func(x: int, y: int) -> bool: return inside(x, y) and ter[y * W + x] > 0
	var D := PackedInt32Array()
	D.resize(n)
	D.fill(-1)
	var ned := PackedInt32Array() # neste hjørne på vei mot havet
	ned.resize(n)
	ned.fill(-1)
	var lengde := PackedInt32Array()
	lengde.resize(n)
	var done := PackedByteArray()
	done.resize(n)
	var buckets: Array[Array] = [[]]
	var antall_land := 0
	for y in H + 1: for x in w:
		if land.call(x, y): antall_land += 1
		var k := 0
		for q: Vector2i in [Vector2i(x - 1, y - 1), Vector2i(x, y - 1), Vector2i(x - 1, y), Vector2i(x, y)]: k += int(land.call(q.x, q.y))
		if k > 0 and k < 4:
			D[y * w + x] = 0
			buckets[0].append(y * w + x)
	var d := 0
	while d < buckets.size():
		for v: int in buckets[d]:
			if done[v]: continue
			done[v] = 1
			for k in 4:
				var t := Vector2i(v % w, v / w) + D8[k]
				if t.x < 0 or t.y < 0 or t.x > W or t.y > H: continue
				var j := t.y * w + t.x
				if done[j]: continue
				var e := _edge(v % w, v / w, D8[k])
				if e.x < 0 or not land.call(e.x, e.y) or not land.call(e.x + int(e.z == 1), e.y + int(e.z == 2)): continue
				var c := d + r.randi_range(2, 7) # ujevn pris gir svinger
				if D[j] < 0 or c < D[j]:
					D[j] = c
					ned[j] = v
					lengde[j] = lengde[v] + 1
					while buckets.size() <= c: buckets.append([])
					buckets[c].append(j)
		d += 1
	# Kilder ligger helst i fjellet og ikke tett på en annen elv
	var kilder := []
	for v in n:
		if lengde[v] < 4: continue
		var fjell := false
		for a in [0, 1]: for b in [0, 1]:
			if ter[(v / w - b) * W + v % w - a] == FJELL: fjell = true
		kilder.append([r.randf() + (0.6 if fjell else 0.0) + 0.05 * mini(lengde[v], 10), v])
	kilder.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var brukt := {}
	var igjen := maxi(3, roundi(antall_land / 65.0))
	for q in kilder:
		if not igjen: break
		var v: int = q[1]
		if brukt.keys().any(func(o: int) -> bool: return dist(Vector2i(o % w, o / w), Vector2i(v % w, v / w)) < 3): continue
		igjen -= 1
		while v >= 0 and not brukt.has(v):
			brukt[v] = true
			var t := ned[v]
			if t >= 0:
				var e := _edge(v % w, v / w, Vector2i(t % w - v % w, t / w - v / w))
				river[e.y * W + e.x] |= e.z
			v = t

## Kanten fra hjørnet (x, y) i retning d: ruten den hører til, og hvilken side av den. Hjørnet (x, y) er øverst til venstre i ruten (x, y).
func _edge(x: int, y: int, d: Vector2i) -> Vector3i:
	if d.x: return Vector3i(mini(x, x + d.x), y - 1, 2)
	return Vector3i(x - 1, mini(y, y + d.y), 1)

func create(valg := {}) -> void:
	size = valg.get("size", "middels")
	rivals = valg.get("rivals", 2)
	diff = valg.get("diff", "normal")
	frø = valg.get("seed", randi() & 0x7fffffff)
	var demo: bool = valg.get("demo", false)
	W = SIZES[size][0]
	H = SIZES[size][1]
	_naboer()
	var tries := -1
	while true:
		tries += 1
		rng = (frø + tries * 7919) & M32
		turn = 1; cur = 0; next_id = 1; over = {}
		cities.clear(); res.clear(); units.clear(); players.clear(); hendelser.clear(); battles.clear()
		_make_terrain()
		road = PackedInt32Array()
		road.resize(W * H)
		rail = PackedInt32Array()
		rail.resize(W * H)
		river = PackedByteArray()
		river.resize(W * H)
		var c0 := _label()
		var land: Array[int] = []
		for i in W * H:
			if ter[i]: land.append(i)
		var names := Array(NAMES.split(" "))
		var want := mini(names.size(), roundi(W * H / 66.0))
		for k in 6000:
			if cities.size() >= want: break
			var i := land[ri(land.size())]
			var p := pos(i)
			var co := false
			for j in nabo[i]:
				if not ter[j]: co = true
			if not co and rnd() < 0.55: continue
			if cities.any(func(q: By) -> bool: return dist(q, p) < 3): continue
			ter[i] = SLETTE
			var c := By.new()
			c.id = cities.size(); c.x = p.x; c.y = p.y; c.coastal = co
			c.name = names.pop_at(ri(names.size()))
			c.size = 1 + ri(2)
			cities.append(c)
		var n_city := {} # hovedsteder må ha noe å ekspandere til på egen landmasse
		for c in cities:
			var k := c0[idx(c.x, c.y)]
			n_city[k] = n_city.get(k, 0) + 1
		var cand := cities.filter(func(c: By) -> bool: return c.coastal and n_city[c0[idx(c.x, c.y)]] >= 3)
		if cand.size() <= rivals: continue
		var best := []
		var best_d := -1
		for k in 400:
			var pick := []
			while pick.size() < rivals + 1:
				var c: By = cand[ri(cand.size())]
				if not pick.has(c): pick.append(c)
			var d := 1000000000
			for a in pick.size():
				for b in range(a + 1, pick.size()): d = mini(d, dist(pick[a], pick[b]))
			if d > best_d:
				best_d = d
				best = pick
		if best_d < 10 and tries < 40: continue
		var opptatt := {}
		for c in cities: opptatt[idx(c.x, c.y)] = true
		var free := land.filter(func(i: int) -> bool: return not opptatt.has(i))
		var kinds := RES.keys()
		var k := 0
		while k < want * 0.7:
			var i: int = free.pop_at(ri(free.size()))
			res.append({ x = i % W, y = i / W, k = kinds[k % 3], owner = -1 })
			k += 1
		for p in rivals + 1:
			var P := Spiller.new()
			P.name = PLAYERS[p].name; P.color = PLAYERS[p].color; P.light = PLAYERS[p].light
			P.human = p == 0 and not demo
			P.seen.resize(W * H)
			players.append(P)
		_make_heights(valg.get("høyder", true))
		if valg.get("elver", true): _make_rivers()
		if valg.get("myr", true): _make_bogs()
		index()
		for p in best.size():
			best[p].owner = p
			best[p].size = 3
			for j in 2: spawn(p, "army", best[p])
			if diff == "brutal" and not players[p].human:
				for t: String in BRUTAL.units: spawn(p, t, best[p])
		for p in players.size(): look(p)
		break
	klar = true

func index() -> void:
	if nabo.size() != W * H or nabo[0].size() != 3 or nabo[W - 1][0] != 2 * W - 1: _naboer()
	roads.clear()
	grid = []
	city = []
	res_at = []
	for i in W * H:
		if road[i]: roads.append(i)
		grid.append([])
		city.append(null)
		res_at.append(null)
	ids = {}
	index_rivers()
	for c in cities: city[idx(c.x, c.y)] = c
	for r in res: res_at[idx(r.x, r.y)] = r
	for u in units:
		u.T = TYPES[u.t]
		u.hold.clear()
		ids[u.id] = u
	for u in units:
		if u.on: _inn_i_last(ids[u.on], u)
		else: grid[idx(u.x, u.y)].append(u)
	vis = []
	dirty = []
	for p in players:
		vis.append(null)
		dirty.append(true)
	fx.clear()
	versjon += 1
	comp = _label()


# ---------- Lagring ----------
## Hele tilstanden som en ordbok som kan skrives som JSON
func til_ordbok() -> Dictionary:
	return { "v": 1, "W": W, "H": H, "size": size, "rivals": rivals, "diff": diff, "seed": frø, "rng": rng if rng < 0x80000000 else rng - 0x100000000, "turn": turn, "cur": cur, "nextId": next_id,
		"ter": Array(ter), "road": Array(road), "rail": Array(rail), "river": Array(river), "high": Array(high), "cities": cities.map(func(c: By) -> Dictionary: return c.til_ordbok()), "res": res, "units": units.map(func(u: Enhet) -> Dictionary: return u.til_ordbok()),
		"players": players.map(func(p: Spiller) -> Dictionary: return p.til_ordbok()), "log": hendelser, "over": over if over else null, "battles": battles }

func fra_ordbok(q: Dictionary) -> void:
	W = int(q.W); H = int(q.H); size = q.size; rivals = int(q.rivals); diff = q.diff; frø = int(q.seed); rng = int(q.rng) & M32; turn = int(q.turn); cur = int(q.cur); next_id = int(q.nextId)
	ter = PackedByteArray(q.ter)
	road = PackedInt32Array(q.road)
	rail = PackedInt32Array(q.get("rail", [])) # mangler i spill lagret før jernbanen kom
	rail.resize(W * H)
	river = PackedByteArray(q.get("river", []))
	river.resize(W * H)
	high = PackedByteArray(q.get("high", Array(ter).map(func(t: float) -> int: return int(t == FJELL)))) # eldre spill har bare lave fjell
	cities.assign((q.cities as Array).map(func(c: Dictionary) -> By: return By.fra_ordbok(c)))
	units.assign((q.units as Array).map(func(u: Dictionary) -> Enhet: return Enhet.fra_ordbok(u)))
	players.assign((q.players as Array).map(func(p: Dictionary) -> Spiller: return Spiller.fra_ordbok(p)))
	var hele := func(d: Dictionary) -> Dictionary: # JSON gir bare desimaltall
		var ut := {}
		for k in d: ut[k] = int(d[k]) if d[k] is float else d[k]
		return ut
	res.assign((q.res as Array).map(hele))
	hendelser.assign((q.log as Array).map(hele))
	battles.assign((q.get("battles", []) as Array).map(hele))
	over = hele.call(q.over) if q.over else {}
	index()
	klar = true


# ---------- Enheter ----------
func drills(t: String) -> bool:
	return TYPES[t].dom == LAND and not TYPES[t].fixed and not TYPES[t].bar and not TYPES[t].stealth

func max_hp(u: Enhet) -> int:
	return u.T.hp + u.drill

func max_mv(u: Enhet) -> int:
	return u.T.mv + (u.T.mv / 2 if (u.T.troop or u.T.bar) and has(u.o, "motor") else 0)

## Bevegelse som går med i skog og fjell. Panser og generaler tar to slike ruter per runde, andre én.
func rough(u: Enhet) -> int:
	return max_mv(u) / 2 if u.t == "tank" or u.t == "general" else max_mv(u)

func level(u: Enhet) -> int:
	var n := 0
	for k in RANKS.size():
		if u.xp >= RANKS[k].xp: n = k
	return n

## Hva det koster å gå inn i en landrute uten vei, utenom elv og høyde. Myr tar alt.
func ground(u: Enhet, i: int) -> int:
	if city[i] or ter[i] <= SLETTE: return 1
	return max_mv(u) if ter[i] == MYR else rough(u)

func power(u: Enhet) -> float:
	return RANK_HIT * level(u) + u.T.pow

func title(u: Enhet, l := -1) -> String:
	if l < 0: l = level(u)
	return GRADES[l] if u.t == "general" else RANKS[l].n

func command(g: Enhet) -> int:
	return GENERAL.range + level(g)

## Generalen som støtter enheten: den nærmeste innen rekkevidde, ellers null. Om bord i skip gir generalen ingen støtte.
## Med view regnes bare generaler spilleren view kan se, så visningen ikke røper skjulte generaler.
func leader(u: Enhet, view := -1) -> Enhet:
	var best: Enhet = null
	var d := 0
	for g in units:
		if g.T.bar and g.o == u.o and g != u and not g.on:
			var e := dist(g, u)
			if e > command(g) or (view >= 0 and not sees(view, g)): continue
			if not best or e < d or (e == d and g.xp > best.xp):
				best = g
				d = e
	return best

func lead(u: Enhet, view := -1) -> float:
	return GENERAL.hit if leader(u, view) else 0.0

## Generalen får samme poeng som enheten han støttet: 3 for seier, ellers 1. En general som gikk tapt i kampen, får ingenting.
func credit(g: Enhet, n: int) -> void:
	if g and ids.has(g.id): grant(g, n)

func grant(u: Enhet, n: int) -> void:
	var before := level(u)
	u.xp += n
	if level(u) > before: noter(u.o, "%s er forfremmet til %s!" % [u.T.n, title(u).to_lower()], u.x, u.y, "good")

## Befesting tar én hel runde. Har enheten alt gått, begynner den å telle neste runde.
func fortify(u: Enhet) -> Dictionary:
	if not u.T.troop: return _nei("Bare infanteri og panser kan befeste seg.")
	if u.on: return _nei("Enheten må stå på land.")
	if u.ord != "fort":
		u.ord = "fort"
		u.ord_n = 0 if u.dug else 1 if u.mv >= max_mv(u) else 2
	return { ok = true }

func _nei(why: String) -> Dictionary:
	return { ok = false, why = why }

func _leave(u: Enhet) -> void:
	u.dug = 0
	if u.ord == "fort": u.ord = ""

func spawn(o: int, t: String, c, drill := 0) -> Enhet:
	var u := Enhet.new()
	u.id = next_id
	next_id += 1
	u.o = o; u.t = t; u.T = TYPES[t]; u.x = c.x; u.y = c.y
	u.hp = u.T.hp + drill
	u.drill = drill
	u.fuel = u.T.fuel
	u.mv = max_mv(u)
	units.append(u)
	ids[u.id] = u
	grid[idx(u.x, u.y)].append(u)
	touch()
	return u

func touch() -> void:
	versjon += 1
	dirty.fill(true)

func cargo(u: Enhet) -> Array[Enhet]:
	return u.hold.duplicate()

func _inn_i_last(s: Enhet, u: Enhet) -> void:
	var k := s.hold.size()
	while k > 0 and s.hold[k - 1].id > u.id: k -= 1
	s.hold.insert(k, u)

func _lift(u: Enhet) -> void:
	if u.on:
		var s: Enhet = ids.get(u.on)
		if s: s.hold.erase(u)
	else: grid[idx(u.x, u.y)].erase(u)

func kill(u: Enhet) -> void:
	if not ids.has(u.id): return
	for v in cargo(u): kill(v)
	_lift(u)
	ids.erase(u.id)
	units.erase(u)
	players[u.o].lost += 1
	touch()

func _place(u: Enhet, x: int, y: int, on := 0) -> void:
	_lift(u)
	_leave(u)
	u.x = x; u.y = y; u.on = on
	if on: _inn_i_last(ids[on], u)
	else: grid[idx(x, y)].append(u)
	for v in u.hold:
		v.x = x
		v.y = y
	touch()

func ship_with_room(i: int, o: int, T: Enhetstype) -> Enhet:
	for v: Enhet in grid[i]:
		if v.T.cap and v.o == o and v.T.carries == T.dom and (not T.land_only or v.T.fixed) and v.hold.size() < v.T.cap: return v
	return null

func full(u: Enhet, i: int) -> bool:
	return grid[i].size() >= STACK and not city[i] and grid[i][0].o == u.o and not ship_with_room(i, u.o, u.T)

## Når forsvareren taper, går alt i ruten tapt, også last og fly på flyplass. Returnerer antall enheter.
func _wipe(i: int) -> int:
	var us: Array[Enhet] = []
	for u: Enhet in grid[i]:
		us.append(u)
		us.append_array(u.hold)
	for u in us: kill(u)
	return us.size()

func _also(n: int) -> String:
	return " %d enheter gikk tapt i ruten." % n if n > 1 else ""

## Tar om bord alt som får plass fra samme by. Befestede enheter blir igjen som garnison.
func load_all(ship: Enhet) -> int:
	var n := 0
	for v: Enhet in at(idx(ship.x, ship.y)).duplicate():
		if v.o == ship.o and v.T.dom == ship.T.carries and not v.T.land_only and not v.T.fixed and not v.dug and v.ord != "fort" and ship.hold.size() < ship.T.cap:
			_place(v, ship.x, ship.y, ship.id)
			v.ord = ""
			n += 1
	return n

func board(u: Enhet) -> bool:
	var s := ship_with_room(idx(u.x, u.y), u.o, u.T) if not u.on else null
	if s:
		_place(u, u.x, u.y, s.id)
		u.ord = ""
	return s != null


# ---------- Synsfelt ----------
func sight(u: Enhet) -> int:
	return sight_type(u.t, u.o)

func sight_type(t: String, o: int) -> int:
	var extra := 1 if has(o, "radar") else 0
	return 2 * (TYPES.army.sight + extra) if t == "radar" else TYPES[t].sight + extra

func look(p: int) -> PackedByteArray:
	if not dirty[p] and vis[p] != null: return vis[p]
	var v := PackedByteArray()
	v.resize(W * H)
	var P := players[p]
	var seen := P.seen
	var extra := 1 if has(p, "radar") else 0
	var gjort := {} # flere enheter på samme rute ser det samme
	for u in units:
		if u.o != p: continue
		var r := 2 * (TYPES.army.sight + extra) if u.t == "radar" else u.T.sight + extra
		var i := u.y * W + u.x
		if gjort.get(i, 0) >= r: continue
		gjort[i] = r
		for b in range(maxi(0, u.y - r) * W, mini(H - 1, u.y + r) * W + 1, W):
			for k in range(b + maxi(0, u.x - r), b + mini(W - 1, u.x + r) + 1):
				v[k] = 1
				seen[k] = 1
	for c in cities:
		if c.owner != p: continue
		var r := 2 + extra
		for b in range(maxi(0, c.y - r) * W, mini(H - 1, c.y + r) * W + 1, W):
			for k in range(b + maxi(0, c.x - r), b + mini(W - 1, c.x + r) + 1):
				v[k] = 1
				seen[k] = 1
	P.seen = seen
	for c in cities:
		if v[c.y * W + c.x]:
			P.mem[c.id] = c.owner
			P.wall[c.id] = c.wall
	for i in roads:
		if v[i]:
			road[i] |= 2 << p
			if rail[i]: rail[i] |= 2 << p
	vis[p] = v
	dirty[p] = false
	return v

func sees(p: int, u: Enhet) -> bool:
	if u.o == p: return true
	if dirty[p] or vis[p] == null: look(p)
	if not vis[p][u.y * W + u.x]: return false
	if u.T.stealth: # bare den som har avslørt den, eller som har egne infiltratører i nærheten
		return u.expo & (1 << p) != 0 or units.any(func(w: Enhet) -> bool: return w.T.stealth and w.o == p and dist(w, u) <= sight(w))
	if u.t != "sub" or city[u.y * W + u.x]: return true
	for w in units:
		if w.o == p and dist(w, u) <= (2 if w.T.sonar else 1): return true
	return false

func foes_seen(p: int, i: int) -> Array[Enhet]:
	var l: Array[Enhet] = []
	for u: Enhet in grid[i]:
		if u.o != p and sees(p, u): l.append(u)
	return l

func known(p: int, c: By) -> bool:
	return players[p].mem.has(c.id)


# ---------- Elv ----------
func index_rivers() -> void:
	by_river = PackedByteArray()
	by_river.resize(W * H)
	for i in W * H:
		for j in nabo[i]:
			if crosses(i, j):
				by_river[i] = 1
				break

## Om steget mellom to naboruter går over en elv. På skrå gjelder det bare når begge veiene rundt hjørnet er stengt av elva.
func crosses(a: int, b: int) -> bool:
	var A := pos(a)
	var B := pos(b)
	if dist(A, B) != 1: return false
	if A.y == B.y: return river[mini(a, b)] & 1 != 0
	if A.x == B.x: return river[mini(a, b)] & 2 != 0
	var i := idx(mini(A.x, B.x), mini(A.y, B.y))
	var nord := river[i] & 1
	var sør := river[i + W] & 1
	var vest := river[i] & 2
	var øst := river[i + 1] & 2
	if (A.x < B.x) == (A.y < B.y): return (nord or øst) and (vest or sør)
	return (nord or vest) and (øst or sør)

## Landenheter som angriper over elv, treffer dårligere. Skudd, bomber og skip blir ikke påvirket.
func river_loss(u: Enhet, i: int) -> float:
	return RIVER_HIT if u.T.dom == LAND and u.t != "artillery" and not u.on and crosses(idx(u.x, u.y), i) else 0.0


# ---------- Vei og jernbane ----------
func road_known(p: int, i: int) -> bool:
	return (road[i] & (2 << p)) != 0

func rail_known(p: int, i: int) -> bool:
	return (rail[i] & (2 << p)) != 0

## Bevegelse for ett steg på vei eller jernbane, eller 0 når de to rutene ikke er forbundet. Byer har begge deler.
func _way(a: int, b: int) -> float:
	if (rail[a] or rail[b]) and (rail[a] or city[a]) and (rail[b] or city[b]): return RAIL_MV
	return ROAD_MV if (road[a] or city[a]) and (road[b] or city[b]) else 0.0

## Hva én rute koster. kind er "road" eller "rail".
func way_price(kind: String, i: int) -> int:
	return ROAD[ter[i]] * (RAIL if kind == "rail" else 1)

func _has_way(kind: String, i: int) -> bool:
	return (rail if kind == "rail" else road)[i] != 0

func pave(i: int, p: int, kind := "road") -> void:
	if not road[i]: roads.append(i)
	road[i] |= 1 | (2 << p)
	if kind == "rail": rail[i] |= 1 | (2 << p)

## Billigste trasé fra en by til alle kjente ruter på land. Det som alt er bygd av samme slag, er gratis.
class Veiplan:
	var m: Node
	var p: int
	var kind: String
	var start: int
	var from := {}
	var done := {}

	func _init(motor: Node, c: By, slag: String) -> void:
		m = motor
		kind = slag
		p = c.owner
		start = m.idx(c.x, c.y)
		var seen: PackedByteArray = m.players[p].seen
		var D := { start: 0 }
		var buckets := [[start]]
		var d := 0
		while d < buckets.size():
			for i: int in buckets[d]:
				if done.has(i): continue
				done[i] = true
				var k: By = m.city[i]
				if k and k.owner != p: continue # veien kan gå fram til en fremmed by, men ikke gjennom
				for j: int in m.nabo[i]:
					if not seen[j] or not m.walkable(j) or done.has(j): continue
					var straight: bool = i % m.W == j % m.W or i / m.W == j / m.W
					var e := d + price(j) * 8 + (2 if straight else 3) # korteste av like billige
					if not D.has(j) or e < D[j]:
						D[j] = e
						from[j] = i
						while buckets.size() <= e: buckets.append([])
						buckets[e].append(j)
			d += 1

	func price(i: int) -> int:
		return 0 if m.city[i] or (m.rail_known(p, i) if kind == "rail" else m.road_known(p, i)) else m.way_price(kind, i)

	## Returnerer { route, tiles, cost }, eller en tom ordbok når målet ikke kan nås
	func find(goal: int) -> Dictionary:
		if goal == start or not done.has(goal): return {}
		var route: Array[int] = []
		var k := goal
		while k != start:
			route.append(k)
			k = from[k]
		route.reverse()
		var tiles := route.filter(func(i: int) -> bool: return price(i) > 0)
		var cost := 0
		for i in tiles: cost += price(i)
		return { route = route, tiles = tiles, cost = cost }

func road_planner(c: By, kind := "road") -> Veiplan:
	return Veiplan.new(self, c, kind)

func start_road(c: By, tiles: Array, kind := "road") -> bool:
	if not tiles: return false
	var back: String = c.road.back if c.road else c.site.back if c.site else c.prod
	c.site = {}
	if c.prod != kind: c.work = floorf(c.work / 2)
	c.prod = kind
	var total := 0
	for i: int in tiles: total += way_price(kind, i)
	c.road = { tiles = tiles.duplicate(), back = back, total = total }
	c.fresh = false
	return true

func road_left(c: By) -> int:
	var n := 0
	for i: int in c.road.get("tiles", []):
		if not _has_way(c.prod, i): n += way_price(c.prod, i)
	return n

func _build_road(c: By) -> void:
	var o := c.owner
	var l: Array = c.road.tiles
	var kind := c.prod
	var hva := "Jernbanen" if kind == "rail" else "Veien"
	c.work += output(c)
	while l:
		var i: int = l[0]
		var price := way_price(kind, i)
		if _has_way(kind, i):
			pave(i, o, kind)
			l.pop_front()
			continue
		if at(i).any(func(u: Enhet) -> bool: return u.o != o) and not _vik(o, i, false):
			c.work = minf(c.work, price)
			noter(o, "%s fra %s er stanset av fiender." % [hva, c.name], i % W, i / W, "bad")
			break
		if c.work < price: break
		c.work -= price
		pave(i, o, kind)
		l.pop_front()
	if l: return
	c.prod = c.road.back if can_build(c, c.road.back) else "army"
	c.road = {}
	c.work = 0
	if players[o].human: c.done = kind
	noter(o, "%s har bygget ferdig %s." % [c.name, low(hva)], c.x, c.y, "good")


# ---------- Kamp ----------
func can_hit(u: Enhet, foe: Enhet, i: int) -> bool:
	var land := ter[i] > 0
	if u.T.troop: return land
	if u.T.stealth: return foe.T.stealth # bare mot andre infiltratører
	match u.t:
		"transport", "artillery", "general": return false # artilleri skyter i stedet, se shoot
		"recon": return false
		"sub", "torpedo": return not land and foe.T.dom == SEA
		"patrol", "carrier": return not land
		"bomber": return foe.T.dom != AIR or city[i] != null # bare fly som står på bakken
	return true

func _worth(u: Enhet) -> float:
	if u.T.stealth: return 0.001 * u.hp # forsvarer aldri ruten når andre kan
	return u.hp * u.T.dmg * (1 + 4 * power(u)) * (1.5 if u.dug else 1.0)

## Om foe er et skip i en by og u angriper fra land
func in_port(u: Enhet, foe: Enhet, i: int) -> bool:
	return foe.T.dom == SEA and u.T.dom == LAND and city[i] != null

## Den som forsvarer blant us. Mot angriperen u i rute i teller skip i by for det de er verdt der, så garnisonen går foran når den er sterkere.
func strongest(us: Array, u: Enhet = null, i := -1) -> Enhet:
	var a: Enhet = null
	var best := 0.0
	for b: Enhet in us:
		var w := _worth(b)
		if u and in_port(u, b, i): w *= float(mini(b.T.dmg, PORT.own)) / b.T.dmg / PORT.dmg / (1 + 4 * PORT.hit)
		if not a or w > best:
			a = b
			best = w
	return a

func defender(i: int, u: Enhet = null) -> Enhet:
	return strongest(grid[i], u, i)

## Med view regnes bare fiendtlige generaler spilleren view kan se. Med SELV er det angriperen, med ALLE regnes alt med, som i selve kampen.
const SELV := -2
const ALLE := -1
func hit_chance(u: Enhet, foe: Enhet, i: int, view := SELV, shot := false) -> float:
	var p := (GUN if shot or u.t == "artillery" else 0.5) + power(u) - power(foe) + lead(u) - lead(foe, u.o if view == SELV else view)
	var c: By = city[i]
	if foe.dug: p -= DUG
	if c: p -= (0.16 if has(foe.o, "fort") else 0.07) + WALL_HIT * c.wall
	elif ter[i] == FJELL: p -= HILL_HIT[high[i]]
	elif ter[i] == SKOG: p -= 0.07
	elif ter[i] == MYR: p += BOG_HIT
	if in_port(u, foe, i): p += PORT.hit
	if u.T.troop and ter[idx(u.x, u.y)] == HAV: p -= 0.07
	p -= river_loss(u, i)
	var f := fort_at(i)
	if f and f.o == foe.o: p -= FORTRESS_HIT * f.lvl
	return minf(0.9, maxf(0.1, p))

## Skade per treff når u angriper foe i rute i
func damage(u: Enhet, foe: Enhet, i: int) -> int:
	if in_port(u, foe, i): return u.T.dmg * PORT.dmg
	return u.T.sea_dmg if u.T.sea_dmg and foe.T.dom == SEA else u.T.dmg

## Skade per treff når foe forsvarer seg mot u
func damage_back(u: Enhet, foe: Enhet, i: int) -> int:
	return mini(foe.T.dmg, PORT.own) if in_port(u, foe, i) else foe.T.dmg

## Bombefly og torpedobombere som angriper, blir bare truffet av annethvert treff. Mot jagerfly gjelder vanlige regler.
func _risk(u: Enhet, foe: Enhet) -> float:
	return BOMB_RISK if u.T.once and foe.t != "fighter" else 1.0

## Sjansen for at u vinner over foe
func odds(u: Enhet, foe: Enhet, i: int) -> float:
	var p := hit_chance(u, foe, i)
	var q := (1 - p) * _risk(u, foe)
	var gir := damage(u, foe, i)
	var tar := damage_back(u, foe, i)
	var f: Array[PackedFloat64Array] = [] # f[a][b]: a og b er styrken som er igjen
	for a in u.hp + 1:
		var rad := PackedFloat64Array()
		rad.resize(foe.hp + 1)
		rad[0] = 1.0
		if a:
			var tap := a - tar
			for b in range(1, foe.hp + 1):
				rad[b] = (p * rad[maxi(0, b - gir)] + q * (f[tap][b] if tap > 0 else 0.0)) / (p + q)
		f.append(rad)
	return f[u.hp][foe.hp]


# ---------- Kamprapport ----------
## a og d er angriper og forsvarer, dt er typen som forsvarte (tom når det var selve byen), win er hvem det gikk best for.
func _report(a: Enhet, d_o: int, d: Enhet, x: int, y: int, win: String, text: String) -> void:
	var h := -1
	for p in players.size():
		if players[p].human:
			h = p
			break
	if h < 0 or players[cur].human: return
	var own := a.o == h or d_o == h
	if not own and not (look(h)[idx(x, y)] and (not d or sees(h, d))): return
	var c: By = city[idx(x, y)]
	battles.append({ a = a.o, at = a.t if own or sees(h, a) else "", d = d_o, dt = d.t if d else "", city = c.id if c else -1, x = x, y = y, win = win, text = text })

func _synlig_for(i: int) -> Array:
	var l := []
	for q in players.size(): l.append(look(q)[i])
	return l


# ---------- Artilleri og missiler ----------
func gun_range(u: Enhet) -> int:
	if u.T.missile: return u.T.missile
	return 2 + int(has(u.o, "rekk3")) + int(has(u.o, "rekk4")) if u.t == "artillery" else 0

## Artilleri kan ikke skyte etter å ha flyttet. Missiler sendes én gang per runde, også underveis.
func can_shoot(u: Enhet) -> bool:
	if not gun_range(u) or u.on: return false
	return u.mv > 0 and not u.bombed if u.T.missile else u.mv >= max_mv(u)

## Synlig mål på feltet som artilleri eller missiler kan ramme nå, ellers null. Fly i lufta kan ikke treffes.
func target(u: Enhet, i: int) -> Enhet:
	if not can_shoot(u) or dist(u, pos(i)) > gun_range(u): return null
	return strongest(foes_seen(u.o, i).filter(func(v: Enhet) -> bool: return v.T.dom != AIR or city[i]), u, i)

func targets(u: Enhet) -> Array:
	var out := []
	var r := gun_range(u)
	if can_shoot(u):
		for y in range(u.y - r, u.y + r + 1):
			for x in range(u.x - r, u.x + r + 1):
				if not inside(x, y): continue
				var foe := target(u, idx(x, y))
				if foe: out.append({ i = idx(x, y), foe = foe, kill = kill_chance(u, foe, idx(x, y)) })
	return sortert(out, func(t): return -t.kill)

## Stabil sortering etter en tallverdi, minste først
func sortert(l: Array, verdi: Callable) -> Array:
	var par := []
	for k in l.size(): par.append([verdi.call(l[k]), k])
	par.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	return par.map(func(q): return l[q[1]])

## Sjansen for at én runde med skudd slår ut målet
func kill_chance(u: Enhet, foe: Enhet, i: int) -> float:
	return _slaar_ut(hit_chance(u, foe, i, SELV, true), damage(u, foe, i), u.T.shots, foe.hp)

func _slaar_ut(p: float, dmg: int, n: int, hp: int) -> float:
	if hp <= 0: return 1.0
	if not n: return 0.0
	return p * _slaar_ut(p, dmg, n - 1, hp - dmg) + (1 - p) * _slaar_ut(p, dmg, n - 1, hp)

# ---------- Festning ----------
func fort_at(i: int) -> Enhet:
	for u: Enhet in grid[i]:
		if u.t == "fortress": return u
	return null

## Festningen et angrep kan ta et nivå fra. Det siste nivået forsvinner først når festningen slås ut som en enhet.
func _open_fort(o: int, i: int) -> Enhet:
	var f := fort_at(i)
	return f if f and f.o != o and f.lvl > 1 and look(o)[i] else null

## Forsvarsverk artilleriet kan skyte på nå. En salverunde kan ødelegge ett nivå.
func siege_chance(u: Enhet) -> float:
	return minf(0.9, GUN + power(u) + lead(u))

## Byen (By) eller festningen (Enhet) artilleriet kan skyte ned et nivå av, ellers null
func breach(u: Enhet, i: int) -> RefCounted:
	var c: By = city[i]
	if u.t != "artillery" or not can_shoot(u) or dist(u, pos(i)) > gun_range(u): return null
	if not c: return _open_fort(u.o, i)
	if c.owner >= 0 and c.owner != u.o and c.wall > 0 and look(u.o)[i]: return c
	return null

func breaches(u: Enhet) -> Array:
	var out := []
	if u.t == "artillery":
		for c in cities:
			if breach(u, idx(c.x, c.y)): out.append({ i = idx(c.x, c.y), what = "wall", o = c.owner, sted = c.name, lvl = c.wall, chance = siege_chance(u) })
		for f in units:
			if f.t == "fortress" and breach(u, idx(f.x, f.y)): out.append({ i = idx(f.x, f.y), what = "fortress", o = f.o, sted = "", lvl = f.lvl, chance = siege_chance(u) })
	return out

func shoot_wall(u: Enhet, i: int) -> Dictionary:
	var c = breach(u, i) if not over else null
	if not c: return _nei("Ingen forsvarsverk innen skuddhold der.")
	var what := "wall" if c is By else "fortress"
	var w: Dictionary = PARTS[what]
	var won := rnd() < siege_chance(u)
	var gen := leader(u)
	u.mv = 0
	fx.append({ x = c.x, y = c.y, from = Vector2i(u.x, u.y), a = u.t, d = "", mot = c.owner if c is By else c.o, seen = _synlig_for(i) })
	_raze(u, c, what, won)
	_report(u, c.owner if c is By else c.o, null, c.x, c.y, "a" if won else "d", "Ett nivå av %s ødelagt, %d igjen" % [w.all, c.get(w.k)] if won else "Bommet på %s" % w.all)
	grant(u, 3 if won else 1)
	credit(gen, 3 if won else 1)
	look(u.o)
	return { ok = true, won = won }

## Ødelegger ett trinn av industrien, forsvarsverket eller festningen, eller kasernen, hvis det ble treff, og melder fra til begge parter.
## c er byen, eller festningen når det er den som er målet.
func _raze(u: Enhet, c: RefCounted, what: String, won: bool) -> void:
	var w: Dictionary = PARTS[what]
	var A := u.T.n
	var o: int = c.owner if c is By else c.o
	var sted: String = " i " + c.name if c is By else ""
	if won:
		c.set(w.k, c.get(w.k) - 1)
		if c is By:
			if c.prod == what: c.work = 0
			if not can_build(c, c.prod):
				c.prod = "army"
				c.work = 0
		touch()
	var igjen := "" if what == "barracks" else " %d igjen." % c.get(w.k)
	noter(u.o, "%s ødela %s%s.%s" % [A, w.one, sted, igjen] if won else "%s bommet på %s%s." % [A, w.all, sted], c.x, c.y, "good" if won else "")
	noter(o, ("%s fra %s ødela %s%s." % [A, players[u.o].name, w.one, sted]) if won else ("%s fra %s bommet på %s%s." % [A, players[u.o].name, w.all, sted]), c.x, c.y, "bad" if won else "")

func shoot(u: Enhet, i: int) -> Dictionary:
	if over: return _nei("Spillet er over.")
	if not can_shoot(u): return _nei("Missilene er brukt opp for denne runden." if u.T.missile else "Artilleriet kan ikke skyte etter å ha flyttet eller skutt.")
	var foe := target(u, i)
	if not foe: return _nei("Ingen mål innen %d felt der." % gun_range(u))
	var p := hit_chance(u, foe, i, ALLE, true)
	var ours := leader(u)
	var theirs := leader(foe)
	var x := i % W
	var y := i / W
	var hits := 0
	for k in u.T.shots:
		if foe.hp <= 0: break
		if rnd() < p:
			hits += 1
			foe.hp -= damage(u, foe, i)
	var won := foe.hp <= 0
	var av := "missiler" if u.T.missile else "artilleri"
	if u.T.missile:
		u.bombed = 1
		u.mv = maxf(0, u.mv - 2)
	else: u.mv = 0
	fx.append({ x = x, y = y, from = Vector2i(u.x, u.y), a = "missile" if u.T.missile else u.t, d = "", mot = foe.o, seen = _synlig_for(i) })
	var how := "slo ut" if won else "skadet" if hits else "bommet på"
	var n := _wipe(i) if won else 0
	noter(u.o, "%s %s %s.%s" % [u.T.n, how, low(foe.T.n), _also(n)], x, y, "good" if won else "")
	noter(foe.o, ("%s ble slått ut av %s fra %s.%s" % [foe.T.n, av, players[u.o].name, _also(n)]) if won else ("%s ble beskutt av %s fra %s%s." % [foe.T.n, av, players[u.o].name, " og tok skade" if hits else ""]), x, y, "bad" if won or hits else "")
	_report(u, foe.o, foe, x, y, "a" if hits else "d", "%s slått ut.%s" % [foe.T.n, _also(n)] if won else "%s skadet, styrke %d av %d" % [foe.T.n, foe.hp, max_hp(foe)] if hits else "Bommet")
	if won: players[u.o].kills += n
	else: grant(foe, 1)
	grant(u, 3 if won else 1)
	credit(ours, 3 if won else 1)
	credit(theirs, 1)
	look(u.o)
	check_end()
	return { ok = true, hits = hits, won = won }


# ---------- Bombing og luftvern ----------
func bomb_chance(u: Enhet) -> float:
	return minf(0.9, BOMB_HIT + RANK_HIT * level(u) + lead(u))

func can_bomb(u: Enhet, i: int, what: String) -> bool:
	if what == "fortress": return u.t == "bomber" and _open_fort(u.o, i) != null
	var c: By = city[i]
	return u.t == "bomber" and c != null and c.owner >= 0 and c.owner != u.o and c.get(PARTS[what].k) > 0 and look(u.o)[i]

## Mål et bombefly eller en torpedobomber kan ramme fra der flyet er: enheter, industri, forsvarsverk og kaserner på nabofeltene
func strikes(u: Enhet) -> Array:
	var out := []
	if not u.T.once or u.bombed or u.mv <= 0 or u.fuel <= 0: return out
	for i in nabo[idx(u.x, u.y)]:
		var foe := strongest(foes_seen(u.o, i))
		if foe and can_hit(u, foe, i): out.append({ i = i, foe = foe, chance = odds(u, foe, i) })
		for what in PARTS:
			if can_bomb(u, i, what): out.append({ i = i, what = what, city = city_at(i), chance = bomb_chance(u) })
	return out

func bomb_city(u: Enhet, i: int, what: String) -> Dictionary:
	var w: Dictionary = PARTS[what]
	if over or u.bombed or u.mv <= 0 or u.fuel <= 0 or not can_bomb(u, i, what) or dist(u, pos(i)) != 1: return _nei("Bombeflyet kan ikke bombe %s der nå." % w.all)
	var c: RefCounted = fort_at(i) if what == "fortress" else city_at(i)
	var o: int = c.owner if c is By else c.o
	var sted: String = c.name if c is By else "festningen"
	u.bombed = 1
	u.mv = maxf(0, u.mv - 2)
	u.fuel -= 1
	if flak(u): return { ok = true, fight = true, won = false }
	fx.append({ x = c.x, y = c.y, a = u.t, d = "", mot = o, seen = _synlig_for(i) })
	var won := rnd() < bomb_chance(u)
	var ours := leader(u)
	_raze(u, c, what, won)
	var stor: String = w.one
	var did := "%s ødelagt%s" % [stor[0].to_upper() + stor.substr(1), "" if what == "barracks" else ", %d igjen" % c.get(w.k)] if won else "Bommet på %s" % w.all
	var win := "a" if won else "d"
	var guard := defender(i) # garnisonen skyter tilbake
	var theirs := leader(guard) if guard else null
	if guard and rnd() < (1 - hit_chance(u, guard, i, ALLE)) * _risk(u, guard):
		u.hp -= guard.T.dmg
		if u.hp <= 0:
			_report(u, o, null, c.x, c.y, win, did + ". Bombeflyet ble skutt ned")
			noter(u.o, "Bombeflyet ble skutt ned over %s." % sted, c.x, c.y, "bad")
			noter(o, "Garnisonen i %s skjøt ned et bombefly." % sted, c.x, c.y, "good")
			players[o].kills += 1
			kill(u)
			grant(guard, 3)
			credit(theirs, 3)
			credit(ours, 3 if won else 1)
			return { ok = true, fight = true, won = won }
		grant(guard, 1)
		credit(theirs, 1)
	_report(u, o, null, c.x, c.y, win, did)
	grant(u, 3 if won else 1)
	credit(ours, 3 if won else 1)
	return { ok = true, fight = true, won = won }

# ---------- Infiltratører ----------
func hide_chance(u: Enhet) -> float:
	return SPY.hide + SPY.rank * level(u)

func sabotage_chance(u: Enhet) -> float:
	return SPY.sab + SPY.rank * level(u)

## Stasjonen eller festningen infiltratøren kan sabotere i naboruten i, ellers null
func sabotage_target(u: Enhet, i: int) -> Enhet:
	if not u.T.stealth or u.on or u.bombed or u.mv <= 0 or dist(u, pos(i)) != 1: return null
	var best: Enhet = null
	for v in foes_seen(u.o, i):
		if v.T.fixed and (not best or v.T.cost > best.T.cost): best = v
	return best

func sabotages(u: Enhet) -> Array:
	var out := []
	for i in nabo[idx(u.x, u.y)]:
		var foe := sabotage_target(u, i)
		if foe: out.append({ i = i, foe = foe, chance = sabotage_chance(u) })
	return out

## Ett forsøk per runde, og resten av bevegelsen går med. Treffet rammer bare installasjonen, ikke de andre enhetene i ruten.
func sabotage(u: Enhet, i: int) -> Dictionary:
	var foe := sabotage_target(u, i) if not over else null
	if not foe: return _nei("Ingen installasjon å sabotere der.")
	var o := foe.o
	var x := foe.x
	var y := foe.y
	var hva := low(foe.navn())
	var won := rnd() < sabotage_chance(u)
	var skjult := rnd() < hide_chance(u)
	u.bombed = 1
	u.mv = 0
	u.ord = ""
	var did := "Sabotasjen mislyktes"
	if won:
		fx.append({ x = x, y = y, a = u.t, d = "", mot = o, seen = _synlig_for(i) })
		if foe.lvl > 1:
			foe.lvl -= 1
			did = "Festningen er sabotert, nå nivå %d" % foe.lvl
			touch()
		else:
			did = "%s er ødelagt av sabotasje" % foe.T.n
			players[u.o].kills += 1 + foe.hold.size()
			kill(foe)
	if not skjult: _expose(u, 1 << o)
	noter(u.o, "%s.%s" % [did, "" if skjult else " Infiltratøren er avslørt."], x, y, "good" if won else "bad" if not skjult else "")
	if won or not skjult:
		noter(o, "%s.%s" % [did if won else "Forsøk på sabotasje mot %s" % hva, " Ingen så hvem som gjorde det." if skjult else " Infiltratøren fra %s er avslørt." % players[u.o].name], x, y, "bad" if won else "good")
		if players[o].human and not players[cur].human:
			battles.append({ a = -1 if skjult else u.o, at = "" if skjult else u.t, d = o, dt = foe.t, city = -1, x = x, y = y, win = "a" if won else "d", text = did })
	grant(u, 3 if won else 1)
	look(u.o)
	return { ok = true, won = won, hidden = skjult }

func _expose(u: Enhet, hvem: int) -> void:
	u.expo |= hvem
	versjon += 1

## Ved slutten av runden kan fiender i nærheten oppdage infiltratøren. Den er da synlig for dem til eierens neste runde. Den som klarer seg, får erfaring.
func _patrulje(p: int) -> void:
	for u: Enhet in units.filter(func(v: Enhet) -> bool: return v.o == p and v.T.stealth and not v.on and not v.bombed):
		var c: By = city[idx(u.x, u.y)]
		if c and c.owner == p: continue
		var hvem := 0
		for v in units:
			if v.o != p and not v.on and dist(v, u) <= SPY.near: hvem |= 1 << v.o
		for k in cities:
			if k.owner >= 0 and k.owner != p and dist(k, u) <= SPY.near: hvem |= 1 << k.owner
		if not hvem: continue
		if rnd() < hide_chance(u):
			grant(u, 1)
			continue
		_expose(u, hvem)
		noter(p, "Infiltratøren er oppdaget av fienden!", u.x, u.y, "bad")
		for q in players.size():
			if hvem & (1 << q): noter(q, "En infiltratør fra %s er oppdaget!" % players[p].name, u.x, u.y, "bad")

## Skjulte infiltratører i ruten viker for spilleren p som vil inn i den. Med test må de klare å forbli skjult.
## Returnerer true når ruten er fri. De som ikke slipper unna, er avslørt.
func _vik(p: int, i: int, test: bool) -> bool:
	for v: Enhet in grid[i].duplicate():
		if v.o == p: continue
		if not v.T.stealth or sees(p, v): return false
		var ut := -1
		if not test or rnd() < hide_chance(v):
			for j in nabo[i]:
				if walkable(j) and not city[j] and not grid[j]:
					ut = j
					break
		if ut < 0:
			_expose(v, 1 << p)
			return false
		_place(v, ut % W, ut / W)
		noter(v.o, "Infiltratøren trakk seg unna %s." % players[p].name, v.x, v.y)
	return true

## Fiendtlige SAM-batterier og missilkryssere skyter på et fly i lufta. Returnerer true hvis det ble skutt ned.
func flak(u: Enhet) -> bool:
	var i := idx(u.x, u.y)
	for s: Enhet in units.filter(func(v: Enhet) -> bool: return v.T.aa and v.o != u.o and v.sh > 0 and dist(v, u) <= SAM.range):
		s.sh -= 1
		fx.append({ x = u.x, y = u.y, from = Vector2i(s.x, s.y), a = "sam", d = u.t, mot = u.o, seen = _synlig_for(i) })
		if rnd() >= minf(0.9, maxf(0.1, SAM.hit + RANK_HIT * (level(s) - level(u)) + lead(s) - lead(u))): continue
		var ours := leader(s)
		var theirs := leader(u)
		u.hp -= 1
		var dead := u.hp <= 0
		noter(u.o, "%s ble %s av %s." % [u.T.n, "skutt ned" if dead else "truffet", "et SAM-batteri" if s.t == "sam" else "en " + low(s.T.n)], u.x, u.y, "bad")
		noter(s.o, "%s %s %s fra %s." % [s.T.n, "skjøt ned" if dead else "traff", low(u.T.n), players[u.o].name], u.x, u.y, "good")
		_report(u, s.o, s, u.x, u.y, "d", "Flyet ble skutt ned av luftvern" if dead else "Flyet ble truffet av luftvern, styrke %d av %d" % [u.hp, max_hp(u)])
		if dead:
			players[s.o].kills += 1
			kill(u)
		grant(s, 3 if dead else 1)
		credit(ours, 3 if dead else 1)
		credit(theirs, 1)
		if dead: return true
	return false

## Sjansen for å storme byen. wall kan oppgis når spilleren bare husker hvordan byen så ut.
func storm_chance(c: By, u: Enhet, wall := -1) -> float:
	if wall < 0: wall = c.wall
	return ((0.6 if c.owner < 0 else 0.55 if has(c.owner, "fort") else 0.7) + u.T.pow + lead(u) - river_loss(u, idx(c.x, c.y))) * (1 - WALL_STORM * wall)

## Hendelse i loggen til et menneske. x er -1 når den ikke hører til et sted.
func noter(p: int, text: String, x: int, y: int, kind := "") -> void:
	if p < 0 or not players[p].human: return
	hendelser.append({ turn = turn, text = text, x = x, y = y, kind = kind })
	if hendelser.size() > 120: hendelser.pop_front()

func _fight(u: Enhet, foe: Enhet, i: int) -> bool:
	var p := hit_chance(u, foe, i, ALLE)
	var ours := leader(u)
	var theirs := leader(foe)
	var x := i % W
	var y := i / W
	var A := u.T.n
	var B := foe.T.n
	var r := _risk(u, foe)
	var gir := damage(u, foe, i)
	var tar := damage_back(u, foe, i)
	while u.hp > 0 and foe.hp > 0:
		if rnd() < p: foe.hp -= gir
		elif r == 1 or rnd() < r: u.hp -= tar
	fx.append({ x = x, y = y, a = u.t, d = foe.t, mot = foe.o, seen = _synlig_for(i) }) # før taperen fjernes, så begge ser kampen
	var won := u.hp > 0
	var n := _wipe(i) if won else 1 + u.hold.size()
	if not won: kill(u)
	var left := u if won else foe
	_report(u, foe.o, foe, x, y, "a" if won else "d", "%s %s har styrke %d av %d" % ["%s slått ut.%s" % [B, _also(n)] if won else "Angrepet slått tilbake.", left.T.n, left.hp, max_hp(left)])
	noter(u.o, "%s beseiret %s.%s" % [A, low(B), _also(n)] if won else "%s gikk tapt i angrep på %s." % [A, low(B)], x, y, "good" if won else "bad")
	noter(foe.o, "%s ble slått ut av %s fra %s.%s" % [B, low(A), players[u.o].name, _also(n)] if won else "%s slo tilbake et angrep fra %s." % [B, players[u.o].name], x, y, "bad" if won else "good")
	players[left.o].kills += n
	grant(left, 3) # kampen går til en part er slått ut, så bare vinneren får poeng
	credit(ours, 3 if won else 1)
	credit(theirs, 1 if won else 3)
	return won

func _storm(u: Enhet, c: By) -> bool:
	var old := c.owner
	var gen := leader(u)
	var ok := rnd() < storm_chance(c, u)
	fx.append({ x = c.x, y = c.y, a = u.t, d = "", mot = old, storm = true, seen = _synlig_for(idx(c.x, c.y)) })
	var o := u.o
	_report(u, old, null, c.x, c.y, "a" if ok else "d", "%s falt" % c.name if ok else "Stormingen mislyktes")
	if ok: # enheten overlever og går inn som garnison
		c.owner = o; c.work = 0; c.done = ""; c.road = {}; c.site = {}; c.grow = 0; c.prod = "army"; c.fresh = players[o].human
		if old >= 0:
			c.size = maxi(1, c.size - 1)
			c.ind = maxi(0, c.ind - 1)
			c.wall = maxi(0, c.wall - 1)
			c.bar = 0
		_place(u, c.x, c.y)
		u.mv = 0
		u.ord = ""
		for q in players.size(): look(q)
		noter(o, "%s er inntatt!" % c.name, c.x, c.y, "good")
		if old >= 0: noter(old, "%s falt til %s!" % [c.name, players[o].name], c.x, c.y, "bad")
		grant(u, 3)
	else:
		kill(u)
		noter(o, "Stormingen av %s mislyktes." % c.name, c.x, c.y, "bad")
		if old >= 0: noter(old, "%s holdt stand mot %s." % [c.name, players[o].name], c.x, c.y, "good")
	credit(gen, 3 if ok else 1)
	check_end()
	return ok

## Ett steg til nabofelt. Angrep skjer ved å gå inn i fienden.
func step(u: Enhet, x: int, y: int) -> Dictionary:
	if over: return _nei("Spillet er over.")
	if u.mv <= 0: return _nei("Ingen bevegelse igjen denne runden.")
	if not inside(x, y) or dist(u, Vector2i(x, y)) != 1: return _nei("Utenfor rekkevidde.")
	var i := idx(x, y)
	var T := u.T
	var c: By = city[i]
	var t := ter[i]
	var møter := at(i).any(func(v: Enhet) -> bool: return v.o != u.o)
	if møter and at(i).all(func(v: Enhet) -> bool: return v.T.stealth and not sees(u.o, v)): # den vet ikke at noen er der
		møter = T.dom != SEA and (not c or c.owner == u.o or T.troop) and not full(u, i) and high[i] < PEAK and not _vik(u.o, i, T.dom != AIR)
	if møter:
		var foe := defender(i, u)
		if not can_hit(u, foe, i): return _nei("%s kan ikke angripe her." % T.n)
		if T.dom == AIR and u.fuel <= 0: return _nei("Tom for drivstoff.")
		if T.once and u.bombed: return _nei("%s er sluppet for denne runden." % ("Torpedoen" if u.t == "torpedo" else "Bombene"))
		u.mv = 0.0 if T.troop else maxf(0, u.mv - 2)
		if not T.rounds: u.fuel = maxi(0, u.fuel - 1)
		_leave(u)
		if T.once: u.bombed = 1
		if T.dom == AIR and flak(u): return { ok = true, fight = true, won = false }
		var won := _fight(u, foe, i)
		check_end()
		return { ok = true, fight = true, won = won }
	if c and c.owner != u.o:
		if u.t == "bomber":
			if u.bombed: return _nei("Bombene er sluppet for denne runden.")
			for w in PARTS:
				if can_bomb(u, i, w): return bomb_city(u, i, w)
			return _nei("Byen har verken industri, forsvarsverk eller kaserne å bombe.")
		if not T.troop: return _nei("Bare infanteri og panser kan innta byer.")
		return { ok = true, fight = true, storm = true, won = _storm(u, c), city = c }
	if full(u, i): return _nei("Det er plass til høyst %d enheter i samme rute utenfor byer." % STACK)
	if T.dom == LAND:
		if high[i] == PEAK: return _nei("Fjellet er for høyt. Bare fly kan passere.")
		if t == HAV:
			var s := ship_with_room(i, u.o, T)
			if not s: return _nei("Landenheter trenger et transportskip med plass.")
			_place(u, x, y, s.id)
			u.mv = 0
			u.ord = ""
			return { ok = true, boarded = true }
		var from_sea := u.on != 0
		var vei := 0.0 if from_sea else _way(idx(u.x, u.y), i)
		var elv := not from_sea and not vei and crosses(idx(u.x, u.y), i)
		_place(u, x, y)
		u.mv = maxf(0, u.mv - vei) if vei else 0.0 if from_sea else maxf(0, u.mv - ground(u, i))
		if high[i] == 2 and not vei and not from_sea: u.mv -= HIGH_MV
		if elv: u.mv -= RIVER_MV # det enheten mangler, trekkes fra neste runde
		var r = res_at[i]
		if r and r.owner != u.o and T.troop:
			noter(r.owner, "%s gikk tapt til %s." % [RES[r.k].n, players[u.o].name], x, y, "bad")
			r.owner = u.o
			noter(u.o, "%s sikret: %s." % [RES[r.k].n, RES[r.k].d], x, y, "good")
	elif T.dom == SEA:
		if t != HAV and not (c and c.coastal): return _nei("Skip må holde seg til havs eller i havnebyer.")
		_place(u, x, y)
		u.mv -= 1
		if c:
			for v in cargo(u):
				_place(v, x, y)
				if v.T.fuel: v.fuel = v.T.fuel
	else:
		if u.fuel <= 0: return _nei("Tom for drivstoff.")
		_place(u, x, y)
		u.mv -= 1
		if not T.rounds: u.fuel -= 1
		var s := ship_with_room(i, u.o, T) if not c else null
		if not c and not s and flak(u): return { ok = true, fight = true, won = false }
		if s: _place(u, x, y, s.id)
		if c or s: u.fuel = T.fuel
	look(u.o)
	return { ok = true }


# ---------- Veivalg ----------
func passable(u: Enhet, i: int) -> bool:
	var P := players[u.o]
	if not P.seen[i]: return true
	var c: By = city[i]
	if c and c.owner != u.o and P.mem.has(c.id): return false
	var g: Array = grid[i]
	if g:
		if g[0].o != u.o:
			if foes_seen(u.o, i): return false
		elif full(u, i): return false
	match u.T.dom:
		AIR: return true
		LAND: return walkable(i)
	return ter[i] == HAV or (c != null and c.coastal and not u.hold)

## Nærmeste felt der want(i) er sann. Returnerer veien dit uten startfeltet, eller en tom liste.
## Fulle ruter regnes ikke som mål, unntatt med force (spilleren har pekt på ruten selv). Med mal søkes det etter akkurat den ruten.
func flood(u: Enhet, want: Callable, maks := 999, force := false, mal := -1) -> PackedInt32Array:
	var start := idx(u.x, u.y)
	var n := W * H
	var D := PackedInt32Array()
	D.resize(n)
	D.fill(-1)
	var from := PackedInt32Array()
	from.resize(n)
	var done := PackedByteArray()
	done.resize(n)
	var fri := PackedByteArray() # 0 ukjent, 1 kan passeres, 2 kan ikke
	fri.resize(n)
	var er_mal := PackedByteArray()
	er_mal.resize(n)
	var seen := players[u.o].seen
	var land := u.T.dom == LAND
	var slow := rough(u) * 4 if land else 4
	var bløtt := max_mv(u) * 4 if land else 4
	var bit := 2 << u.o
	var buckets: Array[Array] = [[start]]
	D[start] = 0
	look(u.o)
	var d := 0
	# Avstander regnes i firedels steg: jernbane er én, vei to og åpen mark fire
	while d < buckets.size() and d <= maks * 4:
		for i: int in buckets[d]:
			if done[i]: continue
			done[i] = 1
			if i != start:
				var m := er_mal[i]
				if not m:
					m = 1 if (i == mal if mal >= 0 else want.call(i)) and (force or not full(u, i)) else 2
					er_mal[i] = m
				if m == 1:
					var path := PackedInt32Array()
					var k := i
					while k != start:
						path.append(k)
						k = from[k]
					path.reverse()
					return path
				if not fri[i]: fri[i] = 1 if passable(u, i) else 2
				if fri[i] == 2: continue
			var vei: bool = land and (road[i] & bit or city[i])
			var bane: bool = vei and (rail[i] & bit or city[i])
			var elv: bool = land and by_river[i]
			for j in nabo[i]:
				if done[j]: continue
				var f := fri[j]
				if not f:
					f = 1 if passable(u, j) else 2
					fri[j] = f
				if f == 2:
					if land and high[j] == PEAK: continue # kan aldri nås
					var m := er_mal[j]
					if not m:
						m = 1 if (j == mal if mal >= 0 else want.call(j)) and (force or not full(u, j)) else 2
						er_mal[j] = m
					if m == 2: continue
				var e := d + 4
				if bane and (rail[j] & bit or (city[j] and rail[i] & bit)): e = d + 1
				elif vei and (road[j] & bit or city[j]): e = d + 2
				else:
					if slow > 4 and ter[j] > SLETTE and seen[j]: e = d + (bløtt if ter[j] == MYR else slow)
					if land and high[j] == 2 and seen[j]: e += HIGH_MV * 4
					if elv and seen[j] and crosses(i, j): e += RIVER_MV * 4
				if D[j] < 0 or e < D[j]:
					D[j] = e
					from[j] = i
					while buckets.size() <= e: buckets.append([])
					buckets[e].append(j)
		d += 1
	return PackedInt32Array()

func path_to(u: Enhet, x: int, y: int) -> PackedInt32Array:
	return flood(u, Callable(), 999, true, idx(x, y))

func go(u: Enhet, i: int) -> Dictionary:
	return step(u, i % W, i / W)

## Nærmeste landingsplass for et fly, i luftlinje: { spot, d }
func home(u: Enhet) -> Dictionary:
	var best = null
	var d := 1000000000
	for c in cities:
		if c.owner == u.o and dist(c, u) < d:
			d = dist(c, u)
			best = c
	for s in units:
		if s.o == u.o and s.T.carries == AIR and (not u.T.land_only or s.T.fixed) and dist(s, u) < d and (u.on == s.id or s.hold.size() < s.T.cap):
			d = dist(s, u)
			best = s
	return { spot = best, d = d }

## Felt flyet kan fly før det må ha landet
func reach(u: Enhet) -> int:
	return int(maxf(0, u.mv)) + (u.fuel - 1) * max_mv(u) if u.T.rounds else u.fuel

## Om et fly som teller runder, kan ta ett felt til vekk fra landingsplassen og fortsatt rekke hjem de neste rundene
func can_stay(u: Enhet) -> bool:
	return home(u).d + 1 <= (u.fuel - 1) * max_mv(u)

## Om flyet styrter når runden avsluttes
func dry(u: Enhet) -> bool:
	return u.T.fuel > 0 and not u.on and not city[idx(u.x, u.y)] and u.fuel <= (1 if u.T.rounds else 0)

func explore_path(u: Enhet) -> PackedInt32Array:
	var seen := players[u.o].seen
	var ukjent := func(i: int) -> bool: return not seen[i]
	if not u.T.fuel: return flood(u, ukjent)
	var h := home(u)
	if u.T.rounds:
		if can_stay(u):
			var p := flood(u, ukjent, (reach(u) - h.d) / 2)
			if p: return p
	elif h.d < u.fuel - 1:
		var p := flood(u, ukjent, (u.fuel + h.d) / 2)
		if p: return p
	return path_to(u, h.spot.x, h.spot.y) if h.d and h.spot else PackedInt32Array()

## Utfører stående ordre. Returnerer en melding hvis ordren stoppet.
func follow(u: Enhet) -> String:
	var why := ""
	for k in 40:
		if not by_id(u.id) or u.mv <= 0 or (u.ord != "goto" and u.ord != "explore"): break
		var goto := u.ord == "goto"
		var mx := u.ord_x
		var my := u.ord_y
		if goto and inside(mx, my) and sabotage_target(u, idx(mx, my)):
			u.ord = ""
			return "Installasjonen er innen rekkevidde for sabotasje."
		if goto and inside(mx, my) and (target(u, idx(mx, my)) or breach(u, idx(mx, my))):
			u.ord = ""
			return "Målet er innen skuddhold."
		if goto and u.x == mx and u.y == my:
			u.ord = ""
			break
		var path := path_to(u, mx, my) if goto else explore_path(u)
		if not path:
			u.ord = ""
			return "Finner ingen vei dit." if goto else "Ikke mer å utforske herfra."
		var before := threats(u.o)
		var hp := u.hp
		var r := go(u, path[0])
		if not r.ok:
			if goto or k > 30:
				u.ord = ""
				return r.why
			look(u.o)
			continue
		if r.has("fight"):
			u.ord = ""
			break
		if u.hp < hp:
			u.ord = ""
			return "%s er truffet av luftvern. Ordren er stanset." % u.T.n
		if threats(u.o) > before:
			u.ord = ""
			if not goto or u.x != mx or u.y != my: why = "Fiende i sikte. Ordren er stanset."
			break
	return why

func threats(p: int) -> int:
	var n := 0
	for v in units:
		if v.o != p and not v.on and sees(p, v): n += 1
	return n


# ---------- Økonomi ----------
func res_count(p: int, k: String) -> int:
	var n := 0
	for r in res:
		if r.owner == p and r.k == k: n += 1
	return n

func output(c: By, kind := "") -> float:
	if not kind: kind = c.prod
	var m := 1 + 0.06 * res_count(c.owner, "jern") + (0.25 if has(c.owner, "masse") else 0.0) + IND_GAIN * c.ind
	if TYPES.has(kind) and TYPES[kind].dom != LAND: m += 0.15 * res_count(c.owner, "olje")
	if not players[c.owner].human: m *= DIFF[diff]
	return (3 + c.size) * m

func cost(c: By, t := "") -> int:
	if not t: t = c.prod
	match t:
		"road", "rail": return road_left(c)
		"industry": return INDUSTRY[c.ind]
		"wall": return WALL[c.wall]
		"barracks": return BARRACKS
	return site_cost(c, t, c.site.i) if c.site and t == c.prod else TYPES[t].cost

## Hva en stasjon koster på ruten i. Står det alt en festning der, er det prisen for neste nivå.
func site_cost(c: By, t: String, i: int) -> int:
	var f := fort_at(i) if t == "fortress" else null
	return FORTRESS[mini(f.lvl, FORTRESS.size() - 1)] if f and f.o == c.owner else TYPES[t].cost

func can_build(c: By, t: String) -> bool:
	match t:
		"research", "road", "rail": return true
		"industry": return c.ind < INDUSTRY.size()
		"wall": return c.wall < WALL.size()
		"barracks": return not c.bar
	var T := TYPES[t]
	return (not T.bar or c.bar) and (not T.tech or has(c.owner, T.tech)) and (T.dom != SEA or c.coastal)

## Runder til produksjonen er ferdig, eller 0 når byen forsker
func turns_left(c: By) -> int:
	return 0 if c.prod == "research" else maxi(1, ceili((cost(c) - c.work) / output(c)))

## Stasjoner bygges i byen, men settes ut på en valgt rute. Etterpå går byen tilbake til det den bygde.
func site_ok(c: By, i: int, t := "") -> bool:
	var f := fort_at(i) if t == "fortress" else null
	if f and f.o == c.owner: return f.lvl < FORTRESS.size() and dist(c, pos(i)) <= SITE and comp[i] == comp[idx(c.x, c.y)]
	return players[c.owner].seen[i] and walkable(i) and not city[i] and dist(c, pos(i)) <= SITE and comp[i] == comp[idx(c.x, c.y)] \
		and not foes_seen(c.owner, i) and at(i).filter(func(u: Enhet) -> bool: return u.o == c.owner).size() < STACK

func start_site(c: By, t: String, i: int) -> bool:
	if not TYPES.has(t) or not TYPES[t].fixed or not can_build(c, t) or not site_ok(c, i, t): return false
	var back: String = c.site.back if c.site else c.road.back if c.road else c.prod
	if c.prod != t: c.work = floorf(c.work / 2)
	c.road = {}
	c.fresh = false
	c.prod = t
	c.site = { i = i, back = back }
	return true

func _place_site(c: By) -> void:
	var i: int = c.site.i
	var back: String = c.site.back
	var o := c.owner
	var t := c.prod
	var f := fort_at(i) if t == "fortress" else null
	if f and f.o == o: # utvidelse. Er en annen by kommet først til siste nivå, beholder byen arbeidet.
		if f.lvl < FORTRESS.size():
			f.lvl += 1
			f.hp = max_hp(f)
			c.work = 0
			if players[o].human: c.done = t
			noter(o, "Festningen fra %s er utvidet til nivå %d." % [c.name, f.lvl], f.x, f.y, "good")
		c.site = {}
		c.prod = back if can_build(c, back) else "army"
		return
	_vik(o, i, false)
	if not (ter[i] > 0 and not city[i] and at(i).size() < STACK and at(i).all(func(u: Enhet) -> bool: return u.o == o)):
		c.work = cost(c)
		noter(o, "%s fra %s venter. Ruten er opptatt." % [TYPES[t].n, c.name], i % W, i / W, "bad")
		return
	spawn(o, t, pos(i))
	c.work = 0
	c.site = {}
	c.prod = back if can_build(c, back) else "army"
	if players[o].human: c.done = t
	noter(o, "%s fra %s er på plass." % [TYPES[t].n, c.name], i % W, i / W, "good")

func set_prod(c: By, t: String) -> void:
	if c.prod != t and t != "road" and t != "rail" and not (TYPES.has(t) and TYPES[t].fixed) and can_build(c, t):
		c.road = {}
		c.site = {}
		c.prod = t
		c.work = floorf(c.work / 2)
	c.fresh = false

func science(p: int) -> int:
	var n := 2 * res_count(p, "obs")
	for c in cities:
		if c.owner == p: n += 1 + (floori(output(c) / 2) if c.prod == "research" else 0)
	return ceili(n * BRUTAL.science) if diff == "brutal" and not players[p].human else n

## Teknologier spilleren kan forske på nå
func open(p: int) -> Array:
	return TECHS.keys().filter(func(t: String) -> bool: return not has(p, t) and TECHS[t].req.all(func(r: String) -> bool: return has(p, r)))

func begin_turn(p: int) -> void:
	var P := players[p]
	P.rp += science(p)
	if P.goal and P.rp >= TECHS[P.goal].cost:
		P.rp -= TECHS[P.goal].cost
		P.tech[P.goal] = 1
		touch()
		noter(p, "Forskning ferdig: %s." % TECHS[P.goal].n, -1, -1, "good")
		P.goal = ""
	for u in units:
		if u.o != p: continue
		var c: By = city[idx(u.x, u.y)]
		var hel := max_hp(u)
		if u.hp < hel and (c or u.mv >= max_mv(u)): u.hp = mini(hel, u.hp + (2 if c else 1))
		u.mv = max_mv(u) + minf(0, u.mv)
		u.bombed = 0
		u.expo = 0
		if u.T.aa: u.sh = SAM.shots
		if u.T.fuel and (u.on or c): u.fuel = u.T.fuel
		if u.ord == "skip": u.ord = ""
		if u.ord == "sentry" and u.T.rounds and not u.on and not c and home(u).d > (u.fuel - 1) * max_mv(u):
			u.ord = ""
			noter(p, "%s må snu nå for å rekke hjem." % u.T.n, u.x, u.y, "bad")
		if u.ord == "fort" and not u.dug:
			u.ord_n -= 1
			if u.ord_n <= 0: u.dug = 1
	for c in cities:
		if c.owner != p: continue
		if c.size < 3:
			c.grow += 1
			if c.grow >= 25:
				c.size += 1
				c.grow = 0
				noter(p, "%s har vokst." % c.name, c.x, c.y)
		if c.prod == "research": continue
		if c.road:
			_build_road(c)
			continue
		c.work += output(c)
		if c.work < cost(c): continue
		if c.site:
			_place_site(c)
			continue
		c.work = 0
		if P.human: c.done = c.prod # vises for spilleren ved rundestart
		match c.prod:
			"industry": # neste trinn følger av seg selv til industrien er fullt utbygd
				c.ind += 1
				if c.ind >= INDUSTRY.size(): c.prod = "army"
				noter(p, "%s har bygget industri trinn %d." % [c.name, c.ind], c.x, c.y, "good")
			"wall": # også her følger neste nivå av seg selv
				c.wall += 1
				touch()
				if c.wall >= WALL.size(): c.prod = "army"
				noter(p, "%s har bygget forsvarsverk nivå %d." % [c.name, c.wall], c.x, c.y, "good")
			"barracks":
				c.bar = 1
				c.prod = "army"
				noter(p, "%s har bygget kaserne." % c.name, c.x, c.y, "good")
			_:
				spawn(p, c.prod, c, DRILL if c.bar and drills(c.prod) else 0)
				noter(p, "%s har bygget %s." % [c.name, low(TYPES[c.prod].n)], c.x, c.y)
				if c.prod == "general": c.prod = "army" # én general om gangen
	look(p)

func _finish_turn(p: int) -> void:
	var tomme := units.filter(func(v: Enhet) -> bool: return v.o == p and dry(v))
	for u in units:
		if u.o == p and u.T.rounds and not u.on and not city[idx(u.x, u.y)]: u.fuel -= 1
	for u: Enhet in tomme:
		fx.append({ x = u.x, y = u.y, a = "styrt", d = u.t, mot = -1, seen = _synlig_for(idx(u.x, u.y)) })
		noter(p, "%s styrtet uten drivstoff." % u.T.n, u.x, u.y, "bad")
		kill(u)
	_patrulje(p)

## Avslutter runden for gjeldende spiller og gir turen videre
func pass_turn() -> void:
	_finish_turn(cur)
	if over: return
	if players[cur].human: battles.clear() # ny rapport for de andres trekk
	while true:
		cur = (cur + 1) % players.size()
		if not cur: turn += 1
		if players[cur].alive: break
	begin_turn(cur)

func city_count(p: int) -> int:
	var n := 0
	for c in cities:
		if c.owner == p: n += 1
	return n

func check_end() -> void:
	for p in players.size():
		var P := players[p]
		if P.alive and not city_count(p) and not units.any(func(u: Enhet) -> bool: return u.o == p and u.T.troop):
			P.alive = false
			for u: Enhet in units.filter(func(u: Enhet) -> bool: return u.o == p): kill(u)
			for r in res:
				if r.owner == p: r.owner = -1
			for q in players.size():
				if q != p: noter(q, "%s er knust." % P.name, -1, -1, "good")
	if over: return
	var alive: Array[int] = []
	var dom := -1
	var human := -1
	for p in players.size():
		if players[p].human and human < 0: human = p
		if not players[p].alive: continue
		alive.append(p)
		if dom < 0 and city_count(p) >= cities.size() * WIN_SHARE: dom = p
	if alive.size() == 1: over = { winner = alive[0], how = "erobring" }
	elif dom >= 0: over = { winner = dom, how = "herredømme" }
	elif human >= 0 and not players[human].alive: over = { winner = sortert(alive, func(p: int) -> int: return -city_count(p))[0], how = "nederlag" }
