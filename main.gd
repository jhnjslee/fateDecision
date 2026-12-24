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
const TIMES := ["오전", "오후", "저녁", "밤"]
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

const Quill = preload("res://scripts/quill.gd")
var pen := -1
var ink_menu := false
const Prison = preload("res://scripts/prison.gd")
var actor := 0
var hour := 0
var prison_clock: Label
var archive_index := 0
const PROLOGUE_TITLE := "사형 집행 닷새 전"
const PROLOGUE_LEFT := """왕국은 해적을 잡아들이던 밤,
항구의 등불을 모조리 껐다.

동이 트자 감옥 벽에
네 사람의 이름이 붙었다.

집행까지 닷새."""
const PROLOGUE_RIGHT := """첫 순찰이 지나간 뒤,
옆방에서 벽을 두드렸다.

“혼자 나갈 생각인가?”

대답을 기다리는 사이,
발밑에서 물소리가 났다."""
const PROLOGUE_TEXT := PROLOGUE_LEFT + "\n" + PROLOGUE_RIGHT
const PORTRAITS = preload("res://assets/prisoners.png")
const BIOS := [
	"스승의 칼을 되찾으려 왕궁에 숨어들었다. 빼앗긴 검이 걸린 곳은 간수들의 작업장이다.",
	"병든 숲을 떠나 해독초를 찾다가 감옥에 갇혔다. 돌 틈에 뿌리를 내린 풀 한 포기도 그냥 지나치지 않는다.",
	"왕이 금한 노래를 부른 대가로 이름을 잃어 간다. 감옥에서 들은 발걸음은 한 번도 박자를 놓치지 않았다.",
	"선원들을 놓아주는 조건으로 스스로 쇠사슬을 찼다. 밤마다 항구에서 울려 오는 뱃고동을 센다."
]
const TALENTS := ["숟가락으로 빗장을 연다.\n나흘째 공구함 판정 목표가 1 낮다.", "숟가락으로 뿌리 밑을 파서\n배수관 입구를 찾는다.", "숟가락으로 신호를 흉내 내\n간수의 교대 시각을 알아낸다.", "숟가락으로 상자의 못을 뽑아\n세탁 수레에 숨을 자리를 만든다."]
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
	prison_clock = null
	if is_instance_valid(prologue_status):
		stop_prologue_narration()
		prologue_status = null
	if is_instance_valid(countdown):
		if game.state.phase == "report" and not game.state.decided:
			game.state.remaining = remaining
			save_error = game.save_run() != OK
		countdown = null
	if page:
		page.hide()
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
			var phase: String = {"book":"아침 일지","report":"하루 기록","edit":"편집 중","final":"마지막 선택"}[run.phase]
			if run.has("proof"):
				phase = "초안 확인"
			label_at("%s    ·    제1장   %d일   %s" % [Fate.NAMES[run.get("hero",0)],run.day,("지하 감옥" if run.has("prison") else PLACES[run.day-1])],Rect2(320,y+18,705,64),33)
			if run.has("prison"):
				label_at("%s    체력 %d    일행 %d명    %s" % [phase,run.hp,run.party.size(),run.get("saved_at","")],Rect2(320,y+85,700,57),25,MINT)
			else:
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
		pen = -1
		ink_menu = false
		actor = game.state.hero
		hour = 0
		cancel()

func settings() -> void:
	sea()
	label_at("설정",Rect2(155,132,700,96),65)
	var options := ["효과음    %d%%" % volume,"화면 효과    "+("켜짐" if motion else "꺼짐"),"구판 만남 제한    "+("20초" if timed else "없음")]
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

func turn_book(index: int) -> void:
	if index < 0:
		show_prologue()
	elif index < Fate.NAMES.size():
		hero = index
		setup()

func book_nav(left: String, back: Callable, right: String, forward: Callable, enabled := true) -> void:
	button(left,Rect2(335,817,320,84),back,false,true,33)
	button(right,Rect2(1260,817,320,84),forward,false,enabled,33)

