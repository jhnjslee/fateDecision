extends Control

const FONT: Font = preload("res://shared/assets/Journal.ttf")
const LIBRARY := "res://library/Library.tscn"
const MAP := Rect2(40, 142, 1840, 800)
const EXIT := Rect2(1614, 47, 266, 66)
const ENTER := Rect2(664, 799, 592, 86)
const SWING := Rect2(1488, 962, 188, 85)
const DASH := Rect2(1694, 962, 186, 85)
const AGAIN := Rect2(568, 670, 364, 84)
const RETURN := Rect2(987, 670, 364, 84)
const BORDER := Color("#70596f")
const PANEL := Color("#241b32")
const WHITE := Color("#f5eadc")
const MUTED := Color("#c2afc4")
const JADE := Color("#acf1df")
const GOLD := Color("#f8b67a")
const ROOM_NAMES := ["재의 회랑", "유리 제단", "잿빛 종루"]
const ROOM_HINTS := ["파수꾼의 주황색 예고를 보고 회피하세요.", "주황색 직선은 사수의 발사 경로입니다.", "종지기의 공격이 끝나면 갑주가 열립니다."]
const GROUP_DELAY := [12.2, 12.8, 0.0]
const BOONS := [
	{"name": "월광 인장", "symbol": "월", "line1": "베기의 사거리가 넓어집니다.", "line2": "세 번째 베기는 원형으로 휩니다."},
	{"name": "잔불 인장", "symbol": "불", "line1": "회피가 잔불을 남깁니다.", "line2": "잔불이 잠시 뒤 폭발합니다."},
	{"name": "메아리 인장", "symbol": "울", "line1": "세 번째 베기가 검기를 보냅니다.", "line2": "검기는 먼 적까지 관통합니다."},
]
const FOES := [
	{"hp": 45.0, "speed": 36.0, "damage": 11, "color": Color("#bd7163")},
	{"hp": 37.0, "speed": 29.0, "damage": 11, "color": Color("#c18ab6")},
	{"hp": 82.0, "speed": 25.0, "damage": 17, "color": Color("#e5aa67")},
	{"hp": 690.0, "speed": 37.0, "damage": 20, "color": Color("#ffba72")},
]
const GROUPS := [
	[[0, 0], [0, 0, 1], [0, 1, 0], [2, 0, 0], [0, 2, 1], [0, 1], [0, 1, 2]],
	[[2, 1], [1, 0, 2], [2, 2, 1], [0, 0, 1, 2], [2, 1, 1, 0], [1, 2, 0], [2, 1, 2]],
	[[3]],
]
const GATES := [
	Vector2(105, 96), Vector2(344, 108), Vector2(243, 75),
	Vector2(336, 152), Vector2(113, 152), Vector2(234, 157),
]
const BOUNDS := [
	Vector2(48, 110), Vector2(112, 69), Vector2(342, 69), Vector2(405, 106),
	Vector2(405, 126), Vector2(337, 174), Vector2(120, 174), Vector2(48, 136),
]
enum Phase { READY, COMBAT, BOON, WIN, LOSE }

@onready var arena: Node2D = $Map/Pixels/Arena
var phase: Phase = Phase.READY
var room: int = 0
var hero: Vector2 = Vector2(211, 125)
var facing: Vector2 = Vector2.RIGHT
var hp: int = 100
var boons: Array[int] = []
var enemies: Array[Dictionary] = []
var incoming: Array[Dictionary] = []
var particles: Array[Dictionary] = []
var objects: Array[Dictionary] = []
var effects: Array[Dictionary] = []
var age: float = 0.0
var room_time: float = 0.0
var group: int = 0
var formation_order: Array = []
var kills: int = 0
var evasions: int = 0
var charged: int = 0
var dash_time: float = 0.0
var dash_cd: float = 0.0
var invincible: float = 0.0
var hurt: float = 0.0
var walking: bool = false
var windup: float = 0.0
var combo: int = 0
var combo_time: float = 0.0
var attack_cd: float = 0.0
var last_strike: Vector2 = Vector2.RIGHT
var _hit_stop: float = 0.0
var _dash_vector: Vector2 = Vector2.RIGHT
var _attack_vector: Vector2 = Vector2.RIGHT
var _stick_start: Vector2 = Vector2.ZERO
var _stick: Vector2 = Vector2.ZERO
var _stick_id: int = -2
var _strike_id: int = -2
var _dash_id: int = -2
var _audio: AudioStreamPlayer
var _audio_sounds: Dictionary = {}
var _bounds := PackedVector2Array(BOUNDS)

