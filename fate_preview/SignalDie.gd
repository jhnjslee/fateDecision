extends Node2D

# Each basis maps the local pip plane onto a face. Opposite sides sum to seven.
const DOTS := [
	[],
	[4], [0,8], [0,4,8], [0,2,6,8], [0,2,4,6,8], [0,2,3,5,6,8]
]
const HALF := 61.0
var faces := [Basis.IDENTITY, Basis.IDENTITY, Basis(Vector3.UP,PI/2),
	Basis(Vector3.RIGHT,PI/2), Basis(Vector3.RIGHT,-PI/2),
	Basis(Vector3.UP,-PI/2), Basis(Vector3.UP,PI)]
var value := 1
var progress := 0.0

func orientation(t: float) -> Basis:
	var remaining := (1.0-t)*(1.0-t)
	var view := Basis(Vector3.RIGHT,-0.32)*Basis(Vector3.UP,0.25)
	var roll := Basis(Vector3(0.5,-1,0.25).normalized(),-TAU*2.7*remaining)
	return view*roll*faces[value].inverse()

func move(t: float) -> void:
	progress = t
	queue_redraw()

func _draw() -> void:
	var t := progress
	var x := -355.0*pow(1.0-t,2)
	var lift := 0.0
	for arc in [[0.0,0.48,45.0],[0.48,0.78,18.0],[0.78,0.94,6.0],[0.94,1.0,2.0]]:
		if t >= arc[0] and t <= arc[1]:
			var u := inverse_lerp(arc[0],arc[1],t)
			lift = 4.0*arc[2]*u*(1.0-u)
	var rotation_3d := orientation(t)
	var floor_distance := HALF*(absf(rotation_3d.x.y)+absf(rotation_3d.y.y)+absf(rotation_3d.z.y))
	draw_set_transform(Vector2(x,0),0,Vector2(1,0.22))
	for i in 6:
		draw_circle(Vector2.ZERO,92-i*10,Color(0,0,0,0.14-lift*0.001))
	for i in range(1,7):
		var face: Basis = rotation_3d*faces[i]
		if face.z.z <= 0.001:
			continue
		var center := Vector2(x,-floor_distance-lift)+Vector2(face.z.x,face.z.y)*HALF
		draw_set_transform_matrix(Transform2D(Vector2(face.x.x,face.x.y),Vector2(face.y.x,face.y.y),center))
		var light := clampf(0.48+0.49*face.z.z-0.29*face.z.y-0.14*face.z.x,0.28,1.0)
		var shade := Color(light,light,light)
		var box := Rect2(-HALF,-HALF,HALF*2,HALF*2)
		draw_rect(box,Color("82552c")*shade)
		draw_rect(box.grow(-2),Color("ffdb93")*shade)
		draw_rect(box.grow(-5),Color("f8e3ba")*shade)
		draw_rect(box.grow(-9),Color("ad7a40")*shade,false,1.4,true)
		for dot in DOTS[i]:
			var pos := Vector2(dot%3-1,floori(dot/3.0)-1)*30
			var radius := 14 if i == 1 else 9
			draw_circle(pos,radius+1,Color("b78956")*shade,true,-1,true)
			draw_circle(pos,radius,Color("992d29" if i == 1 else "24181a")*shade,true,-1,true)