func show_prologue() -> void:
	clear_page()
	picture(BOOK,FULL)
	label_at("제 1 장",Rect2(334,159,552,64),33,BROWN,true)
	label_at(PROLOGUE_TITLE,Rect2(307,230,603,91),54,BROWN,true)
	label_at(PROLOGUE_LEFT,Rect2(332,351,565,404),37,BROWN,true)
	picture(ROSE,Rect2(1238,155,142,142))
	label_at(PROLOGUE_RIGHT,Rect2(1021,310,583,393),38,BROWN,true)
	prologue_status = label_at("",Rect2(1030,694,557,99),26,BROWN,true)
	button("다시 듣기",Rect2(696,817,207,84),speak_prologue,false,true,29)
	book_nav("이전 페이지",slots_menu.bind(true),"스토리 건너뛰기",turn_book.bind(0))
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

func portrait_texture(who: int) -> AtlasTexture:
	var crop := AtlasTexture.new()
	crop.atlas = PORTRAITS
	var half := PORTRAITS.get_size()/2
	crop.region = Rect2(Vector2(who%2,floori(who/2.0))*half,half).grow(-6)
	return crop

func portrait(who: int, rect: Rect2) -> TextureRect:
	return picture(portrait_texture(who),rect)

func setup() -> void:
	clear_page()
	picture(BOOK,FULL)
	var allowed := hero in game.unlocked
	panel(Rect2(329,194,558,573),BROWN,GOLD)
	portrait(hero,Rect2(337,202,542,557))
	label_at(Fate.NAMES[hero],Rect2(1018,153,576,102),61,BROWN,true)
	label_at(BIOS[hero],Rect2(1043,265,529,206),35,BROWN,true)
	label_at(TALENTS[hero],Rect2(1031,475,555,130),30,BROWN,true)
	if allowed:
		button("이 인물로 시작",Rect2(1097,636,431,99),ask_start,false,true,37)
	else:
		label_at("아직 잠긴 인물\n일행으로 맞아 함께 탈옥하거나\n이 인물만이라도 탈출시키세요.",Rect2(1030,618,551,160),30,BROWN,true)
	book_nav("이전 페이지",turn_book.bind(hero-1),"다음 페이지",turn_book.bind(hero+1),hero+1<Fate.NAMES.size())
	label_at("%d / 4" % (hero+1),Rect2(743,822,141,70),28,BROWN,true)
	fade(page)

func ask_start() -> void:
	if hero not in game.unlocked:
		return
	if game.runs[new_slot].is_empty():
		begin()
		return
	var dialog := ConfirmationDialog.new()
	dialog.dialog_text = "진행 중인 모험을 새 초안으로 덮어쓸까요?"
	dialog.confirmed.connect(begin)
	page.add_child(dialog)
	dialog.popup_centered()

func begin() -> void:
	game.slot = new_slot
	game.state = Prison.manuscript(hero)
	actor = hero
	hour = 0
	pen = -1
	ink_menu = false
	persist()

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
	if permanent and not game.records.is_empty():
		archive_index = game.records.size()-1
		archive()
		return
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
	if s.has("prison"):
		if s.has("proof"):
			proof_page()
		elif s.phase=="book":
			morning()
		elif s.phase == "edit":
			prison_board()
		else:
			prison_report()
		if save_error:
			label_at("저장 실패",Rect2(35,1005,250,65),26,RED)
		return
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
	if is_instance_valid(prison_clock):
		var s := game.state
		var before := ceili(s.remaining)
		s.remaining = maxf(0,s.remaining-delta)
		var seconds := ceili(s.remaining)
		prison_clock.text = "%02d:%02d" % [floori(seconds/60.0), seconds%60]
		if seconds <= 30:
			prison_clock.add_theme_color_override("font_color",RED)
		if seconds <= 0:
			commit_prison(true)
		elif seconds != before:
			if seconds <= 10:
				cue(1.3,-8)
			if seconds%5 == 0:
				save_error = game.save_run() != OK
		return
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

func ornament(rect: Rect2, motif: String, active := false) -> void:
	var art := preload("res://scripts/card_art.gd").new()
	art.motif = motif
	art.active = active
	place(art,rect)

