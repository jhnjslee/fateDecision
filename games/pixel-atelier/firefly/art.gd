extends Node2D

const GOLD := Color("ffc867")
const PALE := Color("fff4bf")
const MINT := Color("a3f3ca")
const INK := Color("09242c")
const CORAL := Color("ff8e70")
const BOSS_WING := [
	Vector2(2, -4), Vector2(13, -18), Vector2(29, -25), Vector2(38, -24),
	Vector2(34, -12), Vector2(28, -4), Vector2(27, 7), Vector2(23, 12),
	Vector2(15, 11), Vector2(9, 6), Vector2(3, 7),
]
const BOSS_INNER := [
	Vector2(4, -3), Vector2(15, -15), Vector2(29, -21), Vector2(34, -21),
	Vector2(29, -12), Vector2(20, -4), Vector2(23, 5), Vector2(20, 8),
	Vector2(15, 5), Vector2(10, 0), Vector2(4, 6),
]
const ARMOR := "01234567"
const ARMOR_COLORS := [
	Color("09232c"), Color("20716f"), Color("45ada4"), Color("8cd8ca"),
	Color("dcffe2"), Color("ffd777"), Color("d98f48"), Color("af655a"),
]
const KNIGHT := [
	"......0000.....",
	".....033330....",
	"....03443330...",
	"....03444330...",
	"....03433210...",
	"....03300010...",
	"....03322210...",
	".....011110....",
	"....00777760...",
	"...012711750...",
	"..0112711160.0.",
	"..0113712160060",
	".00113711310750",
	".01002722100060",
	".0001111110.050",
	"...01201210..0.",
	"...00100110....",
	"....00.0000....",
]
const MOTHS := [
	[
		".000....000.", "01310..01310", "012310013210", "011234432110",
		".0123443210.", "..00344300..", "....0340....", ".....00.....",
	],
	[
		"............", "............", ".000....000.", "013300003310",
		"012344443210", ".0033443300.", "....0340....", ".....00.....",
	],
]
const BEETLE := [
	".....0.....", "....010....", "...01310...", ".001232100.", "01133223110",
	"01233223110", "01121212110", ".012111210.", "..0010100..", "....000....",
]
const QUICK := [
	"0..........0", "010......010", "0130.00.0310", ".0120440210.",
	"..01344310..", "...004400...", ".....00.....",
]

var game: Variant
var knight: Texture2D
var moths: Array[Texture2D] = []
var beetle: Texture2D
var quick: Texture2D
var fireflies := PackedVector2Array()

