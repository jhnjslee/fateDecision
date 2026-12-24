extends SceneTree

const Prison = preload("res://scripts/prison.gd")
const Quill = preload("res://scripts/quill.gd")

func _initialize() -> void:
	check.call_deferred()

func check() -> void:
	var ui: Control = load("res://Main.tscn").instantiate()
	ui.game.save_path = "user://quill_%d.cfg" % OS.get_process_id()
	root.add_child(ui)
	ui.ask_start()
	assert(ui.game.state.phase=="book")
	ui.open_prison_day()
	var s: Dictionary = ui.game.state
	assert(s.hand.size()==5 and s.ink==3)
	ui.pick_pen(s.hand.find(0))
	ui.place_pen()
	ui.pick_pen(s.hand.find(9))
	ui.place_pen()
	ui.commit_prison(false)
	assert(s.proof.dice.size()==1 and s.ink==3)
	var original: Dictionary = s.proof.duplicate(true)
	assert(ui.game.restore() and ui.game.state.proof==original)
	ui.revise(-1)
	s = ui.game.state
	assert(s.orders.is_empty() and s.ink==0)
	ui.pick_pen(s.hand.find(0))
	ui.place_pen()
	ui.pick_pen(s.hand.find(9))
	ui.place_pen()
	ui.commit_prison(false)
	assert(s.proof.dice==original.dice)
	ui.seal_day(s.proof)
	ui.prison_next()
	ui.open_prison_day()
	s=ui.game.state
	ui.pick_pen(0)
	ui.toggle_ink()
	ui.spend("copy")
	assert(s.hand[0]==s.hand.back() and s.ink==1)
	ui.spend("peek")
	assert(s.peek and s.ink==0)
	ui.commit_prison(true)
	assert(ui.game.restore() and ui.game.state.has("proof"))
	ui.seal_day(ui.game.state.proof)
	for day in range(3,6):
		ui.prison_next()
		ui.open_prison_day()
		if day==5:
			ui.routes_page()
			ui.choose_route(0)
		ui.commit_prison(true)
		assert(ui.game.records.is_empty())
		ui.seal_day(ui.game.state.proof)
	assert(ui.game.records.size()==1 and ui.game.state.history.size()==5)
	for id in Quill.CARDS.size():
		for day in range(1,6):
			var run := Prison.manuscript(0)
			run.day=day
			run.phase="edit"
			run.hand=[id,id,0,1,2]
			assert(Quill.edit(run,"swap",-1) and not Quill.edit(run,"swap",-1))
			Quill.assign(run,0,0,0)
			Quill.assign(run,0,1,1)
			Prison.draft(run,true)
			assert(run.proof.color==Quill.CARDS[id][1])
			if run.rolls:
				Prison.revise(run,run.rolls.keys()[0])
				assert(run.ink==0 and run.proof.history.size()==1)
	var run := Prison.manuscript(0)
	run.phase="edit"
	var old: int = run.hand[0]
	assert(Quill.edit(run,"draw",0) and old!=run.hand[0])
	ui.main_menu()
	DirAccess.remove_absolute(ui.game.save_path)
	await create_timer(3.0).timeout
	print("QUILL PASS")
	quit()
