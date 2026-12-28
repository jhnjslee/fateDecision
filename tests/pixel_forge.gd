extends SceneTree

const GAME := "res://games/pixel-atelier/forge/Game.tscn"
const LIBRARY := "res://library/Library.tscn"
const BATTLE := preload("res://games/pixel-atelier/forge/battle.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(25).timeout.connect(_timeout)
	seed(63307)
	change_scene_to_file(GAME)
	await scene_changed
	var game = current_scene
	_click(game.ui.get_node("Start"))
	assert(game.phase == "battle")
	assert(game.battle.health == BATTLE.MAX_HEALTH and game.battle.hand.size() == 5)
	var key := InputEventKey.new()
	key.keycode = KEY_1
	key.pressed = true
	root.push_input(key, true)
	assert(game.battle.block == 7 and game.battle.attack_value("hammer") == 14)
	assert(game.battle.energy == 2)
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--forge-screenshot="):
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_png(argument.trim_prefix("--forge-screenshot=")) == OK)
	_click(game.ui.get_node("Play0"))
	assert(game.battle.enemy_health == 11 and game.ui.get_node("Play0").disabled)
	_click(game.ui.get_node("EndTurn"))
	await create_timer(0.28).timeout
	assert(game.battle.turn == 2 and game.battle.health == 34)
	assert(game.battle.ember == 1 and game.battle.blocked_damage == 7)
	_click(game.ui.get_node("Play3"))
	_click(game.ui.get_node("Play3"))
	await create_timer(0.45).timeout
	assert(game.phase == "reward")
	_click(game.ui.get_node("Rewardbrand"))
	assert(game.phase == "route" and game.battle.deck.count("brand") == 1)
	_click(game.ui.get_node("Routechimney"))
	assert(game.phase == "battle" and game.battle.elite and game.battle.hand[0] == "brand")
	assert(game.battle.health == 29 and game.battle.enemy_max == 48)
	assert(game.battle.attack_value("brand") == 20)
	await _duel(game)
	assert(game.phase == "won" and game.battle.health > 0 and game.battle.enemy_health == 0)
	_click(game.ui.get_node("Retry"))
	assert(game.phase == "battle" and game.battle.health == 34 and game.battle.deck.size() == 10)
	# Leaving every attack unanswered reaches the loss screen in five turns.
	for _i in 5:
		_click(game.ui.get_node("EndTurn"))
		await create_timer(0.28).timeout
	await create_timer(0.45).timeout
	assert(game.phase == "lost")
	_click(game.ui.get_node("Retry"))
	await _duel(game)
	assert(game.phase == "reward")
	_click(game.ui.get_node("Rewardmirror"))
	_click(game.ui.get_node("Routeworkshop"))
	assert(game.battle.armor == 6 and game.battle.enemy_max == 56)
	assert(game.battle.health == 34 and game.battle.hand[0] == "mirror")
	_click(game.ui.get_node("Library"))
	await scene_changed
	assert(current_scene.scene_file_path == LIBRARY)
	print("PIXEL FORGE PASS")
	quit()


func _duel(game: Control) -> void:
	for _i in 12:
		if game.phase != "battle":
			return
		for _play in 6:
			var card_index := _pick_combat_card(game.battle)
			if card_index < 0 or game.busy:
				break
			_click(game.ui.get_node("Play%d" % card_index))
		if game.busy:
			await create_timer(0.45).timeout
		else:
			_click(game.ui.get_node("EndTurn"))
			await create_timer(0.68).timeout


func _pick_combat_card(battle: RefCounted) -> int:
	var attack_index := -1
	var attack_value := 0
	var guard_index := -1
	var guard_value := 0
	var incoming: int = battle.intent().get("attack", 0)
	for index: int in battle.hand.size():
		if not battle.can_play(index):
			continue
		var card_id: String = battle.hand[index]
		var attack: int = battle.attack_value(card_id)
		if attack >= battle.enemy_health + battle.armor:
			return index
		if attack > attack_value:
			attack_value = attack
			attack_index = index
		var guard: int = BATTLE.CARDS[card_id].get("block", 0)
		if guard > guard_value:
			guard_value = guard
			guard_index = index
	if guard_index >= 0 and attack_value < 20 and battle.block < incoming and (battle.block == 0 or incoming >= 14):
		return guard_index
	return attack_index


func _click(button: Button) -> void:
	assert(is_instance_valid(button) and not button.disabled)
	var center := button.get_global_transform_with_canvas() * (button.size / 2.0)
	var move := InputEventMouseMotion.new()
	move.position = center
	move.global_position = center
	root.push_input(move, true)
	var event := InputEventMouseButton.new()
	event.position = center
	event.global_position = center
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	root.push_input(event, true)
	var release := event.duplicate() as InputEventMouseButton
	release.pressed = false
	root.push_input(release, true)


func _timeout() -> void:
	push_error("PIXEL FORGE did not finish")
	quit(1)
