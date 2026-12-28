extends Control

const BATTLE := preload("res://games/pixel-atelier/forge/battle.gd")
const ART := preload("res://games/pixel-atelier/forge/forge_art.gd")
const ICON := preload("res://games/pixel-atelier/forge/card_icon.gd")
const EFFECTS := preload("res://games/pixel-atelier/forge/effects.gd")
const FONT := preload("res://shared/assets/Journal.ttf")
const LIBRARY := "res://library/Library.tscn"
const VIEW := Vector2(1920, 1080)

const PAPER := Color("fff1df")
const MUTED := Color("c5afb1")
const SMOKE := Color("95838e")
const GOLD := Color("ffb77c")
const TEAL := Color("94ddcf")
const LILAC := Color("d6b4e8")
const RED := Color("ff947e")
const PANEL := Color("251f2b")
const BORDER := Color("59404c")

var battle := BATTLE.new()
var artist := ART.new()
var effects := EFFECTS.new()
var phase := "menu"
var message := ""
var message_tone := PAPER
var busy := false
var ui: Control
var feedback: Label


func _ready() -> void:
	theme = Theme.new()
	theme.default_font = FONT
	var stage := SubViewport.new()
	stage.size = ART.PIXEL_SIZE
	stage.disable_3d = true
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	stage.add_child(artist)
	add_child(stage)
	var stage_texture := TextureRect.new()
	stage_texture.texture = stage.get_texture()
	stage_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stage_texture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stage_texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_texture.size = VIEW
	add_child(stage_texture)
	add_child(effects)
	_render()


func _input(event: InputEvent) -> void:
	if phase != "battle" or busy or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode >= KEY_1 and event.keycode <= KEY_5:
		get_viewport().set_input_as_handled()
		_play_card(int(event.keycode - KEY_1))
	elif event.keycode == KEY_SPACE:
		get_viewport().set_input_as_handled()
		_end_turn()


func _start() -> void:
	effects.play_effect("select")
	battle.start_run()
	phase = "battle"
	message = "받아치기로 막고 모루 강타를 쓰면 피해가 5 늘어납니다."
	message_tone = PAPER
	busy = false
	_render()


func _play_card(index: int) -> void:
	if phase != "battle" or busy or not battle.can_play(index):
		return
	var result := battle.play(index)
	var card_id: String = result.card
	var card: Dictionary = BATTLE.CARDS[card_id]
	if result.attack > 0:
		var absorbed: int = result.attack - result.dealt
		message = "%s  ·  피해 %d" % [card.title, result.dealt]
		if absorbed > 0 and battle.enemy_health > 0:
			message += "  ·  갑옷에 %d 흡수" % absorbed
		message_tone = GOLD
		artist.strike("attack")
		effects.play_effect("attack")
	elif result.block > 0:
		message = "%s  ·  방어 %d" % [card.title, result.block]
		message_tone = TEAL
		artist.strike("guard")
		effects.play_effect("guard")
	else:
		message = "풀무질  ·  불씨로 다음 공격을 강화합니다."
		message_tone = LILAC
		effects.play_effect("ember")
	if battle.enemy_health == 0:
		_show_outcome()
	else:
		_render()


func _end_turn() -> void:
	if phase != "battle" or busy:
		return
	var intent := battle.intent()
	busy = true
	message = "%s  ·  적의 차례" % intent.title
	message_tone = GOLD
	_render()
	await get_tree().create_timer(0.22).timeout
	var result := battle.finish_turn()
	if result.damage > 0:
		message = "%s  ·  방어 %d  /  받은 피해 %d" % [intent.title, result.absorbed, result.damage]
		message_tone = RED
		artist.strike("hurt")
		effects.play_effect("hurt")
	elif result.perfect:
		message = "완벽 방어  ·  피해 %d 차단" % result.absorbed
		if result.kindled:
			message += "  /  불씨 +1"
		if result.reflected > 0:
			message += "  /  반격 %d" % result.reflected
		message_tone = TEAL
		artist.strike("parry")
		effects.play_effect("parry")
	else:
		message = "%s  ·  적이 갑옷 %d 획득" % [intent.title, result.plates]
		message_tone = TEAL
		effects.play_effect("guard")
	busy = false
	if battle.health == 0 or battle.enemy_health == 0:
		_show_outcome()
	else:
		_render()


