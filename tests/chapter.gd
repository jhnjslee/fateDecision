extends SceneTree

const Flow = preload("res://scripts/day_flow.gd")

func _initialize() -> void:
	var game := Flow.new()
	game.save_path = "user://test_%d.cfg" % OS.get_process_id()
	for first in ["none", "warp", "merge"]:
		for second in ["none", "warp", "merge"]:
			for third in ["none", "warp", "merge"]:
				game.start()
				for card in [first, second, third]:
					var s := game.state
					assert(s.ink == 3 and s.hand.size() == 5)
					assert(s.deck.size() + s.discard.size() == 5)
					var before := s.duplicate(true)
					game.apply(0, [0, 3])
					assert(s == before)
					if card != "none":
						var index: int = s.hand.find(card)
						if index < 0:
							card = s.hand.front()
							index = 0
						var preview := game.preview(index,game.targets())
						assert(s == before and preview.size() == 4)
						game.apply(index,game.targets())
						assert(s.ink == 3 - Flow.COST[card] and s.hand.size() == 4)
						assert(s.slots == preview and (card != "merge" or s.slots.has("empty")))
					assert(game.save_run() == OK)
					assert(game.restore() and game.state == s)
					var prediction := game.resolve(s.slots)
					game.commit_day()
					var report := game.state.duplicate(true)
					assert(report.lines == prediction.lines)
					game.commit_day()
					assert(game.state == report)
					assert(game.save_run() == OK)
					if s.day == 1:
						assert(report.hp == (17 if first == "none" else 20))
						assert(report.key == (first != "none"))
					if s.day == 2 and first == "none" and second == "none":
						assert(report.phase == "end" and report.failure)
						break
					if s.day == 3:
						assert(report.phase == ("final" if report.ship else "end"))
						assert(report.ship.is_empty() == (third == "none"))
						if report.ship:
							assert(report.weapon and report.stolen == (first != "none" and second == "warp"))
							game.finish(-1)
							assert(game.save_run() == OK)
						break
					assert(game.restore() and game.state == report)
					game.state.day += 1
					game.open_day()
				assert(not game.restore())
	assert(game.records.size() == 27)
	game.start(true)
	game.apply(1, game.targets())
	assert(not game.resolve(game.state.slots).tunnel)
	game.apply(0, game.targets())
	assert(game.state.ink == 0)
	game.commit_day()
	assert(game.state.tunnel and game.state.hp == 20)
	assert(game.save_run() == OK and game.restore())
	game.state.day += 1
	game.open_day()
	assert(game.state.route == "sewer")
	assert(game.resolve(game.state.slots).hp == 17)
	game.apply(0, game.targets())
	game.commit_day()
	assert(game.state.ally and game.state.hp == 20)
	game.state.day += 1
	game.open_day()
	assert(game.state.route == "smuggler")
	assert(not game.resolve(game.state.slots).failure.is_empty())
	game.apply(0, game.targets())
	game.commit_day()
	assert(game.state.ship.contains("밀수선") and game.state.weapon.contains("단검"))
	DirAccess.remove_absolute(game.save_path)
	print("CHAPTER PASS")
	quit()
