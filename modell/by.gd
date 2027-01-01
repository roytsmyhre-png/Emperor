class_name By extends RefCounted
## En by.

var id := 0
var x := 0
var y := 0
var name := ""
var owner := -1        ## -1 er nøytral
var size := 1
var prod := "army"
var work := 0.0        ## Oppsparte produksjonspoeng
var grow := 0
var coastal := false
var ind := 0           ## Industritrinn
var wall := 0          ## Nivå på forsvarsverket
var bar := 0           ## 1 når byen har kaserne
var dmg := 0           ## Produksjonspoeng det koster å reparere bombeskadene
var done := ""         ## Det byen nettopp ble ferdig med, til spilleren har sett det
var fresh := false     ## Nettopp inntatt, og spilleren har ikke valgt produksjon
var road := {}         ## Vei eller jernbane under bygging: tiles, back, total
var site := {}         ## Stasjon under bygging: i, back

func til_ordbok() -> Dictionary:
	var c := { "id": id, "x": x, "y": y, "name": name, "owner": owner, "size": size, "prod": prod, "work": work, "grow": grow, "coastal": coastal, "ind": ind, "wall": wall, "bar": bar }
	if done: c.done = done
	if fresh: c.fresh = true
	if dmg: c.dmg = dmg
	if road: c.road = road
	if site: c.site = site
	return c

static func fra_ordbok(q: Dictionary) -> By:
	var c := By.new()
	c.id = int(q.id); c.x = int(q.x); c.y = int(q.y); c.name = q.name; c.owner = int(q.owner); c.size = int(q.size)
	c.prod = q.prod; c.work = float(q.work); c.grow = int(q.grow); c.coastal = q.coastal
	c.ind = int(q.get("ind", 0)); c.wall = int(q.get("wall", 0)); c.bar = int(q.get("bar", 0)); c.dmg = int(q.get("dmg", 0))
	c.done = q.get("done", ""); c.fresh = bool(q.get("fresh", false))
	if q.get("road"):
		c.road = { "tiles": (q.road.tiles as Array).map(func(i): return int(i)), "back": q.road.back, "total": int(q.road.total) }
	if q.get("site"):
		c.site = { "i": int(q.site.i), "back": q.site.back }
	return c
