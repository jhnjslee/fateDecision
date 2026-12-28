extends Control

const SILK: Font = preload("res://shared/assets/Journal.ttf")
const LIBRARY := "res://library/Library.tscn"
const MAP_ORIGIN := Vector2(40, 146)
const MAP_SCALE := 4.0
const PAD_REACH := 10.0
const PATH := [
	Vector2(0, 123), Vector2(29, 123), Vector2(56, 101), Vector2(112, 101),
	Vector2(140, 128), Vector2(171, 128), Vector2(171, 100), Vector2(201, 75),
	Vector2(232, 96), Vector2(295, 96),
]
const PADS := [
	Vector2(55, 120), Vector2(90, 83), Vector2(110, 122), Vector2(150, 146),
	Vector2(162, 85), Vector2(196, 118), Vector2(222, 117), Vector2(253, 78), Vector2(262, 117),
]
const TOWERS := [
	{"name": "연사포", "cost": 52, "range": 44.0, "interval": 0.62, "description": "빠른 단일 공격", "color": Color("#ffa669")},
	{"name": "냉각기", "cost": 42, "range": 35.0, "interval": 0.68, "description": "주변의 적을 감속", "color": Color("#81d9ef")},
	{"name": "곡사포", "cost": 64, "range": 63.0, "interval": 1.68, "description": "얼어붙은 적에 추가 피해", "color": Color("#f3cf83")},
]
const ENEMIES := [
	{"hp": 24.0, "speed": 18.0, "reward": 3, "leak": 1},
	{"hp": 15.0, "speed": 22.0, "reward": 2, "leak": 1},
	{"hp": 98.0, "speed": 13.0, "reward": 6, "leak": 2},
	{"hp": 186.0, "speed": 11.5, "reward": 14, "leak": 4},
]
const WAVES := [
	[0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
	[2, 1, 1, 1, 2, 1, 1, 1, 2, 1, 1, 1, 2, 1, 1, 1],
	[3, 1, 1, 2, 2, 1, 0, 1, 2, 1, 1, 2, 3, 1, 1, 2, 2, 1, 1],
]
const WAVE_NAME := ["능선의 정찰기", "장갑 대열", "신호 차단대"]
const WAVE_HINT := [
	["정찰기 12기 · 단일 공격으로 길목을 방어하세요.", "길목을 두 번 지나는 발판을 살펴보세요."],
	["장갑 4기 · 장갑은 연사포 피해를 절반으로 줄입니다.", "냉각기 옆에 곡사포를 배치하세요."],
	["차단기 2기 · 한 기가 통과하면 내구도 4를 잃습니다.", "냉각기에 걸린 적에게 곡사포 피해가 더 큽니다."],
]
const INK := Color("#0a1424")
const PANEL := Color("#131f32")
const SURFACE := Color("#1b3044")
const LINE := Color("#354e61")
const CREAM := Color("#ecf4f6")
const MUTED := Color("#a3b9c9")
const AMBER := Color("#f5be78")
const CYAN := Color("#a1e3ef")
const SEND := Rect2(1434, 836, 424, 84)
const EXIT := Rect2(1596, 52, 284, 66)
const RETRY := Rect2(584, 659, 348, 78)
const RESULT_EXIT := Rect2(988, 659, 348, 78)
enum Phase { PLAN, ASSAULT, WON, LOST }

@onready var battlefield: Node2D = $Map/Pixels/Battlefield
var phase: Phase = Phase.PLAN
var wave: int = 0
var credits: int = 135
var hull: int = 10
var selected: int = 0
var hover_pad: int = -1
var age: float = 0.0
var emit_time: float = 0.0
var spawn_index: int = 0
var destroyed: int = 0
var combo_hits: int = 0
var feedback: String = ""
var feedback_time: float = 0.0
var hit_flash: float = 0.0
var towers: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
var shells: Array[Dictionary] = []
var effects: Array[Dictionary] = []
var _segments: Array[float] = []
var _length: float = 0.0
var _audio: AudioStreamPlayer
var _sounds: Dictionary = {}
var _soft_sound_time: float = 0.0

func _ready() -> void:
	for i in range(1, PATH.size()):
		var span: float = PATH[i - 1].distance_to(PATH[i])
		_segments.append(span)
		_length += span
	_audio = AudioStreamPlayer.new()
	_audio.max_polyphony = 6
	_audio.volume_db = -17
	add_child(_audio)
	_sounds = {
		"place": _make_sound(300.0, 660.0, 0.17, 0.07),
		"wave": _make_sound(214.0, 392.0, 0.29, 0.06),
		"shot": _make_sound(760.0, 170.0, 0.08, 0.36),
		"frost": _make_sound(1120.0, 230.0, 0.19, 0.31),
		"blast": _make_sound(137.0, 34.0, 0.26, 0.40),
		"hit": _make_sound(298.0, 58.0, 0.32, 0.28),
	}
	restart()

func restart() -> void:
	phase = Phase.PLAN
	wave = 0
	credits = 135
	hull = 10
	selected = 0
	emit_time = 0.0
	spawn_index = 0
	destroyed = 0
	combo_hits = 0
	feedback = ""
	feedback_time = 0.0
	hit_flash = 0.0
	hover_pad = -1
	towers.clear()
	enemies.clear()
	shells.clear()
	effects.clear()
	for _pad in PADS:
		towers.append({"type": -1, "ready": 0.0, "recoil": 0.0, "aim": -PI / 2.0})

func _process(delta: float) -> void:
	age += delta
	feedback_time = maxf(0.0, feedback_time - delta)
	hit_flash = maxf(0.0, hit_flash - delta)
	_soft_sound_time = maxf(0.0, _soft_sound_time - delta)
	hover_pad = _pad_at(get_local_mouse_position())
	advance(delta)
	queue_redraw()
	battlefield.queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_click(event.position)
		accept_event()

func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_ESCAPE:
			get_tree().change_scene_to_file(LIBRARY)
		KEY_1, KEY_2, KEY_3:
			if phase == Phase.PLAN or phase == Phase.ASSAULT:
				selected = event.physical_keycode - KEY_1
		KEY_SPACE:
			start_wave()
		KEY_R:
			if phase == Phase.WON or phase == Phase.LOST:
				restart()
		_:
			return
	get_viewport().set_input_as_handled()

func _click(point: Vector2) -> void:
	if phase == Phase.WON or phase == Phase.LOST:
		if RETRY.has_point(point):
			restart()
		elif RESULT_EXIT.has_point(point) or EXIT.has_point(point):
			get_tree().change_scene_to_file(LIBRARY)
		return
	if EXIT.has_point(point):
		get_tree().change_scene_to_file(LIBRARY)
		return
	if SEND.has_point(point):
		start_wave()
		return
	for i in range(TOWERS.size()):
		if _card_rect(i).has_point(point):
			selected = i
			return
	var pad := _pad_at(point)
	if pad >= 0:
		activate_pad(pad)

func _pad_at(point: Vector2) -> int:
	var local := (point - MAP_ORIGIN) / MAP_SCALE
	for i in range(PADS.size()):
		if local.distance_to(PADS[i]) <= PAD_REACH:
			return i
	return -1

func activate_pad(pad: int) -> bool:
	if pad < 0 or pad >= PADS.size() or phase >= Phase.WON:
		return false
	var previous: int = towers[pad].type
	if previous >= 0 and (phase == Phase.ASSAULT or previous == selected):
		if phase == Phase.ASSAULT:
			_note("웨이브 사이에 설치한 설비를 교체할 수 있습니다.")
			return false
		credits += TOWERS[previous].cost
		towers[pad].type = -1
		_note("설비를 회수했습니다. 자재 %d 반환" % TOWERS[previous].cost)
		return true
	var refund: int = TOWERS[previous].cost if previous >= 0 else 0
	var cost: int = TOWERS[selected].cost
	if credits + refund < cost:
		_note("자재가 부족합니다. %d 필요" % (cost - credits - refund))
		return false
	credits += refund - cost
	towers[pad] = {"type": selected, "ready": 0.0, "recoil": 0.0, "aim": -PI / 2.0}
	_fx("place", PADS[pad], PADS[pad], 0.58)
	_play("place")
	_note("%s 설치 · 자재 %d" % [TOWERS[selected].name, credits])
	return true

func start_wave() -> void:
	if phase != Phase.PLAN:
		return
	phase = Phase.ASSAULT
	spawn_index = 0
	emit_time = 1.0
	_note("%d차 웨이브 · %s" % [wave + 1, WAVE_NAME[wave]])
	_play("wave")

func point_at(distance: float) -> Vector2:
	var remaining := maxf(0.0, distance)
	for i in range(_segments.size()):
		if remaining <= _segments[i]:
			return PATH[i].lerp(PATH[i + 1], remaining / _segments[i])
		remaining -= _segments[i]
	return PATH.back()

func advance(delta: float) -> void:
	for i in range(effects.size() - 1, -1, -1):
		effects[i].life -= delta
		if effects[i].life <= 0.0:
			effects.remove_at(i)
	for tower in towers:
		tower.recoil = maxf(0.0, tower.recoil - delta)
	if phase != Phase.ASSAULT:
		return
	emit_time -= delta
	if spawn_index < WAVES[wave].size() and emit_time <= 0.0:
		_spawn(WAVES[wave][spawn_index])
		spawn_index += 1
		emit_time += _arrival_interval()
	for i in range(enemies.size() - 1, -1, -1):
		var enemy := enemies[i]
		enemy.ice = maxf(0.0, enemy.ice - delta)
		enemy.flash = maxf(0.0, enemy.flash - delta)
		enemy.distance += ENEMIES[enemy.type].speed * delta * (0.48 if enemy.ice > 0.0 else 1.0)
		enemy.point = point_at(enemy.distance)
		if enemy.distance >= _length:
			hull = maxi(0, hull - ENEMIES[enemy.type].leak)
			enemies.remove_at(i)
			hit_flash = 0.48
			_fx("leak", PATH.back(), PATH.back(), 0.62)
			_play("hit")
			if hull == 0:
				phase = Phase.LOST
				return
	for i in range(shells.size() - 1, -1, -1):
		var shell := shells[i]
		shell.life -= delta
		if shell.life <= 0.0:
			_detonate(shell.target)
			shells.remove_at(i)
	for i in range(towers.size()):
		_aim_and_fire(i, delta)
	for i in range(enemies.size() - 1, -1, -1):
		if enemies[i].hp <= 0.0:
			credits += ENEMIES[enemies[i].type].reward
			destroyed += 1
			_fx("wreck", enemies[i].point, enemies[i].point, 0.46)
			enemies.remove_at(i)
	if spawn_index == WAVES[wave].size() and enemies.is_empty():
		shells.clear()
		if wave == WAVES.size() - 1:
			phase = Phase.WON
			_play("wave")
		else:
			wave += 1
			phase = Phase.PLAN
			credits += 58
			_note("전투 종료 · 보급 자재 58을 받았습니다.")
			_play("place")

func _spawn(kind: int) -> void:
	enemies.append({"type": kind, "hp": ENEMIES[kind].hp, "distance": 0.0, "point": PATH[0], "ice": 0.0, "flash": 0.0})

func _arrival_interval() -> float:
	if wave == 0:
		return 3.8
	if spawn_index % 4 == 0:
		return 12.4 if wave == 1 else 8.1
	return 0.64 if wave == 1 else 0.88

func _aim_and_fire(slot: int, delta: float) -> void:
	var tower := towers[slot]
	var kind: int = tower.type
	if kind < 0:
		return
	tower.ready = maxf(0.0, tower.ready - delta)
	var point: Vector2 = PADS[slot]
	var radius: float = TOWERS[kind].range
	var enemy := _target(point, radius)
	if enemy.is_empty():
		return
	tower.aim = point.angle_to_point(enemy.point)
	if tower.ready > 0.0:
		return
	tower.ready = TOWERS[kind].interval
	tower.recoil = 0.19
	match kind:
		0:
			enemy.hp -= 6.0 if enemy.type >= 2 else 12.0
			enemy.flash = 0.18
			_fx("bolt", point - Vector2(0, 9), enemy.point - Vector2(0, 5), 0.15)
			_play("shot", true)
		1:
			for other in enemies:
				if point.distance_squared_to(other.point) <= radius * radius:
					other.ice = 1.9
					other.hp -= 1.0
			_fx("ice", point, point, 0.48, radius)
			_play("frost", true)
		2:
			var speed: float = ENEMIES[enemy.type].speed * (0.48 if enemy.ice > 0.0 else 1.0)
			var impact := point_at(enemy.distance + speed * 0.42)
			shells.append({"point": point - Vector2(0, 13), "target": impact, "life": 0.42, "total": 0.42})

func _target(point: Vector2, radius: float) -> Dictionary:
	var best: Dictionary = {}
	for enemy in enemies:
		if enemy.hp <= 0.0 or point.distance_squared_to(enemy.point) > radius * radius:
			continue
		if best.is_empty() or enemy.distance > best.distance:
			best = enemy
	return best

func _detonate(impact: Vector2) -> void:
	var combo := false
	for enemy in enemies:
		if enemy.hp <= 0.0 or impact.distance_squared_to(enemy.point) > 324.0:
			continue
		var chilled: bool = enemy.ice > 0.0
		enemy.hp -= 33.0 if chilled else 18.0
		enemy.flash = 0.20
		if chilled:
			combo_hits += 1
			combo = true
	_fx("combo" if combo else "blast", impact, impact, 0.64, 18.0)
	_play("blast")
	if combo:
		_note("빙결 연계 · 감속 중인 적에게 추가 피해", 1.2)

func _fx(kind: String, point: Vector2, target: Vector2, life: float, radius: float = 0.0) -> void:
	effects.append({"kind": kind, "point": point, "target": target, "life": life, "total": life, "radius": radius})

func _note(message: String, duration: float = 3.0) -> void:
	feedback = message
	feedback_time = duration

func _make_sound(begin: float, end: float, duration: float, grain: float) -> AudioStreamWAV:
	const RATE := 22050
	var size_bytes := int(RATE * duration)
	var wave_data := PackedByteArray()
	wave_data.resize(size_bytes * 2)
	var rand := RandomNumberGenerator.new()
	rand.seed = 4488
	var angle := 0.0
	for i in range(size_bytes):
		var t := float(i) / size_bytes
		angle += TAU * lerpf(begin, end, t) / RATE
		var envelope := minf(1.0, t * 65.0) * pow(1.0 - t, 2.2)
		var sample := lerpf(sin(angle), rand.randf_range(-1.0, 1.0), grain) * envelope
		wave_data.encode_s16(i * 2, int(sample * 24575.0))
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = RATE
	sound.data = wave_data
	return sound

func _play(sound: String, soft: bool = false) -> void:
	if soft and _soft_sound_time > 0.0:
		return
	_soft_sound_time = 0.12
	_audio.stream = _sounds[sound]
	_audio.play()

func _card_rect(index: int) -> Rect2:
	return Rect2(1434, 221 + index * 127, 424, 114)

func _write(value: String, point: Vector2, pixels: int, color: Color = CREAM, width: float = -1.0, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(SILK, point, value, align, width, pixels, color)

func _box(rect: Rect2, fill: Color, border: Color = LINE) -> void:
	draw_rect(rect, fill)
	draw_rect(rect, border, false, 2.0)

func _button(rect: Rect2, value: String, fill: Color, ink: Color) -> void:
	var hot := rect.has_point(get_local_mouse_position())
	_box(rect, fill.lightened(0.15) if hot else fill, fill.lightened(0.25))
	_write(value, rect.position + Vector2(0.0, rect.size.y * 0.5 + 13.0), 36, ink, rect.size.x, HORIZONTAL_ALIGNMENT_CENTER)

func _stat(x: float, label: String, value: String, accent: Color) -> void:
	draw_rect(Rect2(x, 42, 193, 83), PANEL)
	draw_rect(Rect2(x, 42, 4, 83), accent)
	_write(label, Vector2(x + 17, 73), 25, MUTED)
	_write(value, Vector2(x + 17, 110), 35, accent)

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1920, 9), Color("#22394c"))
	draw_rect(Rect2(40, 32, 6, 82), AMBER)
	_write("픽셀 아틀리에  /  디펜스", Vector2(62, 54), 25, MUTED)
	_write("설원 신호소", Vector2(60, 113), 60)
	_stat(735, "신호탑 내구도", "%02d  /  10" % hull, AMBER if hull > 4 else Color("#ff8974"))
	_stat(942, "배치 자재", "%03d" % credits, CYAN)
	_stat(1149, "웨이브", "0%d  /  03" % (wave + 1), CREAM)
	_button(EXIT, "라이브러리로", SURFACE, CREAM)
	draw_rect(Rect2(38, 144, 1348, 804), LINE, false, 4.0)
	if phase == Phase.PLAN:
		_map_label(Vector2(5, 108), "진입")
	_map_label(Vector2(283, 109), "신호탑")
	_box(Rect2(1412, 146, 468, 800), PANEL)
	draw_rect(Rect2(1412, 146, 468, 4), CYAN)
	_write("설비 배치", Vector2(1434, 199), 41)
	for i in range(TOWERS.size()):
		var rect := _card_rect(i)
		var tower: Dictionary = TOWERS[i]
		var active := selected == i
		var hot := rect.has_point(get_local_mouse_position())
		var accent: Color = tower.color
		_box(rect, Color("#233a4c") if active or hot else Color("#102031"), accent if active else LINE)
		draw_rect(Rect2(rect.position.x, rect.position.y, 5, rect.size.y), accent)
		var top := rect.position.y
		_write(str(i + 1), Vector2(1456, top + 47), 30, accent)
		_write(tower.name, Vector2(1500, top + 49), 38)
		_write(tower.description, Vector2(1456, top + 91), 28, MUTED)
		_write("%d" % tower.cost, Vector2(1760, top + 48), 37, accent, 77.0, HORIZONTAL_ALIGNMENT_RIGHT)
	draw_rect(Rect2(1434, 619, 424, 2), LINE)
	_write("조작", Vector2(1434, 659), 28, CYAN)
	_write("설비 선택 → 설원 발판 선택", Vector2(1434, 697), 32)
	_write("설치 전 사거리 표시", Vector2(1434, 736), 28, MUTED)
	_write("정비 중 발판을 다시 눌러 회수·교체", Vector2(1434, 773), 25, MUTED)
	if phase == Phase.PLAN:
		_button(SEND, "웨이브 %d 시작" % (wave + 1), AMBER, INK)
	else:
		_box(SEND, SURFACE)
		_write("진입  %d/%d     격파  %d" % [spawn_index, WAVES[wave].size(), destroyed], Vector2(1434, 892), 33, CREAM, 424.0, HORIZONTAL_ALIGNMENT_CENTER)
	_box(Rect2(40, 967, 1840, 85), PANEL)
	draw_rect(Rect2(40, 967, 7, 85), AMBER)
	var activity := "배치 준비" if phase == Phase.PLAN else "침입 대응"
	if phase >= Phase.WON:
		activity = "작전 종료"
	_write(activity, Vector2(62, 1022), 35, AMBER)
	var headline: String = WAVE_HINT[wave][0] if feedback_time <= 0.0 else feedback
	_write(headline, Vector2(253, 1002), 30)
	_write(WAVE_HINT[wave][1], Vector2(253, 1036), 26, MUTED)
	if phase >= Phase.WON:
		_draw_result()

