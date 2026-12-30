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
			var m=l.begin_match()
			var b=l.begin_match()
			while not m.end:l.step(m)
			while not b.end:l.step(b)
			assert(m.score==b.score)
			l.finish(m)
			l.finish(m)
		for row in l.s.table:assert(row[0]+row[1]+row[2]==27)
		l.offseason()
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
	trial.s.scouts[who.id]=0
	for i in 4:trial.next_week()
	assert(who.report==4)
	var cost=trial.fee(who,1)
	var saved=trial.s.duplicate(true)
	assert(trial.recruit(false,1,1,1,80,0).contains("거절"))
	assert(trial.s==saved)
	assert(trial.recruit(false,1,1,1,100,10).contains("완료"))
	assert(trial.team()[1].id==who.id and trial.s.teams[1][1].id!=who.id)
	assert(trial.s.cash==money-cost)
	assert(trial.s.teams[1].size()==15 and trial.home_count()>=3)
	assert(League.Season.dates().size()==27)
	assert(League.Season.week(League.Season.dates()[14])==20)
	print("TRANSFER PASS")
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
		assert(card.find_children("*","Label",true,false).any(func(n):return n.text=="2026-12-30"))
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
	for i in 6:
		p.open(i)
		await process_frame
		await process_frame
		shot(str(i))
	p.open(1)
	p.act("detail",2)
	await process_frame
	await process_frame
	shot("mental")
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
	await process_frame
	await process_frame
	shot("offer")
	p.act("cancel_deal",0)
	p.act("source",-1)
	p.act("scout",0)
	p.act("week",0)
	assert(p.l.s.scouts[p.l.s.market[0].id]==1)
	p.act("open",-4)
	p.act("cancel_deal",0)
	p.open(3)
	p.act("call",0)
	assert(p.l.lineup()[0].id==p.l.s.academy[0].id)
	p.open(0)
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
	assert(p.l.s.round==1 and p.l.s.scouts.size()==1)
	p.act("back",0)
	await scene_changed
	current_scene.launch("res://fate_preview/Preview.tscn")
	await scene_changed
	assert(current_scene.has_method("return_to_library"))
	print("SKY PASS")
	quit()
func shot(id:String) -> void:
	if DisplayServer.get_name()!="headless":root.get_texture().get_image().save_png("user://"+id+".png")
