extends Control
const CARDS = preload("res://games/tomas/editor/assets/cards.png")
const COVER = preload("res://games/tomas/editor/assets/title.png")
const GOLD = Color("efd198")
const PAPER = Color("efe6d1")
const MINT = Color("92dfcf")
const TIMES = ["아침","오후","저녁","밤"]
const CARDS_NAME = ["시간 왜곡","운명의 충돌","운명의 보호","예지","존재 소멸"]
const DESC = ["순서 바꾸기","새 사건 만들기","피해 방지","다음 경로 보기","일반 사건 삭제"]
var selected = -1
var first = -1
var ui: Control
var cfg = ConfigFile.new()
var page = ""
var speed = 1
var turn = 0
const INTRO = preload("res://shared/assets/intro.png")
const PRISON = preload("res://games/tomas/editor/assets/events.png")
const MANGA = preload("res://shared/assets/manga.png")
const ROUTES = preload("res://games/tomas/editor/assets/routes.png")
const Flow = preload("res://fate_preview/TrialFlow.gd")
const Check = preload("res://scripts/fate_check.gd")
const DAYS = ["처형 전날","왕국 내부","왕국 항구"]
const DARK = Color("301c14")
var flow := Flow.new()
var save_path := "user://fate_book_v2.cfg"

func _ready() -> void:
	resized.connect(fit_preview)
	fit_preview()
	var body := SystemFont.new()
	body.font_names = PackedStringArray(["Malgun Gothic","Apple SD Gothic Neo","Noto Sans KR","Noto Sans CJK KR"])
	body.fallbacks = [preload("res://shared/assets/Journal.ttf")]
	theme = Theme.new()
	theme.default_font = body
	cfg.load(save_path)
	speed = cfg.get_value("options","speed",1)
	home()

func place(node,x,y,w,h):
	ui.add_child(node)
	node.position = Vector2(x,y)
	node.size = Vector2(w,h)
	return node

func rect(x,y,w,h,c):
	var r = ColorRect.new()
	r.color = Color(c)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(r,x,y,w,h)

func txt(s,x,y,w,h,n=19,c=PAPER,center=false):
	var l = Label.new()
	l.text = s
	if n >= 24:
		l.add_theme_font_override("font",preload("res://shared/assets/Journal.ttf"))
	l.add_theme_font_size_override("font_size",maxi(15,n))
	l.add_theme_color_override("font_color",c)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return place(l,x,y,w,h)

func btn(s,x,y,w,h,action,hot=false):
	var b = Button.new()
	b.text = s
	b.add_theme_font_size_override("font_size",18)
	for state in ["normal","hover","pressed","focus"]:
		var style = StyleBoxFlat.new()
		style.bg_color = Color("e3be80") if hot else Color("182322ef")
		style.border_color = GOLD if state!="normal" or hot else Color("91724b")
		style.set_border_width_all(1 if state=="normal" else 3)
		b.add_theme_stylebox_override(state,style)
		b.add_theme_color_override("font_"+state+"_color",Color("221c16") if hot else PAPER)
	b.add_theme_color_override("font_color",Color("221c16") if hot else PAPER)
	b.pressed.connect(action)
	return place(b,x,y,w,h)

func pic(tex,region,x,y,w,h):
	var a = AtlasTexture.new()
	a.atlas = tex
	a.region = region
	var r = TextureRect.new()
	r.texture = a
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(r,x,y,w,h)

func clear(title=""):
	turn+=1
	if ui:
		remove_child(ui)
		ui.queue_free()
	ui=Control.new()
	add_child(ui)
	ui.size=Vector2(1280,720)
	$Title.visible=title==""
	if title!="":
		rect(0,0,1280,720,"091313ed")
		txt("FATE EDITOR     /     DAY 0"+str(flow.state.get("day",1)),45,18,380,38,18,GOLD)
		txt(title,340,12,600,48,26,PAPER,true)
		btn("메인으로",1100,15,135,40,home)
		rect(45,68,1190,1,"806743")

func home():
	clear()
	txt("운  명    편  집  자",92,105,480,40,23,GOLD)
	txt("내일 아침, 한 남자가 처형된다.\n그의 오늘을 바꿀 잉크는 세 방울뿐이다.",93,245,620,72,21)
	btn("새 게임",92,345,298,52,characters,true)
	btn("이어하기",92,405,298,52,resume_game).disabled=not cfg.has_section("run")
	btn("라이브러리로",92,465,298,52,return_to_library)
	btn("운명 카드 테스트",92,525,298,52,start.bind("edit"))
	btn("네 컷부터 테스트",92,585,298,52,start.bind("watch"))
	btn("설정 및 조작법",92,645,298,52,settings)

func return_to_library() -> void:
	get_tree().change_scene_to_file("res://library/Library.tscn")

