extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	create_timer(20).timeout.connect(func() -> void: quit(1))
	change_scene_to_file("res://library/Library.tscn")
	await scene_changed
	var library: Variant = current_scene
	library.select_author("Pixel Atelier")
	assert(library.gallery.get_child_count() >= 4)
	library.set_layout(true)
	library.search_games("스토리")
	assert(library.gallery.get_child_count() == 1)
	library.set_layout(false)
	library.gallery.get_child(0).pressed.emit()
	await scene_changed
	for board in [false, true]:
		var game: Variant = current_scene
		assert(game.phase == "arrival")
		_press("봉투 뒤집기")
		_press("그림 따라 찾기")
		_press("낡은 가방")
		_press("조사로 돌아가기")
		assert(game.found.is_empty())
		for name in ["우체통", "역 시계", "낡은 가방"]:
			_press(name)
			while game.phase == "inspect":
				_press(game.buttons.get_child(0).text)
		assert(game.found.size() == 3)
		_press("도장 찍기")
		_press("파도")
		assert(game.stamped.is_empty())
		for sign_name in ["별", "새잎", "파도"]:
			_press(sign_name)
		assert(game.phase == "letter")
		while game.phase == "letter":
			_press(game.buttons.get_child(0).text)
		_press("우편소를 연다")
		_press("다시 생각하기")
		_press("기관사가 된다" if board else "우편소를 연다")
		_press("막차에 오른다" if board else "열쇠를 돌린다")
		assert(game.phase == "ending" and game.slot == int(board))
		_press("라이브러리로" if board else "다시 시작")
		await scene_changed
	assert(current_scene.name == "Library")
	print("PIXEL MAIL PASS · clues, wrong order, reconsideration, both endings, replay, return")
	quit()

func _press(title: String) -> void:
	var game: Variant = current_scene
	for item in game.buttons.get_children():
		if item.text == title and not item.disabled:
			item.pressed.emit()
			return
	push_error("Missing option " + title)
	quit(1)
