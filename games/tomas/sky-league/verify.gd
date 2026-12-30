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
	await process_frame
	await process_frame
	shot("welcome")
	p.act("start",0)
	for i in 6:
		p.open(i)
		await process_frame
		await process_frame
		shot(str(i))
	p.open(4)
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
