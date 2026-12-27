class_name Fjelltegner extends RefCounted
## Slår sammen naboruter med like høyt fjell til blokker, og tegner hver blokk som ett fjellmassiv fra fjell.webp.

const R := 64.0
const BLOKKER: Array[Vector2i] = [Vector2i(3, 3), Vector2i(4, 2), Vector2i(3, 2), Vector2i(2, 3), Vector2i(2, 2), Vector2i(3, 1), Vector2i(2, 1), Vector2i(1, 2), Vector2i(1, 1)]
const PX := 1.5   ## Piksler per enhet i bildet, som i grafikkverktoy/lag.gd
const LUFT := 24.0 ## Enheter rundt blokken i bildet

## Blokkene som ordbok fra ruten nederst til venstre, så de kan tegnes ovenfra og ned: { x, y, w, h }
static func blokker() -> Dictionary:
	var W := Motor.W
	var brukt := PackedByteArray()
	brukt.resize(W * Motor.H)
	var ut := {}
	for b in BLOKKER:
		for y in Motor.H - b.y + 1: for x in W - b.x + 1:
			if _passer(x, y, b, brukt):
				for v in b.y: for u in b.x: brukt[(y + v) * W + x + u] = 1
				ut[(y + b.y - 1) * W + x] = Rect2i(Vector2i(x, y), b)
	return ut

static func _passer(x: int, y: int, b: Vector2i, brukt: PackedByteArray) -> bool:
	var h := Motor.high[y * Motor.W + x]
	if not h: return false
	for v in b.y: for u in b.x:
		var i := (y + v) * Motor.W + x + u
		if brukt[i] or Motor.high[i] != h: return false
		if (u < b.x - 1 and Motor.river[i] & 1) or (v < b.y - 1 and Motor.river[i] & 2): return false # elva skal ikke gå gjennom fjellet
	return true

## Bildet har en rad for hver blokkstørrelse. I raden ligger de tre høydene i to utgaver.
static func tegn(n: CanvasItem, b: Rect2i) -> void:
	var i := b.position.y * Motor.W + b.position.x
	var str := Vector2(b.size) * R + Vector2.ONE * LUFT * 2
	var y := 0.0
	for q in BLOKKER:
		if q == b.size: break
		y += (q.y * R + LUFT * 2) * PX
	var k := Motor.high[i] - 1 + (3 if Figurer.hash2(i, 301) < 0.5 else 0)
	n.draw_texture_rect_region(Figurer.tavle("fjell"), Rect2(Vector2(b.position) * R - Vector2.ONE * LUFT, str), Rect2(Vector2(k * str.x * PX, y), str * PX))