func _ready() -> void:
	_audio = AudioStreamPlayer.new()
	_audio.volume_db = -16.5
	_audio.max_polyphony = 7
	add_child(_audio)
	_audio_sounds = {
		"slash": _chop(790, 119, 0.13, 0.32),
		"hit": _chop(159, 67, 0.13, 0.27),
		"heavy": _chop(139, 33, 0.27, 0.39),
		"dash": _chop(335, 123, 0.17, 0.51),
		"hurt": _chop(233, 46, 0.26, 0.39),
		"bell": _chop(462, 458, 0.62, 0.07),
	}
	reset_run()

func reset_run() -> void:
	# Keep each lesson and finale in place. Rearrange the middle encounters per run.
	formation_order = GROUPS.duplicate(true)
	for floor_id in [0, 1]:
		var middle: Array = formation_order[floor_id].slice(1, -1)
		middle.shuffle()
		for i in middle.size():
			formation_order[floor_id][i + 1] = middle[i]
	room = 0
	hp = 100
	kills = 0
	evasions = 0
	charged = 0
	boons.clear()
	_clear_room()
	phase = Phase.READY

func _clear_room() -> void:
	hero = Vector2(211, 125)
	facing = Vector2.RIGHT
	enemies.clear()
	incoming.clear()
	objects.clear()
	effects.clear()
	particles.clear()
	room_time = 0.0
	group = 0
	dash_time = 0.0
	dash_cd = 0.0
	invincible = 0.0
	hurt = 0.0
	walking = false
	windup = 0.0
	combo = 0
	combo_time = 0.0
	attack_cd = 0.0
	_hit_stop = 0.0
	_stick = Vector2.ZERO
	_stick_id = -2
	_strike_id = -2
	_dash_id = -2
	arena.refresh()

func enter_room() -> void:
	_clear_room()
	phase = Phase.COMBAT
	_play("bell")

func choose(index: int) -> bool:
	if phase != Phase.BOON or index < 0 or index >= BOONS.size() or index in boons:
		return false
	boons.append(index)
	room += 1
	hp = mini(100, hp + 34)
	enter_room()
	return true

func _process(delta: float) -> void:
	age += delta
	_hit_stop = maxf(0.0, _hit_stop - delta)
	var keys := Vector2(
		float(_key(KEY_D) or _key(KEY_RIGHT)) - float(_key(KEY_A) or _key(KEY_LEFT)),
		float(_key(KEY_S) or _key(KEY_DOWN)) - float(_key(KEY_W) or _key(KEY_UP))
	)
	var move := keys.normalized() if keys != Vector2.ZERO else _stick
	if _hit_stop <= 0.0:
		advance(delta, move, _key(KEY_J) or _strike_id != -2, _key(KEY_K) or _key(KEY_SPACE) or _dash_id != -2)
	queue_redraw()
	arena.queue_redraw()

func _key(key: Key) -> bool:
	return Input.is_physical_key_pressed(key)

func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_ESCAPE:
			get_tree().change_scene_to_file(LIBRARY)
		KEY_R:
			if phase >= Phase.WIN:
				reset_run()
		KEY_J, KEY_ENTER, KEY_SPACE:
			if phase == Phase.READY:
				enter_room()
		KEY_1, KEY_2, KEY_3:
			choose(event.physical_keycode - KEY_1)
		_:
			return
	get_viewport().set_input_as_handled()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_pointer(event.index, event.position, event.pressed)
		accept_event()
	elif event is InputEventScreenDrag:
		_drag(event.index, event.position)
		accept_event()
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT:
		_pointer(-1, event.position, event.pressed)
		accept_event()
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		_drag(-1, event.position)

