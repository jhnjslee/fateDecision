extends SceneTree
const Prison = preload("res://scripts/prison.gd")

func _initialize() -> void:
	check.call_deferred()

func check() -> void:
	var ui: Control = load("res://Main.tscn").instantiate()
	ui.game.save_path = "user://prison_test_%s.cfg" % OS.get_process_id()
	root.add_child(ui)
	ui.begin(false)
	ui.plan(0)
	ui._process(179.5)
	assert(ui.game.state.phase=="edit")
	ui.leave_prison()
	ui.choose_slot(0,false)
	assert(ui.game.state.remaining<=0.5)
	ui._process(1.0)
	assert(ui.game.state.phase=="report" and ui.game.state.orders[0]==0)
	assert(ui.game.state.history[0].contains("시간 초과"))
	ui.prison_next()
	ui.open_prison_day()
	ui.plan(1)
	ui.plan(0)
	ui.commit_prison(false)
	assert(ui.game.state.party.size()==2)
	ui.prison_next()
	ui.open_prison_day()
	ui.plan(1)
	ui.plan(1)
	ui.focus_actor(ui.game.state.party[1])
	ui.plan(0)
	ui.plan(2)
	ui.commit_prison(false)
	assert(ui.game.state.party.size()==3)
	ui.prison_next()
	ui.open_prison_day()
	ui.commit_prison(true)
	ui.prison_next()
	ui.open_prison_day()
	ui.choose_route(1)
	ui.commit_prison(true)
	assert(ui.game.records.size()==1 and ui.game.runs[0].is_empty())
	assert(ui.game.restore()==false and ui.game.records[0].contains("제5일"))
	ui.show_log(true)
	ui.main_menu()
	for hero in 4:
		for end_id in range(1,9):
			var s := Prison.start(hero,true)
			for day in range(1,6):
				for member in s.party:
					var pair: Array = [[0,1],[1,0],[1,1],[0,1],[1,0]][day-1]
					if end_id==2:
						pair = [[1,1],[2,1],[2,2],[0,1],[1,0]][day-1]
					if end_id in [4,8] and day==3:
						pair = [2,2]
					s.orders[member*2] = pair[0]
					s.orders[member*2+1] = pair[1]
				if day==5:
					s.route = 0 if end_id==1 else 2
					if end_id in [3,7]:
						s.orders[hero*2+1] = 1
					if end_id in [3,6,8]:
						s.orders[s.party.back()*2+1] = 1
				s = Prison.resolve(s,false)
				Prison.next_day(s)
			assert(s.number==end_id, "%d instead of %d" % [s.number,end_id])
			assert(s.history.size()==5)
			assert(Prison.resolve(s,true)==s)
	DirAccess.remove_absolute(ui.game.save_path)
	await create_timer(4.0).timeout
	print("PRISON PASS")
	quit()
