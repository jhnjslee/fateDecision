extends Control

const PIPS := [[4],[0,8],[0,4,8],[0,2,6,8],[0,2,4,6,8],[0,2,3,5,6,8]]
var face := 1

func _draw() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("f2dfb4")
	box.border_color = Color("b3874b")
	box.set_border_width_all(4)
	box.set_corner_radius_all(15)
	draw_style_box(box,Rect2(Vector2.ZERO,size))
	for i in PIPS[face-1]:
		draw_circle(size*0.5+Vector2(i%3-1,floori(i/3.0)-1)*26,8,Color("88162e") if face==1 else Color("10201f"))

func show_face(value: int) -> void:
	face = value
	queue_redraw()

func roll(value: int) -> void:
	pivot_offset = size/2
	var flick := create_tween()
	for i in 7:
		flick.tween_callback(show_face.bind((value+i)%6+1))
		flick.tween_interval(0.055+i*0.008)
	flick.tween_callback(show_face.bind(value))
	var spin := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_parallel()
	rotation = -TAU
	scale = Vector2(1.6,1.6)
	spin.tween_property(self,"rotation",0,0.57)
	spin.tween_property(self,"scale",Vector2.ONE,0.57)
