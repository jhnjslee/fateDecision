extends Node2D

const W := 460.0
const H := 200.0
const BRASS := Color("#e3a66c")
const BLADE := Color("#abf3df")
const CREAM := Color("#fff1ce")
const INK := Color("#241a32")
const ASH := Color("#9c819b")
const PLATE := Color("#453349")
const ORANGE := Color("#ffa261")
const ROOF := [
	Vector2(32, 109), Vector2(104, 62), Vector2(349, 62), Vector2(424, 105),
	Vector2(424, 132), Vector2(342, 179), Vector2(111, 179), Vector2(32, 139),
]
const RUBBLE := [
	Vector2(60, 109), Vector2(99, 80), Vector2(159, 72), Vector2(303, 72), Vector2(343, 80),
	Vector2(397, 111), Vector2(394, 131), Vector2(346, 163), Vector2(305, 167), Vector2(146, 169),
	Vector2(111, 160), Vector2(50, 132), Vector2(97, 147), Vector2(264, 162), Vector2(261, 75),
]
const PILLARS := [Vector2(73, 89), Vector2(114, 61), Vector2(161, 65), Vector2(308, 66), Vector2(341, 61), Vector2(392, 91), Vector2(58, 136), Vector2(403, 135)]
const BRAZIERS := [Vector2(86, 95), Vector2(370, 100), Vector2(108, 154), Vector2(352, 153)]
var game
var backdrop: Node2D
var paint: CanvasItem
var ash_points: Array[Vector3] = []

func _ready() -> void:
	game = get_parent().get_parent().get_parent()
	paint = self
	backdrop = Node2D.new()
	backdrop.show_behind_parent = true
	backdrop.draw.connect(_draw_backdrop)
	add_child(backdrop)
	var rng := RandomNumberGenerator.new()
	rng.seed = 91077
	for i in range(94):
		ash_points.append(Vector3(rng.randf_range(0, W), rng.randf_range(0, H), rng.randf_range(0.2, 1.0)))

func refresh() -> void:
	backdrop.queue_redraw()

func _r(point: Vector2, size: Vector2, color: Color) -> void:
	paint.draw_rect(Rect2(point.floor(), size), color)

func _poly(points: Array, color: Color) -> void:
	paint.draw_colored_polygon(PackedVector2Array(points), color)

func _line(a: Vector2, b: Vector2, color: Color, weight: float = 1.0) -> void:
	paint.draw_line(a.round(), b.round(), color, weight)

func _circle(point: Vector2, radius: float, color: Color) -> void:
	paint.draw_circle(point.round(), radius, color)

func _diamond(point: Vector2, w: float, h: float, color: Color) -> void:
	_poly([point - Vector2(w, 0), point - Vector2(0, h), point + Vector2(w, 0), point + Vector2(0, h)], color)

func _local(origin: Vector2, dir: float, points: Array, color: Color) -> void:
	var vertices: Array = []
	for point in points:
		vertices.append(origin + Vector2(point.x * dir, point.y))
	_poly(vertices, color)

func _draw_backdrop() -> void:
	paint = backdrop
	_draw_sky()
	_draw_promenade()
	var room: int = game.room
	for i in range(PILLARS.size()):
		var point: Vector2 = PILLARS[i]
		var tall := i < 6
		_pillar(point, [32, 39, 25, 24, 39, 30, 12, 11][i], tall)
	for point in BRAZIERS:
		_brazier(point)
	match room:
		0:
			_arch(Vector2(229, 64))
		1:
			_altarpiece(Vector2(230, 64))
		2:
			_belltower(Vector2(230, 64))
	paint = self

