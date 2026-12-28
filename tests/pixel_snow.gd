extends SceneTree

const GAME := "res://games/pixel-atelier/snow/Game.tscn"
const LIBRARY := "res://library/Library.tscn"
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	change_scene_to_file(GAME)
	await process_frame
	await process_frame
	var game: Control = current_scene
	game.set_process(false)
	_check(game.phase == game.Phase.PLAN and game.hull == 10, "initial planning")
	_build(game, 0, 2)
	_check(game.towers[2].type == 0 and game.credits == 83, "click places a gun and charges its price")
	_build(game, 0, 2)
	_check(game.towers[2].type == -1 and game.credits == 135, "planning click refunds a matching tower")
	_build(game, 0, 2)
	_build(game, 1, 0)
	_build(game, 2, 5)
	_check(game.towers[5].type == -1 and game.credits == 41, "unaffordable placement leaves the board unchanged")
	var combat_time := _play_wave(game)
	_check(game.phase == game.Phase.PLAN and game.wave == 1, "first wave clears into planning")
	_build(game, 2, 5)
	_build(game, 1, 3)
	if game.credits >= 52:
		_build(game, 0, 7)
	combat_time += _play_wave(game)
	_check(game.phase == game.Phase.PLAN and game.wave == 2, "second wave clears into planning")
	_check(game.combo_hits > 0, "chilled enemies take mortar combo damage")
	_build(game, 2, 6)
	_build(game, 1, 8)
	combat_time += _play_wave(game)
	_check(game.phase == game.Phase.WON and game.hull > 0, "mixed defense repels the jammers")
	_check(combat_time >= 135.0 and combat_time <= 240.0, "combat duration leaves time for planning in the first five minutes")
	print("SNOW MIXED RUN hull=%d, destroyed=%d, combos=%d, combat_seconds=%.1f" % [game.hull, game.destroyed, game.combo_hits, combat_time])
	game._click(Vector2(750, 698))
	_check(game.phase == game.Phase.PLAN and game.hull == 10 and game.credits == 135 and game.combo_hits == 0, "retry resets the board")
	_play_wave(game)
	_check(game.phase == game.Phase.LOST, "unprotected beacon loses its hull")
	game._click(Vector2(1162, 696))
	await process_frame
	await process_frame
	_check(current_scene != null and current_scene.scene_file_path == LIBRARY, "results return to the library")
	if failures.is_empty():
		print("SNOW PASS")
		quit(0)
	else:
		for failure in failures:
			push_error("SNOW FAIL " + failure)
		quit(1)

func _build(game: Control, kind: int, slot: int) -> void:
	game._click(Vector2(1500, 265 + kind * 127))
	game._click(game.MAP_ORIGIN + game.PADS[slot] * game.MAP_SCALE)

func _play_wave(game: Control) -> float:
	game._click(Vector2(1650, 878))
	var steps := 0
	while game.phase == game.Phase.ASSAULT and steps < 3600:
		game.advance(0.05)
		steps += 1
	return steps * 0.05

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
