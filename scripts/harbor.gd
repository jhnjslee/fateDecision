extends Control

func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 73
	for i in 108:
		draw_rect(Rect2(0, i * 10, 1920, 10), Color("081821").lerp(Color("386065"), i / 108.0))
	var moon := Vector2(1440, 343)
	for i in 32:
		draw_circle(moon, 170 + i * 10, Color(1, 0.83, 0.5, 0.012))
	draw_circle(moon, 159, Color("efcf90"))
	for i in 160:
		var pos := Vector2(rng.randf_range(0,1920), rng.randf_range(0,550))
		draw_circle(pos, rng.randf_range(0.4,2.1), Color("a6cfcb"))
	for layer in 3:
		var ridge := PackedVector2Array([Vector2(0, 785)])
		for i in 49:
			ridge.append(Vector2(i*40, 560 + 60*layer + 55*sin(i*0.53+layer) + rng.randf_range(-22,22)))
		ridge.append(Vector2(1920,785))
		draw_colored_polygon(ridge, [Color("30545b"),Color("22444c"),Color("142f39")][layer])
	draw_rect(Rect2(0,760,1920,320),Color("102a34"))
	for i in 600:
		var x := rng.randf_range(0,1920)
		var y := rng.randf_range(762,1080)
		var glow := absf(x - 1440) < rng.randf_range(15,210)
		draw_line(Vector2(x,y), Vector2(x+rng.randf_range(6,90),y), Color("b49867") if glow else Color("254750"), 2)
	var dark := Color("081821")
	draw_colored_polygon(PackedVector2Array([Vector2(1120,688),Vector2(1580,707),Vector2(1760,656),Vector2(1610,770),Vector2(1250,770)]),dark)
	for mast in [Vector2(1310,317),Vector2(1490,214),Vector2(1630,425)]:
		draw_line(mast,Vector2(mast.x,710),dark,8)
		draw_line(mast,Vector2(1170,700),dark,2)
		draw_line(mast,Vector2(1730,680),dark,2)
		draw_colored_polygon(PackedVector2Array([mast,mast+Vector2(90,20),mast+Vector2(0,40)]),Color("9f503c"))
		for i in 2:
			var top: Vector2 = mast + Vector2(0,55+i*141)
			var span := 65 + 16*i
			draw_line(top-Vector2(span+14,0),top+Vector2(span+14,0),dark,5)
			draw_colored_polygon(PackedVector2Array([top+Vector2(-span,0),top+Vector2(span,0),top+Vector2(span-14,53),top+Vector2(span,125),top+Vector2(0,103),top+Vector2(-span,125),top+Vector2(-span-12,65)]),dark)
	for i in 8:
		draw_circle(Vector2(1280+i*40,731),4,Color("ecc283"))