func time_card(s: Dictionary, i: int) -> void:
	var x := 389+i*373
	var editable := i in [1,2]
	var h := 2-i if s.get("reversed",false) else i-1
	var selected := editable and h==hour
	var y := 198 if selected else 215
	var rect := Rect2(x,y,352,470)
	var colors := [Color("5a361d"),Color("185040"),Color("653126"),Color("202941")]
	var event: Array = Prison.event(s,h) if editable else []
	var heading: String = event[0] if editable else ("점호" if i==0 else "소등")
	var desc: String = Prison.DAWN[s.day-1] if i==0 else Prison.NIGHT[s.day-1]
	if editable:
		var pick := Prison.order(s,actor,h)
		desc = "아래에서 행동 선택" if selected else "눌러서 행동 선택"
		if pick>=0:
			var act: Array = event[2][pick]
			desc = Prison.CARDS[act[0]]+"  ·  "+act[1]
			if s.has("hand"):
				desc = Quill.CARDS[Quill.card(s,actor,h)][0]+" · "+Prison.description(s,actor,h,pick)
			elif s.day==3 and i==1 and pick==0:
				desc = Prison.SPECIAL[actor]
	var shadow := Panel.new()
	var box := style(Color("20150f"),Color("61381c"))
	box.shadow_color = Color("ffc65a77") if selected else Color("00000099")
	box.shadow_size = 12
	box.set_corner_radius_all(16)
	shadow.add_theme_stylebox_override("panel",box)
	place(shadow,rect)
	picture(BOOK,Rect2(x+12,y+11,328,447),Rect2(0.205,0.24,0.245,0.54))
	icon(event[1] if editable else (0 if i==0 else 3),Rect2(x+12,y+12,328,220))
	panel(Rect2(x+99,y+11,154,51),colors[i],GOLD)
	label_at(TIMES[i],Rect2(x+99,y+11,154,51),28,PAPER,true)
	panel(Rect2(x+11,y+225,330,65),colors[i],GOLD)
	label_at(heading,Rect2(x+11,y+225,330,65),32,PAPER,true)
	label_at(desc,Rect2(x+21,y+297,310,150),26,BROWN,true)
	ornament(rect,"frame",selected)
	if editable:
		hit_area(rect,focus_hour.bind(h))

