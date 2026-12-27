class_name Kantboks extends StyleBox
## Flate som malt metall: mørk ytterkant, tynn lyskant øverst og svakt lysere øverst enn nederst.

var flate := Color.WHITE
var lys := Color.WHITE       ## Øverst og til venstre
var skygge := Color.BLACK    ## Nederst og til høyre
var ytre := 1.0
var venstre := Color.TRANSPARENT ## Farget stripe langs venstre side

static func lag(flate: Color, lys: Color, skygge: Color, marg := Vector2(12, 6), ytre := 1.0) -> Kantboks:
	var b := Kantboks.new()
	b.flate = flate
	b.lys = lys
	b.skygge = skygge
	b.ytre = ytre
	b.set_content_margin(SIDE_LEFT, marg.x)
	b.set_content_margin(SIDE_RIGHT, marg.x)
	b.set_content_margin(SIDE_TOP, marg.y)
	b.set_content_margin(SIDE_BOTTOM, marg.y)
	return b

func _draw(til: RID, r: Rect2) -> void:
	var R := RenderingServer
	if ytre: R.canvas_item_add_rect(til, r, Stil.BLEKK)
	r = r.grow(-ytre)
	R.canvas_item_add_rect(til, r, skygge)
	R.canvas_item_add_rect(til, Rect2(r.position, r.size - Vector2(1, 1)), lys)
	r = r.grow(-1)
	R.canvas_item_add_polygon(til, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([flate.lightened(0.05), flate.lightened(0.05), flate.darkened(0.16), flate.darkened(0.16)]))
	if venstre.a: R.canvas_item_add_rect(til, Rect2(r.position, Vector2(5, r.size.y)), venstre)