func settings():
	clear("설정 및 조작법")
	txt("네 컷을 읽고 운명을 받아들이거나 편집하세요.\n손패에서 운명 카드를 고른 뒤 강조된 사건을 선택하세요.\n교환은 사건 순서를 바꾸고, 결합은 두 사건에서 새로운 사건을 만듭니다.\n일부 사건에서만 편집 대신 위험을 감수할 수 있습니다. 이때 주사위를 굴립니다.",160,140,1000,190,23)
	txt("장면 재생 속도",160,390,600,44,22,GOLD)
	for i in range(3):
		var rate=1<<i
		btn("× "+str(rate),160+i*164,455,145,50,set_speed.bind(rate),rate==speed)
	btn("돌아가기",160,570,220,52,home)

func set_speed(rate):
	speed=rate
	cfg.set_value("options","speed",speed)
	cfg.save(save_path)
	settings()

func characters():
	clear("첫 번째 기록")
	pic(COVER,Rect2(905,0,767,896),75,104,430,555)
	txt("제1장   ·   처형 전날",565,120,640,60,32,GOLD)
	txt("해적 검사    /    왕국 지하 감옥",565,210,650,54,25)
	txt("동이 트기 전에 자유를 되찾아야 한다.",565,268,650,50)
	btn("이야기 시작",565,532,275,60,start.bind("intro"),true)

func start(where):
	if cfg.has_section("run"):
		clear("새로운 기록")
		txt("현재 이어하기 기록을 새 게임으로 교체할까요?",100,245,1080,75,26,GOLD,true)
		btn("취소",420,390,200,54,home)
		btn("시작",655,390,200,54,new_game.bind(where),true)
	else: new_game(where)



func store(where: String) -> void:
	page = where
	cfg.set_value("run","page",where)
	cfg.set_value("run","state",flow.state.duplicate(true))
	cfg.set_value("archive","badges",flow.badges)
	cfg.set_value("archive","records",flow.records)
	if cfg.save(save_path) != OK:
		push_error("운명 기록 저장 실패")

func new_game(where: String) -> void:
	flow.badges = cfg.get_value("archive","badges",[])
	flow.records = cfg.get_value("archive","records",[])
	flow.begin(not cfg.has_section("run"))
	store(where)
	resume_game()

func resume_game() -> void:
	flow.state = cfg.get_value("run","state").duplicate(true)
	flow.restore_chapter()
	flow.badges = cfg.get_value("archive","badges",[])
	flow.records = cfg.get_value("archive","records",[])
	match cfg.get_value("run","page"):
		"intro": story(false)
		"editor": story(true)
		"watch": watch()
		"report": ending()
		"trial":
			flow.state.risk=true
			trial_screen(false)
		"realize": play(false)
		_: cancel()

func story(editor: bool) -> void:
	store("editor" if editor else "intro")
	clear("첫 페이지   ·   운명의 편집자" if editor else "프롤로그   ·   비어 있는 서명")
	var h := INTRO.get_height()/2.0
	pic(INTRO,Rect2(0,h if editor else 0,INTRO.get_width(),h),100,80,1080,540)
	if editor:
		rect(100,535,1080,85,"090d15dd")
		txt("나는 이름 없는 편집자. 이 시계로 네 하루를 되감을 수 있어.",120,536,1040,40,25,GOLD,true)
		txt("잉크는 세 방울뿐이야. 어느 순간을 바꾸겠어?",120,576,1040,40,21,PAPER,true)
	else:
		txt("해적 검사는\n동이 트면 처형된다",669,205,341,148,34,DARK,true)
		txt("서명",691,425,140,50,21,DARK)
	btn("예정된 미래 보기" if editor else "첫 페이지 펼치기",475,637,330,57,watch if editor else story.bind(true),true)

func panel(index: int, x: int, y: int, w: int, h: int) -> void:
	if index == Flow.PATCHED_BOAT_ART:
		var boat := preload("res://games/tomas/editor/assets/patched_boat.png")
		pic(boat,Rect2(Vector2.ZERO,boat.get_size()),x,y,w,h)
		return
	if index == Flow.EMPTY_ART:
		var clock := preload("res://games/tomas/editor/assets/empty_time.png")
		pic(clock,Rect2(Vector2.ZERO,clock.get_size()),x,y,w,h)
		return
	if index >= Flow.ESCAPE_ART:
		var city := preload("res://games/tomas/editor/assets/city.png")
		var tile := index - Flow.ESCAPE_ART
		var extent := Vector2(city.get_size()) * 0.5
		var corner := Vector2(tile%2,floori(tile/2.0))*extent
		pic(city,Rect2(corner,extent).grow(-2),x,y,w,h)
		return
	if index < 4:
		var cell := Vector2(PRISON.get_size()) * 0.5
		var origin := Vector2(index % 2, floori(index / 2.0)) * cell
		var region := Rect2(origin,cell).grow(-2)
		if w > h:
			var crop := maxf(0.0,region.size.y-region.size.x*h/w)
			if index == 1 or index == 2:
				region.position.y += crop
			region.size.y -= crop
		pic(PRISON,region,x,y,w,h)
		return
	var atlas = ROUTES if index >= 16 else MANGA
	var size_px: float = atlas.get_width()/4.0
	pic(atlas,Rect2((index%4)*size_px+4,floori(index%16/4.0)*size_px+4,size_px-8,size_px-8),x,y,w,h)

