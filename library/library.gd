extends Control

const GOLD := Color("f2c77e")
const TEXT := Color("f6f2e9")
const MUTED := Color("a5b4c4")
const CARD := Color("1c2635")
var games: Array
var developer := ""
var query := ""
var list_mode := false
var gallery: GridContainer
var scroll: ScrollContainer
var next_games: Button
var heading: Label
var count: Label
var filters: Array[Button] = []
var modes: Array[Button] = []
var opening := false

func box(color: Color, edge := Color.TRANSPARENT) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = edge
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	return style

func put(parent: Control, node: Control, bounds: Rect2) -> void:
	parent.add_child(node)
	node.position = bounds.position
	node.size = bounds.size
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE

func caption(parent: Control, value: String, bounds: Rect2, px: int, tint: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.add_theme_color_override("font_color",tint)
	label.add_theme_font_size_override("font_size",px)
	put(parent,label,bounds)
	return label

func action(value: String, bounds: Rect2, callback: Callable) -> Button:
	var button := Button.new()
	put(self,button,bounds)
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.text = value
	button.add_theme_font_size_override("font_size",29)
	button.add_theme_stylebox_override("normal",box(Color("192331")))
	button.add_theme_stylebox_override("hover",box(Color("334258")))
	button.add_theme_stylebox_override("pressed",box(GOLD))
	button.add_theme_color_override("font_pressed_color",Color("101722"))
	button.toggle_mode = true
	button.pressed.connect(callback)
	return button

func import_previous_saves() -> void:
	if OS.has_feature("web"):
		return
	var previous := OS.get_data_dir().path_join("Godot/app_userdata/Crimson Rose Pirates - Fate")
	for filename in ["preferences.cfg", "editor_v1.cfg", "fate_book_v2.cfg"]:
		var source := previous.path_join(filename)
		var target := ProjectSettings.globalize_path("user://" + filename)
		if FileAccess.file_exists(source) and not FileAccess.file_exists(target):
			if DirAccess.copy_absolute(source, target) != OK:
				push_warning("기존 저장 가져오기 실패 " + filename)

func _ready() -> void:
	import_previous_saves()
	theme = Theme.new()
	theme.default_font = preload("res://shared/assets/Journal.ttf")
	games = JSON.parse_string(FileAccess.get_file_as_string("res://library/catalog.json"))
	var background := ColorRect.new()
	background.color = Color("101722")
	put(self,background,Rect2(0,0,1920,1080))
	var rail := ColorRect.new()
	rail.color = Color("141e2c")
	put(self,rail,Rect2(0,0,378,1080))
	var logo := TextureRect.new()
	logo.texture = preload("res://library/icon.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	put(self,logo,Rect2(28,41,86,86))
	caption(self,"Game Library",Rect2(124,40,249,88),34,TEXT)
	caption(self,"라이브러리",Rect2(43,205,280,47),24,MUTED)
	filters.append(action("전체 게임",Rect2(30,270,318,80),select_author.bind("")))
	caption(self,"개발자",Rect2(43,409,280,47),24,MUTED)
	var author_scroll := ScrollContainer.new()
	put(self,author_scroll,Rect2(30,468,342,590))
	author_scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	var author_list := VBoxContainer.new()
	author_list.add_theme_constant_override("separation",14)
	author_scroll.add_child(author_list)
	var authors: Array[String] = []
	for game in games:
		if game.developer not in authors:
			authors.append(game.developer)
			var filter_button := action(game.developer,Rect2(0,0,318,80),select_author.bind(game.developer))
			filter_button.custom_minimum_size = Vector2(318,80)
			filter_button.reparent(author_list)
			filters.append(filter_button)
	heading = caption(self,"",Rect2(450,42,580,90),53,TEXT)
	count = caption(self,"",Rect2(450,139,580,54),27,MUTED)
	var search := LineEdit.new()
	put(self,search,Rect2(1104,56,392,76))
	search.mouse_filter = Control.MOUSE_FILTER_STOP
	search.placeholder_text = "게임·개발자·장르 검색"
	search.clear_button_enabled = true
	search.add_theme_font_size_override("font_size",27)
	var search_box := box(CARD,Color("364457"))
	search_box.content_margin_left = 20
	search.add_theme_stylebox_override("normal",search_box)
	search.text_changed.connect(search_games)
	modes.append(action("표지",Rect2(1530,56,151,76),set_layout.bind(false)))
	modes.append(action("목록",Rect2(1694,56,151,76),set_layout.bind(true)))
	next_games = action("다음 게임",Rect2(759,65,282,72),browse_page)
	next_games.toggle_mode = false
	scroll = ScrollContainer.new()
	put(self,scroll,Rect2(440,213,1440,842))
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	scroll.get_v_scroll_bar().value_changed.connect(_show_direction)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	gallery = GridContainer.new()
	gallery.add_theme_constant_override("h_separation",44)
	gallery.add_theme_constant_override("v_separation",28)
	scroll.add_child(gallery)
	refresh()

func select_author(name_filter: String) -> void:
	developer = name_filter
	refresh()

func search_games(value: String) -> void:
	query = value.strip_edges()
	refresh()

func set_layout(use_list: bool) -> void:
	list_mode = use_list
	refresh()

func browse_page() -> void:
	var bar := scroll.get_v_scroll_bar()
	var last := int(bar.max_value - bar.page)
	var step := 714 if list_mode else 848
	scroll.scroll_vertical = 0 if scroll.scroll_vertical >= last - 1 else mini(last, scroll.scroll_vertical + step)

func _show_direction(offset: float) -> void:
	var bar := scroll.get_v_scroll_bar()
	next_games.text = "처음으로" if offset > 0 and offset >= bar.max_value - bar.page - 1 else "다음 게임"

func refresh() -> void:
	scroll.scroll_vertical = 0
	_show_direction(0)
	for child in gallery.get_children():
		gallery.remove_child(child)
		child.queue_free()
	for item in filters:
		item.set_pressed_no_signal(item.text == developer if developer else item == filters[0])
	modes[0].set_pressed_no_signal(not list_mode)
	modes[1].set_pressed_no_signal(list_mode)
	heading.text = developer if developer else "전체 게임"
	gallery.columns = 1 if list_mode else 2
	for game in games:
		if developer and game.developer != developer:
			continue
		if query and (game.title+" "+game.developer+" "+game.get("genre", "")).findn(query) < 0:
			continue
		add_game(game)
	count.text = "게임 %d개" % gallery.get_child_count() if gallery.get_child_count() else "검색 결과가 없습니다."
	next_games.visible = gallery.get_child_count() > (3 if list_mode else 4)

func add_game(game: Dictionary) -> void:
	var card := Button.new()
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.custom_minimum_size = Vector2(1392,210) if list_mode else Vector2(674,396)
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.add_theme_stylebox_override("normal",box(CARD,Color("334157")))
	card.add_theme_stylebox_override("hover",box(Color("263447"),GOLD))
	card.add_theme_stylebox_override("focus",box(Color.TRANSPARENT,GOLD))
	var web_url: String = game.get("web_url", "")
	if web_url.is_empty():
		card.accessibility_name = game.title + " 실행"
		card.pressed.connect(launch.bind(game.scene))
	else:
		card.accessibility_name = game.title + " 브라우저에서 열기"
		card.tooltip_text = "웹게임 열기"
		card.pressed.connect(launch_web.bind(web_url, game.get("local_web_path", "")))
	gallery.add_child(card)
	var cover := TextureRect.new()
	var art := AtlasTexture.new()
	art.atlas = load(game.cover)
	var crop: Array = game.get("crop",[0,0,1,1])
	art.region = Rect2(Vector2(crop[0],crop[1])*art.atlas.get_size(),Vector2(crop[2],crop[3])*art.atlas.get_size())
	cover.texture = art
	cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if game.has("genre"):
		cover.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	put(card,cover,Rect2(12,12,290,186) if list_mode else Rect2(12,12,650,226))
	var x := 336 if list_mode else 28
	var y := 17 if list_mode else 246
	var byline: String = game.developer
	if game.has("genre"):
		byline += "    /    " + game.genre
	caption(card,byline,Rect2(x,y,393,34),24,GOLD)
	var updated := caption(card,game.updated_at,Rect2(x+414,y,200,34),23,MUTED)
	updated.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	caption(card,game.title,Rect2(x,y+35,460,55),40,TEXT)
	var info: String = game.description
	if game.has("controls"):
		info = game.duration + "    /    " + game.controls
		if list_mode:
			info += "    ·    " + game.description
		card.tooltip_text = game.description
	var description := caption(card,info,Rect2(x,y+88,824 if list_mode else 614,68 if list_mode else 58),24,MUTED)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var play_text := "실행" if web_url.is_empty() else "웹 실행"
	var play := caption(card,play_text,Rect2(1202 if list_mode else 497,y+35,144,60),29,Color("152132"))
	play.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	play.add_theme_stylebox_override("normal",box(GOLD))

func launch(scene: String) -> void:
	if opening:
		return
	opening = true
	# Finish dispatching the touch release before detaching its button.
	_open_scene.call_deferred(scene)

func _open_scene(scene: String) -> void:
	if get_tree().change_scene_to_file(scene) != OK:
		opening = false
		count.text = "게임을 열 수 없습니다."

func launch_web(web_url: String, local_web_path: String) -> void:
	if OS.has_feature("web") and not local_web_path.is_empty():
		var opened := bool(JavaScriptBridge.eval("""
			(() => {
				const target = %s;
				const gameUrl = new URL(target.path, location.href);
				const localHost = ["localhost", "127.0.0.1", "[::1]"].includes(location.hostname);
				if (!localHost && gameUrl.href !== new URL("index.html", target.url).href) return false;
				if (document.getElementById("local-web-game")) return true;
				const gameView = document.createElement("dialog");
				gameView.id = "local-web-game";
				gameView.setAttribute("aria-label", "웹게임");
				gameView.style.cssText = "position:fixed;inset:0;width:100%%;height:100%%;max-width:none;max-height:none;margin:0;padding:0;border:0;background:#101722;color:white;box-sizing:border-box";
				const layout = document.createElement("div");
				layout.style.cssText = "height:100%%;display:flex;flex-direction:column";
				const back = document.createElement("button");
				back.textContent = "라이브러리로";
				back.style.cssText = "align-self:flex-start;margin:6px 12px;padding:8px 14px;border:1px solid #f2c77e;background:#1c2635;color:#fff;border-radius:6px;font:inherit;cursor:pointer";
				back.addEventListener("click", () => gameView.close());
				gameView.addEventListener("close", () => {
					gameView.remove();
					document.querySelector("canvas")?.focus();
				});
				layout.append(back);
				gameView.append(layout);
				document.body.append(gameView);
				gameView.showModal();

				fetch(gameUrl, { method: "HEAD" }).then(response => {
					if (!response.ok) throw new Error("Missing game build");
					if (!gameView.isConnected) return;
					const frame = document.createElement("iframe");
					frame.title = "웹게임";
					frame.style.cssText = "border:0;width:100%%;flex:1;min-height:0";
					frame.src = gameUrl.href;
					layout.append(frame);
					frame.focus();
				}).catch(() => {
					const status = document.createElement("p");
					status.textContent = "웹게임 빌드를 찾을 수 없습니다.";
					layout.append(status);
				});
				return true;
			})()
		""" % JSON.stringify({"path": local_web_path, "url": web_url}), true))
		if opened:
			return
	if not web_url.begins_with("https://") or OS.shell_open(web_url) != OK:
		count.text = "웹게임을 열 수 없습니다."
