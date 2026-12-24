extends SceneTree

const Flow = preload("res://fate_preview/BookFlow.gd")

func _initialize() -> void:
	call_deferred("run")

func test_tradeoffs() -> void:
	var f := Flow.new()
	f.begin(true)
	f.state.seed_route = "secret"
	f.prepare()
	f.state = f.edited(1,1)
	f.commit_day()
	var summary := "내일 아침이면 처형된다는 말을 듣고 돌아온 감방에서 희미한 물소리가 들렸다. 옆방 죄수가 그 소리를 따라 비밀문을 찾아냈다. 새벽에 그와 함께 수로로 내려가기로 했다."
	assert(f.day_summary() == summary and f.state.history[0] == "1일  "+summary)
	assert(f.state.lines.size() == 4 and f.state.hp == 20 and f.state.tradeoff == "")
	f.state.hp = 18
	f.state.signal_code = true
	f.state.tradeoff = "암호를 엿듣다 매를 맞았다."
	f.restore_chapter()
	f.restore_chapter()
	assert(f.state.hp == 20 and f.state.tradeoff == "" and f.state.history[0] == "1일  "+summary)
	f.decide(false)
	f.advance()
	assert(f.state.route == "sewer" and f.threshold() == 5)
	f.begin(true)
	f.state.seed_route = "deal"
	f.prepare()
	f.state.rolls = [0.0,0.0,0.0]
	var clean := f.state.duplicate(true)
	f.state = f.edited(1,1)
	var first := f.resolve(f.state.slots)
	assert(first.hp == 18 and f.state.hp == 20 and not f.state.has("signal_code"))
	f.state = clean
	f.state = f.edited(0,1)
	var trade:=f.resolve(f.state.slots)
	assert(trade.hp==20 and trade.debt and not trade.get("signal_code",false))
	assert(trade.lines[2].contains("횡령") and trade.lines[2].contains("새벽"))
	var swapped:=f.state.duplicate(true)
	f.commit_day()
	assert(f.day_summary().contains("입을 다무는 대신") and not f.day_summary().contains("암호"))
	f.decide(false)
	f.advance()
	assert(f.event("escape")[1].contains("약속대로") and f.threshold()==5)
	f.state=swapped
	f.state = f.edited(1,1)
	f.commit_day()
	f.commit_day()
	assert(f.state.hp == 18 and f.state.signal_code and f.day_summary().contains("암호"))
	f.decide(false)
	f.advance()
	assert(f.threshold() == 4)
	f.state = f.edited(1,1)
	assert(f.threshold() == 4)
	f.commit_day()
	assert(f.threshold() == 5 and f.state.doctor)
	f.decide(false)
	f.advance()
	var port := f.state.duplicate(true)
	f.state = f.edited(0,1)
	assert(f.resolve(f.state.slots).hp == 20 and f.state.hp == 18)
	f.commit_day()
	assert(f.state.hp == 20 and not f.state.has("chart"))
	f.state = port
	f.state = f.edited(1,1)
	f.commit_day()
	assert(f.state.hp == 18 and f.state.chart and f.state.unregistered)
	f.finish()
	assert(f.state.phase == "end" and not f.state.has("winner"))
	var old := f.state.duplicate(true)
	old.guest = 1
	old.third = 2
	old.letter_owner = 3
	old.winner = 3
	old.ending = "드루이드 · 음유시인 · 거인 선장"
	old.history[4] = old.ending
	f.state = old
	f.restore_chapter()
	assert(not f.state.has("guest") and not f.state.has("letter_owner"))
	assert(f.state.chart and f.state.ending.contains("제1장 완료"))
	for name in ["드루이드","음유시인","거인 선장"]:
		assert(not str(f.state).contains(name))
	print("TRADEOFF PASS")

func check_art(flow: Flow) -> void:
	var seen := []
	for id in flow.state.slots:
		var art: int = flow.event(id)[2]
		assert(art not in seen, str(flow.state.slots))
		if id == "empty":
			assert(art == Flow.EMPTY_ART)
		seen.append(art)

