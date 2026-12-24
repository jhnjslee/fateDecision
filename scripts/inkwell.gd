extends Control

var tint: Color
var drops: int

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE

func _draw() -> void:
	var gold := Color("edc17a")
	var outline := PackedVector2Array([Vector2(14,45),Vector2(30,31),Vector2(30,20),Vector2(66,20),Vector2(66,31),Vector2(82,45),Vector2(76,91),Vector2(20,91),Vector2(14,45)])
	draw_colored_polygon(outline,Color("263940"))
	if drops>0:
		draw_rect(Rect2(23,86-drops*14,50,drops*14),tint)
	draw_polyline(outline,gold,3,true)
	draw_rect(Rect2(25,16,46,8),gold)
	draw_line(Vector2(50,27),Vector2(85,-26),gold,3,true)
	draw_colored_polygon([Vector2(61,8),Vector2(63,-16),Vector2(98,-47),Vector2(91,-15),Vector2(74,0)],Color("efe1bb"))
	draw_line(Vector2(66,4),Vector2(92,-36),Color("986436"),2,true)
	draw_line(Vector2(28,47),Vector2(31,74),Color("ffffff8a"),4,true)
