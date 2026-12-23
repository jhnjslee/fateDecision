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
const ROSE = preload("res://assets/rose.png")
const Sparks = preload("res://scripts/sparks.gd")
const Fate = preload("res://scripts/fates.gd")
var new_slot := 0
var hero := 0
var volume := 75
var motion := true
var timed := true
var countdown: Label
var rolling := false
var remaining := 0.0
var save_error := false

const PROLOGUE_TITLE := "사형 집행 전날"
const PROLOGUE_TEXT := """왕국의 지하 감옥. 내일 새벽이면 형이 집행된다.
간수는 마지막 순찰을 돌고, 옆방에서는 벽을 긁는 소리가 난다.

두 사건의 순서를 바꿀 만큼의 잉크가 남아 있다.
종이 울리기 전에, 이 밤의 운명을 고쳐 써야 한다."""
var prologue_status: Label
var web_utterance: JavaScriptObject
var web_narration_error: JavaScriptObject

func _ready() -> void:
	sound.stream = preload("res://assets/paper.wav")
	bell.stream = preload("res://assets/chime.wav")
	add_child(sound)
	add_child(bell)
	theme = Theme.new()
	theme.default_font = TYPE
	game.restore()
	var prefs := ConfigFile.new()
	if prefs.load("user://preferences.cfg") == OK:
		volume = prefs.get_value("options","volume",75)
		motion = prefs.get_value("options","motion",true)
		timed = prefs.get_value("options","timed",true)
	mix_audio()
	main_menu()

func clear_page() -> void:
	if is_instance_valid(prologue_status):
		stop_prologue_narration()
		prologue_status = null
	if is_instance_valid(countdown):
		if game.state.phase == "report" and not game.state.decided:
			game.state.remaining = remaining
			save_error = game.save_run() != OK
		countdown = null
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

func label_at(value: String, rect: Rect2, px: int, color := PAPER, center := false) -> Label:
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
	return text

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
	if not motion:
		return
	node.modulate.a = 0
	node.create_tween().tween_property(node, "modulate:a", 1.0, 0.28).set_delay(delay)

func sea() -> void:
	clear_page()
	var bg := picture(COAST, FULL, Rect2(0, 0.51, 1, 0.48))
	bg.pivot_offset = FULL.size / 2
	if motion:
		var drift := bg.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		drift.tween_property(bg, "scale", Vector2(1.045, 1.045), 15.0)
		drift.tween_property(bg, "scale", Vector2.ONE, 15.0)
	var shade := GradientTexture2D.new()
	shade.gradient = Gradient.new()
	shade.gradient.offsets = PackedFloat32Array([0,0.35,0.66,1])
	shade.gradient.colors = PackedColorArray([Color("020d10fc"),Color("051012e8"),Color("07161936"),Color("05161918")])
	shade.width = 640
	shade.height = 360
	picture(shade,FULL)
	if motion:
		var sparks := Sparks.new()
		sparks.ambient = true
		page.add_child(sparks)
	fade(page)

func title(value: String, y: int, px: int, color: Color) -> void:
	var text := label_at(value,Rect2(28,y,900,px*1.45),px,color,true)
	text.add_theme_font_override("font",preload("res://assets/Cinzel.ttf"))
	text.add_theme_constant_override("outline_size",3)
	text.add_theme_color_override("font_outline_color",Color("180a0b"))

func main_menu() -> void:
	sea()
	picture(ROSE,Rect2(378,42,200,200))
	title("Crimson Rose",224,96,PAPER)
	title("P I R A T E S",352,40,GOLD)
	title("F A T E",395,76,PAPER)
	for x in [152,645]:
		panel(Rect2(x,448,159,2),GOLD)
	var active := game.runs.any(func(run: Dictionary) -> bool: return not run.is_empty())
	var first := button("새 모험",Rect2(234,544,488,82),slots_menu.bind(true),not active,not game.load_error,35)
	var resume := button("이어하기",Rect2(234,640,488,82),slots_menu.bind(false),active,active,35)
	button("운명 기록",Rect2(234,736,237,74),show_log.bind(true))
	button("업적",Rect2(485,736,237,74),achievements)
	button("설정",Rect2(234,824,488 if OS.has_feature("web") else 237,74),settings)
	if not OS.has_feature("web"):
		button("종료",Rect2(485,824,237,74),get_tree().quit)
	if game.load_error:
		label_at("저장 파일을 읽지 못했습니다. 원본을 유지합니다.",Rect2(80,931,800,70),26,RED,true)
	elif active:
		resume.grab_focus()
	else:
		first.grab_focus()