func _pointer(id: int, point: Vector2, active: bool) -> void:
	if not active:
		if _strike_id == id:
			_strike_id = -2
		if _dash_id == id:
			_dash_id = -2
		if _stick_id == id:
			_stick_id = -2
			_stick = Vector2.ZERO
		return
	if EXIT.has_point(point):
		get_tree().change_scene_to_file.call_deferred(LIBRARY)
		return
	match phase:
		Phase.READY:
			if ENTER.has_point(point):
				enter_room()
		Phase.COMBAT:
			if SWING.grow(8).has_point(point):
				_strike_id = id
				if attack_cd <= 0.0:
					_prepare_strike()
			elif DASH.grow(8).has_point(point):
				_dash_id = id
				if dash_cd <= 0.0:
					_begin_dash(_stick)
			elif point.x < 970.0 and point.y >= MAP.position.y and _stick_id == -2:
				_stick_id = id
				_stick_start = point
				_stick = Vector2.ZERO
		Phase.BOON:
			for i in range(BOONS.size()):
				if _boon_rect(i).has_point(point):
					choose(i)
					return
		Phase.WIN, Phase.LOSE:
			if AGAIN.has_point(point):
				reset_run()
			elif RETURN.has_point(point):
				get_tree().change_scene_to_file.call_deferred(LIBRARY)

func _drag(id: int, point: Vector2) -> void:
	if _stick_id == id:
		_stick = ((point - _stick_start) / 72.0).limit_length()

func advance(delta: float, move: Vector2, strike: bool, dash: bool) -> void:
	_tick_effects(delta)
	if phase != Phase.COMBAT:
		return
	room_time += delta
	hurt = maxf(0.0, hurt - delta)
	invincible = maxf(0.0, invincible - delta)
	dash_cd = maxf(0.0, dash_cd - delta)
	attack_cd = maxf(0.0, attack_cd - delta)
	combo_time = maxf(0.0, combo_time - delta)
	if group < GROUPS[room].size() and room_time >= group * GROUP_DELAY[room]:
		_call_group()
	_tick_arrivals(delta)
	if dash and dash_cd <= 0.0:
		_begin_dash(move)
	if strike and attack_cd <= 0.0 and dash_time <= 0.0:
		_prepare_strike()
	walking = move.length_squared() > 0.01 and dash_time <= 0.0
	if dash_time > 0.0:
		hero = keep_inside(hero + _dash_vector * delta * 191.0)
		dash_time = maxf(0.0, dash_time - delta)
	elif walking:
		facing = move.normalized()
		var speed := 60.0 if windup <= 0.0 else 39.0
		hero = keep_inside(hero + move.limit_length() * delta * speed)
	if windup > 0.0:
		windup -= delta
		if windup <= 0.0:
			_strike()
	for enemy in enemies:
		if enemy.hp > 0.0:
			_tick_enemy(enemy, delta)
	_tick_objects(delta)
	for i in range(enemies.size() - 1, -1, -1):
		if enemies[i].hp <= 0.0:
			_burst(enemies[i].point, FOES[enemies[i].kind].color, 12, 0.62)
			kills += 1
			enemies.remove_at(i)
	if hp <= 0:
		phase = Phase.LOSE
	elif group == GROUPS[room].size() and enemies.is_empty() and incoming.is_empty():
		objects.clear()
		phase = Phase.WIN if room == ROOM_NAMES.size() - 1 else Phase.BOON
		_play("bell")

func keep_inside(point: Vector2) -> Vector2:
	if Geometry2D.is_point_in_polygon(point, _bounds):
		return point
	var best := _bounds[0]
	for i in range(BOUNDS.size()):
		var edge := Geometry2D.get_closest_point_to_segment(point, _bounds[i], _bounds[(i + 1) % _bounds.size()])
		if edge.distance_squared_to(point) < best.distance_squared_to(point):
			best = edge
	return best.lerp(Vector2(229, 117), 0.011)

func _call_group() -> void:
	var formation: Array = formation_order[room][group]
	for i in range(formation.size()):
		var kind: int = formation[i]
		var point: Vector2 = Vector2(279, 91) if kind == 3 else GATES[(group * 3 + i * 2 + room) % GATES.size()]
		incoming.append({"kind": kind, "point": point, "time": 0.75 + i * 0.23})
	group += 1

