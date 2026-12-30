extends CenterContainer

const SOURCE := "res://games/tomas/dungeon-broker/index.html"
const FOLDER := "user://tomas/dungeon-broker"
const LIBRARY := "res://library/Library.tscn"
var status := Label.new()
var was_open := false

func _ready() -> void:
	var column := VBoxContainer.new()
	add_child(column)
	column.add_theme_constant_override("separation", 24)
	var cover := TextureRect.new()
	cover.texture = preload("res://games/tomas/dungeon-broker/assets/cover.webp")
	column.add_child(cover)
	column.add_child(status)
	_add_button(column, "브라우저에서 다시 열기", _play)
	_add_button(column, "라이브러리로", _back)
	set_process(false)
	_play()

func _add_button(parent: Control, title: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size.y = 72
	button.add_theme_font_size_override("font_size", 28)
	button.pressed.connect(callback)
	parent.add_child(button)

func _play() -> void:
	status.add_theme_font_size_override("font_size", 24)
	status.text = "던전 부동산 중개인 · 브라우저에서 열 수 없습니다."
	var data := FileAccess.get_file_as_bytes(SOURCE)
	if data.is_empty():
		return
	if OS.has_feature("web"):
		was_open = bool(JavaScriptBridge.eval("""
			(() => {
				const view = document.createElement('dialog');
				view.id = 'tomas-broker';
				view.style.cssText = 'padding:0;border:0;width:100vw;height:100vh;max-width:none;max-height:none;background:#101521';
				const back = document.createElement('button');
				back.textContent = '라이브러리로';
				back.style.cssText = 'height:40px;background:#ffce81;padding:0 18px;border:none';
				back.onclick = () => view.close();
				view.onclose = () => { view.remove(); document.querySelector('canvas')?.focus(); };
				const frame = document.createElement('iframe');
				frame.title = '던전 부동산 중개인';
				frame.style.cssText = 'display:block;width:100vw;height:calc(100vh - 40px);border:none';
				frame.srcdoc = %s;
				view.append(back, frame);
				document.body.append(view);
				view.showModal();
				frame.focus();
				return true;
			})()
		""" % JSON.stringify(data.get_string_from_utf8()), true))
		set_process(was_open)
		return
	if DirAccess.make_dir_recursive_absolute(FOLDER) != OK:
		return
	var path := FOLDER.path_join("index.html")
	var output := FileAccess.open(path, FileAccess.WRITE)
	if not output or not output.store_buffer(data):
		return
	output.close()
	if OS.shell_open(ProjectSettings.globalize_path(path)) == OK:
		status.text = "던전 부동산 중개인 · 기본 브라우저에서 플레이하세요."

func _process(_delta: float) -> void:
	if was_open and not JavaScriptBridge.eval("!!document.getElementById('tomas-broker')", true):
		set_process(false)
		_back()

func _back() -> void:
	get_tree().change_scene_to_file(LIBRARY)
