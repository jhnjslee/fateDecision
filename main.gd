extends Control

const Flow = preload("res://scripts/day_flow.gd")
const CELL = preload("res://assets/cell.jpg")
const BOOK = preload("res://assets/book.jpg")
const COAST = preload("res://assets/coast.jpg")
const ART = preload("res://assets/cards.jpg")
const TYPE = preload("res://assets/Journal.ttf")
const BROWN := Color("422510")
const FULL := Rect2(0, 0, 1920, 1080)
const ICONS := {
	"roll": 0, "dropped_key": 1, "sleepy_guard": 2, "prepare": 3, "hidden_key": 1,
	"prisoner": 2, "echo": 7, "tunnel": 3, "drain": 3, "current": 13, "guide": 7,
	"channel": 11, "wharf": 7, "departure": 12, "signal": 7, "passage": 15,
	"reinforce": 9, "wheel": 10, "diversion": 10, "unlock": 1, "armory": 8,
	"patrol": 9, "bypass": 11, "checkpoint": 9, "gate": 11, "dawn": 12,
	"fisher": 13, "rope": 13, "net": 13, "search": 9, "loading": 14, "manifest": 15,
	"stowaway": 14, "sail": 12, "empty": 6
}
const GOLD := Color("edc17a")
const PAPER := Color("f4e6c8")
const MINT := Color("89ddc6")
const RED := Color("ff9c88")
const DIM := Color("9dbabe")
const INK := Color("0b222b")
const TIMES := ["아침", "오후", "저녁", "밤"]
const PLACES := ["지하 감옥", "왕국 내부", "왕국 항구"]
const GOALS := {
	"secret": "죄수와 함께 숨은 통로를 찾아라.",
	"sewer": "죄수를 따라 급류를 피해라.",
	"smuggler": "밀수선이 떠나기 전에 신호를 보내라.",
	"key": "내일 아침까지 탈출 수단을 확보하라.",
	"escort": "증원군보다 먼저 마차를 멈춰라.",
	"castle": "성문을 넘어라. 교대 중에는 검을 훔칠 수 있다.",
	"ship": "검문을 피해 선적 전에 화물 정보를 얻어라.",
	"port": "어부가 떠나기 전에 밧줄을 찾아라."
}
var sound := AudioStreamPlayer.new()
var bell := AudioStreamPlayer.new()
var game := Flow.new()
var chosen := -1
var picks := []
var page: Control
var resumable := false
var save_error := false

func _ready() -> void:
	sound.stream = preload("res://assets/paper.wav")
	bell.stream = preload("res://assets/chime.wav")
	add_child(sound)
	add_child(bell)
	theme = Theme.new()
	theme.default_font = TYPE
	resumable = game.restore()
	main_menu()

func clear_page() -> void:
	if page:
		remove_child(page)
		page.queue_free()
	page = Control.new()
	add_child(page)