func prose(s: String,x: int,y: int,w: int,h: int,n: int,color: Color) -> void:
	var label = txt("",x,y,w,h,n,color,true)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size = Vector2(w,h)
	label.text = s

func watch() -> void:
	store("watch")
	var s := flow.state
	clear(DAYS[s.day-1]+"   ·   예정된 미래")
	var result := flow.resolve(s.slots)
	rect(55,84,1170,541,"eee2c8")
	for i in 4:
		var x := 68 if i%2 == 0 else (732 if i == 1 else 544)
		var y := 97 if i < 2 else 362
		var w := 652 if i in [0,3] else 464
		var data := flow.event(s.slots[i])
		rect(x,y,w,250,"171411")
		panel(data[2],x+4,y+4,w-8,242)
		var shade := GradientTexture2D.new()
		var caption_top: bool = data[2] == 1
		if caption_top:
			shade.fill_from = Vector2.DOWN
			shade.fill_to = Vector2.ZERO
		else:
			shade.fill_to = Vector2.DOWN
		shade.gradient = Gradient.new()
		shade.gradient.offsets = PackedFloat32Array([0,0.3,0.68,1])
		shade.gradient.colors = PackedColorArray([Color("0c0b0a00"),Color("0c0b0aab"),Color("0c0b0af5"),Color("0c0b0aff")])
		var backdrop := TextureRect.new()
		backdrop.texture = shade
		backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
		place(backdrop,x+4,y+(4 if caption_top else 126),w-8,120)
		txt(TIMES[i]+"   ·   "+data[0],x+20,y+(10 if caption_top else 165),w-40,29,16,GOLD)
		var caption = txt("",x+20,y+(39 if caption_top else 194),w-40,48,18,Color("fff9ed"))
		caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		caption.text = result.lines[i] if i < result.lines.size() else "이후의 기록은 없다."
	btn("그대로 진행",339,642,260,55,preview)
	btn("시간을 되감아 편집",624,642,317,55,play.bind(true),true)

func cancel() -> void:
	selected = -1
	first = -1
	board()