func _tick_arrivals(delta: float) -> void:
	for i in range(incoming.size() - 1, -1, -1):
		var arrival := incoming[i]
		arrival.time -= delta
		if arrival.time <= 0.0:
			var kind: int = arrival.kind
			enemies.append({
				"kind": kind, "point": arrival.point, "face": Vector2.LEFT, "hp": FOES[kind].hp,
				"windup": 0.0, "windup_total": 0.0, "rest": 0.25, "flash": 0.0, "mode": 0, "hits": 0,
			})
			_burst(arrival.point, Color("#d898a2"), 11, 0.54)
			incoming.remove_at(i)

func _tick_enemy(enemy: Dictionary, delta: float) -> void:
	enemy.flash = maxf(0.0, enemy.flash - delta)
	if enemy.windup > 0.0:
		enemy.windup -= delta
		if enemy.windup <= 0.0:
			_resolve_enemy_strike(enemy)
		return
	enemy.rest = maxf(0.0, enemy.rest - delta)
	var point: Vector2 = enemy.point
	var gap := point.distance_to(hero)
	var direction := point.direction_to(hero)
	enemy.face = direction
	for other in enemies:
		if other != enemy and point.distance_squared_to(other.point) < 100.0:
			direction += other.point.direction_to(point) * 0.48
	var kind: int = enemy.kind
	var reach: float = [20.0, 79.0, 27.0, 40.0][kind]
	var retreat := kind == 1 and gap < 32.0
	if enemy.rest <= 0.0 and gap < reach and not retreat:
		var duration: float = [0.60, 0.73, 0.80, 0.9][kind]
		enemy.mode = enemy.hits % 3 if kind == 3 else 0
		enemy.windup = duration
		enemy.windup_total = duration
	elif gap >= reach - 4 or retreat:
		enemy.point = keep_inside(point + direction.normalized() * FOES[kind].speed * delta * (-0.82 if retreat else 1.0))

func _resolve_enemy_strike(enemy: Dictionary) -> void:
	var kind: int = enemy.kind
	var point: Vector2 = enemy.point
	var direction: Vector2 = enemy.face
	enemy.hits += 1
	enemy.rest = [1.12, 1.45, 1.3, 1.52][kind]
	if kind == 1:
		objects.append({"kind": "bolt", "point": point, "velocity": direction * 138.0, "life": 0.79, "target": 0})
		_burst(point, GOLD, 4, 0.32)
		return
	var direction_ok := direction.dot(point.direction_to(hero)) > 0.28
	var distance := point.distance_to(hero)
	var hit := false
	if kind == 3 and enemy.mode == 1:
		var end := point + direction * 102.0
		var nearest := Geometry2D.get_closest_point_to_segment(hero, point, end)
		hit = hero.distance_to(nearest) <= 17.0
		_add_effect("enemy_line", point, direction, 0.28, 102.0)
		enemy.point = keep_inside(point + direction * 41.0)
	elif kind == 3 and enemy.mode == 2:
		hit = distance <= 48.0 and distance >= 15.0
		_add_effect("enemy_ring", point, direction, 0.35, 48.0)
	else:
		var reach := [24.0, 0.0, 31.0, 46.0]
		hit = distance <= reach[kind] and direction_ok
		_add_effect("enemy_cut", point, direction, 0.26, reach[kind])
	if hit:
		_hurt(int(FOES[kind].damage))
	_burst(point + direction * 10.0, GOLD, 6, 0.38)
	if kind == 3:
		_play("heavy")

func _prepare_strike() -> void:
	if phase != Phase.COMBAT:
		return
	combo = (combo + 1) % 3 if combo_time > 0.0 else 1
	combo_time = 0.79
	windup = 0.073 if combo != 0 else 0.116
	attack_cd = 0.31 if combo != 0 else 0.43
	_attack_vector = facing
	var closest := 58.0
	for enemy in enemies:
		var point: Vector2 = enemy.point
		var distance := hero.distance_to(point)
		if distance < closest and distance > 0.01 and enemy.hp > 0.0:
			_attack_vector = hero.direction_to(point)
			closest = distance
	facing = _attack_vector

