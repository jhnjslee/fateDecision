extends Node2D

const PIXEL_SIZE := Vector2i(480, 270)
const INK := Color("17131f")
const STEEL := Color("344451")
const BLUE := Color("7cd1bb")
const COPPER := Color("d57248")
const FIRE := Color("ffbd6d")

var phase := "menu"
var elite := false
var enemy_alive := true
var flash := ""
var impact := 0.0
var clock := 0.0
var ornaments: Array[Vector3] = []


func _ready() -> void:
	var detail := RandomNumberGenerator.new()
	detail.seed = 7304
	for _i in 120:
		ornaments.append(Vector3(detail.randi_range(0, 479), detail.randi_range(0, 269), detail.randi_range(1, 3)))


func strike(kind: String) -> void:
	flash = kind
	impact = 0.36


func _process(delta: float) -> void:
	clock = fmod(clock + delta, 180.0)
	impact = maxf(impact - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	_draw_sky()
	_draw_smithy()
	_draw_walkway()
	var player_x := 127
	var enemy_x := 351
	var rise := 0
	if phase == "menu":
		player_x = 235
		enemy_x = 395
	if impact > 0.0:
		var lunge := roundi(sin(impact / 0.36 * PI) * 13.0)
		if flash == "attack":
			player_x += lunge
			enemy_x += lunge / 3
		elif flash == "hurt" or flash == "parry":
			enemy_x -= lunge
			player_x -= lunge / 3
		rise = mini(3, lunge / 3)
	_draw_smith(player_x, 157 - rise)
	if enemy_alive:
		_draw_armor(enemy_x, 158 + roundi(sin(clock * 3.0) * 1.15), elite or phase == "menu")
	else:
		_draw_fallen_armor(enemy_x, 158)
	_draw_embers()
	if impact > 0.0:
		_draw_hit(player_x, enemy_x)
	_draw_foreground()


func _draw_sky() -> void:
	var bands := [Color("221c35"), Color("2d2340"), Color("392745"), Color("503047"), Color("62374a"), Color("81464e"), Color("a6514c"), Color("c56853"), Color("db7d59"), Color("e58d66")]
	for band in bands.size():
		_rect(0, band * 13, 480, 13, bands[band])
	_rect(0, 130, 480, 140, Color("472c3a"))
	for point in ornaments:
		if point.y < 66.0 and point.x > 150.0:
			_rect(point.x, point.y, 1, 1, Color("b98583"))
	var cloud := Color("70404d")
	var high_cloud := Color("4b2c48")
	_rect(109, 60, 74, 2, high_cloud)
	_rect(178, 57, 58, 2, high_cloud)
	_rect(365, 64, 98, 3, cloud)
	_rect(388, 61, 41, 6, cloud)
	_rect(305, 73, 164, 2, Color("ab564f"))
	_rect(172, 88, 81, 4, Color("a65854"))
	_rect(161, 91, 69, 1, Color("c96d61"))
	_rect(103, 102, 79, 3, Color("b56863"))
	for row in range(-34, 36):
		var span := floori(sqrt(1296.0 - float(row * row)))
		var color := Color("ffd591") if row < 2 else Color("f4ad70")
		if row >= 11 and row % 7 < 2:
			color = Color("d77c60")
		_rect(310 - span, 75 + row, 2 * span, 1, color)
	_rect(270, 93, 38, 2, Color("d77c60"))
	_rect(318, 98, 53, 2, Color("d77c60"))
	_poly([Vector2(0, 139), Vector2(0, 111), Vector2(26, 97), Vector2(64, 108), Vector2(92, 103), Vector2(145, 119), Vector2(185, 104), Vector2(211, 109), Vector2(228, 97), Vector2(261, 110), Vector2(284, 104), Vector2(318, 114), Vector2(358, 96), Vector2(383, 102), Vector2(424, 86), Vector2(480, 107), Vector2(480, 151)], Color("87505a"))
	_poly([Vector2(0, 141), Vector2(0, 126), Vector2(87, 115), Vector2(138, 128), Vector2(182, 122), Vector2(208, 126), Vector2(246, 114), Vector2(285, 129), Vector2(326, 122), Vector2(367, 110), Vector2(408, 119), Vector2(445, 106), Vector2(480, 115), Vector2(480, 152)], Color("63424e"))
	_rect(0, 129, 480, 2, Color("bb6c62"))
	_rect(0, 137, 480, 1, Color("a6645e"))
	for point in ornaments:
		if point.y > 99.0 and point.y < 143.0:
			_rect(point.x, point.y * 0.55 + 68, point.z * 6, 1, Color("81525a"))


func _draw_smithy() -> void:
	var silhouette := Color("201d2b")
	var boards := Color("342735")
	var trim := Color("70454a")
	_poly([Vector2(0, 18), Vector2(61, 17), Vector2(140, 54), Vector2(129, 59), Vector2(102, 54), Vector2(89, 58), Vector2(87, 150), Vector2(0, 151)], silhouette)
	_poly([Vector2(0, 32), Vector2(61, 21), Vector2(125, 49), Vector2(82, 45), Vector2(0, 66)], boards)
	_poly([Vector2(0, 50), Vector2(66, 34), Vector2(111, 49), Vector2(89, 46), Vector2(0, 70)], Color("492e3b"))
	_rect(0, 81, 72, 70, boards)
	for beam in range(3, 84, 11):
		_rect(beam, 64, 1, 89, silhouette)
		_rect(beam + 1, 65, 1, 84, Color("48323d"))
	_rect(64, 49, 10, 109, silhouette)
	_rect(70, 56, 4, 99, Color("583641"))
	_rect(79, 60, 9, 104, Color("221e2b"))
	_rect(86, 64, 2, 88, trim)
	_rect(16, 20, 29, 28, boards)
	_rect(14, 16, 34, 5, trim)
	_rect(12, 20, 37, 3, silhouette)
	_rect(21, 25, 2, 18, trim)
	_rect(85, 60, 50, 2, trim)
	_rect(70, 65, 18, 3, silhouette)
	_rect(0, 102, 63, 4, silhouette)
	_rect(0, 144, 93, 10, silhouette)
	for index in range(3):
		_rect(5 + index * 18, 110 + (index % 2) * 4, 8, 22, Color("251d2a"))
		_rect(4 + index * 18, 111 + (index % 2) * 4, 11, 3, trim)
	_rect(23, 86, 33, 41, Color("231c26"))
	_rect(27, 89, 25, 32, Color("8a453e"))
	_rect(29, 93, 21, 27, Color("e47c4c"))
	_rect(31, 96, 17, 22, Color("ff9957"))
	_rect(35, 91, 10, 26, Color("ffba70"))
	_rect(39, 98, 5, 18, Color("ffe0a2"))
	_rect(22, 101, 34, 2, Color("462b36"))
	_rect(38, 86, 2, 38, Color("462b36"))
	_rect(21, 121, 36, 4, Color("a65745"))
	for index in range(5):
		var travel := fposmod(clock * (3.0 + index * 0.28) + index * 14.0, 49.0)
		var smoke_x := roundi(23 + travel * 1.8)
		var smoke_y := roundi(14 - travel * 0.27)
		_rect(smoke_x, smoke_y, int(14 + travel * 0.30), 3 + index, Color("3a2942"))
		var rim := Color("53354b") if index % 2 == 0 else Color("442f46")
		_rect(smoke_x + 6, smoke_y - 2, 10 + index * 3, 2, rim)


func _draw_walkway() -> void:
	var top := Color("5d3b43")
	var lip := Color("c17b66")
	_rect(0, 145, 480, 7, Color("352737"))
	_rect(0, 151, 480, 7, top)
	_rect(0, 158, 480, 17, Color("352632"))
	_rect(0, 175, 480, 95, Color("1b1823"))
	for post in range(91, 480, 32):
		_rect(post, 131, 4, 17, Color("3f2b38"))
		_rect(post, 130, 4, 2, Color("bc7563"))
	_rect(89, 134, 391, 2, Color("4d303b"))
	_rect(89, 133, 391, 1, Color("a86557"))
	_rect(0, 156, 480, 2, Color("68434c"))
	_rect(0, 163, 480, 1, Color("6e4751"))
	for point in ornaments:
		var y := int(point.y) % 18 + 151
		var fleck := Color("87555a") if y < 158 else Color("4b3644")
		_rect(point.x, y, point.z * 5, 1, fleck)
	for joint in range(9, 480, 22):
		_rect(joint, 164, 1, 7, Color("241c2b"))
		_rect(joint + 6, 167, 13, 1, Color("4e3744"))
		_rect(joint + 5, 153, 9, 1, lip)


func _draw_smith(x: int, y: int) -> void:
	draw_ellipse(Vector2(x, y + 3), 30, 5, Color("251e2a"))
	# Split apron, bent legs and a forward shoulder read against the open sky.
	_shape(x, y, [Vector2(-17,-2), Vector2(-17,-8), Vector2(-13,-13), Vector2(-14,-30), Vector2(-17,-36), Vector2(-13,-49), Vector2(-8,-51), Vector2(-9,-63), Vector2(-3,-69), Vector2(8,-69), Vector2(14,-63), Vector2(13,-57), Vector2(15,-55), Vector2(11,-50), Vector2(16,-46), Vector2(21,-40), Vector2(28,-40), Vector2(30,-36), Vector2(25,-29), Vector2(13,-29), Vector2(17,-11), Vector2(21,-5), Vector2(21,0), Vector2(7,0), Vector2(2,-9), Vector2(-3,-2)], INK)
	_shape(x, y, [Vector2(-12,-40), Vector2(-9,-48), Vector2(1,-49), Vector2(11,-45), Vector2(13,-33), Vector2(9,-25), Vector2(-10,-25)], Color("9a4e42"))
	_shape(x, y, [Vector2(-11,-38), Vector2(-6,-45), Vector2(0,-44), Vector2(7,-34), Vector2(7,-25), Vector2(14,-12), Vector2(1,-7), Vector2(-6,-18), Vector2(-8,-11), Vector2(-14,-13)], Color("493545"))
	_r(x,y,-8,-42,3,16, Color("d28459"))
	_r(x,y,1,-39,3,13, Color("bf704d"))
	_r(x,y,-5,-28,13,4, Color("60434b"))
	_r(x,y,0,-28,4,3, FIRE)
	_r(x,y,-10,-11,6,5, Color("424057"))
	_r(x,y,8,-9,6,5, Color("424057"))
	_r(x,y,-16,-4,11,2, Color("695060"))
	_r(x,y,10,-4,9,2, Color("695060"))
	_r(x,y,-5,-62,15,11, Color("bd765b"))
	_r(x,y,1,-59,10,5, Color("e6a478"))
	_r(x,y,6,-59,3,2, INK)
	_r(x,y,5,-54,7,3, Color("6e4350"))
	_r(x,y,-7,-64,17,5, Color("46344b"))
	_r(x,y,-4,-67,11,3, Color("785061"))
	_r(x,y,-6,-60,4,7, Color("4a3447"))
	_r(x,y,-8,-51,18,4, Color("d7754e"))
	_shape(x, y, [Vector2(-5,-47), Vector2(-4,-41), Vector2(-21,-34), Vector2(-22,-39)], Color("b75545"))
	_r(x,y,11,-43,5,8, Color("d67f61"))
	_r(x,y,14,-38,9,6, Color("bc644d"))
	_r(x,y,22,-39,6,8, Color("604052"))
	_r(x,y,25,-55,4,24, INK)
	_r(x,y,26,-54,2,20, Color("cd855a"))
	_r(x,y,18,-62,20,12, INK)
	_r(x,y,19,-62,16,2, FIRE)
	_r(x,y,20,-60,15,7, Color("83747a"))
	_r(x,y,21,-59,4,5, Color("dcb79e"))
	_r(x,y,33,-59,3,6, Color("a99494"))


func _draw_armor(x: int, y: int, commander: bool) -> void:
	draw_ellipse(Vector2(x, y + 2), 32, 5, Color("241e2b"))
	var metal := Color("4c5266")
	var edge := Color("748394")
	var glow := BLUE if commander else Color("98ad91")
	_shape(x, y, [Vector2(-21,1), Vector2(-24,-7), Vector2(-16,-20), Vector2(-18,-37), Vector2(-26,-41), Vector2(-23,-53), Vector2(-15,-57), Vector2(-12,-51), Vector2(-7,-53), Vector2(-7,-67), Vector2(-1,-72), Vector2(12,-71), Vector2(17,-62), Vector2(17,-53), Vector2(24,-56), Vector2(34,-47), Vector2(33,-37), Vector2(25,-34), Vector2(25,-21), Vector2(29,-5), Vector2(27,1), Vector2(11,1), Vector2(9,-7), Vector2(2,-21), Vector2(-5,-11), Vector2(-7,1)], INK)
	_shape(x, y, [Vector2(-13,-43), Vector2(-7,-50), Vector2(13,-51), Vector2(22,-46), Vector2(17,-29), Vector2(14,-24), Vector2(-8,-25)], metal)
	_shape(x, y, [Vector2(-11,-42), Vector2(1,-38), Vector2(15,-44), Vector2(17,-41), Vector2(13,-34), Vector2(2,-31), Vector2(-10,-35)], edge)
	_shape(x, y, [Vector2(-9,-23), Vector2(3,-18), Vector2(17,-24), Vector2(25,-6), Vector2(18,-2), Vector2(9,-12), Vector2(1,-15), Vector2(-9,-5), Vector2(-19,-5)], STEEL)
	_r(x,y,-15,-12,6,5, metal)
	_r(x,y,14,-12,6,5, metal)
	_r(x,y,-18,-4,12,2, edge)
	_r(x,y,14,-4,12,2, edge)
	_shape(x, y, [Vector2(-18,-54), Vector2(-13,-51), Vector2(-12,-44), Vector2(-18,-39), Vector2(-24,-43), Vector2(-23,-49)], edge)
	_shape(x, y, [Vector2(24,-52), Vector2(31,-48), Vector2(30,-40), Vector2(23,-38), Vector2(18,-46)], edge)
	_r(x,y,-4,-65,17,13, metal)
	_r(x,y,0,-69,10,3, edge)
	_r(x,y,-4,-63,6,2, edge)
	_r(x,y,-5,-61,19,5, INK)
	_r(x,y,-3,-60,11,1, glow)
	_r(x,y,-1,-58,8,1, glow)
	_r(x,y,6,-55,6,3, edge)
	_r(x,y,1,-43,3,5, glow)
	if commander:
		_shape(x, y, [Vector2(-5,-66), Vector2(-13,-73), Vector2(-17,-82), Vector2(-14,-82), Vector2(-7,-74), Vector2(0,-71)], edge)
		_shape(x, y, [Vector2(11,-71), Vector2(19,-76), Vector2(24,-83), Vector2(26,-83), Vector2(24,-74), Vector2(15,-65)], edge)
		_r(x,y,25,-37,4,19, Color("436377"))
		_r(x,y,26,-23,2,11, glow)
	_shape(x, y, [Vector2(-19,-33), Vector2(-35,-37), Vector2(-56,-49), Vector2(-63,-57), Vector2(-52,-54), Vector2(-31,-43), Vector2(-19,-35)], INK)
	_shape(x, y, [Vector2(-34,-39), Vector2(-54,-50), Vector2(-58,-54), Vector2(-45,-49), Vector2(-32,-42)], edge)
	_r(x,y,-34,-43,2,8, glow)
	_r(x,y,-24,-37,7,5, metal)


func _draw_fallen_armor(x: int, y: int) -> void:
	draw_ellipse(Vector2(x, y + 2), 35, 5, Color("241d2a"))
	_shape(x, y, [Vector2(-32,0), Vector2(-29,-6), Vector2(-17,-9), Vector2(-8,-4), Vector2(1,-13), Vector2(13,-14), Vector2(19,-5), Vector2(31,-4), Vector2(33,0)], INK)
	_r(x,y,-26,-6,11,3, STEEL)
	_r(x,y,2,-11,11,7, STEEL)
	_r(x,y,4,-11,10,2, Color("586273"))
	_r(x,y,14,-8,2,4, Color("607278"))


func _draw_embers() -> void:
	for index in 21:
		var source := ornaments[index]
		var travel := fposmod(source.y + clock * (10.0 + source.z * 4.0), 94.0)
		var x := floori(source.x + travel * 0.4) % 480
		var y := int(155 - travel)
		var color := FIRE if index % 4 == 0 else COPPER
		_rect(x, y, 1 + (index % 2), 1, color)


func _draw_hit(player_x: int, enemy_x: int) -> void:
	var center_x := enemy_x - 8 if flash == "attack" else player_x + 16
	var tone := BLUE if flash in ["parry", "guard"] else FIRE
	var progress := 1.0 - impact / 0.36
	if flash == "attack" and progress < 0.52:
		_shape(enemy_x, 112, [Vector2(-43,16), Vector2(-26,5), Vector2(-14,-6), Vector2(2,-20), Vector2(6,-16), Vector2(-7,1), Vector2(-24,13)], FIRE)
		_shape(enemy_x, 112, [Vector2(-39,17), Vector2(-20,8), Vector2(0,-9), Vector2(-16,11)], Color("fff2cd"))
	if flash == "parry" or flash == "guard":
		_r(player_x, 125, 19,-11, 2,21,tone)
		_r(player_x, 125, 17,-13, 3, 2,tone)
		_r(player_x, 125, 17,10, 3, 2,tone)
	for index in 14:
		var sparks := Vector2.from_angle(float(index) * TAU / 14.0) * (6.0 + progress * ornaments[index].z * 13.0)
		_rect(roundi(center_x + sparks.x), roundi(118 + sparks.y), 2, 1, tone)


func _draw_foreground() -> void:
	_rect(0, 163, 54, 7, Color("2b202d"))
	_shape(0, 168, [Vector2(0,0), Vector2(0,-24), Vector2(18,-24), Vector2(24,-18), Vector2(49,-17), Vector2(44,-12), Vector2(31,-10), Vector2(32,-1)], Color("241c29"))
	_rect(3, 145, 17, 2, Color("88605c"))
	_rect(24, 151, 24, 2, Color("6b4a52"))
	_rect(54, 162, 15, 9, Color("231e2a"))
	_rect(56, 161, 11, 1, Color("7d4c4c"))
	_rect(459, 144, 21, 29, Color("221c2b"))
	_rect(462, 144, 18, 3, Color("79524f"))
	_rect(468, 151, 2, 19, Color("533744"))


func draw_ellipse(center: Vector2, half_width: int, half_height: int, color: Color) -> void:
	for row in range(-half_height, half_height + 1):
		var span := roundi(half_width * sqrt(1.0 - pow(float(row) / half_height, 2.0)))
		_rect(center.x - span, center.y + row, span * 2 + 1, 1, color)


func _rect(x: float, y: float, width: float, height: float, color: Color) -> void:
	draw_rect(Rect2(x, y, width, height), color)


func _r(x: int, y: int, dx: int, dy: int, width: int, height: int, color: Color) -> void:
	_rect(x + dx, y + dy, width, height, color)


func _poly(points: Array[Vector2], color: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points), color)


func _shape(x: int, y: int, points: Array[Vector2], color: Color) -> void:
	var local := PackedVector2Array(points)
	for index in points.size():
		local[index] += Vector2(x, y)
	draw_colored_polygon(local, color)
