extends SceneTree

const GAME := "res://games/pixel-atelier/belfry/Game.tscn"
const LIBRARY := "res://library/Library.tscn"
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	seed(63307)
	change_scene_to_file(GAME)
	await process_frame
	await process_frame
	var game: Control = current_scene
	game.set_process(false)
	var initial: Array = game.formation_order.duplicate(true)
	_check(initial[0][0] == game.GROUPS[0][0] and initial[2] == [[3]], "tutorial and boss remain in place")
	_check(game.phase == game.Phase.READY, "fresh entrance")
	_pointer(game, 1, game.ENTER.get_center(), true)
	_check(game.phase == game.Phase.COMBAT, "touch starts the first arena")
	_pointer(game, 2, Vector2(420, 765), true)
	var drag := InputEventScreenDrag.new()
	drag.index = 2
	drag.position = Vector2(492, 765)
	game._gui_input(drag)
	var origin: Vector2 = game.hero
	game.advance(0.1, game._stick, false, false)
	_check(game.hero.x > origin.x, "drag steers the hero")
	_pointer(game, 3, game.SWING.get_center(), true)
	_check(game.windup > 0.0, "attack works while the second touch is active")
	_pointer(game, 4, game.DASH.get_center(), true)
	_check(game.dash_time > 0.0 and game.invincible > 0.0, "dash begins with invulnerability")
	_pointer(game, 2, drag.position, false)
	_pointer(game, 3, game.SWING.get_center(), false)
	_pointer(game, 4, game.DASH.get_center(), false)
	_check(game._stick == Vector2.ZERO and game._strike_id == -2 and game._dash_id == -2, "releasing touch clears the inputs")
	var time := _fight(game)
	_check(game.phase == game.Phase.BOON and game.kills == 19, "first arena cleared by melee")
	_pointer(game, 1, game._boon_rect(1).get_center(), true)
	_check(game.room == 1 and game.boons == [1], "choice grants the ember dash")
	time += _fight(game)
	_check(game.phase == game.Phase.BOON and game.charged > 0, "second arena cleared with an active boon")
	_pointer(game, 1, game._boon_rect(2).get_center(), true)
	_check(game.room == 2 and game.boons == [1, 2], "second distinct boon persists into the boss arena")
	time += _fight(game)
	_check(game.phase == game.Phase.WIN and game.kills == 42, "combat defeats the bell keeper")
	_check(time >= 150.0 and time <= 265.0, "combat duration allows a three to five minute first run")
	_print_run(game, time)
	_pointer(game, 1, game.AGAIN.get_center(), true)
	_check(game.formation_order != initial, "retry reshuffles the intermediate fights")
	_check(game.phase == game.Phase.READY and game.room == 0 and game.hp == 100 and game.boons.is_empty(), "retry resets the run")
	_pointer(game, 1, game.ENTER.get_center(), true)
	for i in range(2200):
		game.advance(0.05, Vector2.ZERO, false, false)
		if game.phase == game.Phase.LOSE:
			break
	_check(game.phase == game.Phase.LOSE, "standing still without defense loses the run")
	_pointer(game, 1, game.RETURN.get_center(), true)
	await scene_changed
	_check(current_scene != null and current_scene.scene_file_path == LIBRARY, "results return to the library")
	if failures.is_empty():
		print("BELFRY PASS")
		quit()
	else:
		for failure in failures:
			push_error("BELFRY FAIL " + failure)
		quit(1)

func _pointer(game: Control, id: int, point: Vector2, pressed: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = id
	touch.position = point
	touch.pressed = pressed
	game._gui_input(touch)

func _fight(game: Control) -> float:
	var duration := 0.0
	while game.phase == game.Phase.COMBAT and duration < 140.0:
		var nearest: Dictionary = {}
		var gap := INF
		for foe in game.enemies:
			var distance: float = game.hero.distance_to(foe.point)
			if distance < gap:
				gap = distance
				nearest = foe
		var move := Vector2.ZERO
		var dash := false
		if not nearest.is_empty():
			var direction: Vector2 = game.hero.direction_to(nearest.point)
			if gap > 16.0:
				move = direction
			dash = nearest.windup > 0.0 and nearest.windup < 0.16 and gap < 47.0 and game.dash_cd <= 0.0
			if dash:
				move = -direction.rotated(0.46)
		game.advance(0.05, move, gap < 34.0, dash)
		duration += 0.05
	return duration

func _print_run(game: Control, duration: float) -> void:
	print("BELFRY RUN hp=%d, kills=%d, dodges=%d, boon_uses=%d, combat_seconds=%.1f" % [game.hp, game.kills, game.evasions, game.charged, duration])

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