func _strike() -> void:
	var wide := 0 in boons
	var finisher := combo == 0
	var damage := 29.0 if finisher else (18.0 if combo == 1 else 22.0)
	var reach := (37.0 if finisher else 32.0) + (9.0 if wide else 0.0)
	var spread := -1.01 if wide and finisher else (0.07 if wide else 0.28)
	var struck := false
	last_strike = _attack_vector
	facing = _attack_vector
	_add_effect("wide" if wide and finisher else "slash", hero - Vector2(0, 4), _attack_vector, 0.23, reach)
	for enemy in enemies:
		var point: Vector2 = enemy.point
		var thickness := 6.0 if enemy.kind == 3 else 0.0
		var distance := hero.distance_to(point)
		if distance > reach + thickness or (distance > 6.0 and _attack_vector.dot(hero.direction_to(point)) < spread):
			continue
		struck = true
		_damage(enemy, damage)
		if enemy.kind != 3:
			enemy.point = keep_inside(point + hero.direction_to(point) * (6.0 if finisher else 2.3))
	if finisher and 2 in boons:
		objects.append({"kind": "blade", "point": hero, "velocity": _attack_vector * 150, "life": 0.48, "target": []})
		charged += 1
	if struck:
		_hit_stop = 0.038 if finisher else 0.022
		_play("heavy" if finisher else "hit")
	else:
		_play("slash")

func _damage(enemy: Dictionary, amount: float) -> void:
	if enemy.hp <= 0.0:
		return
	var guarded: bool = enemy.kind == 3 and enemy.rest <= 0.23
	enemy.hp -= amount * (0.37 if guarded else 1.0)
	enemy.flash = 0.16
	_burst(enemy.point - Vector2(0, 5), GOLD if guarded else JADE, 5, 0.34)

func _begin_dash(move: Vector2) -> void:
	if phase != Phase.COMBAT:
		return
	_dash_vector = move.normalized() if move.length_squared() > 0.015 else facing
	dash_cd = 1.3
	dash_time = 0.19
	invincible = 0.34
	_add_effect("dash", hero, _dash_vector, 0.32, 35)
	if 1 in boons:
		objects.append({"kind": "ember", "point": hero, "velocity": Vector2.ZERO, "life": 0.48, "target": 0})
		charged += 1
	_play("dash")

func _hurt(value: int) -> void:
	if invincible > 0.0:
		if dash_cd > 1.3 - 0.34:
			evasions += 1
		return
	hp = maxi(0, hp - value)
	invincible = 0.58
	hurt = 0.35
	_hit_stop = 0.056
	_burst(hero, Color("#f38277"), 13, 0.62)
	_play("hurt")

func _tick_objects(delta: float) -> void:
	for i in range(objects.size() - 1, -1, -1):
		var item := objects[i]
		item.life -= delta
		item.point += item.velocity * delta
		match item.kind:
			"bolt":
				if hero.distance_squared_to(item.point) <= 64.0:
					_hurt(11)
					item.life = 0.0
			"blade":
				for enemy in enemies:
					if enemy not in item.target and enemy.point.distance_squared_to(item.point) <= 240.0:
						_damage(enemy, 18.0)
						item.target.append(enemy)
			"ember":
				if item.life <= 0.0:
					_add_effect("ember", item.point, Vector2.RIGHT, 0.45, 29.0)
					for enemy in enemies:
						if enemy.point.distance_squared_to(item.point) <= 841.0:
							_damage(enemy, 24.0)
					_burst(item.point, GOLD, 11, 0.44)
					_play("heavy")
		if item.life <= 0.0:
			objects.remove_at(i)

func _add_effect(kind: String, point: Vector2, direction: Vector2, life: float, radius: float) -> void:
	effects.append({"kind": kind, "point": point, "face": direction, "life": life, "total": life, "radius": radius})

func _burst(point: Vector2, color: Color, count: int, life: float) -> void:
	for i in range(count):
		var direction := Vector2.from_angle(float(i) / count * TAU + age)
		particles.append({"point": point, "velocity": direction * (11.0 + i * 1.4), "color": color, "life": life, "total": life})

