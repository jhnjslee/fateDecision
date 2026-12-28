extends Control

enum Mode { MENU, PLAY, CHOICE, PAUSE, RESULT }

const ART := preload("res://games/pixel-atelier/firefly/art.gd")
const FONT := preload("res://shared/assets/Journal.ttf")
const LIBRARY_PATH := "res://library/Library.tscn"
const FIELD := Rect2(24, 53, 432, 187)
const CENTER := Vector2(240, 153)
const BOSS_TIME := 176.0
const BOSS_HP := 105
const MAX_HP := 6
const SWEEP_RANGE := 32.0
const SWEEP_PERIOD := 0.84
const GOLD := Color("ffcf74")
const IVORY := Color("fff0ce")
const MUTED := Color("b8d6c4")
const LINE := Color("466b63")
const DARK := Color("0b2429")
const GROWTH := [
	["되바람 부적", "가장 가까운 적에게 빛의 부적을 던진다. 돌아오는 길에도 적을 벤다.", "왕복 투척"],
	["반딧불 고리", "두 반딧불이 바깥쪽을 빙글빙글 돌며 닿는 적을 태운다.", "회전 공격"],
	["별똥 걸음", "스페이스 또는 돌진 버튼으로 적을 통과하며 빛의 자국을 남긴다.", "무적 돌진"],
]
const MILESTONES := [6, 24]

class Enemy:
	var pos: Vector2
	var knock: Vector2
	var kind: int
	var hp: int
	var radius: float
	var speed: float
	var flash := 0.0
	var orbit_cooldown := 0.0
	var bob: float

class Light:
	var pos: Vector2
	var phase: float
	var healing: bool

class Bolt:
	var pos: Vector2
	var vel: Vector2
	var life: float

class Spark:
	var pos: Vector2
	var vel: Vector2
	var life: float
	var max_life: float
	var tint: Color

var mode := Mode.MENU
var player := CENTER
var facing := Vector2.RIGHT
var velocity := Vector2.ZERO
var time := 0.0
var art_time := 0.0
var hp := MAX_HP
var collected := 0
var kills := 0
var skills: Array[int] = []
var enemies: Array[Enemy] = []
var lights: Array[Light] = []
var bolts: Array[Bolt] = []
var sparks: Array[Spark] = []
var afterimages: Array[Vector2] = []
var boss: Enemy
var boss_entered := false
var boss_windup := 0.0
var boss_recover := 0.0
var boss_angle := 0.0
var boss_cycle := 0
var hit_guard := 0.0
var hurt_flash := 0.0
var shake := 0.0
var swing := 0.0
var cast_cd := 0.52
var spawn_cd := 1.8
var dash_cd := 0.0
var dash_left := 0.0
var dash_direction := Vector2.RIGHT
var dash_requested := false
var dash_hit: Array[Enemy] = []
var blade_cd := 0.0
var blade_age := 0.0
var blade_pos := Vector2.ZERO
var blade_dir := Vector2.ZERO
var blade_hit: Array[Enemy] = []
var orbit_angle := 0.0
var banner_left := 0.0
var banner_text := ""
var won := false
var chosen_options: Array[int] = []
var rng := RandomNumberGenerator.new()

var pointer_id := -2
var pointer_start := Vector2.ZERO
var pointer_at := Vector2.ZERO
var hud: Control
var overlay: Control
var health_pips: Array[ColorRect] = []
var phase_text: Label
var clock_text: Label
var light_text: Label
var light_bar: ProgressBar
var boss_bar: ProgressBar
var guide_text: Label
var ability_text: Label
var dash_button: Button
var banner: Label
var sounds: Dictionary[String, AudioStreamPlayer] = {}
var hud_refresh := 0.0

func _ready() -> void:
	theme = Theme.new()
	theme.default_font = FONT
	var pixel_view := SubViewport.new()
	pixel_view.size = Vector2i(480, 270)
	pixel_view.disable_3d = true
	pixel_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(pixel_view)
	var art: Node2D = ART.new()
	art.game = self
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pixel_view.add_child(art)
	var screen := TextureRect.new()
	screen.texture = pixel_view.get_texture()
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_hud()
	_build_audio()
	_show_menu()

func _process(delta: float) -> void:
	art_time += delta
	if mode == Mode.PLAY:
		hud_refresh -= delta
		if hud_refresh <= 0.0:
			_refresh_hud()
			hud_refresh = 0.08