func board(note: String = "") -> void:
	var s := flow.state
	store("edit")
	clear(DAYS[s.day-1]+"   ·   운명 편집실")
	rect(0,70,1280,650,"141922")
	rect(18,83,218,618,"0e1118")
	rect(235,83,1,618,"897348")
	var portrait := preload("res://shared/assets/swordsman.png")
	rect(30,93,193,144,"94734a")
	pic(portrait,Rect2(Vector2.ZERO,portrait.get_size()),31,94,191,142)
	txt("해 적   검 사",20,240,212,43,26,PAPER,true)
	txt(["사형수","탈주자","도망자"][s.day-1],20,281,212,31,17,Color("e88b72"),true)
	txt("생명력       %d / 20"%s.hp,37,326,180,34,20,GOLD)
	rect(36,365,180,6,"35252a")
	rect(36,365,9*s.hp,6,"ae4242")
	var item := "만능열쇠" if s.get("master",false) else "출입증" if s.get("pass_token",false) else "갈고리" if s.get("hook",false) else ""
	var stats := ["상태       "+("손목 골절" if s.get("fracture",false) else "경계 중" if s.get("watched",false) else "양호"),"무기       "+("왕국 검" if s.stolen else "없음"),"방어구    "+("외투" if s.get("coat",false) else "죄수복"),"지원       "+("뗏목" if s.friend else "없음"),"소지품    "+(item if item else "감방 열쇠" if s.key else "증표" if s.get("recruit",false) else "빵" if s.bread else "없음")]
	for j in stats.size():
		txt(stats[j],37,390+j*45,190,40,18,PAPER)
	txt("잉크    %d / 3"%s.ink,20,626,212,54,25,MINT,true)
	txt(flow.hint(),260,77,739,38,18,GOLD)
	if flow.needs_trial():
		btn("도전 취소",861,77,169,36,toggle_risk)
		btn("판정 카드 · 상태",1050,77,198,36,tools_page)
	elif flow.can_risk():
		btn("위험 감수 · 주사위",1050,77,198,36,toggle_risk)
	elif s.get("fracture",false) and not s.get("locked",false):
		btn("골절 치료 · 잉크 1",1050,77,198,36,heal).disabled=s.ink<1
	rect(260,136,990,1,"866c48")
	var result := flow.resolve(s.slots)
	for i in 4:
		var x := 258+251*i
		var data := flow.event(s.slots[i])
		var fixed := i not in flow.targets()
		rect(x+73,116,90,40,"252935")
		txt(TIMES[i],x,115,237,40,20,GOLD,true)
		btn("",x,167,237,294,pick.bind(i))
		rect(x+5,172,227,284,"171c25")
		panel(data[2],x+7,174,223,127)
		rect(x+12,180,65,33,"0b0f19ee")
		txt("고정" if fixed else "기회" if i == flow.targets()[0] else "조건",x+12,180,65,33,15,GOLD,true)
		txt(data[0],x,304,237,39,21,PAPER,true)
		prose(result.lines[i] if i < result.lines.size() else "이후의 기록은 없다.",x+9,339,219,68,16,Color("e0d3bd"))
		rect(x+14,408,209,1,"61543e")
		var effect := "진행 불가" if i >= result.lines.size() else "체포" if result.failure and i == result.lines.size()-1 else "결과 변경" if result.lines[i]!=data[1] else "편집 불가" if fixed else "순서 변경 가능"
		if flow.needs_trial() and i==flow.trial_index():
			effect = "주사위 2개로 판정"
		elif result.hp < s.hp and s.slots[i] in ["current","dropped_key"]:
			effect = "생명력 -3"
		txt(effect,x,411,237,41,17,MINT if effect not in ["체포","생명력 -3"] else Color("ed896f"),true)
		if flow.valid(selected,i):
			rect(x,167,237,5,GOLD if first == i else MINT)
	var help: String = ["탈출 수단 확보","성문 통과","출항할 배 확보"][s.day-1]+"   /   카드를 선택하고 밝게 표시된 사건을 누르세요."
	if selected >= 0:
		help = CARDS_NAME[selected]+"   /   "+("두 번째 사건을 고르세요." if first >= 0 else "밤을 선택해 다음 경로를 확인하세요." if selected==3 and not flow.needs_trial() else "대상 사건을 고르세요.")
	elif flow.needs_trial() and not s.has("charm"):
		help = "위험 감수   /   보호와 예지를 쓸 수 있습니다. 도전 취소 시 잉크를 돌려받고 다시 편집할 수 있습니다."
	elif s.has("charm"):
		help = Check.CARDS[s.charm]+"   ·   "+Check.HINTS[s.charm]+("   [%d]"%s.fixed if s.has("fixed") else "")
	elif 3 in s.used:
		help = "예지   ·   결과표 공개" if flow.needs_trial() else "예지   ·   "+flow.prophecy()
	elif result.tradeoff:
		help = result.tradeoff
	elif s.day == 3 and s.get("doctor",false):
		help = "어제 구한 의사가 부두에서 기다린다. 시간 왜곡으로 출항하면 생명력을 최대 4 회복한다."
	txt(note if note else help,260,466,997,42,18,GOLD)
	var slot := 0
	for i in s.cards:
		if i in s.used:
			continue
		var x := 258+155*slot
		slot += 1
		var active: bool = selected == i
		var blocked: bool = s.ink<Flow.PRICE[i] or (flow.needs_trial() and i not in [2,3])
		btn("",x,512,145,184,choose.bind(i),active).disabled = blocked
		pic(CARDS,Rect2(i%3*512+2,floori(i/3.0)*512+2,508,508),x+5,517,135,106)
		if blocked:
			rect(x+5,517,135,106,"000000aa")
		txt(str(Flow.PRICE[i])+"  "+CARDS_NAME[i],x,624,145,35,16,DARK if active else GOLD,true)
		txt("결과표 공개" if flow.needs_trial() and i==3 else DESC[i],x,656,145,31,13,DARK if active else PAPER,true)
	btn("선택 취소",1045,512,205,47,cancel)
	btn("미래 미리보기",1045,572,205,49,odds_page if flow.needs_trial() else preview)
	btn("운명 확정",1045,635,205,61,confirm_day,true)

func toggle_risk() -> void:
	flow.toggle_risk()
	cancel()

func choose(card: int) -> void:
	selected = card
	first = -1
	for i in 4:
		if flow.valid(card,i):
			board()
			return
	selected = -1
	board("현재 이 카드로 바꿀 수 있는 사건이 없습니다.")

func pick(i: int) -> void:
	if not flow.valid(selected,i):
		board("이 사건은 날짜와 경로에 따라 고정됩니다." if i not in flow.targets() else "사용할 카드와 대상을 확인하세요.")
		return
	if selected < 2:
		if first == i or first < 0:
			first = -1 if first == i else i
			board()
			return
	preview(flow.edited(selected,i))