func style(bg: Color, edge: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = edge
	box.set_border_width_all(2)
	box.set_corner_radius_all(4)
	return box

func place(node: Control, rect: Rect2) -> void:
	node.position = rect.position
	node.size = rect.size
	page.add_child(node)

func panel(rect: Rect2, bg: Color, edge := Color.TRANSPARENT) -> void:
	var surface := Panel.new()
	surface.add_theme_stylebox_override("panel", style(bg,edge))
	place(surface,rect)

func label_at(value: String, rect: Rect2, px: int, color := PAPER, center := false) -> void:
	var text := Label.new()
	text.text = value
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if color != BROWN:
		text.add_theme_color_override("font_shadow_color", Color.BLACK)
		text.add_theme_constant_override("shadow_offset_y", 2)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.language = "ko"
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if center:
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.add_theme_font_size_override("font_size",px)
	text.add_theme_color_override("font_color",color)
	place(text,rect)

func button(value: String, rect: Rect2, callback: Callable, active := false, enabled := true, px := 28) -> Button:
	var control := Button.new()
	control.text = value
	control.disabled = not enabled
	control.add_theme_font_size_override("font_size",px)
	control.add_theme_stylebox_override("normal",style(GOLD if active else Color("102420ed"), GOLD if active else Color("aa8450")))
	control.add_theme_stylebox_override("hover",style(PAPER if active else Color("2c4741"),MINT))
	control.add_theme_stylebox_override("disabled",style(INK,Color("28434b")))
	control.add_theme_color_override("font_color",INK if active else PAPER)
	control.add_theme_color_override("font_focus_color", INK if active else PAPER)
	control.add_theme_color_override("font_hover_color",INK if active else MINT)
	control.add_theme_color_override("font_disabled_color",DIM)
	control.pressed.connect(sound.play.bind(0.0))
	control.pressed.connect(callback)
	place(control,rect)
	return control

func picture(texture: Texture2D, rect: Rect2, region := Rect2()) -> TextureRect:
	var image := TextureRect.new()
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if region.has_area():
		var crop := AtlasTexture.new()
		crop.atlas = texture
		crop.region = Rect2(region.position * texture.get_size(), region.size * texture.get_size())
		image.texture = crop
	else:
		image.texture = texture
	place(image, rect)
	return image

func icon(index: int, rect: Rect2) -> void:
	var region := Rect2((index % 4) * 0.25 + 0.007, floori(index / 4.0) * 0.25 + 0.007, 0.236, 0.236)
	if index == 2:
		region.size.y = 0.133
	picture(ART, rect, region)

func fade(node: Control, delay := 0.0) -> void:
	node.modulate.a = 0
	node.create_tween().tween_property(node, "modulate:a", 1.0, 0.28).set_delay(delay)

func main_menu() -> void:
	clear_page()
	var backdrop := picture(COAST, FULL, Rect2(0, 0.51, 1, 0.48))
	backdrop.pivot_offset = FULL.size / 2
	var drift := backdrop.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	drift.tween_property(backdrop, "scale", Vector2(1.035, 1.035), 12.0)
	drift.tween_property(backdrop, "scale", Vector2.ONE, 12.0)

	var shade := Gradient.new()
	shade.offsets = PackedFloat32Array([0.0, 0.36, 0.78, 1.0])
	shade.colors = PackedColorArray([Color("05100ef9"), Color("05100ee6"), Color("05100e24"), Color("05100e00")])
	var shade_texture := GradientTexture2D.new()
	shade_texture.width = 256
	shade_texture.height = 144
	shade_texture.gradient = shade
	shade_texture.fill_to = Vector2(1, 0)
	picture(shade_texture, FULL)

	label_at("F A T E    E D I T O R", Rect2(154, 158, 780, 70), 32, GOLD)
	label_at("운명 편집자", Rect2(143, 235, 920, 150), 120)
	panel(Rect2(156, 420, 415, 2), Color("bc9457"))
	var new_game := button("새 모험", Rect2(156, 488, 415, 86), setup, not resumable, true, 35)
	var resume := button("이어하기", Rect2(156, 590, 415, 86), render, resumable, resumable, 35)
	button("운명 기록", Rect2(156, 692, 415, 80), show_log.bind(true), false, not game.records.is_empty(), 30)
	if not OS.has_feature("web"):
		button("종료", Rect2(156, 789, 415, 72), get_tree().quit)
	var default_action := resume if resumable else new_game
	default_action.grab_focus()
	fade(page)

func setup() -> void:
	clear_page()
	picture(BOOK, FULL)
	label_at("사형 집행 전날", Rect2(320, 166, 570, 95), 57, BROWN, true)
	picture(CELL, Rect2(360, 299, 490, 311), Rect2(0.53, 0, 0.47, 0.57))
	label_at("해적 검사", Rect2(325, 635, 560, 76), 45, BROWN, true)
	label_at("내일 아침, 형이 집행된다.
사흘 안에 왕국을 떠나라.", Rect2(320, 723, 570, 116), 32, BROWN, true)
	label_at("시작 덱", Rect2(1030, 171, 560, 92), 55, BROWN, true)
	for i in 2:
		var y := 315 + 263 * i
		icon(4 + i, Rect2(1045, y, 137, 137))
		label_at(["시간 왜곡 6 · 충돌 4", "시간 왜곡 5 · 충돌 5"][i], Rect2(1212, y, 378, 52), 27, BROWN)
		button(["간수의 열쇠", "죄수의 비밀"][i], Rect2(1210, y + 61, 340, 77), ask_start.bind(i == 1))
	label_at("돌아가기", Rect2(1175, 831, 270, 70), 29, BROWN, true)
	hit_area(Rect2(1175, 831, 270, 70), main_menu)
	fade(page)

func ask_start(secret: bool) -> void:
	if resumable:
		var dialog := ConfirmationDialog.new()
		dialog.dialog_text = "진행 중인 모험을 새 초안으로 덮어쓸까요?"
		dialog.confirmed.connect(begin.bind(secret))
		page.add_child(dialog)
		dialog.popup_centered()
	else:
		begin(secret)

func begin(secret: bool) -> void:
	game.start(secret)
	persist()
	fade(page)

func persist() -> void:
	save_error = game.save_run() != OK
	resumable = game.state.phase != "end"
	cancel()

func cancel() -> void:
	chosen = -1
	picks.clear()
	render()

func select_card(index: int) -> void:
	chosen = index
	picks.clear()
	render()

func target(index: int) -> void:
	if picks.has(index):
		picks.erase(index)
	else:
		picks.append(index)
	render()

func apply_edit() -> void:
	game.apply(chosen,picks)
	persist()

func advance() -> void:
	if game.state.phase == "edit":
		game.commit_day()
		bell.play()
	elif game.state.phase == "report":
		game.state.day += 1
		game.open_day()
	persist()

func hit_area(rect: Rect2, action: Callable) -> void:
	var hit := button("", rect, action)
	hit.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	hit.add_theme_stylebox_override("hover", style(Color("ffeeaa19"), GOLD))
	hit.add_theme_stylebox_override("pressed", style(Color("ffde7040"), PAPER))

func show_log(permanent: bool) -> void:
	clear_page()
	picture(BOOK, FULL)
	var s := game.state
	var items := "남겨진 초안   %d" % game.records.size()
	if not permanent:
		items = s.weapon if s.weapon else "무기 없음"
		items += "\n죄수복"
		if s.key:
			items += "\n감방 열쇠 · 첫날 획득"
		if s.get("ally", false):
			items += "\n인연 · 옆방의 죄수"
		if s.stolen:
			items += "\n왕국 수배"
	icon(6 if permanent else 14, Rect2(480, 178, 251, 251))
	label_at(items, Rect2(339, 470, 535, 338), 34, BROWN, true)
	label_at("운명 기록" if permanent else "항해 일지", Rect2(1030, 148, 557, 98), 51, BROWN, true)
	var text := RichTextLabel.new()
	text.add_theme_font_size_override("normal_font_size", 29)
	text.add_theme_color_override("default_color", BROWN)
	text.text = "\n\n".join(game.records if permanent else s.history)
	if text.text.is_empty():
		text.text = "아직 첫날이 저물지 않았다."
	place(text, Rect2(1058, 286, 483, 480))
	button("닫기", Rect2(1150, 830, 300, 70), main_menu if permanent else render)

func render() -> void:
	clear_page()
	var s := game.state
	var editing: bool = s.phase == "edit"
	if s.day == 1:
		picture(CELL, FULL)
	else:
		picture(COAST, FULL, Rect2(0, 0.51 if s.day == 3 else 0, 1, 0.48))
	panel(FULL, Color("04100e58"))
	panel(Rect2(0, 0, 1920, 91), Color("071410dc"))
	label_at("제 1 장     /     %d일 차     ·     %s" % [s.day, PLACES[s.day-1]], Rect2(74, 8, 710, 75), 31, GOLD)
	label_at("체력  %d / 20       금화  0       잉크  %d / 3" % [s.hp, s.ink], Rect2(863, 8, 670, 75), 29)
	button("소지품 · 기록", Rect2(1500, 15, 198, 60), show_log.bind(false), false, true, 24)
	button("메인 메뉴", Rect2(1714, 15, 136, 60), main_menu, false, true, 24)
	var heading: String = GOALS[s.route] if editing else "하루 기록"
	if s.phase == "end":
		heading = "지워진 페이지" if s.failure else "제 1 장 완료   ·   자유항구로"
	label_at(heading, Rect2(72, 115, 1750, 96), 49, RED if s.failure else PAPER)
	var proposal := game.preview(chosen, picks)
	var slots: Array = s.slots if proposal.is_empty() else proposal
	var outcome := game.resolve(slots) if editing else s
	for i in 4:
		var line: String = outcome.lines[i] if i < outcome.lines.size() else "진행 중단"
		event_card(i, slots[i], line, editing)
	if editing:
		edit_bar(proposal, outcome)
	else:
		report()
	if save_error:
		label_at("저장 실패", Rect2(65, 1012, 240, 60), 25, RED)

func event_card(i: int, event: String, line: String, editing: bool) -> void:
	var x := 74 + i * 450
	var enabled: bool = editing and game.targets().has(i) and not game.state.slots.has("empty")
	var selected := picks.has(i)
	var y := 226 if selected else 241
	var frame := Rect2(x, y, 420, 432)
	var edge := GOLD if selected else (MINT if enabled and chosen >= 0 else Color("977149"))
	var start := page.get_child_count()
	panel(frame, Color("20160f"), edge)
	picture(BOOK, Rect2(x+7, y+7, 406, 418), Rect2(0.205, 0.24, 0.245, 0.54))
	icon(ICONS[event], Rect2(x+12, y+12, 396, 205))
	panel(Rect2(x+12, y+12, 126, 47), Color("07100fea"))
	label_at(TIMES[i], Rect2(x+12, y+12, 126, 47), 25, GOLD, true)
	if editing:
		var mark := "선택" if selected else "편집"
		if not enabled:
			mark = "결합" if game.targets().has(i) else "고정"
		panel(Rect2(x+320, y+12, 88, 47), Color("081611ef"))
		label_at(mark, Rect2(x+320, y+12, 88, 47), 23, MINT if enabled else PAPER, true)
	label_at(Flow.EVENTS[event][0], Rect2(x+15, y+224, 390, 72), 37, BROWN, true)
	label_at(line, Rect2(x+27, y+291, 366, 118), 26, BROWN, true)
	if enabled and chosen >= 0:
		hit_area(frame, target.bind(i))
	if not editing:
		for j in range(start, page.get_child_count()):
			fade(page.get_child(j), i * 0.23)

func edit_bar(proposal: Array, outcome: Dictionary) -> void:
	var s := game.state
	panel(Rect2(0, 702, 1920, 378), Color("081310ed"))
	var hint := "카드를 고르고 두 사건을 선택하세요."
	if chosen >= 0:
		hint = "편집할 사건을 선택하세요.    %d / 2" % picks.size()
	if s.ink == 0 or s.slots.has("empty"):
		hint = "오늘의 편집이 끝났다."
	if not proposal.is_empty():
		var a: int = game.targets()[0]
		hint = "%s · %s   →   %s · %s      /      잉크 %d → %d" % [
			Flow.EVENTS[s.slots[a]][0], Flow.EVENTS[s.slots[a+1]][0], Flow.EVENTS[proposal[a]][0],
			Flow.EVENTS[proposal[a+1]][0], s.ink, s.ink-Flow.COST[s.hand[chosen]]]
	label_at(hint, Rect2(75, 710, 1470, 72), 27, GOLD)
	label_at("뽑기 %d    버림 %d" % [s.deck.size(), s.discard.size()], Rect2(1540, 710, 321, 72), 25, DIM, true)
	for i in s.hand.size():
		var warp: bool = s.hand[i] == "warp"
		var cost: int = Flow.COST[s.hand[i]]
		var x: int = 75 + i * 267
		var y := 779 if chosen == i else 794
		var rect := Rect2(x, y, 248, 224)
		panel(rect, Color("19312c") if chosen == i else Color("101e1b"), GOLD if chosen == i else Color("906d41"))
		icon(4 if warp else 5, Rect2(x+10, y+10, 228, 112))
		label_at("시간 왜곡" if warp else "운명의 충돌", Rect2(x, y+122, 248, 54), 29, PAPER, true)
		label_at(("교환" if warp else "결합") + "  ·  %d 잉크" % cost, Rect2(x, y+171, 248, 43), 23, GOLD, true)
		if s.ink >= cost and not s.slots.has("empty"):
			hit_area(rect, select_card.bind(i))
		else:
			panel(rect, Color("06120f99"))
	if chosen >= 0:
		button("편집 적용", Rect2(1450, 806, 394, 105), apply_edit, true, not proposal.is_empty(), 35)
		button("취소", Rect2(1450, 927, 394, 80), cancel)
	else:
		label_at("예상 체력  %d / 20" % outcome.hp, Rect2(1450, 798, 394, 76), 28, MINT, true)
		button("운명 확정", Rect2(1450, 884, 394, 117), advance, true, true, 38)

func report() -> void:
	var s := game.state
	panel(Rect2(0, 715, 1920, 365), Color("071311ef"))
	var summary := "감방 열쇠 획득" if s.key else "내일 아침, 처형장으로 이송된다."
	if s.get("tunnel", false):
		summary = "비밀문 발견  ·  지하 수로"
	if s.day == 2:
		summary = "어시장에서 배편을 구하라."
		if s.stolen:
			summary = "왕국 검 획득  ·  도난품 검문"
		if s.get("ally", false):
			summary = "죄수의 소개  ·  세 번의 신호"
	if s.phase == "end":
		summary = s.failure if s.failure else s.ship + "     /     " + s.weapon
	label_at(summary, Rect2(92, 788, 1280, 180), 36, GOLD)
	if s.phase == "report":
		button("다음 날", Rect2(1430, 835, 405, 106), advance, true, true, 36)
	else:
		button("새 초안", Rect2(1430, 835, 405, 106), setup, true, true, 36)