func prison_board() -> void:
	var s := game.state
	picture(CELL,FULL)
	panel(FULL,Color("030e12a8"))
	label_at("제 1 장    /    지하 감옥    ·    %d일 차     집행까지 %d일" % [s.day,6-s.day],Rect2(56,14,900,74),34,GOLD)
	label_at("신뢰 %d    경계 %d" % [Prison.value(s,"신뢰"),Prison.value(s,"경계")],Rect2(940,14,353,74),31)
	if s.moral!=0:
		ornament(Rect2(1288,18,64,64),"angel" if s.moral>0 else "devil")
		label_at(str(absi(s.moral)),Rect2(1365,14,95,74),31,GOLD)
	button("일지",Rect2(1490,22,164,70),prison_journal)
	button("메뉴",Rect2(1670,22,184,70),leave_prison)
	label_at(Prison.DAYS[s.day-1],Rect2(52,100,890,95),57)
	var hint := "시간 초과 시 빈칸은 무작위 선택"
	if s.day==5 and not s.get("picked_route",false):
		hint = "시간 초과 시 미지정 경로와 빈칸은 무작위"
	label_at(hint,Rect2(911,113,701,70),26,DIM)
	prison_clock = label_at("",Rect2(1610,99,246,88),57,GOLD,true)
	panel(Rect2(46,213,316,478),Color("041717e6"),Color("926c45"))
	label_at("오늘의 일행",Rect2(55,230,300,54),31,GOLD,true)
	var complete := true
	for i in s.party.size():
		var who: int = s.party[i]
		var count := int(Prison.order(s,who,0)>=0)+int(Prison.order(s,who,1)>=0)
		complete = complete and count==2
		var member := button("%s  %d/2\n체력 %d / 6" % [Fate.NAMES[who],count,s.health[who]],Rect2(62,299+i*126,284,111),focus_actor.bind(who),actor==who,true,25)
		member.add_theme_constant_override("h_separation",6)
		member.add_theme_constant_override("icon_max_width",80)
		member.icon = portrait_texture(who)
		member.expand_icon = true
	for i in 4:
		time_card(s,i)
	if s.has("hand"):
		hand_panel(complete)
		return
	var preview := Prison.forecast(s,hour)
	panel(Rect2(0,707,1920,373),Color("051315f7"))
	var title_text: String = Fate.NAMES[actor]+"    /    "+TIMES[hour]+"    ·    "+Prison.event(s,hour)[0]
	label_at(title_text,Rect2(53,714,940,68),33,GOLD)
	if s.day in [2,3]:
		label_at("동료 합류에 필요한 신뢰  %d" % (2 if s.day==2 else 4),Rect2(934,714,861,68),27,MINT)
	elif s.day==5:
		label_at("경계 한도 %d   ·   엄호 1명당 경계 -2   ·   남으면 탈출 포기" % (3+int(s.careful)+int(s.moral>=4)),Rect2(820,714,1040,68),26,GOLD)
	for i in 3:
		var action: Array = Prison.event(s,hour)[2][i]
		var x := 47+i*461
		var chosen_action := Prison.order(s,actor,hour)==i
		var rect := Rect2(x,789,445,236)
		panel(rect,Color("173732") if chosen_action else Color("0c2225"),GOLD if chosen_action else Color("836439"))
		icon([8,7,13,1,14,6][action[0]],Rect2(x+13,803,91,75))
		label_at(Prison.CARDS[action[0]],Rect2(x+128,802,213,70),35,GOLD)
		var alignment: int = Prison.ALIGNMENT[action[0]]
		if alignment:
			ornament(Rect2(x+354,805,66,66),"angel" if alignment>0 else "devil")
		var story: String = action[1]
		var effect := Prison.effect_text(Prison.action_effects(s,actor,hour,i))
		if s.day==3 and hour==0 and i==0:
			story = Prison.SPECIAL[actor]
		if s.day==5 and hour==1:
			effect = ["탈출 시도","남아 동료를 엄호","한도 +2   경계 +1   신뢰 -2"][i]
		label_at(story,Rect2(x+19,875,408,78),26,PAPER,true)
		var goal := Prison.target(preview,action,actor)
		if goal:
			effect = "주사위 합 %d 이상 · %s\n실패 시 체력 -2" % [goal,effect]
		elif s.day==1 and hour==1 and i==1:
			effect = "물때 파악 · 사흘째 수로 조사 목표 -1"
		label_at(effect,Rect2(x+9,956,427,59),23,MINT,true)
		var hit := hit_area(rect,plan.bind(i))
		hit.mouse_entered.connect(cue.bind(1.2+i*0.1,-10))
	if s.day==5:
		for route in 3:
			var ready := Prison.route_ready(s,route)
			var status := "가능" if ready else "미완성"
			button(Prison.ROUTES[route]+"   ·   "+status,Rect2(1447,777+route*63,415,58),choose_route.bind(route),s.route==route and s.get("picked_route",false),true,26)
		complete = complete and s.get("picked_route",false)
	else:
		label_at("오후와 저녁에 한 장씩",Rect2(1448,792,410,84),27,DIM,true)
	button("운명 확정",Rect2(1448,971 if s.day==5 else 901,410,80 if s.day==5 else 122),commit_prison.bind(false),true,complete,39)

func leave_prison() -> void:
	if game.save_run()==OK:
		main_menu()
	else:
		save_error = true
		render()

func focus_actor(who: int) -> void:
	actor = who
	pen = -1
	var first := int(game.state.get("reversed",false))
	hour = first if Prison.order(game.state,who,first)<0 else 1-first
	render()

func focus_hour(index: int) -> void:
	pen = -1
	hour = index
	render()

func plan(index: int) -> void:
	game.state.orders[actor*2+hour] = index
	var point := Vector2(938+373*hour,358)
	if hour==0 and Prison.order(game.state,actor,1)<0:
		hour = 1
	persist()
	burst(point)

