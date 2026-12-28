extends Node2D

const VIEW := Vector2(336, 200)
const SNOW := Color("#d8ebeb")
const ICE := Color("#8ee5f2")
const AMBER := Color("#ffc080")
const TRACK := Color("#6f8290")
const DARK := Color("#142d42")
const ROCK := Color("#44687c")
const LIGHT_ROCK := Color("#8aa8b5")
const BASE := Vector2(296, 96)
const ISLAND := [
	Vector2(0, 109), Vector2(30, 87), Vector2(57, 74), Vector2(110, 73),
	Vector2(132, 77), Vector2(151, 70), Vector2(171, 61), Vector2(199, 60),
	Vector2(217, 67), Vector2(242, 63), Vector2(275, 64), Vector2(286, 71),
	Vector2(314, 70), Vector2(336, 85), Vector2(336, 133), Vector2(320, 150),
	Vector2(292, 154), Vector2(276, 165), Vector2(252, 166), Vector2(231, 175),
	Vector2(214, 173), Vector2(185, 184), Vector2(143, 183), Vector2(130, 176),
	Vector2(108, 180), Vector2(81, 165), Vector2(41, 169), Vector2(0, 150),
]
const PINES := [
	Vector3(33, 95, 0.66), Vector3(44, 88, 0.87), Vector3(53, 86, 0.58),
	Vector3(73, 79, 0.86), Vector3(115, 82, 0.68), Vector3(128, 89, 0.96),
	Vector3(142, 96, 0.67), Vector3(147, 79, 0.72), Vector3(194, 67, 0.74),
	Vector3(217, 79, 0.52), Vector3(228, 72, 0.61), Vector3(267, 73, 0.78),
	Vector3(279, 79, 0.68), Vector3(321, 91, 1.23), Vector3(334, 102, 1.02),
	Vector3(14, 143, 1.08), Vector3(25, 153, 1.24), Vector3(35, 145, 0.79),
	Vector3(46, 156, 0.62), Vector3(74, 150, 1.10), Vector3(84, 155, 0.71),
	Vector3(95, 144, 0.91), Vector3(111, 162, 1.22), Vector3(134, 169, 0.70),
	Vector3(150, 171, 0.91), Vector3(175, 171, 1.18), Vector3(188, 165, 0.78),
	Vector3(210, 156, 1.05), Vector3(217, 164, 0.64), Vector3(227, 155, 0.88),
	Vector3(246, 151, 0.75), Vector3(254, 160, 1.16), Vector3(265, 153, 0.80),
	Vector3(281, 143, 0.98), Vector3(296, 145, 1.10), Vector3(308, 135, 0.83),
	Vector3(315, 142, 1.16), Vector3(331, 128, 0.91),
]
var game
var ground: Node2D
var painter: CanvasItem
var snowflakes: Array[Vector3] = []

func _ready() -> void:
	game = get_parent().get_parent().get_parent()
	painter = self
	ground = Node2D.new()
	ground.show_behind_parent = true
	ground.draw.connect(_paint_ground)
	add_child(ground)
	var random := RandomNumberGenerator.new()
	random.seed = 20741
	for i in range(70):
		snowflakes.append(Vector3(random.randf_range(0, VIEW.x), random.randf_range(0, VIEW.y), random.randf_range(0.28, 1.0)))

func _rect(x: float, y: float, w: float, h: float, color: Color) -> void:
	painter.draw_rect(Rect2(floorf(x), floorf(y), floorf(w), floorf(h)), color)

func _poly(points: Array, color: Color) -> void:
	painter.draw_colored_polygon(PackedVector2Array(points), color)

func _line(a: Vector2, b: Vector2, color: Color, width: float = 1.0) -> void:
	painter.draw_line(a.round(), b.round(), color, width)

func _diamond(point: Vector2, rx: float, ry: float, color: Color) -> void:
	_poly([point - Vector2(rx, 0), point - Vector2(0, ry), point + Vector2(rx, 0), point + Vector2(0, ry)], color)