func _tick_effects(delta: float) -> void:
	for i in range(effects.size() - 1, -1, -1):
		effects[i].life -= delta
		if effects[i].life <= 0.0:
			effects.remove_at(i)
	for i in range(particles.size() - 1, -1, -1):
		particles[i].life -= delta
		particles[i].point += particles[i].velocity * delta
		if particles[i].life <= 0.0:
			particles.remove_at(i)

func _chop(begin: float, end: float, duration: float, noise: float) -> AudioStreamWAV:
	const RATE := 22050
	var samples := int(RATE * duration)
	var pcm := PackedByteArray()
	pcm.resize(samples * 2)
	var xyz := RandomNumberGenerator.new()
	xyz.seed = 2095
	var angle := 0.0
	for i in range(samples):
		var t := float(i) / samples
		angle += TAU * lerpf(begin, end, t) / RATE
		var tone := sin(angle) * 0.82 + sin(angle * 2.12) * 0.18
		var sample := lerpf(tone, xyz.randf_range(-1.0, 1.0), noise) * pow(1.0 - t, 1.6) * minf(1.0, 90.0 * t)
		pcm.encode_s16(i * 2, int(sample * 24999))
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = RATE
	sound.data = pcm
	return sound

func _play(key: String) -> void:
	_audio.stream = _audio_sounds[key]
	_audio.play()

func _label(value: String, at: Vector2, font_size: int, color: Color = WHITE, width: float = -1, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(FONT, at, value, align, width, font_size, color)

func _center(value: String, x: float, y: float, width: float, font_size: int, color: Color = WHITE) -> void:
	_label(value, Vector2(x, y), font_size, color, width, HORIZONTAL_ALIGNMENT_CENTER)

func _panel(rect: Rect2, color: Color = PANEL, edge: Color = BORDER) -> void:
	draw_rect(rect, color)
	draw_rect(rect, edge, false, 2.0)

func _button(rect: Rect2, label: String, color: Color, ink: Color = WHITE) -> void:
	var fill := color.lightened(0.12) if rect.has_point(get_local_mouse_position()) else color
	_panel(rect, fill, color.lightened(0.28))
	_center(label, rect.position.x, rect.get_center().y + 13.0, rect.size.x, 36, ink)

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1920, 7), Color("#685877"))
	draw_rect(Rect2(40, 33, 6, 84), GOLD)
	_label("픽셀 아틀리에  /  액션 로그라이트", Vector2(62, 54), 24, MUTED)
	_label("월식의 검", Vector2(61, 113), 60)
	_panel(Rect2(734, 41, 352, 82))
	_label("생명력", Vector2(750, 75), 29, MUTED)
	_label("%d / 100" % hp, Vector2(918, 75), 29, GOLD)
	draw_rect(Rect2(750, 91, 318, 12), Color("#47384d"))
	draw_rect(Rect2(750, 91, 318 * float(hp) / 100.0, 12), JADE if hp >= 34 else Color("#f38170"))
	_panel(Rect2(1109, 41, 401, 82))
	_label("0%d / 03" % (room + 1), Vector2(1124, 91), 34, GOLD)
	_label(ROOM_NAMES[room], Vector2(1253, 92), 43)
	_button(EXIT, "라이브러리로", Color("#382b46"))
	draw_rect(MAP.grow(2), BORDER, false, 4.0)
	_draw_footer()
	match phase:
		Phase.READY:
			_draw_intro()
		Phase.BOON:
			_draw_boons()
		Phase.WIN, Phase.LOSE:
			_draw_result()
	if phase == Phase.COMBAT:
		if room < 2:
			_draw_encounter_status()
		else:
			for enemy in enemies:
				if enemy.kind == 3:
					_draw_boss_bar(enemy.hp)
					break
		if _stick_id != -2:
			draw_circle(_stick_start, 57.0, Color(0.26, 0.19, 0.35, 0.54))
			draw_arc(_stick_start, 57.0, 0.0, TAU, 45, MUTED, 3.0, true)
			draw_circle(_stick_start + _stick * 52.0, 23.0, Color(JADE, 0.7))

