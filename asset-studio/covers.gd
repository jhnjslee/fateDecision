extends SceneTree

# Run with the real renderer. Save the game viewport before the high-resolution HUD.
func _initialize() -> void:
	_capture.call_deferred()

func _capture() -> void:
	for id in ["forge", "firefly", "snow", "belfry"]:
		if not OS.get_cmdline_user_args().is_empty() and not id in OS.get_cmdline_user_args():
			continue
		var directory := "res://games/pixel-atelier/%s/" % id
		change_scene_to_file(directory + "Game.tscn")
		await scene_changed
		var game: Variant = current_scene
		var view: SubViewport
		var crop: Rect2i
		match id:
			"belfry":
				game.set_process(false)
				game.room = 2
				game.boons.assign([0, 2])
				game.enter_room()
				for frame in 62:
					game.advance(1.0 / 60.0, Vector2.ZERO, frame >= 52, false)
				game.arena.queue_redraw()
				view = game.get_node("Map/Pixels")
				crop = Rect2i(0, 0, 460, 200)
			"forge":
				game.ui.get_node("Start").pressed.emit()
				game.artist.set_process(false)
				game.artist.elite = true
				game.artist.flash = "attack"
				game.artist.impact = 0.18
				game.artist.clock = 1.0
				game.artist.queue_redraw()
				view = game.artist.get_parent()
				crop = Rect2i(0, 8, 480, 192)
			"firefly":
				view = game.get_child(0)
				crop = Rect2i(26, 7, 454, 222)
			"snow":
				game.set_process(false)
				game.selected = 0
				game.activate_pad(2)
				game.selected = 1
				game.activate_pad(0)
				game.start_wave()
				while game.phase == game.Phase.ASSAULT:
					game.advance(0.05)
				game.selected = 2
				game.activate_pad(5)
				game.selected = 1
				game.activate_pad(3)
				game.start_wave()
				while game.combo_hits == 0 and game.phase == game.Phase.ASSAULT:
					game.advance(0.05)
				game.battlefield.queue_redraw()
				view = game.get_node("Map/Pixels")
				crop = Rect2i(0, 12, 336, 155)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory + "assets"))
		var picture := view.get_texture().get_image().get_region(crop)
		if picture.save_png(directory + "assets/cover.png") != OK:
			quit(1)
			return
	print("COVERS PASS")
	quit()
