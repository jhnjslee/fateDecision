extends Node2D

var dots: Array[Vector2] = []
var age := 0.0
var ambient := false

func _ready() -> void:
	for i in (48 if ambient else 16):
		dots.append(Vector2(randf()*1920, randf()*1080) if ambient else Vector2.from_angle(randf()*TAU)*randf_range(38,150))

func _process(delta: float) -> void:
	age += delta
	if not ambient and age > 0.55:
		queue_free()
	else:
		queue_redraw()

func _draw() -> void:
	for i in dots.size():
		var p := dots[i]
		var t := minf(age / 0.55, 1.0)
		var alpha := 1.0 - t
		if ambient:
			p.y = fposmod(p.y - age * (6 + i%13), 1080)
			p.x += sin(age*0.48+i)*25
			alpha = 0.3 + 0.26*sin(i+age*1.3)
		else:
			p *= 1.0-alpha*alpha
			p.y += t*t*50
		draw_circle(p, 7, Color(1,0.53,0.16,alpha*0.15))
		draw_circle(p, 1.5+i%3, Color(1,0.8,0.42,alpha))