func preview(change: Dictionary = {}) -> void:
	var original := flow.state
	if change:
		flow.state = change
	var s := flow.state
	var result := flow.resolve(s.slots)
	clear("편집 미리보기" if change else "하루의 기록")
	if not change and flow.needs_trial():
		odds_page()
		return
	if change:
		for i in 4:
			var y := 99+87*i
			txt(TIMES[i],88,y,112,65,20,GOLD)
			txt(flow.event(s.slots[i])[0],211,y,300,65,23,MINT if original.slots[i]!=s.slots[i] else PAPER)
			prose(result.lines[i] if i < result.lines.size() else "기록 없음",506,y,681,65,20,PAPER)
			rect(88,y+75,1100,1,"705b43")
	else:
		const Journal = preload("res://scripts/day_journal.gd")
		prose(Journal.title(result),110,118,1060,72,32,GOLD)
		rect(288,210,704,1,"705b43")
		prose(Journal.write(result),170,225,940,206,23,PAPER)
	txt("생명력  %d → %d       잉크  %d → %d"%[s.hp,result.hp,original.ink,s.ink],75,458,1130,55,24,GOLD,true)
	var detail: String = flow.hint()
	if result.get("hull_damaged",false):
		detail = Flow.BOAT_STATUS
	if result.tradeoff:
		detail = result.tradeoff + ("\n"+detail if detail else "")
	prose(detail,72,514,1136,85,19,GOLD if result.tradeoff else MINT)
	flow.state = original
	btn("돌아가기",372,611,240,55,cancel)
	btn("편집 적용" if change else "운명 확정",649,611,259,55,apply_card.bind(change) if change else confirm_day,true)

func apply_card(change: Dictionary) -> void:
	flow.state = change
	cancel()
	if 3 in change.used and flow.needs_trial():
		odds_page()

func confirm_day() -> void:
	clear("운명을 확정할까요?")
	var s := flow.state
	var result := flow.resolve(s.slots)
	prose(flow.hint(),80,155,1120,84,26,GOLD)
	if flow.needs_trial():
		prose(Check.breakdown(s),80,241,1120,62,20,MINT)
		prose(flow.warning(),70,309,1140,72,19,PAPER)
	elif result.tradeoff:
		prose(result.tradeoff,80,241,1120,110,20,MINT)
	else:
		prose(preload("res://scripts/day_journal.gd").write(result),95,238,1090,143,19,PAPER)
	txt("확정 뒤에는 시간표를 바꿀 수 없습니다.    남은 잉크 %d"%s.ink,80,395,1120,50,19,PAPER,true)
	btn("돌아가기",390,494,230,54,cancel)
	btn("운명 실현",660,494,230,54,play.bind(false),true)

# The two visible halves come from consecutive spreads. The turning sheet
# carries the old page on its front and the new page on its reverse.
class Leaf extends Node2D:
	var old_tex:Texture2D
	var new_tex:Texture2D
	var fraction=0.0
	const COLS=32
	const ROWS=10
	const WIDTH=528.0
	const HEIGHT=408.0

	func move_leaf(value):
		fraction=clampf(value,0.0,1.0)
		queue_redraw()

	# Integrate the tangent along each row. The spine stays fixed while
	# the lower outer corner curls ahead of the rest of the page.
	func row(v:float):
		var points=PackedVector2Array()
		var colors=PackedColorArray()
		var x=0.0
		var z=0.0
		var lift=sin(PI*fraction)
		for j in range(COLS+1):
			var u=maxf(0.0,(j-0.5)/COLS)
			var corner=pow(u,4)*pow(v,3)
			var curl=0.60*(u-0.45)+0.16*(v-0.5)*u
			var peel=1.15*corner*pow(1.0-fraction,4)*sin(PI*(2.0*fraction-fraction*fraction))
			var angle=clampf(PI*fraction+curl*lift+peel,0.0,PI)
			if j>0:
				x+=WIDTH/COLS*cos(angle)
				z+=WIDTH/COLS*sin(angle)
			var y=(v-0.5)*HEIGHT*(1.0+z/5300.0)-z*0.038-34.0*peel
			points.append(Vector2(x,y))
			var light=1.0-0.34*sin(angle)+0.15*lift*sin(PI*u)
			colors.append(Color(light,light,light,1))
		return [points,colors]

	func _draw():
		var prev=row(0.0)
		for r in range(ROWS):
			var next=row(float(r+1)/ROWS)
			var a:Vector2=prev[0][COLS]
			var b:Vector2=next[0][COLS]
			var lift=sin(PI*fraction)
			var blur=48.0*lift
			if blur>0.01:
				var shift=Vector2(blur,0)
				var dark=Color(0.10,0.05,0.02,0.42*lift)
				var fade=Color(0.10,0.05,0.02,0)
				draw_primitive(PackedVector2Array([a,b,b+shift,a+shift]),PackedColorArray([dark,dark,fade,fade]),PackedVector2Array())
			for j in range(COLS):
				var p:Vector2=prev[0][j]
				var q:Vector2=prev[0][j+1]
				var s:Vector2=next[0][j+1]
				var t:Vector2=next[0][j]
				var front=(q-p).cross(t-p)+(s-q).cross(t-q)>0
				var step_x=(0.5 if front else -0.5)/COLS
				var u=0.5+j*step_x
				var v=float(r)/ROWS
				var w=float(r+1)/ROWS
				var uv=PackedVector2Array([Vector2(u,v),Vector2(u+step_x,v),Vector2(u+step_x,w),Vector2(u,w)])
				var shades=PackedColorArray([prev[1][j],prev[1][j+1],next[1][j+1],next[1][j]])
				draw_primitive(PackedVector2Array([p,q,s,t]),shades,uv,old_tex if front else new_tex)
			prev=next

