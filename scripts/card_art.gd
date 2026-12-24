extends Control

const GOLD := Color("f1ca82")
const DARK := Color("2d1c14")
var motif := ""
var active := false

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE

func _draw() -> void:
	if motif == "frame":
		var frame := StyleBoxFlat.new()
		frame.bg_color = Color.TRANSPARENT
		frame.border_color = GOLD if active else Color("9c6e3f")
		frame.set_corner_radius_all(15)
		frame.set_border_width_all(5)
		draw_style_box(frame,Rect2(Vector2.ZERO,size))
		draw_rect(Rect2(9,9,size.x-18,size.y-18),GOLD,false,2)
		for corner in [Vector2(0,0),Vector2(size.x,0),Vector2(0,size.y),size]:
			var x := 1 if corner.x==0 else -1
			var y := 1 if corner.y==0 else -1
			draw_colored_polygon([corner+Vector2(6*x,6*y),corner+Vector2(42*x,6*y),corner+Vector2(6*x,42*y)],DARK)
			draw_circle(corner+Vector2(15*x,15*y),5,GOLD)
		return
	var c := size/2
	draw_set_transform(c,0,size/64)
	if motif=="angel":
		for side in [-1,1]:
			for i in 3:
				var h := i*9
				draw_colored_polygon([Vector2(4*side,13),Vector2((30-i*4)*side,h-11),Vector2((25-i*4)*side,h+1),Vector2(4*side,19)],Color("ffedbf"))
		draw_circle(Vector2(0,5),9,GOLD)
		draw_set_transform(c+Vector2(0,-size.y*0.18),0,Vector2(1,0.35)*size/64)
		draw_arc(Vector2.ZERO,16,0,TAU,40,GOLD,5,true)
	elif motif=="devil":
		var red := Color("ff7964")
		for side in [-1,1]:
			draw_colored_polygon([Vector2(7*side,-8),Vector2(24*side,-25),Vector2(21*side,-4),Vector2(13*side,5)],red)
		draw_colored_polygon([Vector2(-17,-8),Vector2(17,-8),Vector2(14,11),Vector2(0,24),Vector2(-14,11)],red)
		for side in [-1,1]:
			draw_line(Vector2(4*side,5),Vector2(12*side,1),DARK,4,true)
