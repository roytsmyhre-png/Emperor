class_name Spiller extends RefCounted
## Et rike og det det vet om verden.

var name := ""
var color := ""
var light := ""
var human := false
var alive := true
var seen := PackedByteArray() ## Utforskede ruter
var mem := {}          ## By-id -> eier sist byen ble sett
var wall := {}         ## By-id -> forsvarsverk sist byen ble sett
var tech := {}
var goal := ""         ## Teknologien det forskes på
var rp := 0            ## Oppsparte forskningspoeng
var sats: Array = []   ## Satellitter: [runden den ble skutt opp, kolonnen den startet fra]
var lost := 0
var kills := 0

func til_ordbok() -> Dictionary:
	return { "name": name, "color": color, "light": light, "human": human, "alive": alive, "seen": Array(seen), "mem": mem, "wall": wall, "tech": tech,
		"goal": goal if goal else null, "rp": rp, "lost": lost, "kills": kills, "sats": sats }

static func fra_ordbok(q: Dictionary) -> Spiller:
	var p := Spiller.new()
	p.name = q.name; p.color = q.color; p.light = q.light; p.human = q.human; p.alive = q.alive
	p.seen = PackedByteArray(q.seen)
	for k in q.mem: p.mem[int(k)] = int(q.mem[k])
	var w: Dictionary = q.get("wall", {})
	for k in w: p.wall[int(k)] = int(w[k])
	for k in q.tech: p.tech[k] = 1
	p.goal = q.goal if q.goal else ""
	p.rp = int(q.rp); p.lost = int(q.lost); p.kills = int(q.kills)
	p.sats = (q.get("sats", []) as Array).map(func(s: Array) -> Array: return [int(s[0]), int(s[1])])
	return p
