extends SceneTree

const SCENE := preload("res://games/pixel-atelier/firefly/Game.tscn")
const STEP := 1.0 / 30.0
var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	change_scene_to_packed(SCENE)
	await scene_changed
	var game: Variant = current_scene
	game.start_run(5503)
	game.set_physics_process(false)

	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.pressed = true
	touch.position = Vector2(960, 640)
	root.push_input(touch, true)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = Vector2(1080, 640)
	root.push_input(drag, true)
	_check(game._direction().is_equal_approx(Vector2.RIGHT), "touch drag direction")
	var beginning: Vector2 = game.player
	game.advance(STEP, game._direction())
	_check(game.player.x > beginning.x, "drag advances player")
	touch.pressed = false
	root.push_input(touch, true)
	_check(game._direction().is_zero_approx(), "touch release")

	var battle_started := false
	var aimed := false
	var radial := false
	var had_bolt := false
	for i in 8850:
		if game.mode == game.Mode.CHOICE:
			var skill := 1 if game.skills.is_empty() else 0
			_check(game.chosen_options.has(skill), "upgrade is offered")
			game.choose_skill(skill)
		if game.mode == game.Mode.RESULT:
			break
		var target: Variant = game._nearest_enemy()
		var direction := _pilot(game, target)
		game.advance(STEP, direction)
		if game.boss != null:
			battle_started = true
			aimed = aimed or game.boss_windup > 0.0 and game.boss_cycle % 2 == 0
			radial = radial or game.boss_windup > 0.0 and game.boss_cycle % 2 == 1
			had_bolt = had_bolt or not game.bolts.is_empty()
	_check(game.kills >= 25, "automatic damage and patrol spawns")
	_check(game.collected >= 24 and game.skills == [1, 0], "collection opens both choices")
	_check(battle_started and aimed and radial and had_bolt, "both boss attacks")
	_check(game.mode == game.Mode.RESULT and game.won, "full-run victory")
	_check(game.time >= 180.0 and game.time <= 300.0, "three to five minute victory")
	print("FIREFLY RUN time=%.2f kills=%d lights=%d hp=%d" % [game.time, game.kills, game.collected, game.hp])

	var retry := _find_button(game.overlay, "다시 순찰하기")
	_check(retry != null, "victory offers retry")
	if retry != null:
		retry.pressed.emit()
	else:
		game.start_run(5503)
	_check(game.mode == game.Mode.PLAY and game.time == 0.0 and game.skills.is_empty(), "retry resets run")
	_check(game.hp == game.MAX_HP and not game.boss_entered, "retry resets boss and health")
	game._offer_growth()
	game.choose_skill(2)
	var before_dash: Vector2 = game.player
	game._request_dash()
	game.advance(STEP, Vector2.RIGHT)
	_check(game.dash_left > 0.0 and game.player.x - before_dash.x > 7.0, "dash changes movement")
	game.start_run(5503)
	for i in 6300:
		if game.mode == game.Mode.CHOICE:
			game.choose_skill(game.chosen_options[0])
		if game.mode == game.Mode.RESULT:
			break
		var enemy: Variant = game._nearest_enemy()
		var chase: Vector2 = game.player.direction_to(enemy.pos) if enemy != null else Vector2.ZERO
		game.advance(STEP, chase)
	_check(game.mode == game.Mode.RESULT and not game.won and game.hp == 0, "reckless player is defeated")
	var back := _find_button(game.overlay, "라이브러리로")
	_check(back != null, "defeat offers library return")
	if back != null:
		back.pressed.emit()
		await scene_changed
		_check(current_scene.scene_file_path == "res://library/Library.tscn", "library scene loaded")

	if not failed:
		print("FIREFLY PASS")
	quit(1 if failed else 0)

func _pilot(game: Variant, target: Variant) -> Vector2:
	if target == null:
		if not game.lights.is_empty():
			return game.player.direction_to(game.lights[0].pos)
		return Vector2.ZERO
	if game.boss == null:
		if not game.lights.is_empty():
			var closest: Vector2 = game.lights[0].pos
			for light in game.lights:
				if game.player.distance_squared_to(light.pos) < game.player.distance_squared_to(closest):
					closest = light.pos
			if game.player.distance_squared_to(closest) < 5000.0:
				return game.player.direction_to(closest)
	var outward: Vector2 = target.pos.direction_to(game.player)
	var distance: float = target.pos.distance_to(game.player)
	var radius := 39.0 if target.kind == 3 else 29.0
	var correction := clampf((radius - distance) / 7.0, -1.0, 1.0)
	var tangent := outward.rotated(PI * 0.5)
	var direction := (outward * correction + tangent * (0.54 if distance < 75.0 else 0.12)).normalized()
	if not game.FIELD.grow(-5.0).has_point(game.player + direction * 10.0):
		direction = game.player.direction_to(game.CENTER)
	return direction

func _find_button(node: Node, caption: String) -> Button:
	for child in node.get_children():
		if child is Button and child.text == caption:
			return child
		var found := _find_button(child, caption)
		if found != null:
			return found
	return null

func _check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error("FIREFLY FAIL " + message)