func slots_menu(create: bool) -> void:
	sea()
	label_at("새 모험" if create else "이어하기",Rect2(158,105,750,94),63)
	label_at("기록할 항해 일지를 고르세요." if create else "다시 펼칠 항해 일지를 고르세요.",Rect2(162,207,760,61),29,GOLD)
	for i in Flow.SLOT_COUNT:
		var run: Dictionary = game.runs[i]
		var y := 310+i*191
		var rect := Rect2(155,y,880,165)
		panel(rect,Color("091819ee"),Color("956d42"))
		label_at("0%d" % (i+1),Rect2(166,y,129,165),48,GOLD,true)
		if run.is_empty():
			label_at("빈 일지",Rect2(335,y,500,165),33,DIM)
		else:
			var phase: String = {"report":"하루 기록","edit":"편집 중","final":"마지막 선택"}[run.phase]
			label_at("%s    ·    제1장   %d일   %s" % [Fate.NAMES[run.get("hero",0)],run.day,PLACES[run.day-1]],Rect2(320,y+18,705,64),33)
			label_at("%s    체력 %d    잉크 %d      %s" % [phase,run.hp,run.ink,run.get("saved_at","")],Rect2(320,y+85,700,57),25,MINT)
		if create or not run.is_empty():
			hit_area(rect,choose_slot.bind(i,create))
	button("돌아가기",Rect2(155,920,310,78),main_menu)

func choose_slot(index: int, create: bool) -> void:
	if create:
		new_slot = index
		hero = 0
		show_prologue()
	else:
		game.resume_slot(index)
		cancel()

func settings() -> void:
	sea()
	label_at("설정",Rect2(155,132,700,96),65)
	var options := ["효과음    %d%%" % volume,"화면 효과    "+("켜짐" if motion else "꺼짐"),"선택 제한    "+("20초" if timed else "없음")]
	if not OS.has_feature("web"):
		options.append("창 모드" if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else "전체 화면")
	for i in options.size():
		button(options[i],Rect2(155,305+114*i,540,90),toggle.bind(i))
	button("돌아가기",Rect2(155,850,310,78),main_menu)

func toggle(index: int) -> void:
	match index:
		0: volume = (volume+25)%125
		1: motion = not motion
		2: timed = not timed
		3: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
	var config := ConfigFile.new()
	config.set_value("options","volume",volume)
	config.set_value("options","motion",motion)
	config.set_value("options","timed",timed)
	config.save("user://preferences.cfg")
	mix_audio()
	settings()

func mix_audio() -> void:
	AudioServer.set_bus_mute(0,volume==0)
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(0.01,volume/100.0)))

func achievements() -> void:
	sea()
	label_at("업적     %d / %d" % [game.badges.size(),Fate.BADGES.size()],Rect2(155,71,760,110),58)
	var y := 209
	for id in Fate.BADGES:
		var unlocked: bool = id in game.badges
		panel(Rect2(148,y,898,85),Color("08171aed"),GOLD if unlocked else Color("294344"))
		label_at(Fate.BADGES[id][0],Rect2(177,y,300,85),30,GOLD if unlocked else DIM)
		label_at(Fate.BADGES[id][1],Rect2(483,y,555,85),26,PAPER if unlocked else DIM)
		y += 98
	button("돌아가기",Rect2(155,916,310,78),main_menu)

func cycle_hero() -> void:
	hero = (hero+1)%4
	setup()

