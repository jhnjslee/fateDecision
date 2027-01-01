extends CenterContainer

const SOURCE := "res://games/tomas/dungeon-broker/index.html"
const FOLDER := "user://tomas/dungeon-broker"
const LIBRARY := "res://library/Library.tscn"
var status := Label.new()
var was_open := false
var host_pid := -1
var retry: Button

func _ready() -> void:
	var column := VBoxContainer.new()
	add_child(column)
	column.add_theme_constant_override("separation", 24)
	var cover := TextureRect.new()
	cover.texture = preload("res://games/tomas/dungeon-broker/assets/cover.webp")
	column.add_child(cover)
	column.add_child(status)
	retry = _add_button(column, "다시 시도", _play)
	_add_button(column, "라이브러리로", _back)
	set_process(false)
	_play()

func _add_button(parent: Control, title: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size.y = 72
	button.add_theme_font_size_override("font_size", 28)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _play() -> void:
	status.add_theme_font_size_override("font_size", 24)
	retry.hide()
	status.text = "황혼시를 불러오는 중…"
	if OS.get_name() == "Windows":
		_launch_windows()
		return
	status.text = "게임을 열 수 없습니다."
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

func _launch_windows() -> void:
	var root := FOLDER + ("/smoke" if OS.get_environment("BROKER_SMOKE") == "1" else "")
	var path := ProjectSettings.globalize_path(root.path_join("host-v1"))
	var archive := ZIPReader.new()
	if DirAccess.make_dir_recursive_absolute(path) != OK or archive.open(SOURCE.get_base_dir().path_join("assets/broker-win64.zip")) != OK:
		_failed("게임 실행 폴더 또는 설치 패키지를 열지 못했습니다.")
		return
	for item in archive.get_files():
		if item != item.get_file() or not _write(path.path_join(item), archive.read_file(item)):
			_failed("실행 파일을 준비하지 못했습니다. 잠시 후 다시 시도해 주세요. (%s)" % item)
			return
	archive.close()
	if not _write(path.path_join("index.html"), FileAccess.get_file_as_bytes(SOURCE)):
		_failed("게임 화면 파일을 저장할 수 없습니다. 저장 공간을 확인해 주세요.")
		return
	var handle := DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE)
	host_pid = OS.create_process(path.path_join("BrokerHost.exe"), [str(handle), str(OS.get_process_id())])
	if host_pid < 0:
		_failed("게임 실행 모듈을 시작할 수 없습니다.")
	else:
		set_process(true)

func _write(path: String, data: PackedByteArray) -> bool:
	if FileAccess.file_exists(path) and FileAccess.get_file_as_bytes(path) == data:
		return true
	var file := FileAccess.open(path, FileAccess.WRITE)
	return file != null and not data.is_empty() and file.store_buffer(data)

func _failed(reason: String) -> void:
	set_process(false)
	status.text = reason
	push_warning(reason)
	retry.show()

func _exit_tree() -> void:
	if host_pid > 0 and OS.is_process_running(host_pid):
		OS.kill(host_pid)

func _process(_delta: float) -> void:
	if host_pid > 0:
		if not OS.is_process_running(host_pid):
			var result := OS.get_process_exit_code(host_pid)
			host_pid = -1
			if result == 0:
				_back()
			else:
				_failed("게임 화면 연결이 종료됐습니다. 다시 시도해 주세요. (코드 %s)" % result)
		return
	if was_open and not JavaScriptBridge.eval("!!document.getElementById('tomas-broker')", true):
		set_process(false)
		_back()

func _back() -> void:
	if OS.get_environment("BROKER_SMOKE") == "1":
		print("BROKER RETURN")
	get_tree().change_scene_to_file(LIBRARY)
