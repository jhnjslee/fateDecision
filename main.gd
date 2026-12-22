extends Control

const Flow = preload("res://scripts/day_flow.gd")
const Harbor = preload("res://scripts/harbor.gd")
const GOLD := Color("edc17a")
const PAPER := Color("f4e6c8")
const MINT := Color("89ddc6")
const RED := Color("ff9c88")
const DIM := Color("9dbabe")
const INK := Color("0b222b")
const TIMES := ["아침", "오후", "저녁", "밤"]
const PLACES := ["지하 감옥", "왕국 내부", "왕국 항구"]
const GOALS := {
	"key": "내일 아침까지 탈출 수단을 확보하라.",
	"escort": "증원군보다 먼저 마차를 멈춰라.",
	"castle": "성문을 넘어라. 교대 중에는 검을 훔칠 수 있다.",
	"ship": "검문을 피해 선적 전에 화물 정보를 얻어라.",
	"port": "어부가 떠나기 전에 밧줄을 찾아라."
}
var game := Flow.new()
var chosen := -1
var picks := []
var page: Control
var resumable := false
var save_error := false

func _ready() -> void:
	theme = Theme.new()
	if ResourceLoader.exists("res://web_korean.otf"):
		theme.default_font = load("res://web_korean.otf")
	else:
		var font := SystemFont.new()
		font.font_names = PackedStringArray(["Apple SD Gothic Neo", "Malgun Gothic", "Noto Sans CJK KR", "Sans"])
		theme.default_font = font
	add_child(Harbor.new())
	resumable = game.restore()
	title()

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
	box.set_corner_radius_all(10)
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
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
	control.add_theme_stylebox_override("normal",style(GOLD if active else Color("133641"), GOLD if active else Color("48717a")))
	control.add_theme_stylebox_override("hover",style(PAPER if active else Color("23535b"),MINT))
	control.add_theme_stylebox_override("disabled",style(INK,Color("28434b")))
	control.add_theme_color_override("font_color",INK if active else PAPER)
	control.add_theme_color_override("font_hover_color",INK if active else MINT)
	control.add_theme_color_override("font_disabled_color",DIM)
	control.pressed.connect(callback)
	place(control,rect)
	return control

func title() -> void:
	clear_page()
	panel(Rect2(0,0,1010,1080),Color("06141dd9"))
	label_at("F A T E     E D I T O R",Rect2(138,124,800,64),34,GOLD)
	label_at("운명 편집자",Rect2(125,200,865,155),124)
	label_at("내일 아침, 해적 검사의 형이 집행된다.\n잉크 세 방울로 오늘의 순서를 고쳐라.",Rect2(140,389,800,130),38,DIM)
	button("새 초안" if resumable else "게임 시작",Rect2(140,602,340,86),ask_start,true)
	if resumable:
		button("이어하기",Rect2(500,602,340,86),render)
	if not game.records.is_empty():
		button("운명 기록",Rect2(140,717,340,75),show_log.bind(true))
	if not OS.has_feature("web"):
		button("종료",Rect2(500,717 if resumable or not game.records.is_empty() else 602,340,86),get_tree().quit)
	label_at("제 1 장   /   운명의 시작      ·      출항까지 사흘",Rect2(140,960,810,50),24,GOLD)

func ask_start() -> void:
	if resumable:
		var dialog := ConfirmationDialog.new()
		dialog.dialog_text = "진행 중인 모험을 새 초안으로 덮어쓸까요?"
		dialog.confirmed.connect(begin)
		page.add_child(dialog)
		dialog.popup_centered()
	else:
		begin()

func begin() -> void:
	game.start()
	persist()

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
	elif game.state.phase == "report":
		game.state.day += 1
		game.open_day()
	persist()

func show_log(permanent: bool) -> void:
	var popup := AcceptDialog.new()
	popup.title = "운명 기록" if permanent else "소지품과 하루 기록"
	var content := RichTextLabel.new()
	content.add_theme_font_size_override("normal_font_size",27)
	if permanent:
		content.text = "\n".join(game.records)
	else:
		var s := game.state
		content.text = "무기   " + (s.weapon if s.weapon else "없음") + "\n방어구   죄수복    /    장신구   없음\n"
		content.text += "감방 열쇠 × 1 · 1일 차 간수에게서 획득" if s.key else "소지품 없음"
		content.text += "\n\n" + "\n\n".join(s.history)
	popup.add_child(content)
	page.add_child(popup)
	popup.popup_centered(Vector2i(950,580))
	popup.visibility_changed.connect(func():
		if not popup.visible:
			popup.queue_free()
	)

