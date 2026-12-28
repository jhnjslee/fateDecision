extends Control

const VIEW := preload("res://games/pixel-atelier/mail/assets/distance.png")
const TRACKS := preload("res://games/pixel-atelier/mail/assets/tracks.png")
const PLATFORM := preload("res://games/pixel-atelier/mail/assets/platform.png")
const ENGINE := preload("res://games/pixel-atelier/mail/assets/train.png")
const COURIER := preload("res://games/pixel-atelier/mail/assets/post.png")
const INK := Color("1a1830")
const CREAM := Color("fff2cf")
const HONEY := Color("ffcb7a")
const ROSE := Color("df5045")
const SPOTS := [Vector2(105, 74), Vector2(156, 161), Vector2(382, 150)]
const NAMES := ["역 시계", "낡은 가방", "우체통"]
const SIGNS := ["별", "파도", "새잎"]
const NOTES := ["일곱 살 · 별", "열세 살 · 파도", "아홉 살 · 새잎"]
const STORIES := [
	[
		["열 시 오 분. 아빠가 떠난 겨울부터 바늘이 움직이지 않는다.\n시계 밑에 어린애 손이 들어갈 만한 틈이 있다.", "틈 사이를 만진다"],
		["매끈한 나무 손잡이. 한쪽에 이가 두 개 빠진 자국이 있다.\n앞니가 흔들리던 여름, 이걸 깨물고 얼마나 울었던가.", "손잡이를 당긴다"],
		["덜컹. 시계에서 작은 발판이 내려왔다.\n일곱 살의 나는 여기 올라서서 첫 편지에 별 도장을 찍었다.", "발판을 밟아 본다"],
		["저쪽 산 너머 불빛까지 눈에 담긴다. 그날 아빠는 말했다.\n“저 불빛 하나하나에, 네 편지를 기다리는 사람이 있어.”", "별 도장을 챙긴다"]
	], [
		["손잡이에 묶인 짧은 빨간 털실. 내 목도리와 같은 실이다.\n뚜껑에는 내가 그린 바다가 아직도 파랗다.", "가방을 연다"],
		["열세 살 여름의 승차권이 한 묶음 들어 있다.\n행선지는 전부 바다 끝의 등대역. 한 장도 쓰지 않았다.", "표를 빛에 비춘다"],
		["표 뒤에 파도 도장이 겹겹이 찍혀 있다.\n조각을 맞춰 보니 운전석에 앉은 내 그림이다.", "그림을 뒤집는다"],
		["“커서 기관사가 되면 아빠를 맨 앞자리에 태울게.”\n내 서툰 글씨 밑에 답장이 있다. “앞은 네 자리야.”", "파도 도장을 챙긴다"]
	], [
		["내일이면 해진역도, 산골로 가는 우편 노선도 사라진다.\n비워 둔 우체통 안에서 또르르 구르는 소리가 난다.", "아래 칸을 연다"],
		["작고 동그란 깡통. 마을 아이들이 맡긴 편지가 빼곡하다.\n맨 위의 봉투엔 연필로 ‘꼬마 역장님, 우리도 써도 돼요?’", "깡통 바닥을 본다"],
		["‘아홉 살 기념’이라 새긴 새잎 도장이 떨어졌다.\n아빠가 순회 배달을 처음으로 내게 맡긴 봄이었다.", "봉투를 펼친다"],
		["학교로, 병원으로, 산 너머 친구에게로.\n지도에 아이들이 직접 그린 배달길이 초록빛으로 뻗어 있다.", "새잎 도장을 챙긴다"]
	]
]
const LETTER := [
	["도장 세 개가 자물쇠에 꼭 맞는다. 작은 철문 안에 거울이 있다.\n모자를 쓴 내 얼굴 위로 ‘해진역 꼬마 역장님’이 겹친다.", "내 편지를 연다"],
	["얘야. 네가 이걸 읽을 때쯤 우리 역은 문을 닫겠지.\n너한테 건넬 마지막 우편물인데, 주소를 쓰기가 참 어렵구나.", "다음 장"],
	["네가 운전 연습을 하러 간 날마다 나는 몰래 기다렸어.\n모퉁이에서 네가 모는 열차가 제일 먼저 보이거든.", "다음 장"],
	["합격 축하한다, 기관사님. 오늘 막차를 타면 내일 첫 근무에 맞을 거야.\n가방에 든 낡은 표는 버려도 좋다. 이제 네 표가 생겼으니.", "봉투를 턴다"],
	["열쇠도 하나 넣었다. 역 건물을 무료 우편소로 쓰게 해 뒀어.\n혹시 산길을 걷는 게 아직도 좋다면, 그때만 문을 열어 줘.", "마지막 줄"],
	["어느 쪽이든 내 자리는 비워 놓지 마.\n그 자리에 누가 앉는지, 나중에 꼭 편지로 알려 다오.  ― 아빠", "플랫폼을 둘러본다"]
]
var time := 0.0
var phase := "arrival"
var slot := -1
var page := 0
var found: Array[int] = []
var stamped: Array[int] = []
var end_time := 0.0
var buttons: Control
var speaker: Label
var line: Label
var whoosh: AudioStreamPlayer
var click: AudioStreamPlayer
var paper: AudioStreamPlayer