func test_boat() -> void:
	var f := Flow.new()
	f.begin(true)
	f.state.day = 3
	f.state.rolls[2] = 0.9
	f.open_day()
	f.prepare()
	assert(f.state.route == "boat")
	var port := f.state.duplicate(true)
	f.commit_day()
	assert(f.state.failure and not f.state.owns_boat and not f.state.hull_damaged)
	assert(f.day_summary().contains("붙잡혔다"))
	f.state = port.duplicate(true)
	f.state.friend = true
	f.commit_day()
	assert(f.state.rescue and not f.state.owns_boat and f.day_summary().contains("뗏목"))
	for card in [0,1]:
		f.state = port.duplicate(true)
		f.state = f.edited(card,1)
		var projected := f.resolve(f.state.slots)
		assert(projected.owns_boat and not f.state.owns_boat)
		f.commit_day()
		assert(f.state.phase == "final" and f.state.owns_boat and f.state.hull_damaged)
		assert(f.day_title() == Flow.BOAT_TITLE and f.day_summary().contains("판자"))
		f.finish()
		assert(f.records[-1].contains(Flow.BOAT_STATUS))
		f.state.ship = "소형선 · 수리가 더 필요하다"
		f.state.erase("owns_boat")
		f.state.erase("hull_damaged")
		f.restore_chapter()
		assert(f.state.owns_boat and f.state.hull_damaged and f.state.ship == Flow.BOAT_TITLE)
	f.begin(false)
	assert(not f.state.owns_boat and not f.state.hull_damaged)
	print("BOAT PASS")

func test_interventions() -> void:
	const Trial = preload("res://fate_preview/TrialFlow.gd")
	var f := Trial.new()
	for i in 6:
		f.begin(true)
		f.toggle_risk()
		assert(Trial.Check.odds(f.state)==17)
		f.charm(i,5)
		assert(f.state.ink==3-Trial.Check.COST[i])
		assert(not f.can_charm(0))
		f.lock_day()
		f.throw_dice()
		var saved: Array=f.state.dice.duplicate()
		f.throw_dice()
		assert(f.state.dice==saved)
		if i in [1,5]:
			f.retry(0)
			assert(f.state.dice[0]==(6 if i==1 else 5) and not f.state.has("retried"))
		if i==3:
			f.state.dice=[5,1,6]
			assert(Trial.Check.total(f.state)==11)
		if i==0:
			assert(Trial.Check.odds(f.state)==42)
		f.state.dice=[1,1]
		f.commit_day()
		if i==4:
			assert(f.state.hp==14)
		if i==2:
			assert(f.state.postponed and not f.state.deadline)
			f.decide(false)
			f.advance()
			assert(Trial.Check.bonus(f.state)==-2)
	for raw in [2,3,4,8,9]:
		f.begin(true)
		f.toggle_risk()
		f.lock_day()
		f.state.dice=[mini(6,raw-1),maxi(1,raw-6)]
		f.commit_day()
		f.decide(false)
		f.advance()
		assert(f.state.route=="escort" and not f.state.has("dice"))
		assert(Trial.Check.bonus(f.state)=={2:-2,3:-2,4:2,8:1,9:2}[raw])
		if raw==3:
			f.treat()
			assert(Trial.Check.bonus(f.state)==0 and f.state.ink==2)
		f.toggle_risk()
		f.lock_day()
		f.state.dice=[1,1]
		f.commit_day()
		assert(f.state.phase=="end")
	f.begin(true)
	f.toggle_risk()
	f.state=f.edited(2,1)
	f.lock_day()
	f.state.dice=[2,3]
	f.commit_day()
	assert(f.state.hp==20)
	print("INTERVENTIONS PASS")