func _show_outcome() -> void:
	busy = true
	_render()
	await get_tree().create_timer(0.39).timeout
	if battle.health == 0:
		phase = "lost"
	elif battle.elite:
		phase = "won"
	else:
		phase = "reward"
	busy = false
	_render()


func _choose_reward(card_id: String) -> void:
	if phase != "reward" or not battle.add_reward(card_id):
		return
	effects.play_effect("select")
	phase = "route"
	_render()


func _choose_route(route_id: String) -> void:
	if phase != "route" or not battle.approach_elite(route_id):
		return
	phase = "battle"
	message = "%s을 첫 손패에 넣었습니다. 적의 예고를 살피세요." % BATTLE.CARDS[battle.reward].title
	message_tone = PAPER
	effects.play_effect("ember")
	_render()


func _leave() -> void:
	get_tree().change_scene_to_file.call_deferred(LIBRARY)


func _render() -> void:
	if is_instance_valid(ui):
		ui.hide()
		ui.queue_free()
	ui = Control.new()
	ui.name = "Interface"
	ui.size = VIEW
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui)
	artist.phase = phase
	artist.elite = battle.elite
	artist.enemy_alive = phase == "menu" or battle.enemy_health > 0
	match phase:
		"menu": _menu()
		"battle": _battle_screen()
		"reward": _reward_screen()
		"route": _route_screen()
		_: _result_screen()


func _menu() -> void:
	_panel(ui, Rect2(0, 0, 1920, 1080), Color("2117253d"))
	_panel(ui, Rect2(0, 0, 810, 1080), Color("1c1724eb"))
	_panel(ui, Rect2(810, 0, 3, 1080), Color("62444a"))
	_leave_button()
	_icon(ui, "hammer", Rect2(100, 143, 114, 100), GOLD, 7)
	_text(ui, "턴제 덱빌딩  ·  3~5분", Rect2(110, 252, 645, 46), 32, GOLD)
	_text(ui, "황혼의\n대장간", Rect2(105, 302, 660, 243), 108, PAPER)
	_panel(ui, Rect2(111, 571, 522, 2), BORDER)
	_text(ui, "해가 지면 빈 갑옷이 걷기 시작한다.\n망치를 들고 마지막 불씨를 지켜라.", Rect2(110, 597, 670, 117), 36, MUTED)
	_action("Start", "대장간 지키기", Rect2(110, 760, 505, 91), _start, GOLD, 39)
	_text(ui, "카드를 클릭하거나 터치해 사용하세요.\n키보드  1~5 카드  ·  Space 턴 종료", Rect2(110, 875, 674, 100), 28, MUTED)