func show_prologue() -> void:
	clear_page()
	picture(BOOK, FULL)
	panel(FULL, Color("030b0f9c"))
	panel(Rect2(174, 99, 1572, 882), Color("071518ed"), Color("9e784a"))
	label_at("제1장  /  왕국의 지하 감옥", Rect2(264, 144, 1392, 65), 38, GOLD)
	label_at(PROLOGUE_TITLE, Rect2(264, 214, 1392, 123), 90)
	panel(Rect2(266, 365, 196, 3), GOLD)
	label_at(PROLOGUE_TEXT, Rect2(264, 402, 1392, 358), 51)
	prologue_status = label_at("", Rect2(264, 767, 1392, 45), 32, DIM)
	button("다시 듣기", Rect2(264, 837, 440, 94), speak_prologue, false, true, 42)
	button("스토리 건너뛰기", Rect2(1116, 837, 540, 94), setup, true, true, 42)
	fade(page)
	speak_prologue()

func speak_prologue() -> void:
	stop_prologue_narration()
	prologue_status.text = ""
	var narration := PROLOGUE_TITLE + ". " + PROLOGUE_TEXT.replace("\n", " ")
	if OS.has_feature("web"):
		var speech := JavaScriptBridge.get_interface("speechSynthesis")
		if speech == null:
			prologue_status.text = "이 브라우저에서 음성 낭독을 사용할 수 없습니다."
			return
		web_utterance = JavaScriptBridge.create_object("SpeechSynthesisUtterance", narration)
		if web_utterance == null:
			prologue_status.text = "이 브라우저에서 음성 낭독을 사용할 수 없습니다."
			return
		web_utterance.lang = "ko-KR"
		web_utterance.rate = 0.92
		web_narration_error = JavaScriptBridge.create_callback(on_web_narration_error)
		web_utterance.onerror = web_narration_error
		# Keep the utterance and its callback alive until this screen closes.
		speech.speak(web_utterance)
		return
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		var voices := DisplayServer.tts_get_voices_for_language("ko")
		if not voices.is_empty():
			DisplayServer.tts_speak(narration, voices[0], 85, 1.0, 0.92)
			return
	prologue_status.text = "기기의 한국어 낭독 음성을 사용할 수 없습니다."

func on_web_narration_error(_args: Array) -> void:
	if is_instance_valid(prologue_status):
		prologue_status.text = "낭독을 시작하지 못했습니다. 다시 듣기를 눌러주세요."

func stop_prologue_narration() -> void:
	if OS.has_feature("web"):
		if web_utterance != null:
			web_utterance.onerror = null
			JavaScriptBridge.get_interface("speechSynthesis").cancel()
			web_utterance = null
			web_narration_error = null
	elif DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		DisplayServer.tts_stop()

func setup() -> void:
	clear_page()
	picture(BOOK, FULL)
	label_at("사형 집행 전날", Rect2(320, 166, 570, 95), 57, BROWN, true)
	if hero == 0:
		picture(CELL, Rect2(360, 299, 490, 311), Rect2(0.53, 0, 0.47, 0.57))
	else:
		icon([8,5,6,12][hero],Rect2(360,299,490,311))
	label_at(Fate.NAMES[hero],Rect2(337,622,298,81),41,BROWN,true)
	button("인물 변경",Rect2(647,628,195,72),cycle_hero)
	var allowed := hero in game.unlocked
	label_at((Fate.OPEN[hero]+"\n"+Fate.TRAIT[hero]) if allowed else "출항 후 결말을 %d회 기록하면 해금" % hero, Rect2(320, 723, 570, 116), 32, BROWN, true)
	label_at("시작 덱", Rect2(1030, 171, 560, 92), 55, BROWN, true)
	for i in 2:
		var y := 315 + 263 * i
		icon(4 + i, Rect2(1045, y, 137, 137))
		label_at(["시간 왜곡 6 · 충돌 4", "시간 왜곡 5 · 충돌 5"][i], Rect2(1212, y, 378, 52), 27, BROWN)
		button(["간수의 열쇠", "죄수의 비밀"][i], Rect2(1210, y + 61, 340, 77), ask_start.bind(i == 1),false,allowed)
	label_at("돌아가기", Rect2(1175, 831, 270, 70), 29, BROWN, true)
	hit_area(Rect2(1175, 831, 270, 70), main_menu)
	fade(page)