class Forest extends Node2D:
	const WIDTH := 480
	const HEIGHT := 270
	const SKY := Color("0b2237")
	const HORIZON := Color("25494f")
	const SOIL := Color("133535")
	const CUTOFF := Color("0d2930")
	const LIGHT := Color("26534d")
	const INK := Color("071c25")

	func _draw() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 842615
		for y in range(0, HEIGHT, 3):
			var tint := SKY.lerp(HORIZON, float(y) / 94.0) if y < 94 else SOIL.lerp(INK, pow(float(y - 94) / 176.0, 2.4) * 0.66)
			draw_rect(Rect2(0, y, WIDTH, 3), tint)
		for i in 105:
			var p := Vector2(rng.randi_range(12, 468), rng.randi_range(3, 81))
			var tone := Color("558a8c") if i % 5 == 0 else Color("315969")
			draw_rect(Rect2(p, Vector2(1, 1)), tone)
		var moon := Vector2(357, 46)
		draw_circle(moon, 38, Color(0.51, 0.98, 0.83, 0.035), true, -1, false)
		draw_circle(moon, 32, Color(0.45, 0.98, 0.84, 0.05), true, -1, false)
		draw_circle(moon, 27, Color("548581"), true, -1, false)
		draw_circle(moon, 25, Color("a5cabb"), true, -1, false)
		draw_circle(moon + Vector2(1, -1), 22, Color("d6ecca"), true, -1, false)
		for i in 19:
			var p := moon + Vector2(rng.randi_range(-18, 18), rng.randi_range(-18, 18))
			if p.distance_squared_to(moon) < 392:
				draw_rect(Rect2(p, Vector2(rng.randi_range(2, 6), 2)), Color("a5cabb"))
		for i in 14:
			var y := rng.randi_range(15, 72)
			var x := rng.randi_range(80, 414)
			draw_rect(Rect2(x, y, rng.randi_range(9, 60), 1), Color(0.46, 0.68, 0.64, 0.19))
		_ridge(rng, 78, Color("28494f"), 17)
		_ridge(rng, 93, Color("1c393e"), 9)
		for i in 38:
			var x := i * 13 + rng.randi_range(-4, 3)
			var base := Vector2(x, rng.randi_range(82, 111))
			_pine(base, rng.randi_range(34, 74), rng.randi_range(13, 30), Color("1c3c40"))
		_ridge(rng, 105, Color("153438"), 7)
		for i in 27:
			var base := Vector2(i * 18 + rng.randi_range(-7, 6), rng.randi_range(92, 110))
			_pine(base, rng.randi_range(24, 66), rng.randi_range(14, 28), Color("133339"))
		draw_colored_polygon(PackedVector2Array([
			Vector2(0, 105), Vector2(71, 111), Vector2(142, 104), Vector2(186, 107),
			Vector2(247, 99), Vector2(321, 111), Vector2(378, 102), Vector2(480, 107),
			Vector2(480, 270), Vector2(0, 270),
		]), SOIL)
		draw_colored_polygon(PackedVector2Array([
			Vector2(100, 133), Vector2(155, 113), Vector2(281, 108), Vector2(368, 119),
			Vector2(417, 145), Vector2(414, 186), Vector2(376, 226), Vector2(302, 251),
			Vector2(203, 247), Vector2(116, 223), Vector2(72, 180), Vector2(76, 150),
		]), Color("193d3b"))
		draw_colored_polygon(PackedVector2Array([
			Vector2(246, 110), Vector2(293, 111), Vector2(330, 125), Vector2(350, 155),
			Vector2(329, 174), Vector2(346, 199), Vector2(327, 230), Vector2(288, 249),
			Vector2(254, 254), Vector2(195, 237), Vector2(222, 228), Vector2(256, 198),
			Vector2(266, 170), Vector2(302, 151), Vector2(292, 132), Vector2(249, 119),
		]), Color("204541"))
		for i in 470:
			var p := Vector2(rng.randi_range(2, 475), rng.randi_range(104, 267))
			var tint := LIGHT if i % 7 < 2 else CUTOFF
			var extent := rng.randi_range(1, 7)
			draw_rect(Rect2(p, Vector2(extent, 1)), tint)
			if i % 5 == 0:
				draw_rect(Rect2(p + Vector2(1, 1), Vector2(maxi(extent - 2, 1), 1)), tint.darkened(0.16))
		for i in 62:
			var at := Vector2(rng.randi_range(4, 475), rng.randi_range(104, 266))
			var stalk := rng.randi_range(3, 7)
			draw_line(at, at + Vector2(-3, -stalk), Color("2c5549"), 1.0)
			draw_line(at, at + Vector2(0, -stalk - 2), Color("346750"), 1.0)
			draw_line(at, at + Vector2(3, -stalk + 1), Color("265145"), 1.0)
		for i in 23:
			var x := rng.randi_range(4, 475)
			var y := rng.randi_range(109, 264)
			var radius := rng.randi_range(2, 6)
			draw_rect(Rect2(x + 1, y + 2, radius + 4, 3), CUTOFF)
			draw_rect(Rect2(x, y, radius + 3, 3), Color("365550"))
			draw_rect(Rect2(x + 1, y - 1, radius, 1), Color("4d7063"))
		_pond(Vector2(65, 209))
		_pond(Vector2(439, 245))
		_tree(Vector2(2, 195), 19, 183, -13, Color("0a252e"))
		_tree(Vector2(28, 142), 15, 151, -16, Color("0d3037"))
		_tree(Vector2(0, 269), 28, 214, -20, INK)
		_tree(Vector2(474, 184), 22, 199, 18, Color("0a252e"))
		_tree(Vector2(456, 126), 12, 162, 9, Color("0c2d33"))
		_tree(Vector2(482, 270), 26, 250, 16, INK)
		for i in 52:
			var edge := i % 4
			var x := rng.randi_range(0, 34) if edge == 0 else rng.randi_range(445, 479)
			var y := rng.randi_range(88, 269)
			if edge > 1:
				x = rng.randi_range(7, 474)
				y = rng.randi_range(248, 276)
			_fern(Vector2(x, y), rng.randi_range(5, 13), i % 5 == 0)
		for i in 19:
			var p := Vector2(rng.randi_range(6, 473), rng.randi_range(115, 265))
			_cap(p, 3 if i % 3 else 5)
		# Moonlight stays low contrast under the combat silhouettes.
		for i in 3:
			draw_colored_polygon(PackedVector2Array([
				Vector2(352 + i * 5, 58), Vector2(354 + i * 8, 60),
				Vector2(319 + i * 29, 243), Vector2(274 + i * 29, 220),
			]), Color(0.48, 0.89, 0.77, 0.032))

	func _ridge(rng: RandomNumberGenerator, y: int, tint: Color, jag: int) -> void:
		var points := PackedVector2Array([Vector2(0, HEIGHT)])
		for x in range(0, WIDTH + 1, 16):
			points.append(Vector2(x, y + rng.randi_range(-jag, jag)))
		points.append(Vector2(WIDTH, HEIGHT))
		draw_colored_polygon(points, tint)

	func _pine(base: Vector2, height: float, width: float, tint: Color) -> void:
		draw_rect(Rect2(base.x - 1, base.y - height * 0.68, 3, height * 0.68), tint)
		for i in 3:
			var tip := base - Vector2(0, height * (1.0 - i * 0.18))
			var spread := width * (0.28 + 0.10 * i)
			draw_colored_polygon(PackedVector2Array([
				tip, tip + Vector2(spread, height * 0.48), tip + Vector2(-spread, height * 0.48),
			]), tint)

	func _tree(base: Vector2, width: float, height: float, lean: float, tint: Color) -> void:
		var peak := base + Vector2(lean, -height)
		draw_colored_polygon(PackedVector2Array([
			base + Vector2(-width * 1.7, 3), base + Vector2(-width * 0.43, -12),
			peak + Vector2(-width * 0.37, 0), peak + Vector2(width * 0.47, 0),
			base + Vector2(width * 0.43, -19), base + Vector2(width * 1.63, 4),
			base + Vector2(width * 0.5, 1), base + Vector2(0, 9),
			base + Vector2(-width * 0.48, 2),
		]), tint)
		for i in 6:
			var h := 11.0 + i * height / 7.0
			var start := base + Vector2(lean * h / height + (i % 2) * width * 0.22, -h)
			draw_line(start, start + Vector2(lean * 0.13, -height * 0.13), tint.lightened(0.12), 2.0)
			if i > 2:
				var side := 1.0 if i % 2 else -1.0
				var bend := start + Vector2(side * width, -width)
				var tip := bend + Vector2(side * width * 1.55, -width * 0.7)
				draw_polyline(PackedVector2Array([start, bend, tip]), tint, 4.0)
				draw_line(bend, bend + Vector2(side * width * 0.5, -width * 1.2), tint, 2.0)
		for i in 8:
			var at := peak + Vector2(17.0 * cos(float(i) * 1.62), i * 8.0)
			draw_rect(Rect2(at.x - 15, at.y, 31, 4), tint)
			draw_rect(Rect2(at.x - 11, at.y - 5, 23, 13), tint)

	func _fern(at: Vector2, height: float, lit: bool) -> void:
		var main := Color("366a54") if lit else Color("224b45")
		var dark := Color("163b38")
		draw_rect(Rect2(at.x - height, at.y - 1, height * 2.0, 2), dark)
		for side in [-1.0, 1.0]:
			var tip := at + Vector2(float(side) * height, -height)
			draw_line(at, tip, main, 1.0)
			for slat in range(1, 5):
				var t := float(slat) / 5.0
				var leaf := at.lerp(tip, t)
				draw_line(leaf, leaf + Vector2(0, -height * (0.5 - t * 0.32)), main, 1.0)
				draw_line(leaf, leaf + Vector2(float(side) * height * 0.35, 0), main.darkened(0.18), 1.0)
		draw_line(at, at + Vector2(0, -height * 1.14), main, 1.0)

	func _cap(at: Vector2, width: int) -> void:
		draw_rect(Rect2(at, Vector2(1, 3)), Color("729582"))
		draw_rect(Rect2(at - Vector2(width / 2.0, 0), Vector2(width, 1)), Color("84c4a2"))
		draw_rect(Rect2(at - Vector2(width / 2.0 - 1, 1), Vector2(width - 2, 1)), Color("b4dca9"))

	func _pond(at: Vector2) -> void:
		var ring := PackedVector2Array([
			at + Vector2(-30, 2), at + Vector2(-16, -9), at + Vector2(8, -8),
			at + Vector2(24, -4), at + Vector2(31, 1), at + Vector2(19, 8),
			at + Vector2(-11, 10),
		])
		draw_colored_polygon(ring, Color("143138"))
		draw_rect(Rect2(at + Vector2(-15, -3), Vector2(24, 1)), Color("315451"))
		draw_rect(Rect2(at + Vector2(6, 2), Vector2(18, 1)), Color("2b574e"))
		draw_rect(Rect2(at + Vector2(-10, 6), Vector2(8, 1)), Color("335952"))

