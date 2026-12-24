extends SceneTree

const Flow = preload("res://scripts/day_flow.gd")
class FixedRoll extends Flow:
	var face := 1
	func roll_die() -> int:
		return face

func _initialize() -> void:
	var game := FixedRoll.new()
	game.save_path = "user://voyage_test_%d.cfg" % OS.get_process_id()
	game.start()
	var old := ConfigFile.new()
	var legacy := game.state.duplicate(true)
	for field in ["hero","guest","bread","friend","decided","note"]:
		legacy.erase(field)
	old.set_value("editor","run",legacy)
	old.set_value("editor","records",["기존 항로"])
	assert(old.save(game.save_path) == OK and game.restore())
	assert(game.state.hero == 0 and game.records == ["기존 항로"])
	game.slot = 1
	game.start(true)
	assert(game.save_run() == OK)
	var second := game.state.duplicate(true)
	for hero in 4:
		for face in range(1,7):
			game.slot = 2
			game.face = face
			game.start(false,hero)
			game.state.guest = (hero+1)%4
			assert(game.state.guest != hero)
			game.commit_day()
			game.decide(true)
			game.decide(false)
			assert(game.state.bread)
			game.state.day += 1
			game.open_day()
			game.commit_day()
			assert(game.state.phase == "report")
			game.decide(true)
			var won := face >= (2 if hero == 2 else 3)
			assert(game.state.friend == won)
			assert(game.save_run() == OK and game.restore())
			game.face = 7-face
			game.decide(true)
			assert(game.state.roll == face)
			game.state.day += 1
			game.open_day()
			game.commit_day()
			assert(game.state.phase == "final" and game.state.rescue)
			assert(game.save_run() == OK and game.restore())
			assert(game.candidates().size() == (4 if won else 2))
			game.finish(8)
			assert(game.state.phase == "final")
			var count := game.records.size()
			var winner: int = game.state.third if won else -1
			game.finish(winner)
			game.finish(-1)
			assert(game.records.size() == count+1)
			for i in 4:
				assert(game.state.ending.contains(Flow.Fate.WISH[i]) == (winner == i))
				assert(game.state.ending.contains(Flow.Fate.TRAGEDY[i]) == (winner != i))
			assert(game.save_run() == OK and not game.restore())
			assert(game.resume_slot(1) and game.state == second)
			assert(game.resume_slot(0) and game.state.hero == 0)
	assert(game.unlocked == [0,1,2,3])
	assert(game.badges.size() == 6)
	game.start()
	game.commit_day()
	game.decide(true)
	game.state.day += 1
	game.open_day()
	game.commit_day()
	game.decide(false)
	assert(game.state.friend and game.state.roll == 0)
	DirAccess.remove_absolute(game.save_path)
	print("VOYAGE PASS")
	quit()