func ask_start(secret: bool) -> void:
	if not game.runs[new_slot].is_empty():
		var dialog := ConfirmationDialog.new()
		dialog.dialog_text = "진행 중인 모험을 새 초안으로 덮어쓸까요?"
		dialog.confirmed.connect(begin.bind(secret))
		page.add_child(dialog)
		dialog.popup_centered()
	else:
		begin(secret)

func begin(secret: bool) -> void:
	game.slot = new_slot
	game.start(secret,hero)
	persist()
	fade(page)

func persist() -> void:
	save_error = game.save_run() != OK
	cancel()
	if not game.fresh.is_empty():
		var toast := label_at("  ·  ".join(game.fresh),Rect2(245,995,1430,70),29,GOLD,true)
		toast.create_tween().tween_property(toast,"modulate:a",0,0.5).set_delay(2.5)
		game.fresh.clear()

func cancel() -> void:
	chosen = -1
	picks.clear()
	render()

func select_card(index: int) -> void:
	chosen = index
	picks.clear()
	render()
	cue(1.4,-10,true)
	burst(Vector2(199+267*index,835))

func target(index: int) -> void:
	if picks.has(index):
		picks.erase(index)
	else:
		picks.append(index)
	render()

func apply_edit() -> void:
	game.apply(chosen,picks)
	persist()
	cue(0.7,-3,true)
	for i in game.targets():
		burst(Vector2(284+450*i,440))

func advance() -> void:
	if game.state.phase == "edit":
		game.commit_day()
	elif game.state.phase == "report":
		game.state.day += 1
		game.open_day()
	persist()
	if game.state.phase != "edit":
		var sequence := page.create_tween()
		for i in game.state.lines.size():
			sequence.tween_callback(strike.bind(i))
			sequence.tween_interval(0.23)
	else:
		cue(0.77,-4)
		fade(page)