func run() -> void:
	test_interventions()
	test_edit_only()
	test_boat()
	test_tradeoffs()
	var die := preload("res://fate_preview/SignalDie.gd").new()
	for face in range(1,7):
		die.value = face
		var final_pose := die.orientation(1.0)
		assert((final_pose*die.faces[face]).z.z > 0.9)
	die.free()
	var seen := {}
	for seed_route in ["key","secret","bars","help","riot","deal"]:
		for roll in [0.01,0.23,0.42,0.61,0.82,0.99]:
			for last in [0.01,0.41,0.71,0.99]:
				for card in [0,1]:
					var flow := Flow.new()
					flow.begin(true)
					flow.state.seed_route = seed_route
					flow.state.rolls = [0.0,roll,last]
					flow.prepare()
					for day in [1,2,3]:
						if not seen.has(flow.state.route):
							test_trial(flow.state)
						seen[flow.state.route] = true
						check_art(flow)
						assert(flow.state.day == day)
						assert(not flow.state.has("guest") and not flow.state.has("third"))
						var before := flow.state.duplicate(true)
						for i in 4:
							flow.event(flow.state.slots[i])
							for c in 5:
								var copy := flow.edited(c,i)
								if copy:
									flow.state = copy
									check_art(flow)
									flow.resolve(copy.slots)
									flow.state = before.duplicate(true)
						flow.prophecy()
						assert(flow.state == before)
						flow.state = flow.edited(card,flow.targets()[0])
						assert(flow.state.ink == 3-Flow.PRICE[card])
						var result := flow.resolve(flow.state.slots)
						flow.commit_day()
						flow.commit_day()
						assert(flow.state.hp == result.hp and flow.state.history.size() == day*2-1)
						assert(not flow.state.failure)
						assert(flow.day_summary() != "" and not flow.day_summary().contains("빈 시간"))
						if day < 3:
							flow.decide(true)
							flow.state.friend = true
							flow.advance()
					assert(flow.state.ship != "")
	assert(seen.size() == Flow.PAIRS.size()+Flow.EXTRA.size())
	var f := Flow.new()
	f.begin(true)
	assert(f.resolve(f.state.slots).hp == 17)
	f.state = f.edited(2,1)
	assert(f.resolve(f.state.slots).hp == 20)
	f.commit_day()
	f.decide(false)
	f.advance()
	assert(f.resolve(f.state.slots).failure != "")
	f.state = f.edited(0,0)
	f.commit_day()
	f.decide(false)
	f.advance()
	assert(f.resolve(f.state.slots).failure != "")
	var p = load("res://fate_preview/Preview.tscn").instantiate()
	p.save_path = "user://preview_test_only.cfg"
	root.add_child(p)
	p.cfg.clear()
	p.new_game("intro")
	p.toggle_risk()
	p.select_charm(0)
	p.toggle_risk()
	assert(not p.flow.needs_trial() and p.flow.state.ink==3)
	p.story(true)
	p.watch()
	p.speed = 4
	await p.play(true)
	for day in 3:
		p.cancel()
		p.choose(0)
		var picks: Array = p.flow.targets()
		p.pick(picks[0])
		p.pick(picks[1])
		p.cancel()
		assert(p.flow.state.ink == 3)
		p.apply_card(p.flow.edited(0,picks[0]))
		var saved: Dictionary = p.flow.state.duplicate(true)
		p.home()
		p.cfg.load(p.save_path)
		p.resume_game()
		assert(p.flow.state == saved)
		p.preview()
		p.confirm_day()
		await p.play(false)
		assert(not p.flow.needs_trial() and not p.flow.state.has("dice"))
		if day < 2:
			p.decide(true)
			if day == 1:
				var roll: int = p.flow.state.roll
				assert(roll >= 1 and roll <= 12 and p.flow.state.signal_dice.size()==2)
				assert(p.flow.state.friend == (roll >= p.flow.threshold()))
				p.decide(true)
				p.home()
				p.cfg.load(p.save_path)
				p.resume_game()
				assert(p.flow.state.roll == roll and p.flow.state.decided)
				p.show_die()
				await create_timer(1.1).timeout
				p.ending()
			p.next_day()
	assert(p.flow.state.phase == "final")
	p.finish()
	p.cfg.clear()
	p.new_game("edit")
	p.toggle_risk()
	await p.play(false)
	assert(p.flow.state.locked and p.flow.needs_trial())
	p.flow.throw_dice()
	var kept: int=p.flow.state.dice[1]
	p.roll_trial(0)
	await create_timer(1.0).timeout
	assert(p.flow.state.dice[1]==kept and p.flow.state.retried)
	var locked: Dictionary=p.flow.state.duplicate(true)
	p.home()
	p.cfg.load(p.save_path)
	p.resume_game()
	assert(p.flow.state==locked and not p.flow.can_retry())
	await p.play(false)
	assert(p.flow.state.phase=="report")
	print("BOOK PASS ",seen.size()," routes")
	quit()