func _draw_sky() -> void:
	var room: int = game.room
	var zenith: Color = [Color("#211c3d"), Color("#231c42"), Color("#271732")][room]
	var horizon: Color = [Color("#c47b82"), Color("#8e659c"), Color("#ce806a")][room]
	for i in range(27):
		_r(Vector2(0, i * 8), Vector2(W, 8), zenith.lerp(horizon, minf(1.0, i / 14.0)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 29876
	for i in range(135):
		var x := rng.randi_range(0, 455)
		var y := rng.randi_range(0, 82)
		var color := Color("#f1b8a0")
		color.a = rng.randf_range(0.13, 0.69)
		_r(Vector2(x, y), Vector2(1, 1), color)
	var sun: Vector2 = [Vector2(229, 33), Vector2(271, 31), Vector2(281, 30)][room]
	for i in range(15, 0, -1):
		_circle(sun, 23 + i * 2.35, Color(0.99, 0.48, 0.26, 0.026))
	_circle(sun, 25, Color("#d98262"))
	_circle(sun, 23, Color("#ffb27c"))
	_circle(sun, 21.5, Color("#ffe1a1"))
	_circle(sun + Vector2(1, -1), 20.2, Color("#241932"))
	_circle(sun + Vector2(1, -2), 18, Color("#2c203b"))
	_r(sun + Vector2(-24, 5), Vector2(2, 4), CREAM)
	_r(sun + Vector2(-30, 7), Vector2(14, 1), Color("#e7a583"))
	_r(sun + Vector2(-36, 9), Vector2(8, 1), Color("#b57b79"))
	_r(sun + Vector2(24, -4), Vector2(9, 1), Color("#e6a084"))
	_poly([Vector2(0, 58), Vector2(41, 43), Vector2(82, 54), Vector2(112, 39), Vector2(169, 64), Vector2(213, 50), Vector2(256, 63), Vector2(282, 47), Vector2(320, 62), Vector2(365, 42), Vector2(401, 54), Vector2(460, 36), Vector2(460, 168), Vector2(0, 169)], Color("#604763"))
	_poly([Vector2(0, 71), Vector2(53, 60), Vector2(76, 68), Vector2(107, 61), Vector2(147, 75), Vector2(200, 67), Vector2(239, 74), Vector2(270, 66), Vector2(313, 74), Vector2(369, 63), Vector2(400, 71), Vector2(460, 61), Vector2(460, 175), Vector2(0, 165)], Color("#513952"))
	for i in range(74):
		var x := i * 6.2
		var height := rng.randi_range(3, 15)
		var y := 82.0 + sin(i * 0.28) * 4.0 - height
		var color := Color("#3e2d48").lerp(Color("#543950"), rng.randf())
		_r(Vector2(x, y), Vector2(rng.randi_range(3, 8), height + 22), color)
		if i % 4 == 0:
			_r(Vector2(x + 1, y - 3), Vector2(3, 4), color)
			_r(Vector2(x + 2, y - 6), Vector2(1, 3), color)
		if i % 3 == 0:
			_r(Vector2(x + 1, y + 4), Vector2(1, 2), Color("#b97062"))
	for y in range(116, 200, 5):
		_r(Vector2(0, y), Vector2(W, 5), Color("#4b334a").lerp(Color("#2b233c"), float(y - 116) / 83.0))
	for i in range(130):
		var x := rng.randi_range(0, 454)
		var y := rng.randi_range(116, 197)
		_r(Vector2(x, y), Vector2(rng.randi_range(1, 5), 1), Color(0.78, 0.49, 0.50, rng.randf_range(0.05, 0.2)))

func _draw_promenade() -> void:
	var room: int = game.room
	var lip: Color = [Color("#91728a"), Color("#937eaf"), Color("#a78588")][room]
	var tile: Color = [Color("#66536f"), Color("#625879"), Color("#75576d")][room]
	for lift in [20, 16, 10, 6, 2]:
		var shifted: Array = []
		for point in ROOF:
			shifted.append(point + Vector2(0, lift))
		var depth := float(lift) / 20.0
		_poly(shifted, lip.lerp(INK, depth * 0.89))
	_poly(ROOF, lip)
	var floor_polygon := PackedVector2Array(game.BOUNDS)
	_poly(Array(floor_polygon), tile)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20236
	for u in range(-16, 17):
		for v in range(-16, 17):
			var base := Vector2(225 + (u - v) * 13.0, 119 + (u + v) * 6.0)
			if not Geometry2D.is_point_in_polygon(base, floor_polygon):
				continue
			var sample := tile.lerp(lip, rng.randf_range(-0.37, 0.34))
			var outline := [base + Vector2(-13, 0), base + Vector2(0, -6), base + Vector2(13, 0), base + Vector2(0, 6)]
			var clipped := Geometry2D.intersect_polygons(floor_polygon, PackedVector2Array(outline))
			if not clipped.is_empty():
				paint.draw_colored_polygon(clipped[0], sample)
			var a := base + Vector2(-12, 0)
			var b := base + Vector2(0, 5)
			var c := base + Vector2(12, 0)
			if Geometry2D.is_point_in_polygon(a, floor_polygon) and Geometry2D.is_point_in_polygon(c, floor_polygon):
				_line(a, b, Color(0.17, 0.13, 0.24, 0.24))
				_line(b, c, Color(0.17, 0.13, 0.24, 0.24))
			_r(base, Vector2(rng.randi_range(1, 4), 1), Color(0.96, 0.75, 0.79, 0.18))
	var middle := Vector2(229, 125)
	for radius in [40, 27, 15]:
		var curve := PackedVector2Array()
		for i in range(33):
			var angle := i * TAU / 32.0
			curve.append(middle + Vector2(cos(angle) * radius * 1.7, sin(angle) * radius * 0.60))
		paint.draw_polyline(curve, Color(0.85, 0.61, 0.46, 0.36), 1.0)
	_diamond(middle, 10, 5, Color("#9c7b87"))
	_diamond(middle, 6, 3, Color("#66516d"))
	for side in [-1, 1]:
		var center := Vector2(229 + side * 102, 124)
		_diamond(center, 20, 8, Color(0.33, 0.24, 0.36, 0.39))
		_diamond(center, 18, 7, Color(0.8, 0.56, 0.51, 0.24))
		_diamond(center, 13, 5, Color("#6b546e"))
		if room == 1:
			for seam in range(5):
				var at := center + Vector2(side * (seam * 10 - 30), -19 + seam * 7)
				_line(at, at + Vector2(5 * side, 7), Color(0.72, 0.67, 0.91, 0.49), 2)
				_line(at + Vector2(5 * side, 7), at + Vector2(10 * side, 6), Color(0.64, 0.86, 0.90, 0.44))
		elif room == 2:
			_line(center + Vector2(-26, 0), center + Vector2(26, 0), Color(0.85, 0.61, 0.46, 0.40))
			_line(center - Vector2(0, 12), center + Vector2(0, 12), Color(0.85, 0.61, 0.46, 0.40))
			for span in [-3, -2, 2, 3]:
				_diamond(center + Vector2(span * 13, 0), 4, 2, Color(0.85, 0.61, 0.46, 0.44))
	for i in range(3, ROOF.size()):
		var a: Vector2 = ROOF[i]
		var b: Vector2 = ROOF[(i + 1) % ROOF.size()]
		_line(a, b, Color("#d0a0a1"))
		_line(a + Vector2(0, 4), b + Vector2(0, 4), Color("#bb8891"))
		_line(a + Vector2(0, 8), b + Vector2(0, 8), Color("#795872"), 2)
	for i in range(175):
		var x := rng.randi_range(43, 414)
		var y := rng.randi_range(102, 196)
		var p := Vector2(x, y)
		if Geometry2D.is_point_in_polygon(p, PackedVector2Array(ROOF)) and not Geometry2D.is_point_in_polygon(p, floor_polygon):
			_r(p, Vector2(rng.randi_range(1, 4), 1), Color(0.92, 0.67, 0.62, 0.36))
	for point in RUBBLE:
		_stone(point, rng.randf_range(0.60, 1.42))

func _stone(point: Vector2, weight: float) -> void:
	_diamond(point + Vector2(2, 1), 6 * weight, 3, Color("#49384e"))
	_local(point, 1, [Vector2(-5, 0) * weight, Vector2(-3, -4) * weight, Vector2(1, -5) * weight, Vector2(4, -2) * weight, Vector2(5, 1) * weight], Color("#8f7486"))
	_line(point + Vector2(-3, -3) * weight, point + Vector2(1, -4) * weight, Color("#c7a3a6"))

func _pillar(at: Vector2, height: int, flag: bool) -> void:
	_diamond(at + Vector2(4, 2), 11, 5, Color("#48364f"))
	_r(at - Vector2(8, 3), Vector2(16, 4), Color("#432f45"))
	_r(at - Vector2(6, 7), Vector2(12, 4), Color("#a58490"))
	_r(at - Vector2(5, height), Vector2(10, height - 7), Color("#6f536b"))
	_r(at - Vector2(5, height), Vector2(3, height - 7), Color("#b68c92"))
	_r(at + Vector2(3, -height + 2), Vector2(2, height - 9), Color("#4d3a55"))
	_r(at - Vector2(7, height + 1), Vector2(14, 3), Color("#c8a3a3"))
	_r(at - Vector2(6, height - 2), Vector2(12, 3), Color("#856784"))
	if flag:
		var color := Color("#aa635c") if game.room != 1 else Color("#8d75ab")
		_r(at - Vector2(1, height - 8), Vector2(14, 2), BRASS)
		_local(at + Vector2(8, -height + 8), 1, [Vector2(-4, 1), Vector2(5, 1), Vector2(5, 17), Vector2(1, 15), Vector2(-4, 19)], color)
		_r(at + Vector2(4, -height + 9), Vector2(2, 11), color.lightened(0.24))
		_diamond(at + Vector2(8, -height + 15), 2, 3, Color("#e4aa80"))

func _brazier(point: Vector2) -> void:
	_diamond(point + Vector2(2, 2), 8, 4, Color("#48334f"))
	_r(point - Vector2(2, 6), Vector2(5, 7), Color("#533d4f"))
	_r(point - Vector2(2, 6), Vector2(2, 5), Color("#ad7c64"))
	_diamond(point - Vector2(0, 7), 7, 3, Color("#3f303f"))
	_r(point - Vector2(6, 10), Vector2(13, 2), Color("#a9755d"))

func _arch(point: Vector2) -> void:
	_diamond(point, 39, 10, Color("#503e59"))
	for i in range(3):
		_r(point + Vector2(-35 + i * 5, -2 - i * 3), Vector2(70 - i * 10, 3), Color("#7b5e76").lightened(i * 0.08))
	for side in [-1, 1]:
		_pillar(point + Vector2(side * 23, -8), 22, false)
	var apex := point - Vector2(0, 39)
	_local(apex, 1, [Vector2(-32, 8), Vector2(-14, 0), Vector2(0, -5), Vector2(15, 0), Vector2(31, 8), Vector2(23, 12), Vector2(-23, 12)], Color("#a58192"))
	_local(apex, 1, [Vector2(-30, 7), Vector2(-14, 0), Vector2(0, -5), Vector2(15, 0), Vector2(29, 7), Vector2(15, 4), Vector2(0, 0), Vector2(-15, 4)], Color("#cc9c9d"))
	_diamond(apex + Vector2(0, 8), 7, 5, PLATE)
	_diamond(apex + Vector2(0, 8), 5, 3, BRASS)

func _altarpiece(point: Vector2) -> void:
	_diamond(point, 42, 12, Color("#493857"))
	for i in range(4):
		_r(point + Vector2(-37 + i * 4, -2 - i * 3), Vector2(74 - i * 8, 3), Color("#7f618a").lightened(i * 0.07))
	for side in [-1, 1]:
		_pillar(point + Vector2(side * 27, -10), 23, false)
		_crystal(point + Vector2(side * 23, -17), 8, 20)
	_crystal(point - Vector2(0, 15), 12, 31)

func _crystal(point: Vector2, girth: int, height: int) -> void:
	var tip := point - Vector2(2, height)
	_poly([point + Vector2(-girth, -3), tip + Vector2(-6, 8), tip, tip + Vector2(9, 8), point + Vector2(girth, -3), point], Color("#a184bf"))
	_poly([point + Vector2(-girth, -3), tip + Vector2(-6, 8), tip, point - Vector2(1, 1)], Color("#e1bddb"))
	_line(tip + Vector2(1, 4), point - Vector2(3, 5), Color("#b9e8e2"))

func _belltower(point: Vector2) -> void:
	_diamond(point, 42, 10, Color("#4b384f"))
	for i in range(3):
		_r(point + Vector2(-40 + i * 3, -1 - i * 3), Vector2(80 - i * 6, 3), Color("#8c6274").lightened(i * 0.08))
	for side in [-1, 1]:
		_pillar(point + Vector2(side * 23, -8), 30, false)
	var apex := point - Vector2(0, 43)
	_local(apex, 1, [Vector2(-36, 5), Vector2(-15, -8), Vector2(0, -15), Vector2(15, -8), Vector2(36, 5), Vector2(32, 8), Vector2(-32, 8)], Color("#926076"))
	_local(apex, 1, [Vector2(-36, 5), Vector2(-15, -8), Vector2(0, -15), Vector2(15, -8), Vector2(37, 5), Vector2(18, 0), Vector2(0, -10), Vector2(-18, 0)], Color("#d29382"))
	_bell(point - Vector2(0, 19), 1.0)

func _bell(point: Vector2, scale_px: float) -> void:
	var coords := [Vector2(-15, 0), Vector2(-9, -5), Vector2(-7, -16), Vector2(-3, -19), Vector2(5, -19), Vector2(10, -15), Vector2(11, -5), Vector2(16, 0), Vector2(16, 3), Vector2(-15, 3)]
	for i in range(coords.size()):
		coords[i] *= scale_px
	_local(point, 1, coords, Color("#b77e50"))
	_r(point + Vector2(-9, -10) * scale_px, Vector2(5, 8) * scale_px, Color("#e9af70"))
	_r(point + Vector2(-16, 0) * scale_px, Vector2(32, 3) * scale_px, Color("#f3c286"))
	_r(point + Vector2(-2, 3) * scale_px, Vector2(5, 3) * scale_px, Color("#754753"))

func _draw() -> void:
	if game == null:
		return
	for point in BRAZIERS:
		_fire(point)
	for arriving in game.incoming:
		var point: Vector2 = arriving.point
		var tint := Color(0.95, 0.59, 0.55, 0.46)
		_diamond(point, 11, 5, Color("#4b324f"))
		draw_arc(point, 8 + arriving.time * 5.0, 0.0, TAU, 26, tint, 1.0)
		_line(point, point - Vector2(0, 8 * (1.0 - arriving.time)), Color("#f0a799"))
	for enemy in game.enemies:
		if enemy.windup > 0.0:
			_omen(enemy)
	for effect in game.effects:
		if effect.kind in ["enemy_cut", "enemy_ring", "enemy_line", "ember", "dash"]:
			_paint_effect(effect)
	var actors := [{"point": game.hero, "hero": true}]
	for enemy in game.enemies:
		actors.append(enemy)
	actors.sort_custom(func(left: Dictionary, right: Dictionary) -> bool: return left.point.y < right.point.y)
	for actor in actors:
		if actor.get("hero", false):
			_hero(actor.point)
		else:
			_enemy(actor)
	for effect in game.effects:
		if effect.kind in ["slash", "wide"]:
			_paint_effect(effect)
	for item in game.objects:
		_item(item)
	for particle in game.particles:
		var strength: float = particle.life / particle.total
		_r(particle.point, Vector2.ONE if strength < 0.45 else Vector2(2, 2), Color(particle.color, strength))
	for flake in ash_points:
		var x := fposmod(flake.x + game.age * (7.0 + flake.z * 4.0), W)
		var y := fposmod(flake.y - game.age * (2.1 + flake.z * 4.0), H)
		_r(Vector2(x, y), Vector2.ONE, Color(1.0, 0.67, 0.52, 0.23 + flake.z * 0.39))

func _fire(point: Vector2) -> void:
	var cycle := sin(game.age * 10.0 + point.x)
	var gloss := point - Vector2(0, 10)
	_diamond(gloss, 15, 7, Color(0.93, 0.39, 0.15, 0.09))
	_diamond(gloss, 8, 4, Color(0.96, 0.57, 0.21, 0.19))
	_local(gloss, 1, [Vector2(-5, 0), Vector2(-4, -5), Vector2(-2, -3), Vector2(cycle * 2, -10), Vector2(4, -6), Vector2(5, 0)], Color("#ec865f"))
	_local(gloss, 1, [Vector2(-3, 0), Vector2(-1, -6), Vector2(1, -3), Vector2(3, 0)], Color("#ffdfa0"))
	_r(gloss + Vector2(cycle * 3, -12), Vector2.ONE, BRASS)

func _hero(point: Vector2) -> void:
	var dir := 1.0 if game.facing.x >= 0.0 else -1.0
	var wind := sin(game.age * 9.0) * (1.0 if game.phase == game.Phase.COMBAT else 0.57)
	var dash: bool = game.dash_time > 0.0
	var step: float = floorf(sin(game.age * 15.0) * 2.8) if game.walking else 0.0
	var body_color := Color("#46747c") if game.hurt <= 0.0 else Color("#eba4a2")
	var tip_color := Color("#91c5bd") if game.hurt <= 0.0 else Color("#f3d0b7")
	var lean := Vector2(dir * (3.0 if dash else 0.0), -2 if dash else 0)
	_diamond(point + Vector2(0, 1), 10, 4, Color("#3f3048"))
	_local(point + lean, dir, [Vector2(-4, -15), Vector2(-9, -11), Vector2(-15, -1 + wind), Vector2(-7, -2), Vector2(-2, -5), Vector2(1, -12)], Color("#284557"))
	_local(point + lean, dir, [Vector2(-4, -15), Vector2(-8, -12), Vector2(-14, -2 + wind), Vector2(-10, -4 + wind), Vector2(-5, -7)], Color("#699795"))
	_r(point + Vector2(-5, -4 + step), Vector2(4, 5), INK)
	_r(point + Vector2(2, -4 - step), Vector2(4, 5), INK)
	_r(point + Vector2(-4, -4 + step), Vector2(2, 2), BRASS)
	_r(point + Vector2(3, -4 - step), Vector2(2, 2), BRASS)
	_r(point + Vector2(-5, -15) + lean, Vector2(11, 11), INK)
	_r(point + Vector2(-4, -14) + lean, Vector2(9, 8), body_color)
	_r(point + Vector2(1, -13) + lean, Vector2(3, 6), tip_color)
	_r(point + Vector2(-5, -8) + lean, Vector2(11, 2), Color("#775865"))
	_r(point + Vector2(2, -8) + lean, Vector2(3, 2), BRASS)
	_r(point + Vector2(-4, -22) + lean, Vector2(9, 8), INK)
	_r(point + Vector2(-3, -22) + lean, Vector2(7, 3), Color("#a7adba"))
	_r(point + Vector2(-3, -19) + lean, Vector2(7, 4), Color("#596779"))
	_r(point + Vector2(dir * 2 - 1, -18) + lean, Vector2(3, 1), CREAM)
	_local(point + lean, dir, [Vector2(-2, -23), Vector2(-8, -26), Vector2(-11, -22), Vector2(-6, -22), Vector2(-3, -19)], Color("#80b5b0"))
	_line(point + Vector2(6 * dir, -10) + lean, point + Vector2(12 * dir, -13) + lean, BRASS, 2.0)
	var sword: Vector2 = game.facing
	if game.windup > 0.0:
		sword = sword.rotated(dir * -0.9)
	var tip := point + Vector2(8 * dir, -11) + lean + sword * 17.0
	_line(point + Vector2(9 * dir, -11) + lean, tip, Color("#436e79"), 4.0)
	_line(point + Vector2(9 * dir, -12) + lean, tip - Vector2(0, 1), BLADE, 2.5)
	_r(tip - Vector2(1, 1), Vector2(2, 2), CREAM)
	if game.windup > 0.0 or dash:
		_diamond(keep_in_view(point + Vector2(4 * dir, -16)), 8, 3, Color(0.57, 1.0, 0.89, 0.24))

func keep_in_view(point: Vector2) -> Vector2:
	return point.clamp(Vector2.ZERO, Vector2(W, H))

func _enemy(enemy: Dictionary) -> void:
	var point: Vector2 = enemy.point
	var kind: int = enemy.kind
	if kind == 3:
		_boss(enemy)
		return
	var dir := 1.0 if enemy.face.x >= 0.0 else -1.0
	var width: int = [7, 6, 10][kind]
	var lean := Vector2(dir * (2.0 if enemy.windup > 0.0 else 0.0), 0)
	var color: Color = game.FOES[kind].color if enemy.flash <= 0.0 else CREAM
	_diamond(point + Vector2(0, 1), width + 4, 4, Color("#453349"))
	_r(point + Vector2(-width, -4), Vector2(4, 5), INK)
	_r(point + Vector2(width - 4, -5), Vector2(4, 6), INK)
	_local(point + lean, dir, [Vector2(-width, -4), Vector2(-width + 1, -13), Vector2(-3, -19), Vector2(4, -19), Vector2(width, -12), Vector2(width, -4)], Color("#452f47"))
	_r(point + Vector2(-width + 1, -13) + lean, Vector2(width * 2 - 2, 7), color.darkened(0.38))
	_r(point + Vector2(-4, -18) + lean, Vector2(9, 8), INK)
	_r(point + Vector2(-4, -19) + lean, Vector2(8, 3), color)
	_r(point + Vector2(dir * 2 - 2, -15) + lean, Vector2(4, 1), ORANGE)
	match kind:
		0:
			_line(point + lean + Vector2(dir * 6, -7), point + lean + Vector2(dir * 12, -15), color, 3.0)
			_r(point + lean + Vector2(-5, -13), Vector2(2, 5), color)
		1:
			_local(point, dir, [Vector2(-6, -8), Vector2(-3, -20), Vector2(0, -22), Vector2(6, -15), Vector2(3, -12)], color.darkened(0.23))
			_line(point + Vector2(dir * 8, -1), point + Vector2(dir * 10, -19), ASH, 2.0)
			_diamond(point + Vector2(dir * 10, -19), 3, 4, Color("#eebdd5"))
		2:
			_diamond(point + Vector2(dir * 9, -9), 6, 7, Color("#482f44"))
			_diamond(point + Vector2(dir * 9, -9), 4, 5, color)
			_diamond(point + Vector2(dir * 9, -9), 2, 3, BRASS)
	if enemy.hp < game.FOES[kind].hp:
		var fraction: float = clampf(enemy.hp / game.FOES[kind].hp, 0.0, 1.0)
		_r(point - Vector2(width, 24), Vector2(width * 2, 2), INK)
		_r(point - Vector2(width, 24), Vector2(width * 2.0 * fraction, 1), ORANGE)

func _boss(enemy: Dictionary) -> void:
	var point: Vector2 = enemy.point
	var dir := 1.0 if enemy.face.x >= 0.0 else -1.0
	var exposed: bool = enemy.rest > 0.23 and enemy.windup <= 0.0
	var coal := Color("#d59368") if enemy.flash <= 0.0 else Color("#ffd9b0")
	var gold := Color("#f1bc82") if exposed else Color("#b98a6d")
	_diamond(point, 27, 9, Color("#41314a"))
	_local(point, dir, [Vector2(-17, -4), Vector2(-18, -23), Vector2(-13, -31), Vector2(13, -31), Vector2(19, -24), Vector2(16, -4)], Color("#412b44"))
	_local(point, dir, [Vector2(-12, -6), Vector2(-16, -23), Vector2(-9, -28), Vector2(10, -29), Vector2(14, -15), Vector2(8, -5)], coal)
	_r(point + Vector2(-13, -5), Vector2(9, 7), INK)
	_r(point + Vector2(6, -6), Vector2(9, 8), INK)
	_r(point + Vector2(-12, -7), Vector2(7, 4), PLATE)
	_r(point + Vector2(7, -7), Vector2(8, 4), PLATE)
	for side in [-1, 1]:
		_diamond(point + Vector2(side * 16, -22), 10, 6, PLATE)
		_diamond(point + Vector2(side * 15, -23), 8, 5, gold)
		_diamond(point + Vector2(side * 15, -24), 4, 2, coal)
	_bell(point + Vector2(0, -25), 0.73)
	_r(point + Vector2(-8, -24), Vector2(17, 5), Color("#302039"))
	_r(point + Vector2(-5, -23), Vector2(4, 2), ORANGE)
	_r(point + Vector2(2, -23), Vector2(4, 2), CREAM if exposed else ORANGE)
	_diamond(point + Vector2(0, -14), 7, 6, Color("#3a293e"))
	_diamond(point + Vector2(0, -14), 4, 4, BLADE if exposed else Color("#aa5d60"))
	_local(point, dir, [Vector2(18, -12), Vector2(25, -19), Vector2(30, -19), Vector2(31, -9), Vector2(23, -6)], Color("#8b635a"))
	_line(point + Vector2(dir * 21, -9), point + Vector2(dir * 29, -14), gold, 3.0)
	_r(point + Vector2(dir * 29 - 1, -19), Vector2(3, 5), coal)

func _omen(enemy: Dictionary) -> void:
	var point: Vector2 = enemy.point
	var face: Vector2 = enemy.face
	var kind: int = enemy.kind
	var t: float = 1.0 - float(enemy.windup) / enemy.windup_total
	var hot := Color(1.0, 0.49, 0.29, 0.16 + t * 0.28)
	var edge := Color(ORANGE, 0.69 + t * 0.31)
	if kind == 1 or (kind == 3 and enemy.mode == 1):
		var thickness := 6.0 if kind == 1 else 17.0
		var length := 109.0 if kind == 1 else 102.0
		_mark_stripe(point, face, length, thickness, hot, edge)
	elif kind == 3 and enemy.mode == 2:
		_mark_ring(point, 15, 48, hot, edge)
		_mark_ring(point, 15, lerpf(16, 48, t), Color(0, 0, 0, 0), edge)
	else:
		var reach: float = [24.0, 0.0, 31.0, 46.0][kind]
		var arc := _curve(point, face.angle(), 1.285, reach, 22)
		var fill := PackedVector2Array([point])
		fill.append_array(arc)
		draw_colored_polygon(fill, hot)
		draw_polyline(arc, edge, 1.1)
		_line(point, arc[0], edge)
		_line(point, arc[-1], edge)
		draw_polyline(_curve(point, face.angle(), 1.285, maxf(2.0, reach * t), 16), edge, 1.0)

func _mark_stripe(point: Vector2, face: Vector2, length: float, thickness: float, fill: Color, edge: Color) -> void:
	if face.length_squared() < 0.01:
		return
	var across := face.orthogonal() * thickness
	var tip := point + face * length
	_poly([point + across, tip + across, tip - across, point - across], fill)
	_line(point + across, tip + across, edge)
	_line(point - across, tip - across, edge)

func _mark_ring(point: Vector2, inside: float, outside: float, fill: Color, edge: Color) -> void:
	var angles := 34
	for i in range(angles):
		var a := Vector2.from_angle(i * TAU / angles)
		var b := Vector2.from_angle((i + 1) * TAU / angles)
		_poly([point + a * inside, point + a * outside, point + b * outside, point + b * inside], fill)
	draw_arc(point, outside, 0.0, TAU, angles, edge, 1.0)
	draw_arc(point, inside, 0.0, TAU, angles, edge, 1.0)

func _curve(point: Vector2, center: float, width: float, radius: float, segments: int) -> PackedVector2Array:
	var arc := PackedVector2Array()
	for i in range(segments + 1):
		arc.append(point + Vector2.from_angle(center + lerpf(-width, width, float(i) / segments)) * radius)
	return arc

func _paint_effect(effect: Dictionary) -> void:
	var fade: float = effect.life / effect.total
	var point: Vector2 = effect.point
	var face: Vector2 = effect.face
	var radius: float = effect.radius
	match effect.kind:
		"slash", "wide":
			var spread := 1.53 if effect.kind == "slash" else 3.04
			var angle := face.angle() + (1.0 - fade) * 0.46
			var outer := _curve(point, angle, spread, radius, 25)
			var inner := _curve(point, angle, spread, radius * 0.66, 25)
			for i in range(outer.size() - 1):
				var tint := Color(BLADE, fade * (0.34 + 0.29 * sin(float(i) / 24.0 * PI)))
				_poly([outer[i], outer[i + 1], inner[i + 1], inner[i]], tint)
			draw_polyline(outer, Color(Color("#eafde9"), fade), 1.8)
			draw_polyline(_curve(point, angle + 0.06, spread * 0.83, radius + 4.0, 18), Color(BLADE, fade * 0.68), 1)
		"dash":
			var across := face.orthogonal() * 5
			for i in range(3):
				var start := point + across * (i - 1) - Vector2(0, 6)
				_line(start, start + face * radius * (0.72 + i * 0.11), Color(BLADE, fade * 0.58), 2)
		"enemy_cut":
			draw_polyline(_curve(point, face.angle(), 1.25, radius, 25), Color(ORANGE, fade * 0.89), 2.0)
		"enemy_line":
			_mark_stripe(point, face, radius, 17.0 * fade, Color(ORANGE, fade * 0.58), Color(CREAM, fade))
		"enemy_ring":
			_mark_ring(point, radius - maxf(4.0, fade * 13.0), radius, Color(ORANGE, fade * 0.68), Color(CREAM, fade))
		"ember":
			_diamond(point, radius * (1.3 - fade), radius * 0.6 * (1.3 - fade), Color(ORANGE, fade * 0.38))
			draw_arc(point, radius * (1.0 - fade * 0.79), 0.0, TAU, 29, Color(ORANGE, fade), 2)

func _item(item: Dictionary) -> void:
	var point: Vector2 = item.point
	match item.kind:
		"bolt":
			_line(point - item.velocity.normalized() * 8.0, point, Color("#ee8d69"), 2)
			_r(point - Vector2(1, 1), Vector2(3, 3), CREAM)
		"blade":
			var face: Vector2 = item.velocity.normalized()
			draw_polyline(_curve(point - Vector2(0, 5), face.angle(), 1.4, 12, 15), BLADE, 3.0)
			draw_polyline(_curve(point - Vector2(0, 5), face.angle(), 1.1, 12, 15), CREAM, 1.0)
		"ember":
			_diamond(point, 9, 5, Color(ORANGE, 0.22))
			_diamond(point, 3, 2, ORANGE)