func hit_area(rect: Rect2, action: Callable) -> Button:
	var hit := button("", rect, action)
	hit.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	hit.add_theme_stylebox_override("hover", style(Color("ffeeaa19"), GOLD))
	hit.add_theme_stylebox_override("pressed", style(Color("ffde7040"), PAPER))

	return hit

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
		if s.friend:
			items += "\n동료 · " + Fate.NAMES[s.guest]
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
	if s.has("ending"):
		last_page()
		if save_error:
			label_at("저장 실패", Rect2(65,1012,240,60),25,RED)
		return
	var editing: bool = s.phase == "edit"
	if s.day == 1:
		picture(CELL, FULL)
	else:
		picture(COAST, FULL, Rect2(0, 0.51 if s.day == 3 else 0, 1, 0.48))
	panel(FULL, Color("04100e58"))
	var sky := GradientTexture2D.new()
	sky.gradient = Gradient.new()
	sky.gradient.colors = PackedColorArray([Color("02090cf8"),Color("02090c00")])
	sky.fill_to = Vector2.DOWN
	sky.width = 960
	sky.height = 120
	picture(sky,Rect2(0,0,1920,240))
	label_at("%s    /    제 1 장    ·    %d일 차    ·    %s" % [Fate.NAMES[s.hero],s.day, PLACES[s.day-1]], Rect2(74, 8, 710, 75), 31, GOLD)
	label_at("체력  %d / 20       금화  0       잉크  %d / 3" % [s.hp, s.ink], Rect2(863, 8, 670, 75), 29)
	button("소지품 · 기록", Rect2(1500, 15, 198, 60), show_log.bind(false), false, true, 24)
	button("메인 메뉴", Rect2(1714, 15, 136, 60), main_menu, false, true, 24)
	var heading: String = GOALS[s.route] if editing else "하루 기록"
	if s.phase in ["final","end"]:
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
	if not editing and motion and not game.state.get("decided",false):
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
		var start := page.get_child_count()
		var rect := Rect2(x, y, 248, 224)
		panel(rect, Color("19312c") if chosen == i else Color("101e1b"), GOLD if chosen == i else Color("906d41"))
		icon(4 if warp else 5, Rect2(x+10, y+10, 228, 112))
		label_at("시간 왜곡" if warp else "운명의 충돌", Rect2(x, y+122, 248, 54), 29, PAPER, true)
		label_at(("교환" if warp else "결합") + "  ·  %d 잉크" % cost, Rect2(x, y+171, 248, 43), 23, GOLD, true)
		if s.ink >= cost and not s.slots.has("empty"):
			var hit := hit_area(rect, select_card.bind(i))
			var card := Control.new()
			card.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.pivot_offset = rect.get_center()
			var parts := page.get_children().slice(start)
			page.add_child(card)
			for part in parts:
				part.reparent(card,false)
			hit.mouse_entered.connect(hover_card.bind(card,i,true))
			hit.mouse_exited.connect(hover_card.bind(card,i,false))
			hit.focus_entered.connect(hover_card.bind(card,i,true))
			hit.focus_exited.connect(hover_card.bind(card,i,false))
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
	if s.phase in ["end","final"]:
		summary = s.failure if s.failure else s.ship + "     /     " + s.weapon
	if s.phase == "report" and not s.decided:
		decisions()
		return
	label_at(summary, Rect2(92, 747, 1290, 100), 36, GOLD)
	var rolled: bool = s.day == 2 and s.get("roll",0) > 0
	var note := label_at(s.get("note",""),Rect2(253 if rolled else 92,846,1120,134),29,PAPER)
	if rolled:
		var die := preload("res://scripts/die.gd").new()
		place(die,Rect2(94,851,115,115))
		if rolling and motion:
			die.roll(s.roll)
			fade(note,0.55)
			var ticks := page.create_tween()
			for n in 4:
				ticks.tween_callback(cue.bind(1.9-n*0.26,-6))
				ticks.tween_interval(0.078+n*0.04)
			ticks.tween_callback(cue.bind(1.4 if s.friend else 0.74,-4,true))
		else:
			die.show_face(s.roll)
	if s.phase == "final":
		button("마지막 페이지",Rect2(1430,835,405,106),last_page,true,true,35)
		return
	if s.phase == "report":
		button("다음 날", Rect2(1430, 835, 405, 106), advance, true, true, 36)
	else:
		button("새 초안", Rect2(1430, 835, 405, 106), slots_menu.bind(true), true, true, 36)

func cue(pitch: float, db: float, chime := false) -> void:
	var voice := AudioStreamPlayer.new()
	voice.stream = bell.stream if chime else sound.stream
	voice.pitch_scale = pitch
	voice.volume_db = db
	add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()

func burst(point: Vector2) -> void:
	if motion:
		var sparks := Sparks.new()
		sparks.position = point
		page.add_child(sparks)

func hover_card(card: Control, index: int, over: bool) -> void:
	if over:
		cue(1.15+index*0.08,-9)
	if not motion:
		return
	if card.has_meta("motion"):
		card.get_meta("motion").kill()
	var tween := card.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	card.set_meta("motion",tween)
	tween.tween_property(card,"position:y",-19.0 if over else 0.0,0.14)
	tween.tween_property(card,"rotation_degrees",(index-2)*0.8 if over else 0.0,0.14)
	tween.tween_property(card,"scale",Vector2(1.055,1.055) if over else Vector2.ONE,0.14)

func strike(index: int) -> void:
	cue([0.75,0.94,1.12,1.5][index],-9,true)
	burst(Vector2(284+450*index,425))

