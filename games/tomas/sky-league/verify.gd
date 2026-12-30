extends SceneTree
const League=preload("league.gd")
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var l=League.new()
	l.start(0,173)
	for t in l.s.teams:
		assert(t.filter(func(p):return p.home>=0).size()==4)
	assert(l.s.fixtures.size()==27)
	var youth=l.s.academy[0]
	var old=l.team()[0].id
	assert(not l.swap(0,5))
	var call=l.call_up(0,0)
	assert(l.lineup()[0]==youth and l.team()[0].id==old)
	l.call_up(0,0)
	assert(not call.is_empty())
	for season in 2:
		var seen={}
		for fixtures in l.s.fixtures:
			var playing=[]
			for pair in fixtures:
				var key=Vector2i(mini(pair[0],pair[1]),maxi(pair[0],pair[1]))
				seen[key]=seen.get(key,0)+1
				for id in pair:
					assert(id not in playing)
					playing.append(id)
			assert(playing.size()==10)
		assert(seen.size()==45 and seen.values().all(func(n):return n==3))
		for r in 27:
			while not l.match_today():l.next_day()
			var day=l.s.day
			l.next_day()
			assert(day==l.s.day)
			var m=l.begin_match()
			var b=l.begin_match()
			while not m.end:l.step(m)
			while not b.end:l.step(b)
			assert(m.score==b.score)
			var captain=l.team()[0]
			var goals=captain.goals
			var assists=captain.assists
			var energy=captain.energy
			l.finish(m)
			l.finish(m)
			assert(captain.goals==goals+m.goals.get(captain.id,0))
			assert(captain.assists==assists+m.assists.get(captain.id,0))
			assert(captain.energy==maxi(0,energy-42))
			assert(m.goals.values().reduce(func(a,b):return a+b,0)*10<=m.score[0]+m.score[1])
		for row in l.s.table:assert(row[0]+row[1]+row[2]==27)
		while l.s.day<217:l.next_day()
		assert(l.team().any(func(p):return p.goals>0) and l.team().any(func(p):return p.assists>0))
		l.offseason()
		assert(l.team().all(func(p):return p.goals==0 and p.assists==0 and p.energy==100))
	print("SEASONS PASS")
	var trial=League.new()
	trial.start(0,19)
	assert(trial.s.teams[0][0].has("look"))
	var names={}
	for group in trial.s.teams:
		for player in group:
			assert(not names.has(player.name))
			names[player.name]=true
	var who=trial.s.teams[1][1]
	var money=trial.s.cash
	assert(trial.recruit(false,1,1,1,100,10).contains("조사"))
	assert(trial.begin_match().is_empty())
	trial.investigate(who,2)
	assert(trial.s.scouts.is_empty())
	trial.hire(6)
	trial.place(6,2)
	trial.investigate(who,2)
	for i in 28:trial.next_day()
	assert(who.report==4)
	var cost=trial.fee(who,1)
	var saved=trial.s.duplicate(true)
	assert(trial.recruit(false,1,1,1,80,0).contains("거절"))
	assert(trial.s==saved)
	assert(trial.recruit(false,1,1,1,100,10).contains("완료"))
	assert(trial.team()[1].id==who.id and trial.s.teams[1][1].id!=who.id)
	assert(trial.s.cash==money-cost-1000)
	assert(trial.s.teams[1].size()==15 and trial.home_count()>=3)
	assert(League.Season.dates().size()==27)
	assert(League.Season.week(League.Season.dates()[14])==20)
	print("TRANSFER PASS")
	var legacy=League.new()
	legacy.start(2,81)
	legacy.s.erase("day")
	for key in ["energy","goals","assists"]:legacy.team()[0].erase(key)
	legacy.s.weeks=3
	legacy.s.staff=[1,2]
	var target=legacy.s.market[0]
	legacy.s.scouts[target.id]=2
	target.country="old"
	legacy.migrate()
	legacy.migrate()
	assert(legacy.team()[0].energy==100 and legacy.team()[0].goals==0 and legacy.team()[0].assists==0)
	assert(legacy.s.day==14 and target.country in League.Season.ORIGIN)
	assert(legacy.s.progress[target.id]==14 and legacy.s.crew[2]>=6)
	for i in 7:legacy.next_day()
	assert(target.report==3)
	legacy.investigate(target,2)
	legacy.next_day()
	assert(legacy.s.progress[target.id]==21)
	legacy.s.day=34
	assert(legacy.market_open())
	legacy.next_day()
	assert(not legacy.market_open())
	print("MIGRATION PASS")
	change_scene_to_file("res://library/Library.tscn")
	await scene_changed
	var lib=current_scene
	lib.select_author("Tomas")
	lib.search_games("SKY")
	for mode in [true,false]:
		lib.set_layout(mode)
		assert(lib.gallery.get_child_count()==1)
		var card=lib.gallery.get_child(0)
		assert(card.get_child(0).texture.atlas!=null)
		assert(card.find_children("*","Label",true,false).any(func(n):return n.text=="2026-12-31"))
	lib.gallery.get_child(0).pressed.emit()
	await scene_changed
	var p=current_scene
	p.save_path="user://test_sky_only/test.cfg"
	assert(p.UI_FONT.get_font_name().contains("Source Han Sans"))
	for file in ["game.gd","league.gd","season.gd"]:
		var script=FileAccess.get_file_as_string("res://games/tomas/sky-league/"+file)
		for glyph in script:
			var code=glyph.unicode_at(0)
			if code>=32:assert(p.UI_FONT.has_char(code),"missing glyph "+glyph)
	print("FONT PASS ",p.UI_FONT.get_font_name())
	await process_frame
	await process_frame
	shot("welcome")
	p.open(-2)
	var predicted=p.forecast_order.duplicate()
	for i in 10:
		p.act("club",i)
		assert(i in predicted and p.forecast_order==predicted)
		var test=League.new()
		test.start(i,p.draft_seed)
		assert(test.forecast_order()==predicted)
	p.act("club",3)
	await process_frame
	await process_frame
	shot("clubs")
	p.open(-3)
	p.open(-2)
	assert(p.forecast_order==predicted)
	p.act("club",0)
	p.act("start",0)
	assert(p.l.forecast_order()==predicted)
	print("CRESTS PASS")
	for i in [0,1,2,3,4,5,9,10]:
		p.open(i)
		await process_frame
		await process_frame
		shot(str(i))
	p.open(1)
	assert(p.detail_group==0)
	for i in range(1,11):
		assert(p.stat_color(i)==p.STAT_COLORS[[0,0,0,1,1,2,2,3,3,3][i-1]])
	p.act("player",5)
	p.act("detail",3)
	await process_frame
	await process_frame
	shot("keeper")
	p.act("detail",-1)
	p.queue_redraw()
	await process_frame
	await process_frame
	shot("own_grade")
	p.hover=Vector2(1040 if p.l.team()[5].home>=0 else 809,558)
	p.queue_redraw()
	await process_frame
	await process_frame
	shot("specialty")
	p.hover=Vector2.ZERO
	p.open(8)
	await process_frame
	await process_frame
	shot("dates")
	p.open(4)
	p.act("source",1)
	await process_frame
	await process_frame
	shot("other")
	p.act("open",-4)
	p.queue_redraw()
	await process_frame
	await process_frame
	shot("offer")
	p.act("cancel_deal",0)
	p.act("source",-1)
	p.act("scout",0)
	assert(p.l.s.scouts.is_empty())
	p.act("crew",2)
	p.act("hire",6)
	p.act("place",6)
	p.act("post",0)
	p.act("hire",1)
	p.act("place",1)
	assert(p.l.s.staff[0]==2)
	p.open(2)
	var first=p.l.team()[0].id
	var bench=p.l.team()[7].id
	p.choose_slot(0)
	p.choose_slot(7)
	assert(p.l.team()[0].id==bench and p.l.team()[7].id==first)
	p.choose_slot(5)
	p.choose_slot(7)
	assert(p.l.team()[7].id==first)
	p.choose_slot(0)
	p.move_player(Vector2(550,395))
	var moved=p.l.s.formation[0]
	assert(moved!=League.DEFAULT_FORM[0])
	p.act("plan",2)
	p.open(4)
	p.act("scout",0)
	p.act("source",1)
	p.act("agent",2)
	assert(p.source==-1 and p.pick==0)
	for i in 7:p.act("day",0)
	assert(p.l.s.market[0].report==1)
	p.act("source",1)
	p.act("browse",1)
	assert(p.source==-1 and p.pick==0)
	p.queue_redraw()
	await process_frame
	await process_frame
	shot("report_card")
	p.l.s.market[0].report=3
	p.queue_redraw()
	await process_frame
	await process_frame
	shot("likely")
	print("ATTRIBUTE TABLE PASS")
	p.load_game()
	assert(p.l.team()[0].id==bench)
	assert(p.l.s.formation[0]==moved and p.l.s.day==7 and p.l.s.scouts.size()==1)
	p.open(4)
	p.act("open",-4)
	p.act("player",3)
	assert(p.select==3 and p.page==-4)
	p.act("cancel_deal",0)
	assert(p.page==4 and p.l.s.market[0].report==1)
	p.act("source",League.YOUTH_SURVEY)
	p.act("survey",0)
	assert(not p.l.s.scouts.has(League.YOUTH_SURVEY))
	p.act("source",-1)
	p.act("scout",0)
	p.act("source",League.YOUTH_SURVEY)
	p.act("survey",0)
	for i in 3:p.act("day",0)
	p.act("survey",0)
	p.act("day",0)
	assert(p.l.s.progress[League.YOUTH_SURVEY]==3)
	p.act("survey",0)
	p.load_game()
	p.open(4)
	assert(p.source==League.YOUTH_SURVEY)
	for i in 3:p.act("day",0)
	assert(not p.l.s.academy[0].get("assessed",false))
	p.act("day",0)
	assert(p.l.s.academy.all(func(player):return player.assessed))
	assert(p.l.s.scouts.is_empty())
	p.queue_redraw()
	await process_frame
	await process_frame
	shot("youth_grades")
	p.open(3)
	p.act("detail",-1)
	await process_frame
	await process_frame
	shot("youth_summary")
	p.open(4)
	p.act("source",-1)
	p.act("scout",0)
	print("YOUTH SURVEY PASS")
	p.open(3)
	p.act("call",0)
	assert(p.l.lineup()[0].id==p.l.s.academy[0].id)
	p.open(0)
	p.act("match",0)
	assert(p.page==0)
	while not p.l.match_today():p.l.next_day()
	p.act("match",0)
	p.act("sub",7)
	assert(p.m.subs==1 and not p.l.sub(p.m,0,7))
	for i in 20:p.l.step(p.m)
	await process_frame
	await process_frame
	shot("match")
	p.act("zoom",0)
	await process_frame
	await process_frame
	shot("zoom")
	p.act("skip",0)
	p.load_game()
	assert(p.l.s.round==1 and p.l.s.scouts.is_empty() and p.l.s.market[0].report==4)
	p.open(2)
	await process_frame
	await process_frame
	shot("squad_after")
	print("TACTICS AND SCOUTING PASS")
	p.act("back",0)
	await scene_changed
	current_scene.launch("res://fate_preview/Preview.tscn")
	await scene_changed
	assert(current_scene.has_method("return_to_library"))
	print("SKY PASS")
	quit()
func shot(id:String) -> void:
	if DisplayServer.get_name()!="headless":root.get_texture().get_image().save_png("user://"+id+".png")