func choose_route(route: int) -> void:
	game.state.route = route
	game.state.picked_route = true
	persist()

func commit_prison(timeout: bool) -> void:
	if game.state.has("hand"):
		ink_menu = false
		pen = -1
		Prison.draft(game.state,timeout)
		persist()
		bell.play()
		return
	var s := Prison.resolve(game.state,timeout)
	if s.phase=="edit":
		return
	seal_day(s)

func seal_day(s: Dictionary) -> void:
	game.state = s
	if Prison.value(s,"귀띔")>0:
		game.award("bread")
	if s.party.size()>1:
		game.award("friend")
	if s.phase=="end":
		if s.route==0 and not s.escaped.is_empty():
			game.award("tunnel")
		game.unlock_survivors(s.escaped)
		game.records.append("탈옥 일지 #%02d  ·  %s\n\n" % [s.number,Prison.TITLES[s.number-1]]+"\n\n".join(s.history))
	persist()
	bell.play()

func read_pages(title_text: String, body: String) -> void:
	clear_page()
	picture(BOOK,FULL)
	panel(FULL,Color("061012e9"))
	label_at(title_text,Rect2(211,53,1520,97),51,GOLD)
	var text := RichTextLabel.new()
	text.add_theme_font_size_override("normal_font_size",35)
	text.add_theme_constant_override("line_separation",12)
	text.add_theme_color_override("default_color",PAPER)
	text.text = body
	place(text,Rect2(213,180,1495,694))
	fade(page)

func prison_journal() -> void:
	var s := game.state
	save_error = game.save_run()!=OK
	var lines := ["탈출로별로 더 필요한 준비", ""]
	if s.has("hand"):
		lines.append("카드 아래 색이 두 번 쌓이면 잉크가 물든다. 가장 많이 쓴 색이 우세하고 동률이면 지금 색이 유지된다.")
		for i in range(1,5):
			lines.append("%s  %d회    %s" % [Quill.NAMES[i],s.strokes[i],Quill.GIFTS[i]])
		lines.append("")
	for i in 3:
		var missing := Prison.missing(s,i)
		var status := "준비 완료" if missing.is_empty() else " 그리고 ".join(missing)
		lines.append(Prison.ROUTES[i]+"   ·   "+status+"\n")
	var clues := []
	for key in Prison.CLUES:
		if Prison.value(s,key)>0 and key!="귀띔":
			clues.append(Prison.CLUES[key])
	lines.append("\n확보한 단서   ·   "+("없음" if clues.is_empty() else ", ".join(clues)))
	lines.append("\n수로는 배수관 입구, 물때는 물이 빠지는 시각이다. 같은 단서는 한 번만 적용된다.\n물때를 알면 사흘째 배수관 조사에 필요한 주사위 합이 1 낮아진다.\n")
	lines.append("날개와 뿔은 서로 상쇄된다. 날개가 4개 이상이면 탈출 경계 한도가 1 늘어난다.")
	lines.append("체력 0이면 지원이나 엄호가 필요하다. 준비한 길도 경계가 한도를 넘으면 막힌다.")
	read_pages("제%d일   ·   탈출 준비" % s.day,"\n".join(lines)+"\n\n"+"\n\n".join(s.history))
	button("돌아가기",Rect2(1330,910,380,95),render,true)

func prison_report() -> void:
	var s := game.state
	var done: bool = s.phase=="end"
	var title_text := "제%d일   ·   %s" % [s.day,Prison.DAYS[s.day-1]]
	var body: String = s.history.back()
	if done:
		title_text = "탈옥 일지 #%02d   ·   %s" % [s.number,Prison.TITLES[s.number-1]]
		body = s.ending+"\n\n"+body.trim_suffix(s.ending)
	read_pages(title_text,body)
	if not s.dice.is_empty():
		for i in 2:
			var die := preload("res://scripts/die.gd").new()
			place(die,Rect2(1430+126*i,35,108,108))
			if motion:
				die.roll(s.dice.back()[i])
			else:
				die.show_face(s.dice.back()[i])
	button("메인 메뉴",Rect2(215,910,340,95),main_menu)
	if done:
		button("전체 일지",Rect2(1320,910,390,95),show_log.bind(true),true)
	else:
		button("다음 날",Rect2(1320,910,390,95),prison_next,true)