func _draw_footer() -> void:
	_panel(Rect2(40, 962, 1428, 85))
	_label("이동  WASD  /  화면 왼쪽 끌기", Vector2(64, 1015), 33, JADE)
	var tip: String = ROOM_HINTS[room]
	if phase == Phase.COMBAT and not boons.is_empty():
		for boon in boons:
			tip += "   ·   " + BOONS[boon].name
	_label(tip, Vector2(565, 1015), 28, MUTED, 882)
	_button(SWING, "베기 J", Color("#265758"), WHITE)
	_button(DASH, "회피 K", Color("#58405a"), WHITE)
	if dash_cd > 0.0:
		draw_rect(Rect2(1694, 1039, 186 * (1.0 - dash_cd / 1.3), 8), JADE)

func _draw_intro() -> void:
	draw_rect(Rect2(40, 726, 1840, 215), Color(0.075, 0.043, 0.104, 0.78))
	_center("월식이 끝나기 전에 종을 울리세요.", 40, 774, 1840, 44)
	_button(ENTER, "종루에 오르기", GOLD, Color("#221a29"))
	_center("방향키 또는 왼쪽 끌기   ·   J 베기   ·   K / 스페이스 회피", 40, 922, 1840, 30, MUTED)

func _boon_rect(index: int) -> Rect2:
	return Rect2(278 + 460 * index, 482, 444, 279)

func _draw_boons() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.04, 0.12, 0.78))
	_center("종의 인장을 고르세요", 200, 376, 1520, 61)
	_center("다음 구역으로 이동하며 생명력 34를 회복합니다.", 200, 434, 1520, 34, MUTED)
	for i in range(BOONS.size()):
		var boon: Dictionary = BOONS[i]
		var rect := _boon_rect(i)
		var taken := i in boons
		var brighten := rect.has_point(get_local_mouse_position()) and not taken
		_panel(rect, Color("#3c334c") if brighten else PANEL, BORDER if taken else GOLD)
		var color := MUTED if taken else (GOLD if i == 1 else JADE)
		_center(boon.symbol, rect.position.x, 573, rect.size.x, 61, color)
		_center("%d   %s" % [i + 1, boon.name], rect.position.x, 622, rect.size.x, 38, color)
		_center("이미 선택한 인장" if taken else boon.line1, rect.position.x, 678, rect.size.x, 30, MUTED)
		if not taken:
			_center(boon.line2, rect.position.x, 722, rect.size.x, 30, MUTED)

func _draw_encounter_status() -> void:
	var status := "대열 %d / %d" % [group, GROUPS[room].size()]
	if enemies.is_empty() and incoming.is_empty() and group < GROUPS[room].size():
		status += "  ·  다음 대열 %d초" % maxi(1, ceili(group * GROUP_DELAY[room] - room_time))
	var width := FONT.get_string_size(status, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x + 36.0
	_panel(Rect2(63, 164, width, 54), Color(0.12, 0.08, 0.16, 0.91))
	_label(status, Vector2(81, 201), 28, GOLD)

func _draw_boss_bar(current: float) -> void:
	var ratio := clampf(current / float(FOES[3].hp), 0.0, 1.0)
	_panel(Rect2(63, 164, 494, 76), Color(0.12, 0.08, 0.16, 0.92), GOLD)
	_label("종지기", Vector2(83, 207), 33, GOLD)
	draw_rect(Rect2(83, 219, 454, 9), Color("#593752"))
	draw_rect(Rect2(83, 219, 454 * ratio, 9), Color("#e09264"))

func _draw_result() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.045, 0.12, 0.84))
	_panel(Rect2(484, 272, 952, 535), PANEL, GOLD)
	draw_rect(Rect2(484, 272, 952, 6), GOLD)
	var victory := phase == Phase.WIN
	_center("종루를 되찾았습니다" if victory else "검이 재 속에 잠겼습니다", 484, 432, 952, 60, GOLD if victory else WHITE)
	_center("종소리가 계곡의 재를 걷었습니다." if victory else "주황색 예고 밖으로 회피한 뒤 다시 베어 보세요.", 484, 519, 952, 34, MUTED)
	_center("격파 %d    ·    회피 %d    ·    인장 발동 %d" % [kills, evasions, charged], 484, 589, 952, 38, WHITE)
	_button(AGAIN, "다시 시작", GOLD, Color("#221a29"))
	_button(RETURN, "라이브러리로", Color("#382b46"))