func render() -> void:
	clear_page()
	var s := game.state
	var edit: bool = s.phase == "edit"
	var proposal := game.preview(chosen,picks)
	var slots: Array = s.slots if proposal.is_empty() else proposal
	var outcome: Dictionary = game.resolve(slots) if edit else s
	panel(Rect2(0,0,1920,1080),Color("05151dea"))
	label_at("운명 편집자     /     제 1 장   ·   운명의 시작",Rect2(70,24,850,66),30,GOLD)
	label_at("해적 검사      체력  %d / 20      금화  0      잉크  %d / 3" % [s.hp,s.ink],Rect2(893,24,750,66),29,MINT)
	button("소지품 · 기록",Rect2(1620,26,232,60),show_log.bind(false),false,true,24)
	var heading := "%d일 차    %s" % [s.day,PLACES[s.day-1]]
	var goal: String = GOALS[s.route]
	if not edit:
		heading = "하루 기록   /   " + heading
		goal = "내일의 잉크는 3으로 회복된다."
		if s.day == 2:
			goal = "내일은 도난품 검문을 피해라." if s.stolen else "내일은 어시장에서 어부를 찾아라."
		if s.phase == "end":
			heading = "지워진 페이지" if s.failure else "제 1 장 완료   /   출항 기록"
			goal = s.failure if s.failure else s.ship + "   ·   " + s.weapon
	label_at(heading,Rect2(68,108,950,98),52)
	label_at(goal,Rect2(830,110,1030,98),33,RED if s.failure else GOLD)
	for i in 4:
		var x := 70 + 450*i
		var available: bool = game.targets().has(i) and not s.slots.has("empty")
		var selected := picks.has(i)
		var edge := GOLD if selected else (MINT if available and chosen >= 0 else Color("39575f"))
		panel(Rect2(x,238,430,346),Color("1b4047") if selected else Color("102e38"),edge)
		label_at(TIMES[i],Rect2(x+28,260,130,45),27,GOLD)
		var marker := "선택됨" if selected else "편집 가능"
		if not available:
			marker = "결합 완료" if game.targets().has(i) else "고정 · 필수 사건"
		label_at(marker if edit else "기록",Rect2(x+203,262,220,41),23,MINT if available else DIM,true)
		label_at(Flow.EVENTS[slots[i]][0],Rect2(x+27,320,380,73),37)
		var line: String = outcome.lines[i] if i < outcome.lines.size() else "진행 중단"
		label_at(line,Rect2(x+28,397,374,149),28,RED if line.contains("체포") or line.contains("−") or line.contains("붙잡") else DIM)
		if available and chosen >= 0:
			var hit := button("",Rect2(x,238,430,346),target.bind(i))
			hit.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
			hit.add_theme_stylebox_override("hover",style(Color("ffffff09"),GOLD))
			hit.add_theme_stylebox_override("pressed",style(Color("ffffff22"),GOLD))
	if edit:
		edit_bar(proposal,outcome)
	else:
		var summary := "감방 열쇠 × 1" if s.key else "감방 열쇠 없음"
		summary += "     /     " + (s.weapon if s.weapon else "무기 없음")
		summary += "     /     " + ("도난 기록 · 경계 상승" if s.stolen else "추적 없음")
		label_at(summary,Rect2(70,630,1750,88),32,MINT)
		if s.phase == "report":
			button("다음 날로   →",Rect2(1450,900,400,94),advance,true)
		else:
			button("새 초안",Rect2(1450,900,400,94),begin,true)
	if chosen < 0:
		button("타이틀로",Rect2(70,930,208,66),title,false,true,24)
	if save_error:
		label_at("저장 실패 · 저장 공간을 확인하세요.",Rect2(70,1010,900,54),24,RED)

func edit_bar(proposal: Array, outcome: Dictionary) -> void:
	var s := game.state
	var hint := "운명 카드를 고른 뒤 편집할 두 사건을 클릭하세요. 위 문장은 예상 결과입니다."
	if chosen >= 0:
		hint = "강조된 두 사건을 선택하세요.   %d / 2" % picks.size()
	if not proposal.is_empty():
		var a: int = game.targets()[0]
		hint = "%s + %s   →   %s + %s      /      잉크 %d → %d    ·    예상 체력 %d" % [
			Flow.EVENTS[s.slots[a]][0], Flow.EVENTS[s.slots[a+1]][0], Flow.EVENTS[proposal[a]][0],
			Flow.EVENTS[proposal[a+1]][0],s.ink,s.ink-Flow.COST[s.hand[chosen]],outcome.hp]
	elif s.slots.has("empty") or s.ink == 0:
		hint = "편집을 마쳤습니다. 운명을 확정하면 하루가 진행됩니다."
	label_at(hint,Rect2(70,594,1780,90),29,MINT)
	for i in s.hand.size():
		var warp: bool = s.hand[i] == "warp"
		var name_text := "시간 왜곡    ·    1 잉크\n순서 교환" if warp else "운명의 충돌    ·    2 잉크\n사건 결합"
		button(name_text,Rect2(70+i*360,705,340,155),select_card.bind(i),chosen==i,
			s.ink >= Flow.COST[s.hand[i]] and not s.slots.has("empty"),26)
	label_at("손패 %d     뽑기 %d     버림 %d" % [s.hand.size(),s.deck.size(),s.discard.size()],Rect2(335,928,550,70),26,DIM)
	if chosen >= 0:
		button("취소",Rect2(1100,911,245,96),cancel)
		button("편집 적용",Rect2(1370,911,480,96),apply_edit,true,not proposal.is_empty())
	else:
		button("운명 확정   →",Rect2(1370,911,480,96),advance,true)