func decisions() -> void:
	var s := game.state
	var guest: String = Fate.NAMES[s.guest]
	var prompt: String = "창살 너머로 손이 내밀어졌다. 손바닥엔 " + Fate.MARK[s.guest] + "."
	var left := "빵을 나눈다"
	var right := "그냥 둔다"
	if s.day == 2:
		prompt = guest+"에게 신호를 보낼까?   주사위 %d 이상이면 동행  (%d/6)" % [game.threshold(),7-game.threshold()]
		left = "신호를 보낸다"
		right = "함께 간다" if s.bread else "혼자 간다"
		label_at("성공하면 한 명을 더 도울 수 있다. 실패해도 배편이 남는다.",Rect2(92,866,1050,72),25,DIM)
	label_at(prompt,Rect2(92,761,1120,88),34,PAPER)
	button(left,Rect2(1225,759,609,96),decide.bind(true),true,true,32)
	button(right,Rect2(1225,871,609,88),decide.bind(false))
	if timed:
		countdown = label_at("",Rect2(92,944,1100,65),27,GOLD)
		remaining = s.get("remaining",20.0)

func _process(delta: float) -> void:
	if not is_instance_valid(countdown) or not countdown.is_inside_tree():
		return
	remaining = maxf(0,remaining-delta)
	countdown.text = "%d초 뒤  ·  %s" % [ceili(remaining),"그냥 둔다" if game.state.day==1 else "함께 간다" if game.state.bread else "혼자 간다"]
	if remaining <= 0:
		decide(false)

func decide(active: bool) -> void:
	rolling = active and game.state.day == 2
	game.decide(active)
	persist()
	rolling = false
	cue(1.3 if game.state.friend else 0.85,-4,true)
	burst(Vector2(235,922))

func last_page() -> void:
	clear_page()
	picture(BOOK,FULL)
	var s := game.state
	var done: bool = s.phase == "end"
	label_at("종착의 섬",Rect2(315,179,570,96),56,BROWN,true)
	picture(COAST,Rect2(351,304,506,255),Rect2(0,0.51,1,0.48))
	label_at(s.ship+"\n"+s.weapon,Rect2(320,570,570,128),29,BROWN,true)
	var hint := "그 밤, 빵을 나눴다면 누구와 함께였을까?" if not s.bread else "빵 한 조각을 기억한 사람이 있었다."
	if s.has("third") and not s.friend:
		hint = "나눠 주지 않은 빵. 그 포장지 한 장이 섬까지 따라왔다."
	if s.get("lantern",false):
		hint = "신호는 닿지 않았다. 그래도 등불은 남았다."
	label_at(hint,Rect2(337,710,533,114),26,BROWN,true)
	button("메인 메뉴",Rect2(457,834,286,72),main_menu)
	if done:
		var text := RichTextLabel.new()
		text.text = s.ending
		text.add_theme_font_size_override("normal_font_size",26)
		text.add_theme_color_override("default_color",BROWN)
		place(text,Rect2(1040,178,525,620))
		button("새 모험",Rect2(1162,832,306,78),slots_menu.bind(true))
	else:
		label_at("마지막 페이지",Rect2(1010,158,573,93),49,BROWN,true)
		label_at("단 한 사람의 운명을 고칠 수 있다.\n다른 한 사람은 기억을 잃는다.",Rect2(1010,253,576,116),27,BROWN,true)
		var y := 385
		for i in game.candidates():
			if i == -1:
				continue
			var cost: int = s.guest if i == s.hero else s.hero
			button(Fate.NAMES[i]+"  ·  "+["생존","숲의 봄","잃어버린 노래","귀향"][i],Rect2(1047,y,494,76),finish.bind(i))
			label_at("잃는 기억  ·  "+Fate.NAMES[cost]+" / "+Fate.MEMORY[cost],Rect2(1012,y+75,564,54),23,BROWN,true)
			y += 137
		button("쓰인 대로 둔다",Rect2(1047,828,494,76),finish.bind(-1))
	fade(page)

func finish(winner: int) -> void:
	game.finish(winner)
	persist()
	bell.play()