func _map_label(point: Vector2, value: String) -> void:
	var screen := MAP_ORIGIN + point * MAP_SCALE
	var width := SILK.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 29).x
	draw_rect(Rect2(screen - Vector2(0, 28), Vector2(width + 18, 37)), Color("#173043"))
	_write(value, screen + Vector2(9, 0), 29, AMBER)

func _draw_result() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.022, 0.044, 0.080, 0.82))
	var card := Rect2(510, 245, 900, 553)
	_box(card, Color("#14273b"), Color("#5b828d"))
	var won := phase == Phase.WON
	var accent := AMBER if won else Color("#ff947d")
	draw_rect(Rect2(card.position, Vector2(card.size.x, 7)), accent)
	_write("작전 종료", Vector2(510, 320), 30, accent, 900, HORIZONTAL_ALIGNMENT_CENTER)
	_write("신호를 지켰습니다" if won else "신호가 끊겼습니다", Vector2(510, 424), 67, CREAM, 900, HORIZONTAL_ALIGNMENT_CENTER)
	_write("신호탑 내구도 %d   /   적 격파 %d   /   빙결 연계 %d" % [hull, destroyed, combo_hits], Vector2(510, 511), 37, CREAM, 900, HORIZONTAL_ALIGNMENT_CENTER)
	_write("산 너머까지 구조 신호가 닿았습니다." if won else "정비 중 냉각기와 곡사포를 같은 길목에 배치해 보세요.", Vector2(510, 574), 33, MUTED, 900, HORIZONTAL_ALIGNMENT_CENTER)
	_button(RETRY, "다시 시작", accent, INK)
	_button(RESULT_EXIT, "라이브러리로", SURFACE, CREAM)