func _ready() -> void:
	var forest := Forest.new()
	forest.z_index = -1
	add_child(forest)
	knight = _sprite(KNIGHT, ARMOR, ARMOR_COLORS)
	var moth_palette := [INK, Color("795c81"), Color("bd92a3"), Color("dfbfa9"), Color("ffe9b3")]
	for frame in MOTHS:
		moths.append(_sprite(frame, "01234", moth_palette))
	beetle = _sprite(BEETLE, "0123", [INK, Color("44726b"), Color("79977d"), Color("b5c197")])
	quick = _sprite(QUICK, "01234", [INK, Color("803a49"), Color("b25a5b"), Color("f28c6c"), Color("ffe496")])
	var rng := RandomNumberGenerator.new()
	rng.seed = 73127
	for i in 57:
		fireflies.append(Vector2(rng.randi_range(8, 474), rng.randi_range(37, 257)))

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if game == null or knight == null:
		return
	var t: float = game.art_time
	for i in fireflies.size():
		var at := fireflies[i] + Vector2(sin(t * 0.36 + i), cos(t * 0.42 + i)) * (2 + i % 4)
		var pulse := (0.5 + sin(t * 1.4 + i * 2.3) * 0.4)
		_pixel(at, Color(0.65, 0.87, 0.73, pulse * 0.52))
	if game.mode == 0:
		_draw_title(t)
		return
	var now: float = game.time
	var at: Vector2 = game.player
	var bump: float = game.shake
	draw_set_transform(Vector2(roundf(bump * sin(now * 76.0)), roundf(bump * cos(now * 67.0))))
	_glow(at, 38.0, GOLD, 0.105)
	_ground_ring(at, game.SWEEP_RANGE, 0.16, GOLD, now)
	for light in game.lights:
		var pos: Vector2 = light.pos + Vector2(0, -3.0 + sin(now * 4.2 + light.phase) * 1.5)
		_lamp(pos, MINT if light.healing else GOLD, 0.8, light.phase + now * 3.6)
	if game.boss != null and game.boss_windup > 0.0:
		_windup(game.boss.pos, game.boss_angle, game.boss_cycle % 2 == 1, game.boss_windup)
	for enemy in game.enemies:
		if enemy.pos.y < at.y:
			_enemy(enemy.kind, enemy.pos, now * 9.0 + enemy.bob, at.x < enemy.pos.x, enemy.flash > 0.0)
	for before in game.afterimages:
		_stamp(knight, before, 1.0, game.facing.x < 0.0, Color(0.43, 1.0, 0.84, 0.24))
	var running: bool = game.velocity.length_squared() > 140.0
	var ghost := Color(1.0, 0.82, 0.74, 0.61) if game.hit_guard > 0.0 and int(now * 18.0) % 2 == 0 else Color.WHITE
	_hero(at, t, game.facing.x < 0.0, running, ghost, 1.0)
	for enemy in game.enemies:
		if enemy.pos.y >= at.y:
			_enemy(enemy.kind, enemy.pos, now * 9.0 + enemy.bob, at.x < enemy.pos.x, enemy.flash > 0.0)
	if game.swing > 0.0:
		_slash(at, now, 1.0 - game.swing / 0.25, game.facing.angle())
	if game.skills.has(1):
		_ground_ring(at, 48.0, 0.22, MINT, -now * 2.4)
		for index in 2:
			var wisp: Vector2 = game.orbit_position(index)
			var tail: Vector2 = (wisp - at).rotated(-0.25) + at
			draw_line(tail.round(), wisp.round(), Color("468f85"), 2.0)
			_lamp(wisp, MINT, 1.45, now * 7.0)
	if game.blade_age > 0.0:
		var blade: Vector2 = game.blade_pos.round()
		_glow(blade, 14.0, GOLD, 0.16)
		draw_arc(blade, 7.0, now * 18.0, now * 18.0 + 2.8, 9, PALE, 2.0, false)
		draw_arc(blade, 4.0, -now * 14.0, -now * 14.0 + 2.3, 7, GOLD, 1.0, false)
		_pixel(blade, PALE, 2.0)
	for bolt in game.bolts:
		var point: Vector2 = bolt.pos.round()
		var direction: Vector2 = bolt.vel.normalized()
		draw_line(point - direction * 6.0, point, Color("936065"), 3.0)
		_glow(point, 9.0, CORAL, 0.16)
		draw_circle(point, 3.0, CORAL, true, -1, false)
		_pixel(point - Vector2.ONE, PALE, 2.0)
	for spark in game.sparks:
		var alpha: float = minf(1.0, spark.life / spark.max_life * 1.7)
		var point: Vector2 = spark.pos.round()
		_pixel(point, Color(spark.tint, alpha), 2.0 if alpha > 0.65 else 1.0)
	draw_set_transform(Vector2.ZERO)
	if game.hurt_flash > 0.0:
		var tint := Color(0.79, 0.22, 0.18, game.hurt_flash * 0.8)
		draw_rect(Rect2(0, 0, 480, 9), tint)
		draw_rect(Rect2(0, 261, 480, 9), tint)
		draw_rect(Rect2(0, 0, 9, 270), tint)
		draw_rect(Rect2(471, 0, 9, 270), tint)
	if game.pointer_id >= -1:
		var touch: Vector2 = game.pointer_start / 4.0
		var tip: Vector2 = touch + ((game.pointer_at - game.pointer_start) / 4.0).limit_length(22.0)
		draw_arc(touch, 23.0, 0.0, TAU, 26, Color(0.59, 0.89, 0.83, 0.29), 1.0, false)
		draw_circle(tip, 6.0, Color(0.64, 0.92, 0.85, 0.41), true, -1, false)