func make_spread(i: int) -> Texture2D:
	var vp=SubViewport.new()
	vp.size=Vector2i(1056,408)
	vp.disable_3d=true
	vp.render_target_update_mode=SubViewport.UPDATE_ONCE
	ui.add_child(vp)
	var holder=ui
	ui=Control.new()
	ui.theme=theme
	vp.add_child(ui)
	ui.size=Vector2(1056,408)

	var s := flow.state
	var data := flow.event(s.slots[i])
	var outcome := flow.resolve(s.slots)
	var lines: Array = outcome.lines
	rect(0,0,1056,408,"efdfbf")
	var art: int = data[2]
	if i==3 and outcome.get("owns_boat",false):
		art=Flow.PATCHED_BOAT_ART
	elif i==3 and outcome.get("rescue",false):
		art=26
	elif i==lines.size()-1 and outcome.failure:
		art=8 if s.day>1 else 16
	elif i==3 and s.day==1 and outcome.get("grade",0)==-3 and outcome.get("hook",false):
		art=16
	panel(art,17,17,494,374)
	txt(DAYS[s.day-1],575,37,432,38,20,Color("886633"),true)
	txt(TIMES[i]+"   ·   "+data[0],565,94,450,56,30,DARK,true)
	rect(608,169,366,1,"b79862")
	prose(lines[i] if i < lines.size() else "기록 없음",578,181,427,137,24,DARK)
	txt("—   %02d   —"%(i+1),550,349,478,36,18,Color("886633"),true)


	for j in range(16):
		rect(527-j*2,0,2,408,Color(0.21,0.1,0.03,0.32*pow(1.0-j/16.0,2)))
		rect(529+j*2,0,2,408,Color(0.21,0.1,0.03,0.21*pow(1.0-j/16.0,2)))
	ui=holder
	return vp.get_texture()

func play(rewind: bool) -> void:
	clear("시간을 되감는 중" if rewind else "운명 실현")
	var token=turn
	var pages=[3,2,1,0] if rewind else [0,1,2,3]
	var waiting := not rewind and flow.needs_trial() and not flow.state.has("dice")
	if not rewind:
		if not flow.state.get("locked",false):
			flow.lock_day()
		store("trial" if waiting else "realize")
		if waiting:
			pages.resize(flow.trial_index()+1)
		else:
			pages.resize(flow.resolve(flow.state.slots).lines.size())
			if flow.state.has("dice"):
				pages=pages.slice(flow.trial_index())
	var textures=[]
	for i in pages:textures.append(make_spread(i))
	rect(87,121,1106,454,"311916")
	rect(92,126,1096,444,"9c7041")
	rect(95,129,1090,438,"522925")
	for i in range(5):
		rect(102+i*2,153-i*2,1076-i*4,408,"b99a69" if i%2==0 else "e6d1a9")
	var halves=[]
	for j in range(2):
		var sprite=Sprite2D.new()
		ui.add_child(sprite)
		sprite.centered=false
		sprite.position=Vector2(112+528*j,142)
		sprite.texture=textures[0]
		sprite.region_enabled=true
		sprite.region_rect=Rect2(528*j,0,528,408)
		halves.append(sprite)
	var leaf=Leaf.new()
	ui.add_child(leaf)
	leaf.position=Vector2(640,346)
	leaf.hide()
	var counter=txt("",390,575,500,40,17,GOLD,true)
	btn("판정으로" if waiting else "건너뛰기",540,632,200,50,cancel if rewind else trial_screen.bind(false) if waiting else ending)
	for i in range(pages.size()):
		counter.text=TIMES[pages[i]]+"    /    "+str(i+1)+"  ·  "+str(pages.size())
		await get_tree().create_timer((0.45 if rewind else 1.85)/speed).timeout
		if turn!=token:return
		if i==pages.size()-1:break
		leaf.old_tex=textures[i]
		leaf.new_tex=textures[i+1]
		halves[1].texture=textures[i+1]
		leaf.move_leaf(0.0)
		leaf.show()
		var tween=ui.create_tween()
		tween.tween_method(leaf.move_leaf,0.0,1.0,0.8 / speed).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await tween.finished
		if turn!=token:return
		halves[0].texture=textures[i+1]
		leaf.hide()
	if rewind:cancel()
	elif waiting:trial_screen(false)
	else:ending()