func prison_next() -> void:
	if game.state.has("hand"):
		Prison.next_day(game.state)
		persist()
		return
	clear_page()
	var s := game.state
	picture(BOOK,FULL)
	label_at("제%d일  ·  %s" % [s.day+1,Prison.DAYS[s.day]],Rect2(313,177,571,102),42,BROWN,true)
	label_at(Prison.DAWN[s.day],Rect2(350,300,504,211),36,BROWN,true)
	label_at("집행까지 %d일" % (5-s.day),Rect2(330,575,540,85),44,BROWN,true)
	label_at("신뢰 %d    경계 %d" % [Prison.value(s,"신뢰"),Prison.value(s,"경계")],Rect2(340,682,520,80),33,BROWN,true)
	label_at("오늘의 일행",Rect2(1025,177,560,100),50,BROWN,true)
	for i in s.party.size():
		var who: int = s.party[i]
		label_at("%s    체력 %d / 6\n%s" % [Fate.NAMES[who],s.health[who],Prison.ROLES[who]],Rect2(1035,300+i*157,537,142),31,BROWN,true)
	button("하루 시작   ·   3분",Rect2(1080,808,435,93),open_prison_day,true,true,32)
	fade(page)

func open_prison_day() -> void:
	if game.state.phase=="book":
		game.state.phase="edit"
	else:
		Prison.next_day(game.state)
	actor = game.state.hero
	hour = 0
	persist()

func archive(offset := 0) -> void:
	archive_index += offset
	read_pages("운명 기록    %d / %d" % [archive_index+1,game.records.size()],game.records[archive_index])
	button("이전 일지",Rect2(211,909,360,92),archive.bind(-1),false,archive_index>0)
	button("다음 일지",Rect2(595,909,360,92),archive.bind(1),false,archive_index+1<game.records.size())
	button("닫기",Rect2(1320,909,390,92),main_menu)

func morning() -> void:
	var s := game.state
	picture(BOOK,FULL)
	label_at("제%d일  ·  %s" % [s.day,Prison.DAYS[s.day-1]],Rect2(307,156,590,100),43,BROWN,true)
	picture(CELL,Rect2(348,273,510,241),Rect2(0,0,0.6,0.6))
	for i in s.party.size():
		var who: int = s.party[i]
		var x: int = 605 - s.party.size()*85+i*170
		portrait(who,Rect2(x+17,547,136,136))
		label_at(Fate.NAMES[who]+"\n체력 %d" % s.health[who],Rect2(x,687,169,94),25,BROWN,true)
	label_at("집행까지 %d일" % (6-s.day),Rect2(1036,169,540,84),47,BROWN,true)
	label_at(Prison.DAWN[s.day-1],Rect2(1042,271,535,181),34,BROWN,true)
	var previous := "첫 장은 아직 비어 있다."
	if s.day>1:
		previous = "%s 잉크   ·   신뢰 %d   ·   경계 %d" % [Quill.NAMES[s.color],Prison.value(s,"신뢰"),Prison.value(s,"경계")]
		if s.day in [3,4]:
			var visitor: int = s.others[s.day-3]
			previous += "\n"+Fate.NAMES[visitor]+(" 합류" if visitor in s.party else "와 헤어졌다")
	label_at(previous,Rect2(1030,451,545,105),29,BROWN,true)
	for h in 2:
		label_at(TIMES[h+1]+"    ·    "+Prison.event(s,h)[0],Rect2(1042,590+76*h,535,68),33,BROWN,true)
	book_nav("메인 메뉴",main_menu,"하루 시작  3분",open_prison_day)
	fade(page)