func _draw_title(t: float) -> void:
	var hero := Vector2(344, 191)
	var moth := Vector2(363.0, 102.0 + floorf(sin(t * 1.5) * 3.0))
	_glow(hero + Vector2(10, -12), 62.0, GOLD, 0.19)
	_ground_ring(hero + Vector2(0, -2), 46.0, 0.15, GOLD, t * 0.23)
	_ground_ring(hero + Vector2(0, -2), 55.0, 0.07, GOLD, -t * 0.31)
	_glow(moth, 52, MINT, 0.10)
	_boss(moth, t * 5.5, Color("b8e2c5"), 1.18)
	for i in 21:
		var a := i * 2.399963 + t * (0.14 + (i % 3) * 0.08)
		var radius := 25.0 + float(i * 17 % 59)
		var d := Vector2.from_angle(a) * radius
		_lamp(hero + Vector2(d.x, d.y * 0.61 - 15.0), GOLD if i % 5 else MINT, 0.75 if i % 4 else 1.35, i + t * 2.0)
	_enemy(0, Vector2(301, 145), t * 8.0, true, false)
	_enemy(2, Vector2(409, 141), t * 8.0 + 1.0, false, false)
	_hero(hero, t, false, false, Color.WHITE, 2.0)

func _hero(at: Vector2, t: float, flip: bool, running: bool, tint: Color, scale_factor: float) -> void:
	var base := at.round()
	_shadow(base + Vector2(0, 1), 9.0 * scale_factor)
	var bob := floorf(1.0 + sin(t * (19.0 if running else 4.0))) if running else 0.0
	var p := base - Vector2(0, bob)
	var side := -1.0 if flip else 1.0
	var cape := p + Vector2(-side * 5.0, -10.0) * scale_factor
	var flutter := floorf(sin(t * 15.0) * 2.0) if running else 0.0
	draw_colored_polygon(PackedVector2Array([
		cape, cape + Vector2(-side * (6.0 + flutter), 4.0) * scale_factor,
		cape + Vector2(-side * 3.0, 9.0) * scale_factor, cape + Vector2(side * 3.0, 6.0) * scale_factor,
	]), Color("8e5d55").lerp(tint, 0.10))
	_stamp(knight, p, scale_factor, flip, tint)
	var lamp := p + Vector2(side * 6.0 * scale_factor, -5.8 * scale_factor)
	_lamp(lamp, GOLD, scale_factor, t * 5.0)

