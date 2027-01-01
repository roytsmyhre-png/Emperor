class_name Enhet extends RefCounted
## En enhet på kartet.

var id := 0
var o := 0             ## Eier
var t := "army"        ## Nøkkel i Motor.TYPES
var T: Enhetstype
var x := 0
var y := 0
var hp := 0
var xp := 0
var dug := 0           ## 1 når enheten er befestet
var drill := 0         ## Ekstra styrke fra kaserne
var lvl := 1           ## Nivå (bare festninger)
var mv := 0.0
var on := 0            ## Id til skipet eller flyplassen enheten er om bord i
var fuel := 0
var bombed := 0        ## Bomber, torpedo, missiler, sabotasje eller avskjæring er brukt denne runden
var sh := 3            ## Skudd igjen mot fly eller skip, eller miner igjen
var sail := false      ## Datamotstanderens transportskip er på vei ut
var expo := 0          ## Infiltratør: én bit for hver spiller som har avslørt den, til eierens neste runde
var ord := ""          ## Stående ordre: goto, explore, sentry, skip, fort eller intercept
var ord_n := 0         ## Runder igjen til enheten er befestet
var ord_x := 0
var ord_y := 0
var hold: Array[Enhet] = [] ## Last, sortert etter id. Avledet av on.

## Navn på figuren i grafikk/
func figur() -> String:
	return t if lvl < 2 else t + str(lvl)

func navn() -> String:
	return "%s nivå %d" % [T.n, lvl] if t == "fortress" else T.n

func til_ordbok() -> Dictionary:
	var u := { "id": id, "o": o, "t": t, "x": x, "y": y, "hp": hp, "xp": xp, "dug": dug, "mv": mv, "on": on, "order": null, "fuel": fuel }
	if ord:
		u.order = { "k": ord }
		if ord == "goto":
			u.order.x = ord_x
			u.order.y = ord_y
		elif ord == "fort":
			u.order.n = ord_n
	if drill: u.drill = drill
	if lvl > 1: u.lvl = lvl
	if bombed: u.bombed = bombed
	if sail: u.sail = 1
	if expo: u.expo = expo
	if T.aa or T.coast or T.mines: u.sh = sh
	return u

static func fra_ordbok(q: Dictionary) -> Enhet:
	var u := Enhet.new()
	u.id = int(q.id); u.o = int(q.o); u.t = q.t; u.x = int(q.x); u.y = int(q.y); u.hp = int(q.hp)
	u.xp = int(q.get("xp", 0)); u.dug = int(q.get("dug", 0)); u.drill = int(q.get("drill", 0)); u.mv = float(q.mv)
	u.on = int(q.on); u.fuel = int(q.fuel); u.bombed = int(q.get("bombed", 0)); u.sh = int(q.get("sh", 3)); u.sail = bool(q.get("sail", 0))
	u.lvl = int(q.get("lvl", 1)); u.expo = int(q.get("expo", 0))
	if q.get("order"):
		var p: Dictionary = q.order
		u.ord = p.k; u.ord_n = int(p.get("n", 0)); u.ord_x = int(p.get("x", 0)); u.ord_y = int(p.get("y", 0))
	return u