func hand_panel(complete: bool) -> void:
	var s := game.state
	var free: bool = not s.assigned.values().has(pen)
	panel(Rect2(0,703,1920,377),Color("051315f7"))
	label_at(Fate.NAMES[actor]+"  /  "+Prison.event(s,hour)[0],Rect2(51,710,607,70),31,GOLD)
	var detail := "카드를 고르면 행동과 결과가 보입니다. 깃펜을 눌러 잉크를 쓰세요."
	if pen>=0 and free:
		var sample := s.duplicate(true)
		Quill.assign(sample,actor,hour,pen)
		var idx := Prison.order(sample,actor,hour)
		var response: Array = Prison.event(sample,hour)[2][idx]
		var outcome := Prison.effect_text(Prison.action_effects(sample,actor,hour,idx))
		var goal := Prison.target(Prison.forecast(sample,hour),response,actor)
		if goal:
			outcome += "  ·  합 %d 이상 / 실패 체력 -2" % goal
		detail = Prison.description(sample,actor,hour,idx)+"\n"+outcome
	label_at(detail,Rect2(615,704,1270,86),27,MINT)
	var width := floori(1336.0/s.hand.size())
	for i in s.hand.size():
		var id: int = s.hand[i]
		var x: int = 40+i*width
		var y := 785 if i==pen else 800
		var rect := Rect2(x,y,width-12,232)
		var used: bool = i in s.assigned.values()
		var card: Array = Quill.CARDS[id]
		var idx := Quill.response(s,id,hour)
		panel(rect,Color("233733"),GOLD if i==pen else Color("875a35"))
		icon([13,6,8,7,9,1,7,3,4,8,14,6,9,1,15,10,14,5][id],Rect2(x+8,y+8,width-28,109))
		label_at(card[0],Rect2(x,y+118,width-12,57),32,PAPER,true)
		var owner := ""
		if used:
			var key: int = s.assigned.find_key(i)
			owner = Fate.NAMES[key/2]
		var hint: String = Quill.OPENING_HINTS[id] if s.day==1 and hour==0 else Quill.HINTS[(s.day-1)*2+hour][idx]
		label_at(owner if used else hint,Rect2(x,y+174,width-12,48),23,GOLD,true)
		panel(Rect2(x+11,y+220,width-34,5),Color(Quill.COLORS[card[1]]))
		if card[1]!=1:
			panel(Rect2(x+9,y+9,50,50),INK)
			ornament(Rect2(x+9,y+9,50,50),"angel" if card[1]==2 else "devil")
		if used:
			panel(rect,Color("06110e85"))
		else:
			hit_area(rect,pick_pen.bind(i)).mouse_entered.connect(cue.bind(1.15,-11))
	var bottle := preload("res://scripts/inkwell.gd").new()
	bottle.tint = Color(Quill.COLORS[s.color])
	bottle.drops = s.ink
	place(bottle,Rect2(1400,852,100,100))
	label_at("%s %d/3" % [Quill.NAMES[s.color],s.ink],Rect2(1361,954,177,64),26,GOLD,true)
	hit_area(Rect2(1364,791,171,247),toggle_ink)
	if s.day==5:
		var route_text: String = Prison.ROUTES[s.route] if s.get("picked_route",false) else "탈출로 선택"
		button(route_text,Rect2(1554,793,315,69),routes_page,false,true,27)
		complete = complete and s.get("picked_route",false)
	else:
		label_at("빈칸은 무작위",Rect2(1554,793,315,69),25,DIM,true)
	if pen>=0:
		button("카드 놓기",Rect2(1554,877,315,77),place_pen,true,true,32)
		button("취소",Rect2(1554,965,315,70),pick_pen.bind(-1))
	else:
		button("운명 확정",Rect2(1554,877,315,87),commit_prison.bind(false),true,complete,32)
		button("배치 회수",Rect2(1554,975,315,63),lift_pen,false,Prison.order(s,actor,hour)>=0,25)
	if ink_menu:
		ink_panel()

func pick_pen(index: int) -> void:
	pen = index
	render()