func _ready() -> void:
	theme = Theme.new()
	theme.default_font = preload("res://shared/assets/Journal.ttf")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	click = _sound(0.09, 680, 0.32)
	paper = _sound(0.23, 185, 0.9)
	whoosh = _sound(2.4, 74, 0.42)
	buttons = Control.new()
	buttons.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(buttons)
	speaker = _label(Rect2(93, 796, 1080, 64), 37, HONEY)
	line = _label(Rect2(93, 861, 1350, 147), 40, CREAM)
	_button("라이브러리로", Rect2(1598, 36, 272, 90), _back, false, self)
	_arrive()

func _sound(seconds: float, pitch: int, noise: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	var wave := AudioStreamWAV.new()
	wave.mix_rate = 22050
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	var rng := RandomNumberGenerator.new()
	rng.seed = pitch
	var data := PackedByteArray()
	var n := int(seconds * wave.mix_rate)
	data.resize(n * 2)
	var hiss := 0.0
	for i in n:
		var p := float(i) / n
		hiss = lerpf(hiss, rng.randf_range(-1, 1), 0.3)
		var body := sin(TAU * pitch * seconds * p * (1.1 - p * 0.35))
		var envelope := sin(PI * p) if seconds > 1.0 else exp(-5 * p)
		data.encode_s16(i * 2, int(7200 * lerpf(body, hiss, noise) * envelope))
	wave.data = data
	player.stream = wave
	add_child(player)
	return player

func _label(bounds: Rect2, px: int, tint: Color) -> Label:
	var node := Label.new()
	add_child(node)
	node.position = bounds.position
	node.size = bounds.size
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.add_theme_font_size_override("font_size", px)
	node.add_theme_color_override("font_color", tint)
	node.mouse_filter = MOUSE_FILTER_IGNORE
	return node

func _button(title: String, bounds: Rect2, action: Callable, hot := false, parent: Control = null) -> Button:
	var item := Button.new()
	(parent if parent else buttons).add_child(item)
	item.text = title
	item.position = bounds.position
	item.size = bounds.size
	item.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	item.add_theme_font_size_override("font_size", 36)
	item.add_theme_color_override("font_color", INK if hot else CREAM)
	item.add_theme_color_override("font_hover_color", INK)
	item.add_theme_color_override("font_pressed_color", INK)
	for state in ["normal", "pressed", "hover", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = (HONEY if hot else Color("191932f6")) if state == "normal" else CREAM
		style.border_color = HONEY if state != "pressed" else ROSE
		style.set_border_width_all(3)
		if state == "focus":
			style.draw_center = false
		item.add_theme_stylebox_override(state, style)
	item.pressed.connect(func() -> void:
		click.play()
		action.call()
	)
	return item

func _back() -> void:
	get_tree().change_scene_to_file.call_deferred("res://library/Library.tscn")

func _panel(title: String, body: String) -> void:
	buttons.hide()
	buttons.queue_free()
	buttons = Control.new()
	buttons.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(buttons)
	speaker.text = title
	line.text = body
	var width := 1330 if phase not in ["decide", "ending", "stamp"] else 985
	line.add_theme_font_size_override("font_size", 40)
	for px in range(40, 30, -1):
		if theme.default_font.get_multiline_string_size(body, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= width:
			line.add_theme_font_size_override("font_size", px)
			break

func _next(title: String, action: Callable) -> void:
	_button(title, Rect2(1438, 867, 390, 134), action, true)

func _arrive() -> void:
	phase = "arrival"
	_panel("마지막 우편열차    /    해진역", "폐역까지 열차 한 대. 마지막 편지에 주소가 없다.\n받는 사람은 ‘해진역 꼬마 역장님’. 처음 듣는 이름이다.")
	_next("봉투 뒤집기", _flip)

func _flip() -> void:
	phase = "flip"
	_panel("발신인    /    아버지", "지난겨울 돌아가신 아빠의 글씨다. ‘우리의 도장을 나이순으로.’\n봉투엔 시계와 가방, 우체통 그림이 작게 그려져 있다.")
	_next("그림 따라 찾기", _survey)

func _survey() -> void:
	phase = "survey"
	slot = -1
	var complete := found.size() == 3
	_panel("수집한 도장    /    %d개 중 %d개" % [3, found.size()],
		"세 도장을 찾았다. 이제 아빠가 남긴 순서대로 찍어 보자.\n" + _notes() if complete else
		"그림과 같은 물건을 눌러 도장의 주인을 찾자.\n" + (_notes() if found else "한 번 살펴본 물건도 다시 열 수 있다."))
	for i in 3:
		var mark: String = NOTES[i] if found.has(i) else NAMES[i]
		var pos: Vector2 = SPOTS[i] * 4 - Vector2(145, 146)
		_button(mark, Rect2(pos, Vector2(290, 100)), _inspect.bind(i), not found.has(i))
		var area := Button.new()
		buttons.add_child(area)
		area.flat = true
		area.position = pos + Vector2(0, 100)
		area.size = Vector2(290, 151)
		area.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		area.pressed.connect(_inspect.bind(i))
	if complete:
		_next("도장 찍기", _puzzle)

func _notes() -> String:
	var notes := PackedStringArray()
	for i in found:
		notes.append(NOTES[i])
	return "       ".join(notes)

func _inspect(index: int) -> void:
	phase = "inspect"
	slot = index
	page = 0
	_read()

func _read() -> void:
	paper.play()
	var letter := phase == "letter"
	var script: Array = LETTER if letter else STORIES[slot]
	if page >= script.size():
		if letter:
			_decide()
		else:
			if not found.has(slot):
				found.append(slot)
			_survey()
		return
	var current: Array = script[page]
	_panel(("아빠의 편지" if letter else NAMES[slot]) + "    /    %d · %d" % [page + 1, script.size()], current[0])
	_next(current[1], _read)
	if not letter:
		_button("조사로 돌아가기", Rect2(48, 36, 325, 90), _survey)
	page += 1

func _puzzle(feedback := "") -> void:
	phase = "stamp"
	var help := "어릴 때부터 차례로 도장을 찍자." if feedback.is_empty() else feedback
	_panel("꼬마 역장의 자물쇠    /    %d · 3" % stamped.size(), help + "\n" + _notes())
	for i in 3:
		var item := _button(SIGNS[i], Rect2(1092 + 248 * i, 867, 225, 134), _stamp.bind(i), not stamped.has(i))
		item.disabled = stamped.has(i)

func _stamp(i: int) -> void:
	if i != [0, 2, 1][stamped.size()]:
		stamped.clear()
		_puzzle("걸쇠가 풀렸다. 일곱 살부터 다시 시작하자.")
		return
	stamped.append(i)
	if stamped.size() == 3:
		phase = "letter"
		page = 0
		_read()
	else:
		_puzzle("찰칵. 다음은 %s 때의 도장이다." % ("아홉 살" if stamped.size() == 1 else "열세 살"))

func _decide() -> void:
	phase = "decide"
	_panel("열 시 오 분    /    출발 신호", "지금 떠나야 첫 근무에 맞는다. 남으면 아이들에게\n우편소를 열어 줄 수 있다. 내일은 이 열차가 없다.")
	_button("기관사가 된다", Rect2(1110, 867, 348, 134), _choose.bind(true))
	_button("우편소를 연다", Rect2(1482, 867, 348, 134), _choose.bind(false))

func _choose(board: bool) -> void:
	phase = "board" if board else "stay"
	_panel("편지의 답장", "아빠, 첫 손님은 내가 정했어요.\n가방 속 바다 그림을 운전석 옆에 붙일게요." if board else
		"아빠, 오늘도 돌아오는 길이 조금 늦겠어요.\n첫 배달지는 저 산 너머, 불이 켜진 집이에요.")
	_next("막차에 오른다" if board else "열쇠를 돌린다", _finish.bind(board))
	_button("다시 생각하기", Rect2(48, 36, 323, 90), _decide)

func _finish(board: bool) -> void:
	phase = "ending"
	end_time = time
	slot = 1 if board else 0
	whoosh.play()
	if board:
		_panel("결말    /    맨 앞자리", "닫힌 우체통 위에 빨간 목도리 하나가 남았다.\n아침 여섯 시, 내가 모는 첫 열차가 바다를 만났다.")
	else:
		_panel("결말    /    산 너머 첫 배달", "빈 선로 옆 우편소에 첫 손님이 왔다.\n아이의 편지에, 쓰지 못한 승차권으로 날개를 달았다.")
	_button("다시 시작", Rect2(1110, 867, 348, 134), _restart, true)
	_button("라이브러리로", Rect2(1482, 867, 348, 134), _back)

func _restart() -> void:
	get_tree().reload_current_scene.call_deferred()

func _process(delta: float) -> void:
	time += delta
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2(4, 4))
	var depart := clampf((time - end_time) / 3.2, 0, 1) if phase == "ending" else 0.0
	var board := phase == "ending" and slot == 1
	var train_x := 259 - roundi(563 * pow(depart, 2.3))
	draw_texture(VIEW, Vector2.ZERO)
	for i in 18:
		var x := (i * 67) % 343 + 96
		var y := (i * 13) % 39 + 23
		draw_rect(Rect2(x, y, 1, 1), Color(1, 0.88, 0.65, 0.5 + 0.5 * sin(i + time * 2)))
	draw_texture(TRACKS, Vector2.ZERO)
	draw_texture(ENGINE, Vector2(train_x, 62))
	if board:
		draw_texture_rect(COURIER, Rect2(train_x + 57, 96, 18, 21), false)
	for i in 12:
		var steam := fposmod(i * 0.083 + time * 0.34, 1.0)
		draw_circle(Vector2(train_x + 33 + roundi(46 * steam), 154 - roundi(37 * steam)), 2 + floor(steam * 6), Color(1, 0.84, 0.78, (1 - steam) * 0.14))
	draw_texture(PLATFORM, Vector2.ZERO)
	if board:
		draw_rect(Rect2(0, 0, 480, 220), Color(0.15, 0.18, 0.44, 0.48 * depart))
		draw_rect(Rect2(373, 133, 17, 4), ROSE)
		draw_rect(Rect2(387, 134, 5, 30), ROSE)
		draw_rect(Rect2(388, 159, 4, 2), HONEY)
	else:
		_courier(205 + roundi(86 * smoothstep(0, 1, depart)), 131)
		if depart > 0.0:
			var arrival := smoothstep(0.23, 1, depart)
			var child_x := 482 - roundi(139 * arrival)
			draw_set_transform(Vector2(child_x + 38, 198) * 4, 0, Vector2(-2.8, 2.8))
			draw_texture(COURIER, Vector2(0, -67), Color("b7ffb4"))
			draw_set_transform(Vector2.ZERO, 0, Vector2(4, 4))
			for r in range(55, 0, -4):
				draw_circle(Vector2(381, 149), r, Color(1, 0.66, 0.15, 0.073 * depart))
			draw_rect(Rect2(375, 139, 16, 4), CREAM)
	if phase == "survey":
		for spot in SPOTS:
			var bounce := roundi(2 * sin(time * 4))
			draw_colored_polygon(PackedVector2Array([spot + Vector2(-4,-11), spot + Vector2(4,-11), spot + Vector2(0,-7 + bounce)]), HONEY)
	elif phase == "inspect":
		var center: Vector2 = SPOTS[slot]
		for i in 6:
			var p := Vector2.from_angle(i * PI / 3 + time * 0.65)
			var pt := (center + p * (28 + 3 * sin(time * 2))).round()
			draw_rect(Rect2(pt, Vector2(1, 3)), HONEY)
			draw_rect(Rect2(pt - Vector2(1, -1), Vector2(3, 1)), HONEY)
	elif phase in ["stamp", "letter"]:
		_envelope()
	for i in 32:
		var p := Vector2(fposmod(172 * i - 12 * time, 480), 111 + fposmod(14 * i + 9 * time, 78)).round()
		draw_rect(Rect2(p, Vector2(1 + i % 2, 1)), Color(1, 0.68, 0.3, 0.55 + 0.35 * sin(i + time)))
	draw_rect(Rect2(12, 195, 456, 66), Color("17162cf5"))
	draw_rect(Rect2(12, 195, 456, 1), HONEY)
	draw_rect(Rect2(12, 196, 2, 65), ROSE)

func _courier(x: int, y: int) -> void:
	var wind := roundi(3 * sin(time * 3))
	draw_rect(Rect2(x + 9, y + 59, 40, 4), Color("140f26aa"))
	draw_texture(COURIER, Vector2(x, y))
	for k in 36:
		var offset := roundi(4 * sin(0.12 * k - time * 3) * k / 36.0)
		draw_rect(Rect2(x + 22 - k, y + 28 - floori(k / 5.0) + offset, 1, 5), ROSE)
	draw_rect(Rect2(x - 14, y + 22 + wind, 4, 1), HONEY)

func _envelope() -> void:
	var lift := roundi(2 * sin(time * 2))
	draw_rect(Rect2(0, 0, 480, 195), Color("12132870"))
	draw_set_transform(Vector2(153, 55 + lift) * 4, 0, Vector2(4, 4))
	draw_rect(Rect2(2, 4, 178, 100), Color("19122799"))
	draw_rect(Rect2(-2, -2, 178, 100), INK)
	draw_rect(Rect2(0, 0, 174, 96), Color("ffd9a0"))
	for i in 14:
		for y in [2, 90]:
			draw_rect(Rect2(i * 12 + 5, y, 8, 4), ROSE if i % 2 else Color("486592"))
	draw_colored_polygon(PackedVector2Array([Vector2(0, 7),Vector2(87, 59),Vector2(174, 7)]), Color("edaa6e"))
	for i in 3:
		var p := Vector2(42 + i * 45, 52)
		draw_circle(p, 18, Color("b97852"))
		draw_circle(p, 16, Color("ffeabc"))
		if i >= stamped.size():
			draw_circle(p, 3, Color("b97852"))
			continue
		draw_circle(p, 15, ROSE)
		match stamped[i]:
			0:
				var star := PackedVector2Array()
				for j in 10:
					star.append((p + Vector2.from_angle(-PI / 2 + PI * j / 5) * (11 if j % 2 == 0 else 5)).round())
				draw_colored_polygon(star, CREAM)
			1:
				for j in 19:
					for y in [-3, 3]:
						draw_rect(Rect2(p.x - 9 + j, p.y + y + roundi(2 * sin(j * 0.5)), 1, 2), CREAM)
			2:
				draw_colored_polygon(PackedVector2Array([p + Vector2(-8, 7), p + Vector2(-6, -4), p + Vector2(9, -9), p + Vector2(5, 5)]), CREAM)
				draw_line(p + Vector2(-8, 8), p + Vector2(4, -3), ROSE, 2)
	draw_set_transform(Vector2.ZERO, 0, Vector2(4, 4))