func _enemy(kind: int, at: Vector2, t: float, flip: bool, flash: bool) -> void:
	var p := at.round()
	var tint := PALE if flash else Color.WHITE
	if kind == 3:
		_boss(p, t, tint, 0.92)
		return
	_shadow(p + Vector2(0, 2), 7.5 if kind == 1 else 6.0)
	if kind == 1:
		_stamp(beetle, p, 1.2, flip, tint)
		_pixel(p + Vector2(-2, -5), Color("f3cf79"))
	elif kind == 2:
		var quick_pos := p + Vector2(0, floorf(sin(t * 2.8) * 1.5))
		_stamp(quick, quick_pos, 1.0, flip, tint)
	else:
		var flutter := floorf(sin(t) * 2.0)
		var wing := 0 if sin(t * 2.0) > -0.14 else 1
		_stamp(moths[wing], p + Vector2(0, flutter - 2.0), 1.05, flip, tint)
		_pixel(p + Vector2(0, flutter - 5.0), Color("f2bc8c"))

func _boss(at: Vector2, t: float, tint: Color, size_factor: float) -> void:
	var wave := sin(t) * 0.5 + 0.5
	var p := at + Vector2(0, floorf(wave * 3.0) - 7.0)
	_shadow(at + Vector2(0, 7), 24.0 * size_factor)
	for side in [-1.0, 1.0]:
		var stretch := Vector2(float(side) * size_factor * (0.83 + wave * 0.17), size_factor)
		var outer := _wing(p, BOSS_WING, stretch)
		draw_colored_polygon(outer, Color("1b293e"))
		outer.append(outer[0])
		draw_polyline(outer, Color("465677"), 1.0)
		draw_colored_polygon(_wing(p, BOSS_INNER, stretch), Color("895d81").lerp(tint, 0.2))
		var eye := (p + Vector2(22, -10) * stretch).round()
		var tip := (p + Vector2(30, -18) * stretch).round()
		draw_line(p.round(), eye, Color("bac4a0"), 1.0)
		draw_line(eye, tip, Color("bac4a0"), 1.0)
		draw_circle(eye, 5.0 * size_factor, Color("443d63"), true, -1, false)
		draw_circle(eye, 3.0 * size_factor, Color("d99488"), true, -1, false)
		_pixel(eye, PALE, 1.5)
		_pixel(tip, MINT, 2.0)
		draw_line(p + Vector2(float(side) * 3.0, -8), p + Vector2(float(side) * 9.0, -18), Color("d6d1a3"), 1.0)
	draw_rect(Rect2(p - Vector2(4, 9), Vector2(8, 17)), Color("30394e"))
	draw_rect(Rect2(p - Vector2(3, 8), Vector2(6, 10)), Color("cfb48c").lerp(tint, 0.2))
	draw_rect(Rect2(p - Vector2(2, 7), Vector2(4, 4)), Color("37293e"))
	_pixel(p - Vector2(2, 6), PALE)
	_pixel(p + Vector2(1, -6), PALE)
	draw_rect(Rect2(p - Vector2(2, 1), Vector2(4, 6)), Color("8f6a74"))