func place_pen() -> void:
	var s := game.state
	Quill.assign(s,actor,hour,pen)
	var point := Vector2(938+373*(1-hour if s.reversed else hour),358)
	pen = -1
	for member in s.party:
		for h in [int(s.reversed),1-int(s.reversed)]:
			if Prison.order(s,member,h)<0:
				actor = member
				hour = h
				persist()
				burst(point)
				return
	persist()
	burst(point)

func lift_pen() -> void:
	game.state.assigned.erase(actor*2+hour)
	game.state.orders.erase(actor*2+hour)
	persist()

func routes_page() -> void:
	var s := game.state
	panel(FULL,Color("031116fa"))
	label_at("오늘 밤의 탈출로",Rect2(400,125,1120,113),54,GOLD,true)
	for i in 3:
		var missing := Prison.missing(s,i)
		var info := "준비 완료" if missing.is_empty() else "필요   ·   "+" 그리고 ".join(missing)
		button(Prison.ROUTES[i]+"\n"+info,Rect2(301,270+175*i,1318,146),choose_route.bind(i),missing.is_empty(),true,31)
	button("닫기",Rect2(759,866,402,88),render)

func toggle_ink() -> void:
	ink_menu = not ink_menu
	render()

func ink_panel() -> void:
	var s := game.state
	panel(FULL,Color("030b10bc"))
	panel(Rect2(286,113,1348,852),Color("102126"),GOLD)
	icon(6,Rect2(352,172,173,165))
	label_at("%s 잉크    %d / 3" % [Quill.NAMES[s.color],s.ink],Rect2(577,160,933,84),48,GOLD)
	label_at(Quill.GIFTS[s.color],Rect2(577,248,986,80),30)
	var selected := pen>=0
	var name_text: String = Quill.CARDS[s.hand[pen]][0] if selected else "교체·복제하려면 손패에서 카드를 먼저 고르세요"
	label_at(name_text,Rect2(357,353,1210,68),31,MINT,true)
	button("다시 뽑기    1",Rect2(366,438,574,91),spend.bind("draw"),false,selected and s.ink>=1)
	button("카드 복제    2",Rect2(978,438,574,91),spend.bind("copy"),false,selected and s.ink>=2 and s.hand.size()<8)
	button("내일 엿보기    1",Rect2(366,550,574,91),spend.bind("peek"),false,s.ink>=1 and not s.peek and s.day<5)
	button("오후와 저녁 교환    2",Rect2(978,550,574,91),spend.bind("swap"),false,s.ink>=2 and not s.reversed)
	var note := "하루 결과에서 주사위 다시 굴리기 1   ·   하루 다시 쓰기 3"
	if s.peek:
		note = "내일  ·  "+Prison.DAWN[s.day]+"\n"+Prison.EVENTS[s.day*2][0]+"  /  "+Prison.EVENTS[s.day*2+1][0]
	label_at(note,Rect2(345,649,1230,97),28,PAPER,true)
	for i in range(1,5):
		label_at("%s  %d" % [Quill.NAMES[i],s.strokes[i]],Rect2(366+(i-1)*296,749,288,56),27,Color(Quill.COLORS[i]),true)
	button("돌아가기",Rect2(762,819,396,91),toggle_ink,true)

func spend(kind: String) -> void:
	if Quill.edit(game.state,kind,pen):
		if kind=="swap":
			hour=1-hour
		persist()

func proof_page() -> void:
	var s := game.state
	var result: Dictionary = s.proof
	read_pages("제%d일  ·  초안      잉크 %d / 3" % [s.day,s.ink],result.history.back())
	button("하루 다시 쓰기  3",Rect2(202,917,374,90),revise.bind(-1),false,s.ink==3)
	var x := 599
	for key in s.rolls:
		var pair: Array = s.rolls[key]
		var text := "%s   %d + %d\n다시 굴리기  1" % [Fate.NAMES[key/2],pair[0],pair[1]]
		button(text,Rect2(x,917,241,90),revise.bind(key),false,s.ink>=1,23)
		x+=252
	button("기록 확정",Rect2(1370,917,345,90),seal_day.bind(result),true,true,32)

func revise(key: int) -> void:
	Prison.revise(game.state,key)
	actor = game.state.hero
	hour = int(game.state.reversed)
	persist()