func _physics_process(delta: float) -> void:
	if mode == Mode.PLAY:
		advance(delta, _direction())

func _direction() -> Vector2:
	var right := Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)
	var left := Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)
	var down := Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)
	var up := Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)
	var keys := Vector2(float(right) - float(left), float(down) - float(up))
	if keys != Vector2.ZERO:
		return keys.normalized()
	if pointer_id < -1:
		return Vector2.ZERO
	var offset := pointer_at - pointer_start
	if offset.length_squared() < 144.0:
		return Vector2.ZERO
	return (offset / 98.0).limit_length()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if not event.pressed and pointer_id == event.index:
			pointer_id = -2
		elif event.pressed and mode == Mode.PLAY and pointer_id >= 0 and pointer_id != event.index and dash_button.visible and dash_button.get_global_rect().has_point(event.position):
			_request_dash()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT and pointer_id == -1 and event.device != InputEvent.DEVICE_ID_EMULATION:
		pointer_id = -2
	if mode != Mode.PLAY:
		return
	if event is InputEventScreenDrag and pointer_id == event.index:
		_drag_to(event.position)
	elif event is InputEventMouseMotion and pointer_id == -1:
		_drag_to(event.position)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var key: Key = event.physical_keycode if event.physical_keycode else event.keycode
		if mode == Mode.MENU and key == KEY_ENTER:
			start_run()
		elif mode == Mode.PLAY and key == KEY_ESCAPE:
			_pause()
		elif mode == Mode.PLAY and key == KEY_SPACE:
			_request_dash()
		elif mode == Mode.PAUSE and key == KEY_ESCAPE:
			_resume()
		elif mode == Mode.CHOICE and key >= KEY_1 and key < KEY_1 + chosen_options.size():
			choose_skill(chosen_options[key - KEY_1])
		elif mode == Mode.RESULT and key == KEY_ENTER:
			start_run()
		return
	if mode != Mode.PLAY or pointer_id >= -1:
		return
	if event is InputEventScreenTouch and event.pressed:
		_start_drag(event.index, event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
		_start_drag(-1, event.position)

func _start_drag(id: int, at: Vector2) -> void:
	pointer_id = id
	pointer_start = at
	pointer_at = at

func _drag_to(at: Vector2) -> void:
	pointer_at = at
	pointer_start = at - (at - pointer_start).limit_length(128.0)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		pointer_id = -2

func start_run(seed_value: int = 0) -> void:
	if seed_value == 0:
		rng.randomize()
	else:
		rng.seed = seed_value
	mode = Mode.PLAY
	player = CENTER
	facing = Vector2.RIGHT
	velocity = Vector2.ZERO
	time = 0.0
	hp = MAX_HP
	collected = 0
	kills = 0
	skills.clear()
	enemies.clear()
	lights.clear()
	bolts.clear()
	sparks.clear()
	afterimages.clear()
	dash_hit.clear()
	blade_hit.clear()
	chosen_options.clear()
	boss = null
	boss_entered = false
	boss_cycle = 0
	boss_windup = 0.0
	boss_recover = 0.0
	swing = 0.0
	hit_guard = 0.0
	hurt_flash = 0.0
	shake = 0.0
	cast_cd = 0.52
	spawn_cd = 2.2
	dash_cd = 0.0
	dash_left = 0.0
	dash_requested = false
	blade_cd = 0.0
	blade_age = 0.0
	orbit_angle = 0.0
	won = false
	pointer_id = -2
	_spawn_enemy(0, CENTER + Vector2(-28, -9))
	_spawn_enemy(0, CENTER + Vector2(51, -19))
	_spawn_enemy(0, CENTER + Vector2(79, 34))
	_drop_light(CENTER + Vector2(24, 9))
	_drop_light(CENTER + Vector2(-26, 24))
	_drop_light(CENTER + Vector2(34, 24))
	_note("달무리 숲 순찰을 시작합니다", 2.7)
	_clear_overlay()
	hud.show()
	_refresh_hud()
	_sfx("start")

func advance(delta: float, direction: Vector2) -> void:
	if mode != Mode.PLAY:
		return
	time += delta
	banner_left = maxf(0.0, banner_left - delta)
	hit_guard = maxf(0.0, hit_guard - delta)
	hurt_flash = maxf(0.0, hurt_flash - delta)
	shake = move_toward(shake, 0.0, delta * 14.0)
	swing = maxf(0.0, swing - delta)
	for i in range(sparks.size() - 1, -1, -1):
		var spark := sparks[i]
		spark.life -= delta
		spark.pos += spark.vel * delta
		spark.vel *= pow(0.1, delta)
		if spark.life <= 0.0:
			sparks.remove_at(i)
	_move_player(delta, direction)
	_attack(delta)
	if mode != Mode.PLAY:
		return
	_update_enemies(delta)
	if mode != Mode.PLAY:
		return
	_update_lights(delta)

func _move_player(delta: float, direction: Vector2) -> void:
	if direction.length_squared() > 0.01:
		facing = direction.normalized()
	dash_cd = maxf(0.0, dash_cd - delta)
	if dash_requested and dash_cd <= 0.0 and skills.has(2):
		dash_direction = facing
		dash_left = 0.24
		dash_cd = 2.15
		dash_hit.clear()
		_burst(player, 13, Color("96f8d6"), 60.0)
		_sfx("dash")
	dash_requested = false
	if dash_left > 0.0:
		if afterimages.is_empty() or afterimages.back().distance_squared_to(player) > 41.0:
			afterimages.append(player)
		velocity = dash_direction * 244.0
		dash_left = maxf(0.0, dash_left - delta)
	else:
		velocity = velocity.move_toward(direction * 77.0, 960.0 * delta)
		if not afterimages.is_empty():
			afterimages.pop_front()
	player += velocity * delta
	player = player.clamp(FIELD.position, FIELD.end)

func _attack(delta: float) -> void:
	cast_cd -= delta
	if cast_cd <= 0.0:
		cast_cd += SWEEP_PERIOD
		swing = 0.25
		var struck := false
		for i in range(enemies.size() - 1, -1, -1):
			var enemy := enemies[i]
			if player.distance_to(enemy.pos) <= SWEEP_RANGE + enemy.radius:
				_damage_enemy(i, 2, player)
				struck = true
		if struck:
			shake = maxf(shake, 0.86)
			_sfx("hit")
	if mode != Mode.PLAY:
		return
	_update_blade(delta)
	if mode != Mode.PLAY:
		return
	if skills.has(1):
		orbit_angle = fposmod(orbit_angle + delta * 3.5, TAU)
	for i in range(enemies.size() - 1, -1, -1):
		var enemy := enemies[i]
		enemy.orbit_cooldown = maxf(0.0, enemy.orbit_cooldown - delta)
		if dash_left > 0.0 and not dash_hit.has(enemy) and player.distance_to(enemy.pos) < enemy.radius + 11.0:
			dash_hit.append(enemy)
			_damage_enemy(i, 5, player)
		elif skills.has(1) and enemy.orbit_cooldown <= 0.0:
			if orbit_position(0).distance_to(enemy.pos) <= enemy.radius + 9.0 or orbit_position(1).distance_to(enemy.pos) <= enemy.radius + 9.0:
				enemy.orbit_cooldown = 0.29
				_damage_enemy(i, 3, player)

func orbit_position(index: int) -> Vector2:
	return player + Vector2.from_angle(orbit_angle + index * PI) * 48.0

func _update_blade(delta: float) -> void:
	if not skills.has(0):
		return
	blade_cd -= delta
	if blade_cd <= 0.0 and blade_age <= 0.0:
		var nearest := _nearest_enemy()
		if nearest != null and nearest.pos.distance_to(player) < 150.0:
			blade_age = 0.01
			blade_cd = 1.36
			blade_pos = player
			blade_dir = player.direction_to(nearest.pos)
			if blade_dir.is_zero_approx():
				blade_dir = facing
			blade_hit.clear()
	if blade_age <= 0.0:
		return
	var prior_age := blade_age
	blade_age += delta
	if blade_age < 0.54:
		blade_pos += blade_dir * 218.0 * delta
	else:
		if prior_age < 0.54:
			blade_hit.clear()
		blade_pos = blade_pos.move_toward(player, 247.0 * delta)
		if blade_pos.distance_squared_to(player) < 25.0 or blade_age > 1.7:
			blade_age = 0.0
			return
	for i in range(enemies.size() - 1, -1, -1):
		var enemy := enemies[i]
		if not blade_hit.has(enemy) and enemy.pos.distance_to(blade_pos) <= enemy.radius + 9.0:
			blade_hit.append(enemy)
			_damage_enemy(i, 4, blade_pos)

func _nearest_enemy() -> Enemy:
	var nearest: Enemy
	var nearest_sq := INF
	for enemy in enemies:
		var distance_sq := player.distance_squared_to(enemy.pos)
		if distance_sq < nearest_sq:
			nearest = enemy
			nearest_sq = distance_sq
	return nearest

func _update_enemies(delta: float) -> void:
	if time >= BOSS_TIME and not boss_entered:
		_enter_boss()
	elif not boss_entered:
		spawn_cd -= delta
		if spawn_cd <= 0.0:
			_send_patrol()
	if boss != null:
		_update_boss(delta)
	for i in enemies.size():
		var enemy := enemies[i]
		enemy.flash = maxf(0.0, enemy.flash - delta)
		var toward := enemy.pos.direction_to(player)
		if enemy.kind != 3:
			var wiggle := sin(time * 3.2 + enemy.bob) * 0.28
			var gap := Vector2.ZERO
			if i > 0:
				var neighbor := enemy.pos - enemies[i - 1].pos
				if neighbor.length_squared() < 108.0:
					gap = neighbor.normalized() * 11.0
			enemy.pos += (toward.rotated(wiggle) * enemy.speed + gap) * delta
		enemy.pos += enemy.knock * delta
		enemy.knock = enemy.knock.move_toward(Vector2.ZERO, 410.0 * delta)
		if enemy.pos.distance_to(player) <= enemy.radius + 5.0:
			_hurt_player(enemy.pos)
			if mode != Mode.PLAY:
				return
	for i in range(bolts.size() - 1, -1, -1):
		var bolt := bolts[i]
		bolt.pos += bolt.vel * delta
		bolt.life -= delta
		if bolt.pos.distance_squared_to(player) < 57.0:
			_hurt_player(bolt.pos)
			bolts.remove_at(i)
			if mode != Mode.PLAY:
				return
		elif bolt.life <= 0.0 or not FIELD.grow(28.0).has_point(bolt.pos):
			bolts.remove_at(i)

func _send_patrol() -> void:
	var pressure := minf(time / BOSS_TIME, 1.0)
	spawn_cd = lerpf(1.45, 0.54, pressure)
	if enemies.size() >= 54:
		return
	var kind := 0
	var roll := rng.randf()
	if time > 40.0 and roll < 0.24 + pressure * 0.14:
		kind = 1
	elif time > 87.0 and roll > 0.73:
		kind = 2
	var side := rng.randi_range(0, 3)
	var edge_x := FIELD.position.x - 6.0 if side == 0 else FIELD.end.x + 6.0
	var edge_y := FIELD.position.y - 6.0 if side == 2 else FIELD.end.y + 6.0
	var spawn_at := Vector2(edge_x, rng.randf_range(66, 230))
	if side >= 2:
		spawn_at = Vector2(rng.randf_range(34, 446), edge_y)
	if spawn_at.distance_squared_to(player) < 3700.0:
		spawn_at = CENTER * 2.0 - spawn_at
	_spawn_enemy(kind, spawn_at)
	if time > 112.0 and enemies.size() < 53 and rng.randf() < 0.43:
		_spawn_enemy(0, spawn_at + Vector2(rng.randf_range(-9, 9), rng.randf_range(-9, 9)))

func _spawn_enemy(kind: int, at: Vector2) -> Enemy:
	var enemy := Enemy.new()
	enemy.pos = at
	enemy.kind = kind
	enemy.hp = [2, 6, 3, BOSS_HP][kind]
	enemy.radius = [5.0, 8.0, 4.5, 17.0][kind]
	enemy.speed = [rng.randf_range(19.0, 26.0), 17.0, 43.0, 30.0][kind]
	enemy.bob = rng.randf_range(0.0, TAU)
	enemies.append(enemy)
	return enemy

func _enter_boss() -> void:
	boss_entered = true
	for enemy in enemies:
		_burst(enemy.pos, 3, Color("78aa97"), 28.0)
	enemies.clear()
	var entry := Vector2(332, 92) if player.x < 240 else Vector2(148, 92)
	boss = _spawn_enemy(3, entry)
	boss_recover = 1.6
	hp = mini(MAX_HP, hp + 1)
	_burst(entry, 24, GOLD, 88.0)
	_note("정예 달무리나방이 나타났다", 3.2)
	_sfx("boss")

func _update_boss(delta: float) -> void:
	if boss_windup > 0.0:
		boss_windup -= delta
		if boss_windup <= 0.0:
			_boss_fire()
		return
	boss_recover -= delta
	if boss_recover <= 0.0:
		boss_angle = boss.pos.angle_to_point(player)
		boss_windup = 0.9
	elif boss.pos.distance_to(player) > 34.0:
		boss.pos += boss.pos.direction_to(player) * boss.speed * delta
	boss.pos = boss.pos.clamp(FIELD.position + Vector2(12, 12), FIELD.end - Vector2(12, 12))

func _boss_fire() -> void:
	var radial := boss_cycle % 2 == 1
	var count := 12 if radial else 7
	for i in count:
		var angle := boss_angle + TAU * (i + 0.5) / count if radial else boss_angle + (i - 3) * 0.19
		var bolt := Bolt.new()
		var direction := Vector2.from_angle(angle)
		bolt.pos = boss.pos + direction * 18.0
		bolt.vel = direction * (83.0 if radial else 120.0)
		bolt.life = 3.7
		bolts.append(bolt)
	boss_cycle += 1
	boss_recover = 1.7
	shake = 1.6
	_burst(boss.pos, 19, Color("ff8e67"), 72.0)
	_sfx("boss")

func _damage_enemy(index: int, amount: int, from: Vector2) -> void:
	var enemy := enemies[index]
	enemy.hp -= amount
	enemy.flash = 0.11
	enemy.knock = from.direction_to(enemy.pos) * (42.0 if enemy.kind == 3 else 86.0)
	if enemy.hp > 0:
		_burst(enemy.pos, amount, GOLD, 58.0)
		return
	enemies.remove_at(index)
	kills += 1
	_burst(enemy.pos, 10 if enemy.kind < 3 else 48, Color("ffe096"), 86.0)
	if enemy.kind == 3:
		boss = null
		_finish(true)
		return
	_drop_light(enemy.pos, hp < MAX_HP and kills % 10 == 0)

func _hurt_player(from: Vector2) -> void:
	if hit_guard > 0.0 or dash_left > 0.0:
		return
	hp -= 1
	hit_guard = 1.2
	hurt_flash = 0.26
	shake = 2.8
	player = (player + from.direction_to(player) * 9.0).clamp(FIELD.position, FIELD.end)
	_burst(player, 15, Color("ff856a"), 76.0)
	_sfx("hurt")
	if hp <= 0:
		_finish(false)

func _drop_light(at: Vector2, healing: bool = false) -> void:
	if lights.size() >= 100:
		lights.pop_front()
	var light := Light.new()
	light.pos = at
	light.phase = rng.randf_range(0.0, TAU)
	light.healing = healing
	lights.append(light)

func _update_lights(delta: float) -> void:
	var picked := false
	for i in range(lights.size() - 1, -1, -1):
		var light := lights[i]
		var distance := player.distance_to(light.pos)
		if distance <= 29.0:
			light.pos = light.pos.move_toward(player, 136.0 * delta)
		if distance < 7.0:
			lights.remove_at(i)
			collected += 1
			picked = true
			if light.healing:
				hp = mini(MAX_HP, hp + 1)
			_burst(light.pos, 5, Color("c7ffbf") if light.healing else GOLD, 38.0)
	if picked:
		_sfx("light")
	if skills.size() < MILESTONES.size() and collected >= MILESTONES[skills.size()]:
		_offer_growth()

func _burst(at: Vector2, count: int, tint: Color, speed: float) -> void:
	for i in count:
		if sparks.size() >= 172:
			sparks.pop_front()
		var spark := Spark.new()
		spark.pos = at
		spark.vel = Vector2.from_angle(rng.randf_range(0.0, TAU)) * rng.randf_range(speed * 0.25, speed)
		spark.life = rng.randf_range(0.15, 0.46)
		spark.max_life = spark.life
		spark.tint = tint
		sparks.append(spark)

func _request_dash() -> void:
	if mode == Mode.PLAY and skills.has(2):
		dash_requested = true

func _note(message: String, seconds: float) -> void:
	banner_text = message
	banner_left = seconds

func _offer_growth() -> void:
	mode = Mode.CHOICE
	pointer_id = -2
	chosen_options.clear()
	for id in GROWTH.size():
		if not skills.has(id):
			chosen_options.append(id)
	_clear_overlay()
	_rect(overlay, Rect2(0, 0, 1920, 1080), Color(0.012, 0.035, 0.043, 0.76))
	_label(overlay, "등불이 밝아졌다", Rect2(250, 202, 1420, 90), 73, IVORY, HORIZONTAL_ALIGNMENT_CENTER)
	_label(overlay, "반딧불이 알려준 기술을 하나 고르세요", Rect2(250, 302, 1420, 55), 38, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	var count := chosen_options.size()
	var left := (1920.0 - (count * 412 + (count - 1) * 24)) * 0.5
	for i in count:
		var id := chosen_options[i]
		var details: Array = GROWTH[id]
		var card := _button(overlay, "", Rect2(left + i * 436, 414, 412, 348), choose_skill.bind(id))
		_rect(card, Rect2(33, 33, 38, 5), [GOLD, Color("93efaa"), Color("98eadd")][id])
		_label(card, details[2], Rect2(31, 57, 345, 49), 30, GOLD)
		_label(card, details[0], Rect2(31, 112, 348, 64), 53, IVORY)
		var desc := _label(card, details[1], Rect2(31, 186, 348, 115), 32, MUTED)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		_label(card, "[ %d ]" % (i + 1), Rect2(31, 298, 80, 37), 28, GOLD)
	_sfx("grow")

func choose_skill(id: int) -> void:
	if mode != Mode.CHOICE or not chosen_options.has(id):
		return
	skills.append(id)
	hp = mini(MAX_HP, hp + 1)
	cast_cd = 0.04
	dash_cd = 0.0
	blade_cd = 0.0
	var nearest := _nearest_enemy()
	if nearest != null:
		orbit_angle = player.angle_to_point(nearest.pos)
	mode = Mode.PLAY
	_clear_overlay()
	_burst(player, 32, Color("b8ffd3"), 122.0)
	_note("새 기술 · %s" % GROWTH[id][0], 3.0)
	_refresh_hud()
	_sfx("start")

func _show_menu() -> void:
	mode = Mode.MENU
	hud.hide()
	_clear_overlay()
	_panel(overlay, Rect2(135, 236, 788, 598), Color("0b2329e8"))
	_rect(overlay, Rect2(135, 236, 788, 5), Color("82bcb0"))
	_rect(overlay, Rect2(190, 301, 58, 4), GOLD)
	_label(overlay, "달무리 숲의 야간 수색", Rect2(191, 318, 690, 58), 41, GOLD)
	_label(overlay, "반딧불 순찰대", Rect2(184, 384, 727, 114), 99, IVORY)
	_label(overlay, "반딧불을 모아 등불을 키우고\n숲의 정예 나방을 물리치세요.", Rect2(192, 522, 685, 112), 41, MUTED)
	_button(overlay, "순찰 시작", Rect2(192, 670, 302, 91), start_run, true)
	_button(overlay, "라이브러리로", Rect2(514, 670, 352, 91), _exit_library)
	_label(overlay, "WASD · 방향키 · 화면 드래그", Rect2(193, 779, 717, 39), 30, MUTED)

func _pause() -> void:
	mode = Mode.PAUSE
	pointer_id = -2
	_dialog("순찰을 멈췄다", "등불을 들고 다시 나아갈 수 있어요.")
	_button(overlay, "계속하기", Rect2(587, 610, 344, 88), _resume, true)
	_button(overlay, "라이브러리로", Rect2(950, 610, 384, 88), _exit_library)

func _resume() -> void:
	mode = Mode.PLAY
	_clear_overlay()
	_refresh_hud()

func _finish(victory: bool) -> void:
	mode = Mode.RESULT
	pointer_id = -2
	won = victory
	hud.hide()
	var heading := "숲에 새벽이 왔다" if won else "등불이 꺼졌다"
	var summary := "순찰 %s     반딧불 %d     쓰러뜨린 적 %d" % [_time_string(), collected, kills]
	_dialog(heading, summary)
	_button(overlay, "다시 순찰하기", Rect2(567, 610, 375, 88), start_run, true)
	_button(overlay, "라이브러리로", Rect2(961, 610, 390, 88), _exit_library)
	_sfx("grow" if won else "hurt")

func _dialog(title_text: String, detail: String) -> void:
	_clear_overlay()
	_rect(overlay, Rect2(0, 0, 1920, 1080), Color(0.014, 0.033, 0.036, 0.58))
	_panel(overlay, Rect2(496, 334, 928, 430), Color("0c2227f4"))
	_rect(overlay, Rect2(496, 334, 928, 5), GOLD)
	_label(overlay, title_text, Rect2(520, 401, 880, 107), 81, IVORY, HORIZONTAL_ALIGNMENT_CENTER)
	_label(overlay, detail, Rect2(520, 526, 880, 65), 37, MUTED, HORIZONTAL_ALIGNMENT_CENTER)

func _exit_library() -> void:
	get_tree().change_scene_to_file.call_deferred(LIBRARY_PATH)

func _clear_overlay() -> void:
	if is_instance_valid(overlay):
		overlay.hide()
		overlay.queue_free()
	overlay = _layer(self)

func _build_hud() -> void:
	hud = _layer(self)
	_panel(hud, Rect2(69, 38, 374, 126), Color("092126e8"))
	_label(hud, "등불 체력", Rect2(94, 49, 299, 50), 34, IVORY)
	for i in MAX_HP:
		health_pips.append(_rect(hud, Rect2(95 + i * 54, 114, 45, 20), GOLD))
	_panel(hud, Rect2(733, 29, 454, 130), Color("092126eb"))
	clock_text = _label(hud, "", Rect2(733, 34, 454, 74), 61, IVORY, HORIZONTAL_ALIGNMENT_CENTER)
	phase_text = _label(hud, "", Rect2(733, 105, 454, 39), 33, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	_panel(hud, Rect2(1374, 38, 359, 126), Color("092126ee"))
	light_text = _label(hud, "", Rect2(1400, 49, 304, 50), 34, IVORY)
	light_bar = _bar(hud, Rect2(1401, 114, 304, 18), GOLD)
	_button(hud, "멈춤", Rect2(1751, 38, 118, 66), _pause)
	boss_bar = _bar(hud, Rect2(765, 148, 390, 7), Color("ff8a68"))
	banner = _label(hud, "", Rect2(480, 292, 960, 75), 44, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	banner.add_theme_constant_override("outline_size", 12)
	banner.add_theme_color_override("font_outline_color", DARK)
	ability_text = _label(hud, "", Rect2(80, 987, 1450, 68), 33, MUTED)
	ability_text.add_theme_constant_override("outline_size", 10)
	ability_text.add_theme_color_override("font_outline_color", DARK)
	guide_text = _label(hud, "", Rect2(255, 987, 1410, 68), 33, IVORY, HORIZONTAL_ALIGNMENT_CENTER)
	guide_text.add_theme_constant_override("outline_size", 10)
	guide_text.add_theme_color_override("font_outline_color", DARK)
	dash_button = _button(hud, "돌진 · 스페이스", Rect2(1530, 960, 339, 88), _request_dash)

func _refresh_hud() -> void:
	for i in MAX_HP:
		health_pips[i].color = GOLD if i < hp else Color("3c4b48")
	clock_text.text = _time_string()
	phase_text.text = "달무리나방" if boss_entered else "숲 안쪽" if time >= 88.0 else "달무리 숲"
	if skills.size() < MILESTONES.size():
		var goal: int = MILESTONES[skills.size()]
		var previous: int = 0 if skills.is_empty() else MILESTONES[skills.size() - 1]
		light_bar.max_value = goal - previous
		light_bar.value = collected - previous
		light_text.text = "반딧불 %d / %d" % [collected, goal]
	else:
		light_bar.value = light_bar.max_value
		light_text.text = "반딧불 %d" % collected
	boss_bar.visible = boss != null
	boss_bar.max_value = BOSS_HP
	boss_bar.value = boss.hp if boss != null else 0
	banner.visible = banner_left > 0.0
	banner.text = banner_text
	dash_button.visible = skills.has(2)
	dash_button.text = "돌진 · %.1f초" % dash_cd if dash_cd > 0.0 else "돌진 · 스페이스"
	dash_button.disabled = dash_cd > 0.0
	var learned := PackedStringArray()
	for id in skills:
		learned.append(GROWTH[id][0])
	ability_text.text = "  ·  ".join(learned)
	if time < 11.0:
		guide_text.text = "WASD · 방향키 · 드래그로 이동  /  등불 범위 안 자동 공격"
	elif time < 28.0 and skills.is_empty():
		guide_text.text = "떨어진 반딧불에 가까이 가면 등불이 자랍니다"
	else:
		guide_text.text = ""

func _time_string() -> String:
	return "%02d:%02d" % [floori(time / 60.0), int(time) % 60]

func _layer(parent: Control) -> Control:
	var control := Control.new()
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(control)
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return control

func _place(parent: Control, item: Control, bounds: Rect2) -> void:
	item.position = bounds.position
	item.size = bounds.size
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(item)

func _rect(parent: Control, bounds: Rect2, tint: Color) -> ColorRect:
	var item := ColorRect.new()
	item.color = tint
	_place(parent, item, bounds)
	return item

func _panel(parent: Control, bounds: Rect2, tint: Color) -> Panel:
	var item := Panel.new()
	item.add_theme_stylebox_override("panel", _box(tint, LINE))
	_place(parent, item, bounds)
	return item

func _label(parent: Control, message: String, bounds: Rect2, font_size: int, tint: Color, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var item := Label.new()
	item.text = message
	item.horizontal_alignment = alignment
	item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	item.add_theme_font_size_override("font_size", font_size)
	item.add_theme_color_override("font_color", tint)
	_place(parent, item, bounds)
	return item

func _button(parent: Control, message: String, bounds: Rect2, action: Callable, primary: bool = false) -> Button:
	var item := Button.new()
	item.text = message
	item.add_theme_font_size_override("font_size", 37)
	item.add_theme_stylebox_override("normal", _box(GOLD if primary else DARK, GOLD if primary else LINE))
	item.add_theme_stylebox_override("hover", _box(Color("ffe2a0") if primary else Color("164048"), GOLD))
	item.add_theme_stylebox_override("pressed", _box(Color("e6ad60") if primary else Color("254f52"), GOLD))
	item.add_theme_stylebox_override("disabled", _box(Color("132b32"), LINE))
	item.add_theme_stylebox_override("focus", _box(Color.TRANSPARENT, IVORY))
	item.add_theme_color_override("font_color", DARK if primary else IVORY)
	item.add_theme_color_override("font_hover_color", DARK if primary else IVORY)
	item.add_theme_color_override("font_pressed_color", DARK if primary else IVORY)
	item.add_theme_color_override("font_disabled_color", MUTED)
	_place(parent, item, bounds)
	item.mouse_filter = Control.MOUSE_FILTER_STOP
	item.pressed.connect(action)
	return item

func _bar(parent: Control, bounds: Rect2, tint: Color) -> ProgressBar:
	var item := ProgressBar.new()
	item.show_percentage = false
	item.add_theme_stylebox_override("background", _box(Color("273e3c"), Color("273e3c")))
	item.add_theme_stylebox_override("fill", _box(tint, tint))
	_place(parent, item, bounds)
	return item

func _box(tint: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = tint
	style.border_color = border
	style.set_border_width_all(2)
	return style

func _build_audio() -> void:
	_make_sound("start", 448.0, 755.0, 0.23, -14.0, 0.0)
	_make_sound("hit", 154.0, 64.0, 0.095, -18.0, 0.42)
	_make_sound("light", 882.0, 1270.0, 0.105, -19.0, 0.05)
	_make_sound("hurt", 225.0, 60.0, 0.20, -13.0, 0.31)
	_make_sound("grow", 268.0, 826.0, 0.49, -13.0, 0.08)
	_make_sound("boss", 104.0, 43.0, 0.37, -11.0, 0.43)
	_make_sound("dash", 138.0, 531.0, 0.15, -17.0, 0.39)

func _make_sound(id: String, first_hz: float, final_hz: float, duration: float, volume: float, grit: float) -> void:
	const RATE := 22050
	var frames := int(duration * RATE)
	var bytes := PackedByteArray()
	bytes.resize(frames * 2)
	var phase := 0.0
	var noise := RandomNumberGenerator.new()
	noise.seed = 2251
	for i in frames:
		var progress := float(i) / frames
		phase += TAU * lerpf(first_hz, final_hz, progress) / RATE
		var envelope := minf(progress * 28.0, 1.0) * pow(1.0 - progress, 2.2)
		var wave := sin(phase) * 0.7 + sin(phase * 2.01) * 0.17 + noise.randf_range(-grit, grit)
		bytes.encode_s16(i * 2, int(wave * envelope * 23500.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = bytes
	var voice := AudioStreamPlayer.new()
	voice.stream = stream
	voice.volume_db = volume
	add_child(voice)
	sounds[id] = voice

func _sfx(id: String) -> void:
	var voice: AudioStreamPlayer = sounds.get(id)
	if voice != null and not voice.playing:
		voice.play()