func _wing(origin: Vector2, source: Array, stretch: Vector2) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point in source:
		result.append((origin + point * stretch).round())
	return result

func _windup(at: Vector2, angle: float, radial: bool, left: float) -> void:
	var strength := 1.0 - clampf(left / 0.9, 0.0, 1.0)
	var tint := Color(CORAL, 0.37 + strength * 0.52)
	_ground_ring(at, 8.0 + strength * 15.0, 0.84, CORAL, 0.0)
	var count := 12 if radial else 7
	for i in count:
		var a := angle + TAU * (i + 0.5) / count if radial else angle + (i - 3) * 0.19
		var vector := Vector2.from_angle(a)
		for j in 7:
			var n := 21.0 + j * 9.0
			draw_line((at + vector * n).round(), (at + vector * (n + 4.0)).round(), tint, 1.0)

func _slash(at: Vector2, t: float, age: float, angle: float) -> void:
	var radius := lerpf(13.0, 35.0, minf(1.0, age * 1.35))
	var white := Color(PALE, 0.96 - age * 0.91)
	var amber := Color(GOLD, 0.91 - age * 0.86)
	var head := angle + age * 2.25 - 0.4
	draw_arc(at.round(), radius, head - 2.68, head, 24, amber, 3.0, false)
	draw_arc(at.round(), radius + 1.0, head - 1.85, head + 0.1, 16, white, 1.0, false)
	draw_arc(at.round(), radius - 3.0, head + 0.45, head + 2.58, 12, amber, 1.0, false)
	for i in 14:
		var a := TAU * i / 14.0 + t * 1.1
		_pixel(at + Vector2.from_angle(a) * (radius + 2.0 + i % 5), amber)