func ending() -> void:
	flow.commit_day()
	if flow.state.phase=="edit":
		trial_screen(false)
		return
	store("report")
	var s := flow.state
	clear("제 %d일   ·   하루의 기록"%s.day)
	var illustration := 3 if s.failure else 31 if s.ship else Flow.GATE_ART if s.day == 2 else 3
	if s.day==1 and s.get("grade",0)==-3 and s.get("hook",false):
		illustration=16
	elif s.get("owns_boat",false):
		illustration = Flow.PATCHED_BOAT_ART
	elif s.get("rescue",false):
		illustration = 26
	panel(illustration,70,114,420,486)
	prose(flow.day_title(),514,110,705,99,30,GOLD)
	if not s.has("ending"):
		prose(flow.day_summary(),530,212,674,151,19,PAPER)
		if s.has("grade"):
			txt(s.rolled_note,512,78,703,37,17,MINT,true)
		var footer: String = s.get("trial_line","")
		if s.get("tradeoff",""):
			footer += "\n"+s.tradeoff
		prose(footer,505,571,740,115,17,GOLD)
	if s.phase == "report":
		if s.decided:
			prose(s.note,530,374,674,124,21,MINT)
			btn("다음 날로",732,534,268,55,next_day,true)
		else:
			var question := ("옆방의 죄수에게 빵을 나눠 줄까?" if s.day == 1 else "뱃사공에게 신호를 보낼까?   두 눈의 합 %d 이상 성공"%flow.threshold())
			if s.day == 2 and s.get("signal_code",false):
				question += "\n암호를 알아서 필요한 합이 %d에서 %d로 낮아졌다."%[flow.threshold()+1,flow.threshold()]
			prose(question,522,371,690,110,23,MINT)
			btn("빵 나누기" if s.day == 1 else "신호 보내기",591,508,255,55,decide.bind(true),true)
			btn("뗏목 확보" if s.day == 2 and s.bread else "지나가기",863,508,246,55,decide.bind(false))
	elif s.phase == "final":
		txt(Flow.BOAT_STATUS if s.get("hull_damaged",false) else "제1장   ·   자유항구로 출항",505,390,730,55,21,MINT,true)
		btn("항해 기록 남기기",728,480,280,55,finish,true)
	else:
		if s.has("ending"):
			prose(s.ending,510,260,716,200,24,MINT)
			if s.get("hull_damaged",false):
				txt(Flow.BOAT_STATUS,510,208,716,48,19,GOLD,true)
			if s.get("chart",false):
				txt("출항 명부에 이름 없음   ·   밀항로 해도 보유",510,456,716,64,19,GOLD,true)
		else:
			prose("다시 시간을 되감아 다른 길을 찾아보자.",510,360,716,200,18,MINT)
		btn("새 초안",727,589,261,54,new_game.bind("intro"),true)

func decide(active: bool) -> void:
	if flow.state.phase != "report" or flow.state.decided:
		return
	flow.decide(active)
	if active and flow.state.day == 2:
		store("report")
		show_die()
		return
	ending()

func show_die() -> void:
	clear("제 2일   ·   부두에 보내는 신호")
	var token = turn
	var s := flow.state
	txt("뱃사공에게 신호를 보냈다.    "+str(flow.threshold())+" 이상이면 성공",90,102,1100,50,24,GOLD,true)
	rect(125,175,1030,300,"94734a")
	rect(127,177,1026,296,"102825")
	rect(134,184,1012,282,"806640")
	rect(135,185,1010,280,"163430")
	await dice_view(s.get("signal_dice",[s.roll]),true,445)
	if token != turn:
		return
	txt("두 눈의 합 %d   ·   %s"%[s.roll,"신호 성공" if s.friend else "신호 실패"],80,490,1120,46,28,MINT if s.friend else Color("ffac92"),true)
	prose(s.note.get_slice("   ",1),120,539,1040,58,19,PAPER)
	btn("하루의 기록",493,614,294,56,ending,true)

func next_day() -> void:
	flow.advance()
	watch()

func finish() -> void:
	flow.finish()
	ending()

func fit_preview() -> void:
	scale = Vector2.ONE * minf(size.x / 1280.0, size.y / 720.0)

func tools_page() -> void:
	clear("판정 카드   ·   하루 한 장   /   잉크 %d"%flow.state.ink)
	var s := flow.state
	prose(flow.hint(),50,83,1180,50,23,GOLD)
	prose(Check.breakdown(s),50,139,1180,48,18,MINT)
	for i in 6:
		var x := 80+(i%3)*380
		var y := 210+144*floori(i/3.0)
		var chosen: bool = s.get("charm",-1)==i
		btn(Check.CARDS[i]+"   ·   "+("적용됨" if chosen else "잉크 %d"%Check.COST[i]),x,y,352,58,select_charm.bind(i),chosen).disabled=not flow.can_charm(i)
		txt(Check.HINTS[i],x,y+63,352,42,18,PAPER,true)
	prose("선택 즉시 적용됩니다. 잉크 1을 남기면 판정 후 주사위 하나를 한 번 더 굴릴 수 있습니다.",60,503,1160,55,19,GOLD)
	if s.get("fracture",false):
		btn("골절 치료 · 잉크 1",330,600,290,56,heal).disabled=s.ink<1
	btn("편집실로",658,600,270,56,cancel,true)