func _battle_screen() -> void:
	_header()
	_vitals()
	_intent_panel()
	_panel(ui, Rect2(320, 621, 1280, 58), Color("231b27ef"), BORDER)
	feedback = _text(ui, message, Rect2(339, 628, 1242, 44), 31, message_tone, HORIZONTAL_ALIGNMENT_CENTER)
	_panel(ui, Rect2(0, 688, 1920, 392), Color("1c1824"))
	_panel(ui, Rect2(0, 688, 1920, 4), Color("82554e"))
	_panel(ui, Rect2(239, 729, 2, 310), BORDER)
	_panel(ui, Rect2(1664, 729, 2, 310), BORDER)
	_hand_sidebar()
	var count := battle.hand.size()
	var card_width := 246.0
	var spacing := 13.0
	var total := count * (card_width + spacing) - spacing
	var start_x := 952.0 - total / 2.0
	for index in count:
		var card_id := battle.hand[index]
		var card := _card(ui, card_id, Rect2(start_x + index * (card_width + spacing), 746, card_width, 285), _play_card.bind(index), str(index + 1), not battle.can_play(index) or busy)
		card.name = "Play%d" % index
		card.mouse_entered.connect(_preview.bind(card_id))
		card.mouse_exited.connect(_restore_feedback)
	if count == 0:
		_text(ui, "손패를 모두 사용했습니다.", Rect2(265, 804, 1365, 80), 38, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	var end_button := _action("EndTurn", "턴 종료", Rect2(1693, 813, 194, 82), _end_turn, GOLD, 35)
	end_button.disabled = busy or battle.enemy_health <= 0 or battle.health <= 0
	_text(ui, "Space", Rect2(1693, 908, 194, 50), 26, MUTED, HORIZONTAL_ALIGNMENT_CENTER)


func _header() -> void:
	_panel(ui, Rect2(0, 0, 1920, 99), Color("211b28f8"))
	_panel(ui, Rect2(0, 96, 1920, 3), BORDER)
	_icon(ui, "hammer", Rect2(42, 17, 67, 63), GOLD, 4)
	_text(ui, "황혼의 대장간", Rect2(119, 20, 525, 56), 35, PAPER)
	var stage := "최종전  ·  유령 기사" if battle.elite else "첫 전투  ·  녹슨 갑옷"
	_text(ui, stage, Rect2(628, 20, 664, 58), 31, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_leave_button()


func _vitals() -> void:
	var player_box := Rect2(100, 130, 440, 145)
	_stat_box(player_box, "대장장이", battle.health, BATTLE.MAX_HEALTH, RED)
	_text(ui, "방어 %d     불씨 %d" % [battle.block, battle.ember], Rect2(player_box.position + Vector2(25, 97), Vector2(390, 42)), 28, TEAL)
	var enemy_box := Rect2(1370, 211, 450, 125)
	var enemy_name := "유령 기사" if battle.elite else "녹슨 갑옷"
	_stat_box(enemy_box, enemy_name, battle.enemy_health, battle.enemy_max, GOLD)
	_text(ui, "갑옷 %d" % battle.armor, Rect2(enemy_box.position + Vector2(23, 83), Vector2(401, 35)), 25, MUTED)


func _stat_box(area: Rect2, title: String, current: int, maximum: int, tone: Color) -> void:
	_panel(ui, area, Color("211a28ef"), BORDER)
	_text(ui, title, Rect2(area.position + Vector2(23, 14), Vector2(236, 48)), 32, PAPER)
	_text(ui, "%d / %d" % [current, maximum], Rect2(area.position + Vector2(area.size.x - 191, 14), Vector2(165, 48)), 35, tone, HORIZONTAL_ALIGNMENT_RIGHT)
	_panel(ui, Rect2(area.position + Vector2(23, 69), Vector2(area.size.x - 46, 10)), Color("583943"))
	if current > 0:
		_panel(ui, Rect2(area.position + Vector2(23, 69), Vector2(floorf((area.size.x - 46) * current / maximum), 10)), tone)


func _intent_panel() -> void:
	var action := battle.intent()
	var attack: int = action.get("attack", 0)
	var detail := "갑옷 %d 획득" % action.get("armor", 0)
	var color := TEAL
	if attack > 0:
		var predicted := maxi(0, attack - battle.block)
		detail = "공격 %d   ·   예상 피해 %d" % [attack, predicted]
		color = RED if predicted > 0 else TEAL
	_panel(ui, Rect2(1363, 111, 465, 91), Color("321f2bef"), color.darkened(0.37))
	_text(ui, "예고  ·  %s" % action.title, Rect2(1385, 117, 420, 37), 27, MUTED)
	_text(ui, detail, Rect2(1385, 154, 420, 43), 32, color)


func _hand_sidebar() -> void:
	_text(ui, "%d번째 턴" % battle.turn, Rect2(37, 743, 176, 54), 34, PAPER)
	_text(ui, "에너지 %d / %d" % [battle.energy, BATTLE.ENERGY_PER_TURN], Rect2(37, 803, 182, 44), 28, GOLD)
	for i in BATTLE.ENERGY_PER_TURN:
		var tone := GOLD if i < battle.energy else BORDER
		_panel(ui, Rect2(37 + i * 51, 856, 38, 9), tone)
	_text(ui, "뽑을 카드  %d" % battle.draw_pile.size(), Rect2(37, 930, 183, 37), 26, MUTED)
	_text(ui, "버린 카드  %d" % battle.discard.size(), Rect2(37, 976, 183, 37), 26, MUTED)


func _preview(card_id: String) -> void:
	if busy or not is_instance_valid(feedback):
		return
	var card: Dictionary = BATTLE.CARDS[card_id]
	if card.cost > battle.energy:
		feedback.text = "에너지가 %d 필요합니다." % card.cost
		feedback.add_theme_color_override("font_color", MUTED)
	elif card.has("attack"):
		var attack := battle.attack_value(card_id)
		var absorbed := mini(attack, battle.armor)
		feedback.text = "%s  ·  공격 %d" % [card.title, attack]
		if absorbed > 0:
			feedback.text += "  /  갑옷 흡수 %d" % absorbed
		feedback.add_theme_color_override("font_color", GOLD)


func _restore_feedback() -> void:
	if is_instance_valid(feedback):
		feedback.text = message
		feedback.add_theme_color_override("font_color", message_tone)


func _reward_screen() -> void:
	_choice_backdrop("녹슨 갑옷을 쓰러뜨렸습니다", "카드 한 장을 덱에 넣으세요. 다음 전투의 첫 손에 들어옵니다.")
	for index in BATTLE.REWARDS.size():
		var card_id: String = BATTLE.REWARDS[index]
		var option := _card(ui, card_id, Rect2(402 + index * 385, 520, 346, 323), _choose_reward.bind(card_id), "고르기", false)
		option.name = "Reward" + card_id


func _route_screen() -> void:
	_choice_backdrop("어느 길로 갈까요?", "유령 기사가 마지막 불씨를 노립니다. 한 길을 골라 맞서세요.")
	_route_option("workshop", "수리 작업장", "체력 9 회복", "유령 기사가 갑옷 6을 두르고 기다립니다.", Rect2(348, 537, 590, 231), TEAL)
	_route_option("chimney", "오래된 굴뚝", "체력 5 소모  ·  불씨 +1", "유령 기사의 최대 체력이 8 줄어듭니다.", Rect2(982, 537, 590, 231), GOLD)
	_text(ui, "현재 체력 %d / %d    ·    덱에 넣은 카드  %s" % [battle.health, BATTLE.MAX_HEALTH, BATTLE.CARDS[battle.reward].title], Rect2(303, 814, 1314, 56), 34, PAPER, HORIZONTAL_ALIGNMENT_CENTER)


func _route_option(id: String, title: String, gain: String, description: String, area: Rect2, tone: Color) -> void:
	var button := _action("Route" + id, "", area, _choose_route.bind(id), tone, 40)
	_text(button, title, Rect2(30, 22, area.size.x - 60, 61), 44, PAPER)
	_text(button, gain, Rect2(30, 92, area.size.x - 60, 54), 36, tone)
	_text(button, description, Rect2(30, 153, area.size.x - 60, 53), 29, MUTED)


func _result_screen() -> void:
	var won := phase == "won"
	var title := "불씨를 지켰습니다" if won else "대장간의 불이 꺼졌습니다"
	var outcome := "바닥에 떨어진 갑옷이 식고, 마지막 불씨가 새벽을 비춥니다." if won else "갑옷들이 빼앗은 불씨를 들고 어둠 속으로 돌아갑니다."
	_choice_backdrop(title, outcome)
	var history := "전투 %d턴  ·  막은 피해 %d" % [battle.rounds, battle.blocked_damage]
	_text(ui, history, Rect2(303, 538, 1314, 68), 40, GOLD if won else MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	if not battle.reward.is_empty():
		var path := "수리 작업장" if battle.route == "workshop" else "오래된 굴뚝"
		_text(ui, "%s  ·  %s" % [BATTLE.CARDS[battle.reward].title, path], Rect2(303, 615, 1314, 58), 32, PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	_action("Retry", "다시 시작", Rect2(527, 739, 420, 86), _start, GOLD, 38)
	_action("ResultLibrary", "라이브러리로", Rect2(974, 739, 420, 86), _leave, TEAL, 38)


func _choice_backdrop(title: String, subtitle: String) -> void:
	_panel(ui, Rect2(0, 0, 1920, 1080), Color("21172591"))
	_panel(ui, Rect2(256, 272, 1408, 638), Color("201a28f4"), Color("9c6756"))
	_panel(ui, Rect2(615, 272, 690, 4), GOLD)
	_text(ui, title, Rect2(293, 321, 1334, 100), 68, PAPER, HORIZONTAL_ALIGNMENT_CENTER)
	_text(ui, subtitle, Rect2(293, 430, 1334, 62), 35, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	_leave_button()


func _leave_button() -> void:
	_action("Library", "라이브러리로", Rect2(1646, 20, 233, 59), _leave, TEAL, 27)


func _card(parent: Control, card_id: String, area: Rect2, pressed: Callable, key: String, disabled: bool) -> Button:
	var card: Dictionary = BATTLE.CARDS[card_id]
	var accent := GOLD if card.type == "공격" else TEAL if card.type == "방어" else LILAC
	var tint := accent.darkened(0.43) if disabled else accent
	var button := _button(parent, "", area, pressed, accent, 32)
	button.disabled = disabled
	_panel(button, Rect2(5, 5, area.size.x - 10, 4), tint)
	_panel(button, Rect2(14, 16, 42, 42), tint.darkened(0.69), tint.darkened(0.28))
	_text(button, str(card.cost), Rect2(14, 16, 42, 41), 29, PAPER if not disabled else MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	_text(button, card.type, Rect2(70, 18, area.size.x - 85, 38), 25, tint, HORIZONTAL_ALIGNMENT_RIGHT)
	_panel(button, Rect2(16, 66, area.size.x - 32, 95), tint.darkened(0.82), tint.darkened(0.68))
	_panel(button, Rect2(area.size.x / 2.0 - 68, 77, 136, 73), tint.darkened(0.75))
	_icon(button, card_id, Rect2(16, 66, area.size.x - 32, 95), tint, 6)
	_text(button, card.title, Rect2(11, 163, area.size.x - 22, 47), 34, PAPER if not disabled else MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	var body: String = card.body
	if phase == "battle" and card.has("attack"):
		var attack := battle.attack_value(card_id)
		if attack > card.attack:
			body = "피해 %d  ·  강화 +%d" % [attack, attack - card.attack]
	_text(button, body, Rect2(9, 208, area.size.x - 18, 58), 27, MUTED if not disabled else SMOKE, HORIZONTAL_ALIGNMENT_CENTER)
	if key.length() == 1:
		_text(button, key, Rect2(9, area.size.y - 25, area.size.x - 18, 22), 19, SMOKE, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_text(button, key, Rect2(9, area.size.y - 43, area.size.x - 18, 35), 26, tint, HORIZONTAL_ALIGNMENT_CENTER)
	return button


func _action(id: String, title: String, area: Rect2, pressed: Callable, accent: Color, font_size: int) -> Button:
	var button := _button(ui, title, area, pressed, accent, font_size)
	button.name = id
	return button


func _button(parent: Control, title: String, area: Rect2, pressed: Callable, accent: Color, font_size: int) -> Button:
	var button := Button.new()
	button.position = area.position
	button.size = area.size
	button.text = title
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", PAPER)
	button.add_theme_color_override("font_hover_color", accent.lightened(0.29))
	button.add_theme_color_override("font_disabled_color", SMOKE)
	button.add_theme_stylebox_override("normal", _surface(PANEL, accent.darkened(0.42)))
	button.add_theme_stylebox_override("hover", _surface(accent.darkened(0.76), accent))
	button.add_theme_stylebox_override("pressed", _surface(accent.darkened(0.59), accent.lightened(0.4)))
	button.add_theme_stylebox_override("disabled", _surface(Color("231e29"), BORDER))
	button.add_theme_stylebox_override("focus", _surface(Color.TRANSPARENT, accent.lightened(0.23)))
	button.pressed.connect(pressed)
	parent.add_child(button)
	return button


func _icon(parent: Control, glyph: String, area: Rect2, tone: Color, pixel: int) -> void:
	var icon := ICON.new()
	icon.position = area.position
	icon.size = area.size
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.glyph = glyph
	icon.accent = tone
	icon.pixel = pixel
	parent.add_child(icon)


func _panel(parent: Control, area: Rect2, color: Color, border: Color = Color.TRANSPARENT) -> void:
	var panel := Panel.new()
	panel.position = area.position
	panel.size = area.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _surface(color, border))
	parent.add_child(panel)


func _text(parent: Control, content: String, area: Rect2, pixels: int, color: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = content
	label.position = area.position
	label.size = area.size
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", pixels)
	parent.add_child(label)
	return label


func _surface(color: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	if border.a > 0.0:
		style.set_border_width_all(2)
	return style