func _ground_ring(at: Vector2, radius: float, alpha: float, tint: Color, turn: float) -> void:
	for i in 60:
		if i % 4 != 0:
			_pixel(at + Vector2.from_angle(TAU * i / 60.0 + turn) * radius, Color(tint, alpha))

func _shadow(at: Vector2, radius: float) -> void:
	draw_set_transform(at.round(), 0.0, Vector2(1.0, 0.34))
	draw_circle(Vector2.ZERO, radius, Color(0.015, 0.08, 0.11, 0.55), true, -1, false)
	var bump: float = game.shake if game.mode != 0 else 0.0
	var t: float = game.time
	draw_set_transform(Vector2(roundf(bump * sin(t * 76.0)), roundf(bump * cos(t * 67.0))))

func _stamp(texture: Texture2D, at: Vector2, scale_factor: float, flip: bool, tint: Color) -> void:
	var sz := (texture.get_size() * scale_factor).round()
	var rect := Rect2((at - Vector2(sz.x * 0.5, sz.y)).round(), sz)
	if not flip:
		draw_texture_rect(texture, rect, false, tint)
	else:
		draw_set_transform(at.round(), 0.0, Vector2(-1.0, 1.0))
		draw_texture_rect(texture, Rect2(Vector2(-floorf(sz.x * 0.5), -sz.y), sz), false, tint)
		var bump: float = game.shake if game.mode != 0 else 0.0
		var t: float = game.time
		draw_set_transform(Vector2(roundf(bump * sin(t * 76.0)), roundf(bump * cos(t * 67.0))))

func _sprite(rows: Array, chars: String, palette: Array) -> ImageTexture:
	var image := Image.create_empty(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			var index := chars.find(row.substr(x, 1))
			if index >= 0:
				image.set_pixel(x, y, palette[index])
	return ImageTexture.create_from_image(image)

func _lamp(at: Vector2, tint: Color, scale_factor: float, phase: float) -> void:
	var p := at.round()
	var radius := 4.5 * scale_factor
	_glow(p, radius * (1.0 + sin(phase) * 0.14), tint, 0.22)
	_pixel(p - Vector2(1, 0), tint, maxf(2.0, roundf(scale_factor + 1.0)))
	_pixel(p + Vector2(0, -1), PALE)
	if scale_factor > 1.0:
		_pixel(p + Vector2(2, 0), tint)
		_pixel(p + Vector2(0, 2), tint)

func _glow(at: Vector2, radius: float, tint: Color, amount: float) -> void:
	draw_circle(at.round(), radius, Color(tint, amount * 0.26), true, -1, false)
	draw_circle(at.round(), radius * 0.70, Color(tint, amount * 0.36), true, -1, false)
	draw_circle(at.round(), radius * 0.39, Color(tint, amount * 0.56), true, -1, false)

func _pixel(at: Vector2, tint: Color, width: float = 1.0) -> void:
	draw_rect(Rect2(at.round(), Vector2.ONE * width), tint)