func heal() -> void:
	flow.treat()
	cancel()

func select_charm(i: int) -> void:
	if i==5:
		clear("운명의 고정   ·   첫 번째 주사위 눈 선택")
		for face in range(1,7):
			btn(str(face),175+face*116,290,90,90,fix_face.bind(face))
		btn("취소",510,540,260,58,tools_page)
		return
	flow.charm(i)
	cancel()

func fix_face(face: int) -> void:
	flow.charm(5,face)
	cancel()

func odds_page() -> void:
	clear("미래 미리보기   ·   두 주사위")
	var s := flow.state
	prose(flow.hint(),50,80,1180,52,23,GOLD)
	prose(Check.breakdown(s),60,133,1160,44,18,MINT)
	if 3 in s.used:
		for n in range(2,13):
			var y := 185+(n-2)*35
			rect(165,y,950,33,"163430" if n>=Check.target(s) else "241e20")
			txt("%2d     %+d     %s"%[n,n-7,Check.RANKS[n-2]],200,y,284,33,18,GOLD)
			txt(Check.detail(s,n),490,y,615,33,17,PAPER)
	else:
		panel(flow.event(s.slots[flow.trial_index()])[2],406,194,468,229)
		prose(flow.warning(),94,443,1092,80,20,PAPER)
		prose("예지를 적용하면 합계 2~12의 결과를 모두 확인할 수 있습니다.",55,529,1170,44,18,MINT)
	btn("편집실로",368,608,248,58,cancel)
	btn("운명 확정",661,608,248,58,confirm_day,true)

func dice_view(values: Array,animate: bool,ground: int,reroll: int = -1) -> void:
	var tween: Tween
	if animate:
		tween=ui.create_tween().set_parallel()
	for i in values.size():
		var die := preload("res://fate_preview/SignalDie.gd").new()
		die.value=values[i]
		die.position=Vector2(640+(i-(values.size()-1)*0.5)*236,ground)
		ui.add_child(die)
		if animate and (reroll<0 or i==reroll):
			tween.tween_method(die.move,0.0,1.0,(1.45+i*0.12)/sqrt(float(speed)))
		else:
			die.move(1.0)
	if animate:
		await tween.finished

func roll_trial(index: int = -1) -> void:
	if index<0:
		flow.throw_dice()
	else:
		flow.retry(index)
	store("trial")
	trial_screen(true,index)

func trial_screen(animate: bool,reroll: int = -1) -> void:
	var s := flow.state
	clear("제 %d일   ·   운명 판정     /     잉크 %d"%[s.day,s.ink])
	var token=turn
	prose(flow.hint(),60,82,1160,51,23,GOLD)
	prose(Check.breakdown(s),60,134,1160,42,18,MINT)
	rect(121,184,1038,256,"94734a")
	rect(123,186,1034,252,"163430")
	if not s.has("dice"):
		panel(flow.event(s.slots[flow.trial_index()])[2],405,189,470,246)
		prose(flow.warning(),60,460,1160,94,21,PAPER)
		btn("주사위 굴리기",483,596,314,61,roll_trial,true)
		return
	await dice_view(s.dice,animate,413,reroll)
	if token!=turn:
		return
	var r := flow.resolve(s.slots)
	var n := Check.total(s)
	var outcome := "목표 달성" if n>=Check.target(s) else "목표 미달"
	txt("%s   %s  %+d   →   %d   ·   %s (%+d)   /   %s"%["높은 두 눈" if s.dice.size()==3 else "두 눈",str(s.dice),Check.bonus(s),n,Check.RANKS[n-2],n-7,outcome],50,449,1180,47,23,MINT if n>=Check.target(s) else Color("ffac92"),true)
	prose(r.trial_line+"   ·   생명력 %d → %d"%[s.hp,r.hp]+"\n"+(r.failure if r.failure else r.get("trial_story","")),70,498,1140,93,18,PAPER)
	if flow.can_retry():
		txt("다시 굴리기   ·   잉크 1   /   한 번만 가능",130,587,612,35,16,GOLD,true)
		for i in s.dice.size():
			btn("%d번 눈  [%d]"%[i+1,s.dice[i]],149+i*185,627,173,49,roll_trial.bind(i)).disabled=i==0 and s.has("fixed")
	btn("결과 확정",812,616,281,60,play.bind(false),true)