func _paint_ground() -> void:
	painter = ground
	_skyline()
	_island()
	_route()
	for tree in PINES:
		_pine(Vector2(tree.x, tree.y), tree.z)
	for pylon in [Vector2(31, 122), Vector2(119, 106), Vector2(171, 136), Vector2(239, 104), Vector2(278, 104)]:
		_pylon(pylon)
	_station()
	painter = self

func _skyline() -> void:
	for row in range(25):
		var t := float(row) / 24.0
		_rect(0, row * 8, VIEW.x, 8, Color("#102239").lerp(Color("#577a8f"), t))
	_rect(0, 171, 336, 29, Color("#162e4a"))
	_rect(0, 185, 336, 15, Color("#142b49"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 6118
	for i in range(96):
		var color := Color("#b0d9e5")
		color.a = rng.randf_range(0.17, 0.70)
		_rect(rng.randi_range(2, 333), rng.randi_range(2, 69), 1, 1, color)
	# Painted aurora, built from stepped horizontal bands.
	for x in range(0, 336, 2):
		var bend := 16.0 + sin(x * 0.024) * 6.0 + sin(x * 0.043 + 1.8) * 3.0
		var strength := pow(maxf(0.0, sin(float(x) / 336.0 * PI)), 1.2)
		for j in range(5):
			_rect(x, bend + j * 2.0, 2, 2, Color(0.30, 0.77, 0.72, strength * (0.19 - j * 0.028)))
	_rect(208, 16, 9, 9, Color("#bedce3"))
	_rect(206, 18, 13, 5, Color("#bedce3"))
	_rect(209, 17, 10, 7, Color("#213953"))
	_poly([Vector2(0, 52), Vector2(29, 41), Vector2(55, 49), Vector2(85, 34), Vector2(109, 56), Vector2(143, 40), Vector2(169, 60), Vector2(197, 36), Vector2(235, 56), Vector2(264, 35), Vector2(294, 44), Vector2(315, 34), Vector2(336, 50), Vector2(336, 124), Vector2(0, 124)], Color("#416683"))
	_mountain(Vector2(54, 19), Vector2(-12, 104), Vector2(129, 101), 0)
	_mountain(Vector2(101, 35), Vector2(48, 102), Vector2(166, 101), 1)
	_mountain(Vector2(257, 36), Vector2(220, 98), Vector2(310, 108), 1)
	_mountain(Vector2(303, 21), Vector2(252, 92), Vector2(365, 87), 0)
	_rect(0, 94, 336, 3, Color(0.62, 0.77, 0.83, 0.29))
	_rect(0, 98, 336, 7, Color(0.55, 0.73, 0.82, 0.13))
	for i in range(100):
		var crack_x := rng.randi_range(0, 333)
		var crack_y := rng.randi_range(158, 198)
		_rect(crack_x, crack_y, mini(336 - crack_x, rng.randi_range(1, 10)), 1, Color(0.41, 0.65, 0.78, rng.randf_range(0.05, 0.23)))

func _mountain(peak: Vector2, west: Vector2, east: Vector2, shade: int) -> void:
	west.x = maxf(0, west.x)
	east.x = minf(VIEW.x, east.x)
	var fall := peak + Vector2(11, 35)
	var spur := peak + Vector2(-12, 22)
	var foot := (west + east) * 0.5 + Vector2(4, 0)
	var rock := Color("#557a93") if shade == 0 else Color("#55788b")
	var lit := Color("#89acbe") if shade == 0 else Color("#7398ac")
	_poly([west, spur, peak, peak + Vector2(16, 16), fall, east], rock)
	_poly([west, spur, peak, peak + Vector2(5, 18), foot], lit)
	_poly([peak, peak + Vector2(16, 16), fall, peak + Vector2(9, 25), peak + Vector2(2, 19), peak + Vector2(-2, 26), spur], Color("#bed4dc") if shade == 0 else Color("#9bbbc8"))
	_poly([peak, peak + Vector2(4, 17), peak + Vector2(0, 15), peak + Vector2(-8, 24), spur], Color("#d2e4e4") if shade == 0 else Color("#aac9d4"))
	_line(peak + Vector2(2, 27), foot + Vector2(-2, -12), Color("#6e96ad"), 2.0)
	_line(peak + Vector2(-7, 30), west + Vector2(18, -10), Color("#9fc1ca"), 2.0)

func _island() -> void:
	var rim: Array = []
	var foot: Array = []
	for point in ISLAND:
		rim.append(point + Vector2(0, 8))
		foot.append(point + Vector2(0, 14))
	_poly(foot, Color("#203e58"))
	_poly(rim, Color("#41647b"))
	_poly(ISLAND, Color("#a3bfc8"))
	_poly([Vector2(0, 110), Vector2(30, 87), Vector2(57, 74), Vector2(111, 73), Vector2(130, 79), Vector2(112, 93), Vector2(59, 94), Vector2(32, 111), Vector2(0, 120)], Color("#c7dfe2"))
	_poly([Vector2(75, 146), Vector2(89, 125), Vector2(113, 127), Vector2(143, 149), Vector2(174, 142), Vector2(203, 157), Vector2(184, 181), Vector2(146, 180), Vector2(129, 172), Vector2(106, 176)], Color("#c8dada"))
	_poly([Vector2(170, 64), Vector2(199, 60), Vector2(217, 67), Vector2(243, 64), Vector2(268, 66), Vector2(293, 74), Vector2(307, 71), Vector2(328, 80), Vector2(324, 99), Vector2(301, 114), Vector2(260, 107), Vector2(235, 90), Vector2(209, 83), Vector2(189, 88)], Color("#c9dfe1"))
	_poly([Vector2(222, 153), Vector2(239, 133), Vector2(269, 132), Vector2(293, 119), Vector2(325, 119), Vector2(335, 128), Vector2(320, 146), Vector2(292, 149), Vector2(273, 160), Vector2(245, 161)], Color("#c4dadd"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1198
	var island_polygon := PackedVector2Array(ISLAND)
	var rim_polygon := PackedVector2Array(rim)
	var foot_polygon := PackedVector2Array(foot)
	for i in range(1660):
		var x := rng.randi_range(0, 333)
		var y := rng.randi_range(63, 195)
		var sample := Vector2(x, y)
		if Geometry2D.is_point_in_polygon(sample, island_polygon):
			var icy := Color("#ecf3ef") if i % 4 == 0 else Color("#6d90a4")
			icy.a = rng.randf_range(0.13, 0.45)
			_rect(x, y, mini(336 - x, rng.randi_range(1, 5)), 1, icy)
		elif Geometry2D.is_point_in_polygon(sample, rim_polygon) or Geometry2D.is_point_in_polygon(sample, foot_polygon):
			var length := rng.randi_range(2, 8)
			_rect(x, y, mini(336 - x, length), 1, Color(0.56, 0.72, 0.77, 0.29))
	for i in range(17, ISLAND.size() - 1):
		var from: Vector2 = ISLAND[i]
		var to: Vector2 = ISLAND[i + 1]
		_line(from - Vector2(0, 1), to - Vector2(0, 1), SNOW, 2.0)
		_line(from + Vector2(0, 3), to + Vector2(0, 3), LIGHT_ROCK)
	for stone in [Vector2(55, 142), Vector2(116, 146), Vector2(152, 117), Vector2(182, 80), Vector2(203, 129), Vector2(241, 132), Vector2(277, 86), Vector2(313, 109)]:
		_diamond(stone + Vector2(2, 1), 7, 3, Color("#7398ab"))
		_poly([stone + Vector2(-5, 0), stone + Vector2(-4, -3), stone + Vector2(1, -4), stone + Vector2(5, -2), stone + Vector2(5, 1)], ROCK)
		_line(stone + Vector2(-4, -3), stone + Vector2(1, -4), SNOW, 2.0)

func _route() -> void:
	var path := PackedVector2Array(game.PATH)
	ground.draw_polyline(path, Color("#587485"), 15.0)
	ground.draw_polyline(path, Color("#eff1e8"), 13.0)
	ground.draw_polyline(path, TRACK, 9.0)
	ground.draw_polyline(path, Color("#8a9da5"), 3.0)
	for step in range(12, 338, 13):
		var point: Vector2 = game.point_at(step)
		var direction := point.direction_to(game.point_at(step + 3))
		var across := direction.orthogonal()
		_line(point - direction * 2 + across * 2, point, Color("#d5ccb2"))
		_line(point - direction * 2 - across * 2, point, Color("#d5ccb2"))
	_line(Vector2(1, 118), Vector2(1, 128), AMBER, 2.0)

func _pine(point: Vector2, magnitude: float) -> void:
	var px := point.x
	var py := point.y
	_poly([point + Vector2(-8, 0) * magnitude, point + Vector2(1, -4) * magnitude, point + Vector2(14, 2) * magnitude, point + Vector2(4, 5) * magnitude], Color("#729aad"))
	_rect(px - magnitude, py - 10 * magnitude, 3 * magnitude, 11 * magnitude, Color("#425365"))
	for level in range(3):
		var y := py - 27.0 * magnitude + level * 5.6 * magnitude
		var width := (4.8 + level * 2.7) * magnitude
		if px + width > VIEW.x:
			width = VIEW.x - px
		var rise := (10 + level * 1.9) * magnitude
		_poly([Vector2(px, y), Vector2(px + width, y + rise - 1), Vector2(px + width * 0.73, y + rise + 1), Vector2(px - width, y + rise)], Color("#1e4c58"))
		_poly([Vector2(px, y), Vector2(px + 1, y + rise * 0.60), Vector2(px - width * 0.5, y + rise * 0.71), Vector2(px - width * 0.75, y + rise * 0.94), Vector2(px - width, y + rise)], Color("#6c9fa6"))
		_poly([Vector2(px, y + 1), Vector2(px + width * 0.31, y + rise * 0.55), Vector2(px - width * 0.33, y + rise * 0.66), Vector2(px - width * 0.73, y + rise * 0.83)], SNOW)
		_rect(px, y + rise * 0.62, maxf(1.0, width * 0.50), 1.0, Color("#71a5ad"))

func _pylon(point: Vector2) -> void:
	_rect(point.x - 1, point.y - 6, 2, 7, DARK)
	_rect(point.x - 1, point.y - 6, 2, 2, AMBER)
	_rect(point.x - 1, point.y - 4, 2, 1, SNOW)

func _station() -> void:
	var x := BASE.x
	var y := BASE.y
	_diamond(BASE + Vector2(2, 3), 21, 8, Color("#618698"))
	_poly([Vector2(x - 18, y - 5), Vector2(x - 11, y - 12), Vector2(x + 14, y - 12), Vector2(x + 22, y - 4), Vector2(x + 14, y + 3), Vector2(x - 13, y + 3)], Color("#d9e8e4"))
	_rect(x - 11, y - 15, 24, 15, Color("#142a3b"))
	_rect(x - 11, y - 15, 20, 12, Color("#567986"))
	_rect(x - 15, y - 17, 32, 3, Color("#eaf2ea"))
	_rect(x - 13, y - 20, 28, 3, Color("#a0c1c7"))
	_rect(x - 7, y - 14, 7, 11, Color("#d78b53"))
	_rect(x - 5, y - 12, 4, 6, Color("#ffd299"))
	_rect(x + 3, y - 12, 4, 4, Color("#eeb077"))
	for axis in [x - 7, x + 5]:
		_line(Vector2(axis, y - 20), Vector2(axis, y - 44), DARK, 3.0)
		_line(Vector2(axis - 1, y - 20), Vector2(axis - 1, y - 44), LIGHT_ROCK)
	for rung in [y - 23, y - 32, y - 41]:
		_line(Vector2(x - 6, rung), Vector2(x + 5, rung), Color("#263d4a"), 2.0)
		_line(Vector2(x - 5, rung), Vector2(x + 5, rung - 7), Color("#b07a57"), 2.0)
	_rect(x - 12, y - 45, 24, 3, Color("#456373"))
	_rect(x - 9, y - 51, 18, 7, DARK)
	_rect(x - 7, y - 51, 14, 6, Color("#d7804d"))
	_rect(x - 10, y - 54, 20, 3, Color("#e4eee7"))
	_rect(x - 6, y - 56, 12, 2, Color("#a2bcc1"))
	_rect(x, y - 62, 2, 7, Color("#a9b7b8"))
	_rect(x, y - 64, 2, 2, AMBER)
	_rect(x + 2, y - 61, 9, 3, Color("#c87554"))
	_rect(x + 11, y - 60, 4, 3, Color("#c87554"))
	_rect(x - 15, y - 2, 6, 2, Color("#b57747"))
	_rect(x - 15, y, 2, 2, DARK)

func _draw() -> void:
	if game == null:
		return
	_beacon_light()
	if game.phase < game.Phase.WON:
		_preview()
	for i in range(game.PADS.size()):
		var point: Vector2 = game.PADS[i]
		var tower: Dictionary = game.towers[i] if i < game.towers.size() else {}
		_pad(point, i, tower)
	for enemy in game.enemies:
		_invader(enemy)
	for shell in game.shells:
		_shell(shell)
	for effect in game.effects:
		_effect(effect)
	for flake in snowflakes:
		var x := fposmod(flake.x + game.age * (1.6 + flake.z * 4.0), VIEW.x)
		var y := fposmod(flake.y + game.age * (1.9 + flake.z * 3.5), VIEW.y)
		_rect(x, y, 1, 1, Color(0.87, 0.96, 0.98, 0.28 + flake.z * 0.4))

func _beacon_light() -> void:
	var center := BASE - Vector2(0, 48)
	var brightness := 0.75 + sin(game.age * 3.1) * 0.17
	if game.hit_flash > 0.0:
		brightness = 0.20 + fposmod(game.age * 17.0, 0.65)
	if game.hull == 0:
		brightness = 0.14
	for i in range(5, 0, -1):
		_diamond(center, 6.0 + i * 3.8, 4.0 + i * 2.2, Color(1.0, 0.56, 0.20, brightness * (0.025 + (5 - i) * 0.012)))
	_rect(center.x - 6, center.y - 2, 12, 4, Color(1.0, 0.73, 0.40, brightness))
	_rect(center.x - 3, center.y - 2, 5, 4, Color(1.0, 0.92, 0.69, brightness))
	var scan := sin(game.age * 1.6)
	_line(center + Vector2(scan * 6, 0), center + Vector2(scan * 18, -4), Color(1, 0.73, 0.37, brightness * 0.39))
	if game.hit_flash > 0.0:
		_rect(285, 80, 21, 19, Color(0.96, 0.21, 0.08, game.hit_flash * 0.63))

func _preview() -> void:
	var slot: int = game.hover_pad
	if slot < 0 and game.phase == game.Phase.PLAN:
		var defaults := [2, 3, 5]
		var preferred: int = defaults[game.selected]
		if not game.towers.is_empty() and game.towers[preferred].type < 0:
			slot = preferred
	if slot < 0:
		return
	var point: Vector2 = game.PADS[slot]
	var kind: int = game.selected
	if game.phase == game.Phase.ASSAULT and not game.towers.is_empty() and game.towers[slot].type >= 0:
		kind = game.towers[slot].type
	var radius: float = game.TOWERS[kind].range
	var accent: Color = game.TOWERS[kind].color
	var area := PackedVector2Array()
	for i in range(52):
		var angle := float(i) / 52.0 * TAU
		area.append(point + Vector2(cos(angle), sin(angle)) * radius)
	draw_colored_polygon(area, Color(accent, 0.21))
	for i in range(0, 52, 2):
		_line(area[i], area[i + 1], accent, 1.2)
	for i in range(game.PADS.size()):
		if i == slot or i >= game.towers.size():
			continue
		var other: int = game.towers[i].type
		if (kind == 1 and other == 2) or (kind == 2 and other == 1):
			var other_point: Vector2 = game.PADS[i]
			if other_point.distance_to(point) < radius + game.TOWERS[other].range:
				_line(point, other_point, Color("#e5fafd"), 1.0)

func _pad(point: Vector2, slot: int, tower: Dictionary) -> void:
	var kind: int = tower.get("type", -1)
	var active: bool = game.hover_pad == slot
	var edge := Color("#557984")
	if active:
		edge = game.TOWERS[game.selected].color
	_diamond(point + Vector2(0, 1), 10, 6, DARK)
	_diamond(point, 9, 5, edge)
	_diamond(point - Vector2(0, 1), 6, 3, Color("#2f485b"))
	if kind < 0:
		var bright := Color("#c6e5e8") if not active else Color("#fff1ce")
		_rect(point.x - 2, point.y - 1, 5, 1, bright)
		_rect(point.x, point.y - 3, 1, 5, bright)
		return
	var sway: float = tower.recoil
	var direction := Vector2.from_angle(tower.aim)
	var y := point.y - 5.0
	_rect(point.x - 6, y - 1, 12, 6, Color("#294353"))
	_rect(point.x - 5, y - 2, 10, 4, Color("#849ca3"))
	match kind:
		0:
			_rect(point.x - 4, y - 8, 8, 8, Color("#9a553c"))
			_rect(point.x - 4, y - 9, 7, 3, AMBER)
			var muzzle := point + Vector2(0, -8) + direction * (7.0 - sway * 12.0)
			_line(point + Vector2(0, -8), muzzle, DARK, 3.0)
			_line(point + Vector2(0, -9), muzzle + Vector2(0, -1), Color("#e9985d"), 2.0)
			if sway > 0.1:
				_rect(muzzle.x - 1, muzzle.y - 2, 3, 4, Color("#fff4b0"))
		1:
			_rect(point.x - 4, y - 9, 8, 10, Color("#326d91"))
			_rect(point.x - 3, y - 10, 6, 3, ICE)
			_rect(point.x - 1, y - 14, 2, 8, Color("#c5f5fa"))
			_line(Vector2(point.x - 4, y - 12), Vector2(point.x + 4, y - 12), Color("#69bdd4"), 2.0)
			if sway > 0.0:
				_diamond(Vector2(point.x, y - 12), 5, 3, Color(0.7, 0.95, 1.0, sway * 2.5))
		2:
			_rect(point.x - 5, y - 7, 10, 8, Color("#745644"))
			_rect(point.x - 5, y - 9, 8, 4, Color("#e7aa63"))
			var base := Vector2(point.x, y - 5)
			var muzzle := base + Vector2(direction.x * 6, -8 + sway * 12.0)
			_line(base, muzzle, DARK, 6.0)
			_line(base + Vector2(-1, 0), muzzle + Vector2(-1, 0), Color("#d4c797"), 3.0)
			_rect(muzzle.x - 2, muzzle.y - 2, 5, 2, Color("#5e5147"))
			if sway > 0.12:
				_rect(muzzle.x - 1, muzzle.y - 4, 3, 3, Color("#ffd289"))

func _invader(enemy: Dictionary) -> void:
	var point: Vector2 = enemy.point.round()
	var kind: int = enemy.type
	var size_px := [5, 4, 7, 9]
	var radius: int = size_px[kind]
	var under := Color("#192f3e")
	var plate: Color = [Color("#66535b"), Color("#835262"), Color("#66747c"), Color("#75505d")][kind]
	var accent := Color("#ff8f76") if enemy.ice <= 0.0 else ICE
	if enemy.flash > 0.0:
		plate = Color("#f8e4cd")
	var gait := int(floorf(enemy.distance * 0.6)) % 2
	_diamond(point + Vector2(0, 1), radius + 1, 3, Color("#435f70"))
	_rect(point.x - radius, point.y - 3 + gait, 3, 4, under)
	_rect(point.x + radius - 2, point.y - 2 - gait, 3, 4, under)
	_rect(point.x - radius, point.y - radius - 2, radius * 2 + 1, radius + 1, under)
	_rect(point.x - radius + 1, point.y - radius - 3, radius * 2 - 1, radius - 1, plate)
	_rect(point.x - radius + 1, point.y - radius - 3, radius * 2 - 2, 1, plate.lightened(0.36))
	_rect(point.x - 2, point.y - 6, 5, 2, accent)
	if kind >= 2:
		_rect(point.x - 1, point.y - radius - 2, 2, 2, AMBER)
	if kind == 3:
		_rect(point.x - 5, point.y - radius - 5, 2, 3, Color("#aa7480"))
		_rect(point.x + 4, point.y - radius - 5, 2, 3, Color("#aa7480"))
	if enemy.hp < game.ENEMIES[kind].hp or kind == 3:
		var extent: float = radius * 2
		var ratio: float = maxf(0.0, enemy.hp) / game.ENEMIES[kind].hp
		_rect(point.x - radius, point.y - radius - 8, extent, 2, DARK)
		_rect(point.x - radius, point.y - radius - 8, ceilf(extent * ratio), 1, accent)
	if enemy.ice > 0.0:
		_rect(point.x - radius - 1, point.y - 1, 2, 2, ICE)
		_rect(point.x + radius, point.y - 2, 2, 2, ICE)

func _shell(shell: Dictionary) -> void:
	var fraction: float = 1.0 - shell.life / shell.total
	var origin: Vector2 = shell.point
	var target: Vector2 = shell.target
	var point := origin.lerp(target, fraction) - Vector2(0, sin(fraction * PI) * 26.0)
	if point.y < 0.0:
		return
	_diamond(target, 3, 2, Color("#ffba72"))
	_rect(point.x - 1, point.y - 1, 3, 3, AMBER)
	_rect(point.x, point.y - 1, 1, 1, Color("#fff3d8"))

func _effect(effect: Dictionary) -> void:
	var fraction: float = 1.0 - effect.life / effect.total
	var point: Vector2 = effect.point
	match effect.kind:
		"bolt":
			_line(point, effect.target, Color(1.0, 0.75, 0.44, 1.0 - fraction), 1.2)
			_rect(effect.target.x - 1, effect.target.y - 1, 3, 3, Color("#fff0a8"))
		"ice", "place":
			var radius: float = effect.radius if effect.kind == "ice" else 13.0
			var color := Color(0.65, 0.91, 1.0, (1.0 - fraction) * 0.85)
			var expansion := sin(fraction * PI * 0.5) * radius
			draw_arc(point, expansion, 0.0, TAU, 36, color, 1.0)
			if effect.kind == "ice":
				for arm in range(0, 8, 2):
					var spike := point + Vector2.from_angle(arm * PI / 4.0) * expansion
					_rect(spike.x, spike.y - 1, 1, 3, color)
		_:
			var accent := AMBER
			if effect.kind == "combo":
				accent = ICE
			elif effect.kind == "leak":
				accent = Color("#ef8662")
			var scale_px := 2.0 if effect.kind == "wreck" else 4.5
			var reach := scale_px * 5.0
			if fraction < 0.38:
				_diamond(point, (1.0 - fraction) * reach, scale_px * 2.0, Color(accent, (0.38 - fraction) * 1.9))
			for i in range(10):
				var vec := Vector2.from_angle(i * TAU / 10.0)
				var speck := point + vec * (4.0 + fraction * reach) - Vector2(0, sin(fraction * PI) * scale_px * 1.4)
				_rect(speck.x, speck.y, 2.0 if i % 3 == 0 else 1.0, 1.0, Color(accent, 1.0 - fraction))