func test_trial(input: Dictionary) -> void:
	const Trial = preload("res://fate_preview/TrialFlow.gd")
	for card in [-1,0,1]:
		for raw in range(2,13):
			var sim := Trial.new()
			sim.state=input.duplicate(true)
			if card>=0:
				sim.state=sim.edited(card,sim.targets()[0])
			assert(not sim.needs_trial())
			var base:=Flow.new()
			base.state=sim.state.duplicate(true)
			var expected:=base.resolve(base.state.slots)
			sim.lock_day()
			sim.throw_dice()
			assert(not sim.state.has("dice"))
			sim.commit_day()
			for field in ["hp","key","ship","failure","lines","stolen","tradeoff","tunnel","exit","ally","doctor","chart","hull_damaged"]:
				assert(sim.state.get(field)==expected.get(field),input.route+" "+field)
			if card>=0 or input.route not in ["key","escort","boat"]:
				break
			sim.state=input.duplicate(true)
			sim.toggle_risk()
			assert(sim.needs_trial())
			sim.lock_day()
			sim.state.dice=[mini(6,raw-1),maxi(1,raw-6)]
			var before:=sim.state.duplicate(true)
			var r:=sim.resolve(sim.state.slots)
			assert(before==sim.state)
			assert(r.grade==clampi(raw+Trial.Check.bonus(before),2,12)-7)
			if r.grade+7>=Trial.Check.target(before):
				assert(not r.failure and (input.day!=3 or r.ship!=""),input.route)
			if input.route=="key" and card<0:
				assert(r.key==(raw>=10))
				assert(r.get("fracture",false)==(raw==3))
			sim.commit_day()
			var after:=sim.state.duplicate(true)
			sim.commit_day()
			sim.restore_chapter()
			assert(after==sim.state)
			assert(not sim.day_summary().contains("빈 시간"))

func test_edit_only() -> void:
	const Trial = preload("res://fate_preview/TrialFlow.gd")
	for route in ["key","secret"]:
		for card in [-1,0,1]:
			var sim := Trial.new()
			sim.begin(true)
			sim.state.seed_route=route
			sim.state.rolls=[0.0,0.0,0.0]
			sim.prepare()
			for day in range(1,4):
				var choice: int=card if day==1 else 0
				if choice>=0:
					sim.state=sim.edited(choice,sim.targets()[0])
				assert(not sim.needs_trial())
				var hint:=sim.hint()
				assert(hint!="")
				sim.lock_day()
				sim.commit_day()
				assert(not sim.state.has("dice") and not sim.state.failure)
				if day==1:
					assert(sim.state.key==(route=="key" and card>=0))
					assert(sim.state.get("tunnel",false)==(route=="secret" and card==1))
				if day<3:
					sim.decide(false)
					sim.advance()
			assert(sim.state.phase=="final" and not sim.state.has("signal_dice"))
	print("EDIT ONLY PASS")
