extends Node2D
const Season=preload("season.gd")
var post=0
var agent=2
const BOARD=Rect2(27,143,627,401)
var dragging=-1
var press_at=Vector2.ZERO
var chosen_slot=-1
var offer=100
var raise_pct=10
var source=-1
var calendar_week=1
var detail_group=0
var stat_heading=FontVariation.new()
const STAT_COLORS=[Color("70acff"),Color("60e1dd"),Color("ffbb6b"),Color("ff777d")]
var zoom=false
var arena:Texture2D
var camera_x=0.5
const League=preload("league.gd")
const SKY=preload("assets/sky.svg")
const BG=Color("0c1226")
const PANEL=Color("182440")
const LIGHT=Color("253757")
const GOLD=Color("ffd184")
const TEXT=Color("f2f2fa")
const DIM=Color("acbdda")
const MINT=Color("66e0cb")
const RED=Color("ff957b")
const COLORS=["dc765f","eb749b","609aff","97b8ce","46bd99","edb650","967ede","5ccbd9","b4876d","7893ef"]
const TABS=["감독실","선수단","전술판","훈련","아카데미","스카우팅","스태프 관리","리그 순위","시즌 달력"]
const TAB_PAGES=[0,1,2,9,3,4,10,5,8]
const SPECIALTIES=[
	"슈팅이 높을수록 상대 골키퍼의 선방을 뚫고 득점하기 쉽습니다.",
	"패스가 높을수록 동료에게 공을 정확하게 전달합니다.",
	"타격수의 타격이 높을수록 상대 공격을 끊고 아군의 공을 지키기 쉽습니다.",
	"수색꾼의 수색이 높을수록 별빛 포획 경쟁에서 유리합니다.",
	"골키퍼의 선방이 높을수록 상대의 슈팅을 막기 쉽습니다.",
	"공격수의 비행이 상대 타격수보다 높으면 슈팅 성공률이 올라갑니다."
]
var save_path="user://tomas/sky-league/season.cfg"
var l=League.new()
const UI_FONT=preload("assets/SourceHanSansKR-Regular.otf")
var page=-1
const CRESTS=preload("assets/crests.svg")
const CITIES=["왕도 아르덴","장미 평원 로제아","푸른 항구 마레아","은빛 산맥 노르딘","고대 숲 엘도르","태양 사막 솔라크","검은 언덕 코르빈","안개 호수 루미아","구항구 브릭스","설원 도시 프리엔"]
const TRAITS=[
	"검증된 주전과 장기 계약을 맺고\n첫 시즌부터 우승에 도전합니다.",
	"주전과 유스에 고르게 투자해\n꾸준히 상위권을 노립니다.",
	"패스와 마무리가 좋은 공격수로\n상대 골문을 끊임없이 두드립니다.",
	"골키퍼와 타격수를 중심으로\n상대의 득점 기회를 차단합니다.",
	"아카데미와 코치에 투자해\n유스 선수를 주전으로 키웁니다.",
	"빠른 가속과 날렵한 방향 전환으로\n상대 수비의 뒷공간을 파고듭니다.",
	"판단력과 팀워크를 바탕으로\n상대 전술의 빈틈을 공략합니다.",
	"스카우트 보고서를 활용해\n저평가된 선수를 찾아냅니다.",
	"자유 계약 선수와 베테랑을 영입해\n한정된 예산을 효율적으로 씁니다.",
	"신인을 저렴하게 영입하고 키워\n이적료로 다음 세대에 투자합니다."
]
var chosen=0
var draft_seed=-1
var forecast_order=[]
var select=0
var pick=0
var offset=0
var note=""
var buttons=[]
var m:Dictionary={}
var clock=0.0
var speed=1
var paused=false
var hover=Vector2(-1,-1)
var positions=[]
var backup=false

func _ready() -> void:
	stat_heading.base_font=UI_FONT
	stat_heading.variation_embolden=0.65
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	arena=preload("arena.gd").create()
	backup=FileAccess.file_exists(save_path)
	queue_redraw()

func save_game() -> void:
	var cfg=ConfigFile.new()
	cfg.set_value("league","world",l.s)
	DirAccess.make_dir_recursive_absolute(save_path.get_base_dir())
	if cfg.save(save_path)==OK:backup=true
	else:note="저장 실패 · 디스크를 확인하세요."

func load_game() -> void:
	var cfg=ConfigFile.new()
	if cfg.load(save_path)!=OK:return
	l.s=cfg.get_value("league","world")
	l.migrate()
	open(0)

func open(id:int) -> void:
	if id==-2 and page!=-3:
		draft_seed=randi()%10000000
		var preview=League.new()
		preview.start(0,draft_seed)
		forecast_order=preview.forecast_order()
	page=id
	dragging=-1
	chosen_slot=-1
	if id==4 and l.s.crew[agent]<0:
		for slot in range(2,5):
			if l.s.crew[slot]>=0:
				agent=slot
				break
	detail_group=0
	note=""
	select=0
	pick=0
	offset=0
	source=-1
	if id==4:
		if agent in l.s.scouts.values():act("agent",agent)
		elif not report_list().is_empty():act("browse",1)
	if id==8:calendar_week=Season.week(Season.today(l.s))
	queue_redraw()

func _input(event:InputEvent) -> void:
	if event is InputEventMouseMotion:
		hover=get_local_mouse_position()
		queue_redraw()
	if event is InputEventMouseButton and event.button_index==1 and not event.pressed and dragging>=0:
		var slot=dragging
		dragging=-1
		var at=get_local_mouse_position()
		if at.distance_to(press_at)<6:
			choose_slot(slot)
		else:
			chosen_slot=slot
			for b in buttons:
				if b[1]=="slot" and b[0].has_point(at):
					choose_slot(b[2])
					queue_redraw()
					return
			if BOARD.has_point(at) and slot<7:
				select=slot
				move_player(at)
			chosen_slot=-1
		queue_redraw()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index==1:
		var pos=get_local_mouse_position()
		for b in buttons:
			if b[0].has_point(pos):
				if b[1]=="slot":
					dragging=b[2]
					press_at=pos
					return
				act(b[1],b[2])
				queue_redraw()
				return
		if page==2 and BOARD.has_point(pos):
			move_player(pos)
			queue_redraw()

func choose_slot(i:int) -> void:
	note=""
	if chosen_slot<0:
		chosen_slot=i
		if i<7:select=i
		return
	var old=chosen_slot
	chosen_slot=-1
	if old==i:return
	if not l.swap(old,i):
		note="교환 불가 · 골키퍼 자격과 부상 상태를 확인하세요."
		return
	select=i if i<7 else old if old<7 else select
	note="출전 명단을 변경했습니다."
	save_game()

func move_player(pos:Vector2) -> void:
	if chosen_slot>=7:
		note="후보와 교환할 선발 선수를 선택하세요."
		return
	chosen_slot=-1
	var target=(pos-BOARD.position)/BOARD.size
	target=target.clamp(Vector2(.10,.08),Vector2(.90,.92))
	for j in 7:
		var gap:Vector2=(l.s.formation[j]-target).abs()*BOARD.size
		if j!=select and gap.x<121 and gap.y<40:
			note="다른 선수와 겹칩니다. 빈 곳을 선택하세요."
			return
	l.s.formation[select]=target
	note=l.lineup()[select].name+" 위치 변경"
	save_game()

func act(action:String,i:int) -> void:
	note=""
	match action:
		"back":get_tree().change_scene_to_file("res://library/Library.tscn")
		"open":
			if i==-4:
				offer=100
				raise_pct=10 if source>=0 else 0
				l.s.deal_youth=page==3
				page=-4
			else:open(i)
		"cancel_deal":page=3 if l.s.deal_youth else 4
		"resume":load_game()
		"club":chosen=i
		"start":
			l.start(chosen,draft_seed if draft_seed>=0 else randi()%10000000)
			open(0)
			save_game()
		"detail":detail_group=i
		"player":select=i
		"pick":pick=i
		"offset":
			offset=i
			pick=i
		"source":
			source=i
			pick=0
			offset=0
		"zoom":zoom=not zoom
		"calendar":calendar_week=i
		"swap":
			if l.swap(select,i):
				select=i
				note="배치를 바꿨습니다."
			else:note="선발의 골키퍼 자격과 부상 상태를 확인하세요."
		"plan":l.s.plan=i
		"focus":l.s.focus=i
		"job":l.s.jobs[select]=i
		"crew":
			post=i
			open(10)
		"post":post=i
		"hire":note=l.hire(i)
		"place":
			note=l.place(i,post)
			if post>=2:agent=post
		"release":note=l.release(i)
		"reset":l.s.formation=League.DEFAULT_FORM.duplicate()
		"agent":
			agent=i
			if i in l.s.scouts.values():
				var id=l.s.scouts.find_key(i)
				if id==League.YOUTH_SURVEY:
					act("source",League.YOUTH_SURVEY)
					return
				for club in range(-1,10):
					var pool=l.targets(club)
					for j in pool.size():
						if pool[j].id==id:
							source=club
							pick=j
							offset=int(pick/10.0)*10
							return
		"call":note=l.call_up(pick,select)
		"day":
			if page==7:open(0)
			note=l.next_day()
			calendar_week=Season.week(l.s.day)
		"survey":note=l.survey_youth(agent)
		"scout":
			pick=i
			note=l.investigate(l.targets(source)[i],agent)
		"assign":
			for slot in range(2,5):
				if l.s.crew[slot]<0:
					note=l.place(i,slot)
					agent=slot
					save_game()
					return
			note="스태프 관리에서 기존 배치를 해제하세요."
		"browse":
			var reports=report_list()
			var index=reports.find(Vector2i(source,pick))
			var item=reports[posmod(index+i,reports.size()) if index>=0 else 0]
			source=item.x
			pick=item.y
			offset=int(pick/10.0)*10
		"offer":offer=i
		"raise":raise_pct=i
		"deal":
			page=3 if l.s.deal_youth else 4
			note=l.recruit(page==3,pick,select,source,offer,raise_pct)
			if note.ends_with("등록 완료"):
				pick=0
				offset=0
			elif note.contains("거절") or note.contains("원합니다"):page=-4
		"match":
			if not l.match_today():return
			m=l.begin_match()
			positions=[]
			camera_x=0.5
			clock=0
			paused=false
			speed=1
			open(6)
			if i:finish_now()
		"pause":paused=not paused
		"speed":speed=i
		"skip":finish_now()
		"sub":
			if l.sub(m,select,i):note="교체 완료"
			else:note="이미 투입했거나 자격이 맞지 않습니다."
		"year":
			l.offseason()
			open(0)
	if page in [0,1,2,3,4,5,8,9,10] and action in ["swap","deal","plan","focus","job","hire","place","release","reset","scout","survey","year","day","call"]:save_game()

func finish_now() -> void:
	while not m.end:l.step(m)
	l.finish(m)
	save_game()
	open(7)

func _process(delta:float) -> void:
	if page!=6 or paused:return
	clock+=delta*speed
	if clock>=1:
		clock-=1
		l.step(m)
		if m.end:finish_now()
	queue_redraw()

func box(x:float,y:float,w:float,h:float,c:Color) -> void:
	draw_rect(Rect2(x,y,w,h),c)

func label(v:Variant,x:float,y:float,n:int=18,c:Color=TEXT,w:int=-1) -> void:
	draw_string(UI_FONT,Vector2(x,y+n),str(v),HORIZONTAL_ALIGNMENT_CENTER if w>0 else HORIZONTAL_ALIGNMENT_LEFT,w,n,c)

func button(title:String,x:int,y:int,w:int,h:int,action:String,i:int=0,hot:bool=false) -> void:
	var r=Rect2(x,y,w,h)
	var over=r.has_point(hover)
	draw_rect(r,GOLD if hot else LIGHT.lightened(0.16) if over else LIGHT)
	if over:draw_rect(r,MINT,false,2)
	var px=16
	while px>12 and UI_FONT.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w-6:
		px-=1
	label(title,x,y+(h-px-5)*0.5,px,BG if hot else TEXT,w)
	buttons.append([r,action,i])

func badge(id:int,x:int,y:int,r:int) -> void:
	var region=Rect2((id%5)*240,int(id/5.0)*240,240,240)
	draw_texture_rect_region(CRESTS,Rect2(x-r,y-r,2*r,2*r),region)

func _draw() -> void:
	buttons=[]
	box(0,0,1280,720,BG)
	if page==-4:
		var y=l.s.get("deal_youth",false)
		var target=l.s.academy[pick] if y else l.targets(source)[pick]
		label("이적 협상   /   "+League.CLUBS[source] if source>=0 else "선수 등록 확인",0,89,34,GOLD,1280)
		label(l.team()[select].name+" 방출   →   "+target.name+" 등록",0,166,26,TEXT,1280)
		if source>=0:
			label("상대 구단 이적료",208,236,18,MINT)
			label("선수 연봉 제안",208,306,18,MINT)
			for j in 3:
				var amount=90+j*5
				button("%d%%    %d G"%[amount,roundi(l.fee(target,source)*amount/100.0)],407+j*221,223,208,51,"offer",amount,offer==amount)
				button("+%d%%    %d G"%[j*5,roundi(target.wage*(100+j*5)/100.0)],407+j*221,294,208,51,"raise",j*5,raise_pct==j*5)
			label("구단과 선수 모두 동의하면 정산됩니다. 영입 시 임시 출전 명단이 초기화됩니다.",0,366,17,DIM,1280)
		else:label("계약 비용 %d G   ·   임시 출전 명단은 초기화됩니다."%(0 if y else l.fee(target,source)),0,323,18,DIM,1280)
		if not y:
			label("방출할 선수 선택",225,495,16,MINT)
			for j in 15:
				var old=l.team()[j]
				button(l.position(old)+" "+old.name,225+j%5*168,526+int(j/5.0)*41,161,36,"player",j,select==j)
		label(note,0,662,18,RED,1280)
		button("취소",380,422,245,55,"cancel_deal")
		button("확정",655,422,245,55,"deal",0,true)
		return
	if page<0:
		welcome()
		return
	var s=l.s
	badge(s.club,47,36,18)
	label(League.CLUBS[s.club],82,16,24)
	label("S%02d    ·    %02d / 27 R     |     %02d주 %s요일"%[s.season,s.round,Season.week(s.day),"월화수목금토일"[s.day%7]],242,22,17,MINT)
	label("보유   %d G     연봉   %d / %d"%[s.cash,l.payroll(),l.cap()],611,23,16,GOLD)
	if page!=6:
		button("메뉴",1150,16,103,40,"open",-1)
		var locked=l.match_today() or s.day>=217
		button("경기일" if l.match_today() else "시즌 결산" if locked else "다음 날 · 시장 종료" if s.day in [34,132] else "다음 날",990,16,149,40,"open" if locked else "day",0,true)
	if page<6 or page>=8:
		for i in TABS.size():button(TABS[i],27+i*137,76,130,46,"open",TAB_PAGES[i],page==TAB_PAGES[i])
	match page:
		0:office()
		1:roster()
		2:tactics()
		3,4:market()
		5:standings()
		6:live()
		7:report()
		8:calendar_view()
		9:training()
		10:staff_view()
	if note!="":
		box(24,668,1232,46,PANEL)
		label(note,24,676,18,GOLD,1232)

func welcome() -> void:
	draw_texture(SKY,Vector2.ZERO)
	box(0,0,1280,720,Color("090f2433"))
	if page==-1:
		box(0,0,608,720,Color("09142ae8"))
		label("A E R I A L    /    M A N A G E R",65,88,17,MINT)
		label("SKY",60,124,94)
		label("LEAGUE",60,215,94,GOLD)
		label("열 개의 구단, 스물일곱 번의 승부",66,356,23)
		button("새 커리어",66,445,415,58,"open",-2,true)
		if backup:button("이어하기",66,516,415,55,"resume")
		button("라이브러리로",66,604,200,46,"back")
	else:
		box(0,0,1280,720,Color("091227d9"))
		label("구단을 선택하세요",54,39,36)
		label("01   /   CLUB SELECTION",927,55,18,MINT)
		for i in 10:
			var x=55+(i%2)*391
			var y=137+int(i/2.0)*92
			button("",x,y,376,79,"club",i,chosen==i)
			badge(i,x+44,y+39,32)
			label(League.CLUBS[i],x+91,y+9,22,BG if chosen==i else TEXT)
			label(CITIES[i],x+91,y+43,16,BG if chosen==i else DIM)
			if chosen==i:
				draw_polyline(PackedVector2Array([Vector2(x+342,y+31),Vector2(x+350,y+39),Vector2(x+342,y+47)]),BG,3)
		var accent=Color(COLORS[chosen])
		box(853,137,370,447,PANEL)
		box(853,137,370,4,accent)
		draw_circle(Vector2(1038,212),64,Color(accent,.10))
		badge(chosen,1038,212,61)
		label(League.CLUBS[chosen],853,274,28,TEXT,370)
		label(CITIES[chosen],853,314,17,DIM,370)
		box(876,351,324,49,BG)
		label("시즌 예상 순위",895,364,16,DIM)
		label("%d위  /  10팀"%(forecast_order.find(chosen)+1),1061,361,19,GOLD,132)
		label(League.STYLE[chosen],853,410,19,accent,370)
		var lines=TRAITS[chosen].split("\n")
		for j in 2:label(lines[j],853,443+j*23,16,TEXT,370)
		button("계약하고 시작",878,509,320,55,"open" if backup else "start",-3,true)
		label("예상 순위는 개막 전 선발 7명의 포지션별 능력으로 계산합니다.",423,641,16,DIM,800)
		button("뒤로",55,628,170,46,"open",-1)
		if page==-3:
			buttons.clear()
			box(0,0,1280,720,Color("090f24cc"))
			box(333,222,614,260,PANEL)
			label("기존 커리어를 새 시즌으로 덮어쓸까요?",333,270,24,TEXT,614)
			button("취소",390,365,223,54,"open",-2)
			button("새 게임 시작",655,365,223,54,"start",0,true)

func office() -> void:
	var s=l.s
	draw_texture_rect(SKY,Rect2(27,146,787,362),false)
	box(27,146,787,362,Color("0a122958"))
	box(27,146,787,54,Color("101632df"))
	label("W%02d    /    %s    ·    %s"%[Season.week(Season.today(s)),Season.phase(Season.week(Season.today(s))),"시즌 종료" if s.round==27 else "다음 경기 "+date_text(s.round)],49,161,17,GOLD)
	var done=s.round==27
	label("시즌 종료" if done else "중립" if s.round>=18 else "홈" if s.fixtures[s.round].any(func(p):return p[0]==s.club) else "원정",676,160,17,TEXT,114)
	box(60,244,720,113,Color("111736ce"))
	if not done:
		badge(s.club,120,298,27)
		badge(l.opponent(),722,298,27)
		label(League.CLUBS[s.club],154,273,31,TEXT,218)
		label("VS",372,274,29,GOLD,96)
		label(League.CLUBS[l.opponent()],468,273,31,TEXT,214)
		if l.match_today():
			button("경기 관전",59,419,306,60,"match",0,true)
			button("빠른 결과",381,419,204,60,"match",1)
		else:
			button("경기까지 %d일   ·   시즌 달력"%(Season.dates()[s.round]-s.day),59,419,306,60,"open",8)
			button("스카우팅",381,419,204,60,"open",4)
		button("전술 수정",601,419,177,60,"open",2)
	else:
		label("최종 %d위   /   우승  %s"%[l.rank_order().find(s.club)+1,League.CLUBS[l.rank_order()[0]]],60,271,32,GOLD,720)
		if s.day>=217:button("결산 후 다음 시즌",230,419,380,60,"year",0,true)
	box(27,526,787,132,PANEL)
	label("오늘의 지시    /    "+League.PLANS[s.plan]+"    ·    "+League.SKILLS[s.focus]+" 훈련",51,545,21,MINT)
	label("이적시장 마감까지 오늘 포함 %d일   ·   조사 중 %d명"%[(35 if s.day<35 else 133)-s.day,s.scouts.size()] if l.market_open() else "중간 이적시장은 18주 월요일에 열립니다." if s.day<119 else "다음 이적시장은 새 시즌 첫날에 열립니다.",51,595,18)
	box(833,146,420,512,PANEL)
	label("리그 순위",858,164,23)
	label("승점",1175,170,16,DIM)
	var order=l.rank_order()
	for i in 10:
		var id=order[i]
		var y=218+i*42
		if id==s.club:box(845,y-6,392,39,LIGHT)
		label("%02d"%(i+1),862,y,16,DIM)
		badge(id,918,y+10,12)
		label(League.CLUBS[id],953,y,17)
		label(s.table[id][0]*3+s.table[id][1],1184,y,17,GOLD)


func roster() -> void:
	var t=l.team()
	box(27,140,706,520,PANEL)
	if note=="":label("정규팀 평균 등급   "+Season.overall(t)+"      ·      유스팀 평균 등급   "+Season.overall(l.s.academy),42,675,17,MINT)
	for j in 9:
		label(["배치","선수","출신","연령","등급","적성","상태","평점","자리 교환"][j],[52,125,228,270,316,370,444,540,625][j],152,15,DIM)
	for i in 15:
		var y=184+31*i
		var p=t[i]
		button("",40,y,557,29,"player",i,i==select)
		var ink=BG if i==select else TEXT
		label(League.ROLES[i] if i<7 else "후보" if i<12 else "대기",52,y+3,15,ink)
		var size_px=16
		while size_px>12 and UI_FONT.get_string_size(p.name,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x>99:size_px-=1
		label(p.name,125,y+3,size_px,ink)
		if p.home==l.s.club:label("유스",228,y+4,14,BG if i==select else MINT)
		label(p.age,270,y+3,16,ink)
		label(Season.overall([p]),309,y+3,16,BG if i==select else MINT,42)
		label("GK" if p.a[4] else League.SKILLS[p.a.find(p.a.max())],370,y+3,15,ink)
		label("부상 %d주"%p.out if p.out else "정상",444,y+3,15,RED if p.out else ink)
		label("%.1f"%p.rating if p.rating else "—",538,y+3,16,ink)
		if i!=select:button("교환",605,y,109,29,"swap",i)
	box(751,140,502,520,PANEL)
	stats(t[select],778,171)
	var p=t[select]
	if p.home>=0:label(League.CLUBS[p.home]+" 유스 출신",778,550,17,MINT)
	var skill=p.a.find(p.a.max())
	var area=Rect2(1010 if p.home>=0 else 778,543,170,38)
	var over=area.has_point(hover)
	box(area.position.x,543,170,38,LIGHT)
	label("주특기   "+League.SKILLS[skill]+"   ?",area.position.x,550,16,GOLD if over else TEXT,170)
	detail_tabs(776,596,450)
	if over:
		box(570,478,658,55,BG)
		draw_rect(Rect2(570,478,658,55),GOLD,false,1)
		label(SPECIALTIES[skill],570,494,16,TEXT,658)

func stats(p:Dictionary,x:int,y:int) -> void:
	label(p.name,x,y,23,GOLD)
	label(p.country,x+220,y+5,16,DIM)
	rider(p,Vector2(x+370,y+32),1,0,3.1,5 if p.a[4] else 0,0.0,"idle")
	label("%d세   ·   연봉 %d G"%[p.age,p.wage],x,y+49,16,DIM)
	label("현재 등급   "+Season.overall([p]),x+220,y+49,16,MINT)
	if detail_group!=-1:
		detailed(p,x,y+87,450 if page==1 else 426,false)
		return
	for k in 6:
		var v=score(Season.skill(p,k))
		var row=y+95+k*34
		label(League.SKILLS[k],x,row,17)
		for j in 10:box(x+90+j*27,row+4,23,15,stat_color(v) if j<v else LIGHT)
		label(v if v else "—",x+380,row,17,stat_color(v))
	var assessed=page==1 or p.get("assessed",false)
	label("잠재 등급   "+Season.overall([p],true) if assessed else "잠재 등급   ·   유스 전체 스카우팅 필요",x,y+314,18,GOLD)

func field(x:int,y:int,w:int,h:int) -> void:
	box(x,y,w,h,Color("12334b"))
	for i in 6:box(x+i*w/6.0,y,w/12.0,h,Color("173c53"))
	var line=Color("53899b")
	draw_rect(Rect2(x+12,y+12,w-24,h-24),line,false,2)
	draw_line(Vector2(x+w/2.0,y+12),Vector2(x+w/2.0,y+h-12),line,2)
	draw_arc(Vector2(x+w/2.0,y+h/2.0),h*0.21,0,TAU,64,line,2)
	for dx in [24,w-24]:
		for dy in [-48,0,48]:
			draw_arc(Vector2(x+dx,y+h/2.0+dy),15,0,TAU,32,GOLD,4)

func point(i:int,plan:int) -> Vector2:
	var wide=[0.26,0.16,0.35][plan]
	return [Vector2(.59,.5),Vector2(.75,wide),Vector2(.75,1-wide),Vector2(.44,.32),Vector2(.29,.64),Vector2(.11,.5),Vector2(.49,.79)][i]

func tactics() -> void:
	field(int(BOARD.position.x),int(BOARD.position.y),int(BOARD.size.x),int(BOARD.size.y))
	var squad=l.lineup()
	for i in 7:
		var p:Vector2=l.s.formation[i]*BOARD.size+BOARD.position
		button(League.ROLES[i]+" "+squad[i].name,int(p.x)-59,int(p.y)-18,118,36,"slot",i,i==chosen_slot or (chosen_slot<0 and i==select))
	var jobs=["기본","침투 슈팅","연계 패스"] if select<3 else ["기본","아군 호위","상대 견제"] if select<5 else ["골문 사수","전진 수비"] if select==5 else ["자유 탐색","집중 추격"]
	label(League.ROLES[select]+" 개인 지시",30,565,16,MINT)
	for j in jobs.size():button(jobs[j],145+j*130,556,123,38,"job",j,j==l.s.jobs[select])
	button("위치 초기화",536,556,118,38,"reset")
	label("전술 방향",30,616,16,MINT)
	for j in 3:button(League.PLANS[j],145+j*172,607,165,40,"plan",j,j==l.s.plan)
	box(666,143,587,515,PANEL)
	label("출전 명단",681,153,21,GOLD)
	label("두 선수를 차례로 누르거나 끌어서 교환",850,158,15,DIM)
	var xs=[676,733,889,966,1042,1133,1179]
	var widths=[54,153,74,73,87,43,60]
	for k in 7:label(["포지션","선수 이름","컨디션","체력","상태","골","어시"][k],xs[k],193,14,DIM,widths[k])
	for i in 12:
		var p=squad[i]
		var y=222+32*i+(30 if i>=7 else 0)
		if i==7:label("후보   /   5명",686,y-27,15,MINT)
		var hot=i==chosen_slot
		button("",675,y,569,30,"slot",i,hot)
		var values=[League.ROLES[i] if i<7 else l.position(p),p.name,l.condition(p),str(p.energy)+"%","부상 %d주"%p.out if p.out else "유스 호출" if i in l.s.calls else "정상",p.goals,p.assists]
		for k in 7:
			var ink=BG if hot else RED if (p.out and k==4) or (p.energy<65 and k==3) else MINT if k in [0,3] else TEXT
			label(values[k],xs[k],y+4,15,ink,widths[k])
	if note=="":
		label("경기장 빈 곳으로 선수를 끌어 이동   ·   "+["공수 균형","슈팅 강화 · 패스 위험 증가","패스 강화 · 위험구에 취약"][l.s.plan],29,678,16,DIM)
		label("A 공격수    B 타격수    K 골키퍼    S 수색꾼",682,678,16,DIM)
	if dragging>=0 and hover.distance_to(press_at)>5:
		box(hover.x-64,hover.y-18,128,36,GOLD)
		label(squad[dragging].name,hover.x-64,hover.y-11,15,BG,128)

func training() -> void:
	box(27,148,773,510,PANEL)
	label("팀 훈련",59,183,26,GOLD)
	label("정규팀과 유스팀이 매일 함께 훈련합니다.",60,239,18)
	for i in 6:button(League.SKILLS[i],60+i%3*237,302+int(i/3.0)*81,217,66,"focus",i,i==l.s.focus)
	label("선택한 훈련   /   "+League.SKILLS[l.s.focus],60,503,20,MINT)
	label("부상자는 쉽니다. 선방 훈련 시 필드 선수는 비행을 연습합니다.",60,560,17,DIM)
	box(820,148,433,510,PANEL)
	label("담당 코치",850,183,24,GOLD)
	for j in 2:
		var id=l.s.crew[j]
		label(League.POSTS[j]+"    "+(League.STAFF_NAMES[id] if id>=0 else "미배치"),850,258+j*62,19)
	button("코치 영입 및 배치",850,423,370,54,"crew",0,true)
	button("전술판으로",850,561,370,54,"open",2)

func staff_view() -> void:
	var s=l.s
	box(27,148,420,510,PANEL)
	label("담당 자리",50,164,23,GOLD)
	for j in 5:
		var id=s.crew[j]
		button(League.POSTS[j]+"     "+(League.STAFF_NAMES[id] if id>=0 else "미배치"),48,217+j*53,378,46,"post",j,post==j)
	label("스태프 연봉   %d / %d G"%[l.staff_pay(),int(l.cap()*0.12)],50,500,17,MINT)
	button("훈련",48,588,177,46,"open",9)
	button("스카우팅",235,588,191,46,"open",4)
	box(465,148,788,510,PANEL)
	label("코치 영입" if post<2 else "스카우터 영입",488,164,22,GOLD)
	label("계약금 1,000 G   ·   미배치 인원도 연봉 지급",795,171,16,DIM)
	for j in 6:
		var id=j if post<2 else j+6
		var y=221+j*58
		var seat=s.crew.find(id)
		label(League.STAFF_NAMES[id],489,y+5,17)
		label("Lv.%d"%(id%3+1) if id<6 else "조사",609,y+6,16,DIM)
		label("%d G"%l.salary(id),684,y+6,16,MINT)
		if not id in s.hired:button("고용",1005,y,219,39,"hire",id)
		else:
			label(League.POSTS[seat] if seat>=0 else "대기",784,y+6,16,DIM)
			button("배치 해제" if seat==post else "배치",1005,y,104,39,"place",id,seat!=post)
			if seat<0:button("계약 종료",1117,y,107,39,"release",id)
	label("왼쪽에서 담당 자리를 고른 뒤 고용한 사람을 배치하세요.",488,577,17,MINT)
	label("코치는 담당 공수 판정을 강화하고 스카우터는 한 명씩 조사합니다.",488,611,16,DIM)

func market() -> void:
	if page==4:
		scouting()
		return
	var pool=l.s.academy
	box(27,143,350,517,PANEL)
	label("유스팀  /  %d명"%pool.size(),45,160,21,GOLD)
	label("평균 등급   "+Season.overall(pool),237,165,16,MINT)
	for i in pool.size():
		var p=pool[i]
		button(p.name+"     "+("GK" if p.a[4] else "필드")+"    %d세    ·    %s"%[p.age,Season.overall([p])],42,212+i*43,319,38,"pick",i,i==pick)
	if pool.is_empty():return
	box(393,143,473,517,PANEL)
	stats(pool[pick],417,170)
	detail_tabs(412,548,434)
	label("임시 출전 %d명   ·   영입 또는 승격 시 해제"%l.s.calls.size(),417,616,16,DIM)
	box(882,143,371,517,PANEL)
	label("교체할 정규팀 선수",899,165,20)
	for i in 15:button(l.team()[i].name,898+i%3*115,220+int(i/3.0)*53,109,45,"player",i,i==select)
	label("방출   "+l.team()[select].name+"   /   %d G"%l.team()[select].wage,900,508,17,RED)
	button("출전 취소" if l.s.calls.get(select,-1)==pick else "다음 경기만 출전",900,540,334,45,"call")
	button("방출 후 승격",900,596,334,45,"open",-4,true)

func detail_tabs(x:int,y:int,w:int) -> void:
	var step=int((w+6)/3.0)
	for j in 3:
		var mode=[0,-1,3][j]
		button(["전체 능력","요약","골키퍼"][j],x+j*step,y,step-6,35,"detail",mode,detail_group==mode)

func score(value:int) -> int:
	return clampi(roundi(value/10.0),1,10) if value>0 else 0

func stat_color(value:int) -> Color:
	if value==0:return DIM
	return STAT_COLORS[0 if value<=3 else 1 if value<=5 else 2 if value<=7 else 3]

func grade_label(grade:String,x:int,y:int,width:int) -> void:
	# Use only the published estimate, never the hidden numerical skill.
	var parts=grade.split("   ·   ")
	var ends=parts[0].split(" ~ ")
	var likely=parts[1].get_slice(" ",0) if parts.size()>1 else ""
	var grades={"F":2,"E":3,"D":5,"C":6,"B":7,"A":8,"S":9,"SS":10}
	var left=x+width-47
	if ends.size()==2:label("–",left+19,y,14,DIM,9)
	for j in ends.size():
		var gx=left+28*j if ends.size()==2 else x+width-20
		var ink=stat_color(grades[ends[j]])
		label(ends[j],gx,y,14,ink,20)
		if ends[j]==likely:box(gx+2,y+18,16,1,ink)

func detailed(p:Dictionary,x:int,y:int,w:int,hidden:bool) -> void:
	var keeper=detail_group==3
	if keeper and not p.a[4]:
		label("골키퍼 전용 능력치입니다.",x,y+46,17,DIM,w)
		return
	var step=w if keeper else int(w/3.0)
	var spacing=21 if hidden else 24
	for group in ([3] if keeper else [0,1,2]):
		var left=x if keeper else x+group*step
		var width=step-8
		box(left,y,width,26,LIGHT)
		draw_string(stat_heading,Vector2(left,y+19),Season.GROUPS[group],HORIZONTAL_ALIGNMENT_CENTER,width,16,GOLD)
		var first=Season.GROUP_START[group]
		for k in range(first,Season.GROUP_START[group+1]):
			var row=y+30+(k-first)*spacing
			var value=Season.detail(p,k)
			label(Season.DETAILS[k],left+2,row,14 if hidden else 15,TEXT)
			if hidden:grade_label(Season.grade(value,p.report,p.id+k),left,row,width)
			else:
				var rating=score(value)
				label(rating,left+width-30,row,16,stat_color(rating),30)

func standings() -> void:
	box(27,145,740,512,PANEL)
	label("순위      구단                            승         무         패         득실        승점",48,166,17,DIM)
	var order=l.rank_order()
	for i in 10:
		var id=order[i]
		var row=l.s.table[id]
		var y=218+i*42
		if id==l.s.club:box(40,y-4,710,36,LIGHT)
		label(i+1,58,y)
		label(League.CLUBS[id],130,y)
		for k in 5:label([row[0],row[1],row[2],row[3]-row[4],3*row[0]+row[1]][k],345+k*81,y,17,GOLD if k==4 else TEXT,53)
	box(785,145,468,512,PANEL)
	label("경기 기록    /    최근 10경기",810,166,20,GOLD)
	for i in mini(l.s.log.size(),10):label(l.s.log[i],811,218+i*42,17)

func live() -> void:
	var minute=int(m.tick/6.0)
	label("%s    %d    :    %d    %s"%[League.CLUBS[l.s.club],m.score[0],m.score[1],League.CLUBS[m.rival]],28,75,26,TEXT,842)
	label("%02d : %02d"%[minute,m.tick%6*10],900,75,26,GOLD)
	button("끝까지 진행",1065,74,184,46,"skip")
	button("전체" if zoom else "공 추적",755,77,109,40,"zoom")
	pitch()
	label(m.text,28,573,21,GOLD,860)
	button("계속" if paused else "일시 정지",27,620,128,46,"pause")
	for i in 3:button("×"+str(1<<i),166+i*66,620,58,46,"speed",1<<i,speed==1<<i)
	for i in 3:button(League.PLANS[i],380+i*170,620,160,46,"plan",i,i==l.s.plan)
	box(914,145,338,521,PANEL)
	label("교체   %d / 5   ·   선발 선택"%m.subs,931,158,17,GOLD)
	for i in 7:button(League.ROLES[i]+"   "+m.sides[0][i].name,930,197+34*i,306,31,"player",i,select==i)
	label("투입할 후보 선택",931,441,16,DIM)
	for i in range(7,12):
		if i not in m.used:button(l.lineup()[i].name,930,474+(i-7)*36,306,32,"sub",i)

func report() -> void:
	label("FULL TIME     /     %d : %d"%[m.score[0],m.score[1]],44,103,36,GOLD)
	box(35,184,590,423,PANEL)
	label("라운드 결과",62,208,23,MINT)
	for i in 5:label(l.s.last[i],63,277+59*i,21)
	box(647,184,594,423,PANEL)
	label("경기 하이라이트",671,208,23,MINT)
	for i in 8:label(m.events[i],671,259+i*40,17)
	button("선수 평점",642,632,246,55,"open",1)
	button("감독실로",905,632,332,55,"open",0,true)

func date_text(r:int) -> String:
	var day=Season.dates()[r]
	return "%d주 %s요일"%[Season.week(day),"수" if day%7==2 else "토"]

func calendar_view() -> void:
	var s=l.s
	var days=Season.dates()
	var now=Season.week(Season.today(s))
	label("시즌 %02d    /    현재 %02d주   %s"%[s.season,now,Season.phase(now)],30,143,22,GOLD)
	label("청록  이적시장      금색  경기일      W  주차",459,149,16,MINT)
	var start=1+8*int((calendar_week-1)/8.0)
	var x=28
	for k in 4:button("%02d – %02d주"%[k*8+1,k*8+8],x+204*k,192,195,40,"calendar",k*8+1,start==k*8+1)
	for j in 7:label("월화수목금토일"[j],x+87+j*104,246,16,DIM,99)
	for j in 8:
		var week=start+j
		var y=279+j*47
		var market_open=week<=5 or week in [18,19]
		button("W%02d"%week,x,y,80,42,"calendar",week,week==calendar_week)
		for k in 7:
			var day=(week-1)*7+k
			var r=days.find(day)
			var left=x+87+k*104
			box(left,y,99,42,Color("205053") if market_open else LIGHT if week==now else PANEL)
			if r>=0:
				var team_id=fixture_opponent(r)
				label(League.CLUBS[team_id],left,y+9,15,DIM if r<s.round else GOLD,99)
			elif k==0 and market_open:label("시장",left,y+10,15,MINT,99)
			elif k==0 and week==32:label("결산",left,y+10,15,GOLD,99)
			if day==Season.today(s):draw_rect(Rect2(left,y,99,42),MINT,false,2)
	box(868,144,384,510,PANEL)
	label("%02d주    %s"%[calendar_week,Season.phase(calendar_week)],890,169,23,GOLD)
	var y=241
	for r in 27:
		if Season.week(days[r])!=calendar_week:continue
		var where="중립" if r>=18 else "홈" if s.fixtures[r].any(func(pair):return pair[0]==s.club) else "원정"
		label("%dR    %s    /    %s"%[r+1,date_text(r),where],890,y,16,MINT)
		label(s.log[s.round-1-r] if r<s.round else "VS   "+League.CLUBS[fixture_opponent(r)],890,y+32,19)
		y+=95
	if y==241:
		label("시즌 결산과 연령 갱신" if calendar_week==32 else "리그 휴식   ·   조사 및 영입 가능",890,y,17)
	label("메인 시장   1–5주     /     중간   18–19주",888,462,16,DIM)
	label("중간 시장 등록   %d / 3명"%s.trades,888,500,17)
	button("오늘로",889,598,148,40,"calendar",now)
	button("감독실",1050,598,179,40,"open",0,true)

func fixture_opponent(r:int) -> int:
	for pair in l.s.fixtures[r]:
		if l.s.club in pair:return pair[0]+pair[1]-l.s.club
	return -1

func report_list() -> Array:
	var result=[]
	for club in range(-1,10):
		if club==l.s.club:continue
		var group=l.targets(club)
		for i in group.size():
			var p=group[i]
			if p.get("report",0)>0 or l.s.scouts.has(p.id) or l.s.progress.get(p.id,0)>0:
				result.append(Vector2i(club,i))
	return result

func youth_survey() -> void:
	var s=l.s
	var key=League.YOUTH_SURVEY
	var running=s.scouts.has(key)
	var done=s.academy.all(func(p):return p.get("assessed",false))
	var days=s.progress.get(key,0)
	label("유스팀 평균 등급   "+Season.overall(s.academy),590,158,15,MINT)
	for i in s.academy.size():
		var p=s.academy[i]
		var y=202+i*44
		box(438,y,366,39,LIGHT)
		label(p.name,449,y+8,16)
		label("현재  "+Season.overall([p]),601,y+8,16,MINT)
		label("잠재  "+(Season.overall([p],true) if p.get("assessed",false) else "—"),708,y+8,16,GOLD)
	label("유스 전체 스카우팅",847,212,22,GOLD)
	label("담당자 한 명이 유스팀 전원을 조사합니다.",847,270,17)
	label("7일 뒤 선수별 잠재 등급이 공개됩니다.",847,304,17)
	label("아카데미의 요약에서도 확인할 수 있습니다.",847,338,16,DIM)
	if s.academy.is_empty():
		label("조사할 유스 선수가 없습니다.",847,411,18,MINT)
		return
	if running or done:
		label("조사 완료" if done else League.STAFF_NAMES[s.crew[s.scouts[key]]]+" 담당",847,401,19,MINT)
	else:label("조사 대기",847,401,19,MINT)
	for j in League.SURVEY_DAYS:box(848+j*55,451,49,8,GOLD if done or j<days else LIGHT)
	if done:button("아카데미로",846,547,384,53,"open",3,true)
	elif running:button("조사 중단   ·   %d일 남음"%(League.SURVEY_DAYS-days),846,547,384,53,"survey")
	elif s.crew[agent]<0:button("스카우터 고용 및 배치",846,547,384,53,"crew",agent,true)
	elif agent in s.scouts.values():label("대기 중인 스카우터를 선택하세요.",846,547,17,DIM)
	else:button(League.STAFF_NAMES[s.crew[agent]]+"   ·   "+("조사 재개" if days else "전체 조사 시작"),846,547,384,53,"survey",0,true)

func scouting() -> void:
	var s=l.s
	var starts=[27,234,426,826]
	var widths=[197,182,390,427]
	for j in 4:
		var x=starts[j]
		box(x,143,widths[j],517,PANEL)
		label("0"+str(j+1),x+13,159,15,MINT)
		label("유스 명단" if j==2 and source==League.YOUTH_SURVEY else ["스카우터","소속 구단","선수 선택","조사 보고서"][j],x+47,154,19,GOLD)
	var n=0
	for id in s.hired:
		if id<6:continue
		var slot=s.crew.find(id)
		var top=203+n*61
		var active=slot==agent
		button("",37,top,177,56,"assign" if slot<0 else "agent",id if slot<0 else slot,active)
		label(League.STAFF_NAMES[id],37,top+3,16,BG if active else TEXT,177)
		var status="눌러서 배치" if slot<0 else "조사 중 · 대상 보기" if slot in s.scouts.values() else "대기"
		label(status,37,top+29,14,BG if active else MINT,177)
		n+=1
	if n==0:
		label("고용한 스카우터가",27,288,16,DIM,197)
		label("없습니다.",27,314,16,DIM,197)
	button("스카우터 영입 · 관리",37,603,177,43,"crew",agent)
	button("유스 전체 스카우팅",244,201,162,37,"source",League.YOUTH_SURVEY,source==League.YOUTH_SURVEY)
	var row=0
	for club in range(-1,10):
		if club==s.club:continue
		var y=242+row*41
		button("",244,y,162,37,"source",club,source==club)
		if club>=0:badge(club,266,y+20,15)
		label("자유 계약" if club<0 else League.CLUBS[club],282,y+8,16,BG if source==club else TEXT)
		row+=1
	if source==League.YOUTH_SURVEY:
		youth_survey()
		return
	var pool=l.targets(source)
	button("이전",659,151,69,34,"offset",maxi(0,offset-10))
	button("다음",735,151,69,34,"offset",offset+10 if offset+10<pool.size() else 0)
	for i in range(offset,mini(offset+10,pool.size())):
		var player=pool[i]
		var y=203+(i-offset)*45
		var role=League.ROLES[i] if source>=0 and i<7 else l.position(player)
		button("",437,y,237,40,"pick",i,pick==i)
		label(role,440,y+9,15,BG if pick==i else MINT,45)
		label(player.name,490,y+8,16,BG if pick==i else TEXT)
		var busy=s.scouts.has(player.id)
		var done=player.get("report",0)>=4
		var title="조사 완료" if done else "조사 중" if busy else "조사 재개" if s.progress.has(player.id) else "스카우트 시작"
		if not done and not busy and s.crew[agent]<0:
			button("고용 및 배치",680,y,125,40,"crew",agent)
		elif not done and not busy and agent in s.scouts.values():
			button("보고서" if player.get("report",0)>0 else "선수 정보",680,y,125,40,"pick",i)
		else:button(title,680,y,125,40,"pick" if done or busy else "scout",i,busy)
	if pool.is_empty():label("등록된 선수가 없습니다.",437,285,17,DIM,367)
	var reports=report_list()
	if reports.size():
		button("이전 보고",1049,151,91,34,"browse",-1)
		button("다음 보고",1146,151,95,34,"browse",1)
	if pool.is_empty():return
	var p=pool[pick]
	var level=p.get("report",0)
	var days=s.progress.get(p.id,0)
	var active=s.scouts.has(p.id)
	label(p.name,842,199,21,TEXT)
	label("%s   ·   %d세"%[p.country,p.age],1052,205,15,DIM)
	label("연봉 %d G   ·   %s %d G"%[p.wage,"계약금" if source<0 else "이적료",l.fee(p,source)],842,235,15,DIM)
	var status="미조사" if days==0 else "조사 중단" if level<4 else "최종 보고 완료"
	if active:status=League.STAFF_NAMES[s.crew[s.scouts[p.id]]]+" 담당 · 다음 보고까지 %d일"%(7-days%7)
	label(status,842,266,16,MINT)
	for j in 28:box(843+j*14,296,11,5,GOLD if j<days else LIGHT)
	if level==0:
		label("첫 보고서까지 %d일"%(7-days) if active else "조사 7일 후 등급이 공개됩니다.",826,386,18,DIM,427)
		if not active and agent in s.scouts.values():label("조사를 시작하려면 대기 중인 담당자를 선택하세요.",826,428,15,MINT,427)
	elif detail_group!=-1:detailed(p,840,309,405,true)
	else:
		for k in 6:
			label(League.SKILLS[k],845,320+32*k,16)
			if k==4 and not p.a[4]:label("—",1200,320+32*k,15,DIM)
			else:grade_label(Season.grade(Season.skill(p,k),level,p.id+k),845,320+32*k,385)
	detail_tabs(839,534,401)
	if active:button("조사 중단",840,591,126,46,"scout",pick)
	if l.market_open() and level>0:button("계약 및 방출 대상 선택",975,591,264,46,"open",-4,true)
	else:label("첫 보고 후 계약 가능" if l.market_open() else "이적시장 마감",975,601,16,DIM,264)
	if note=="":label("A 공격수    B 타격수    K 골키퍼    S 수색꾼      ·      등급은 7일마다 갱신됩니다.    ·    밑줄은 유력 등급입니다.",28,679,16,DIM)

func rider(p:Dictionary,pos:Vector2,dir:int,side:int,size_px:float,role:int,t:float,action:String) -> void:
	var id:int=p.look
	var outline=Color("261e32")
	var hair=Color(["492820","f7c457","251f32","ae5137","e9e6e1","573e77","7b4733","36274d"][id%8])
	var skin=Color(["ffca95","f5ab78","b47853","8a513e","ffdeb0"][int(id/8.0)%5])
	var kit=Color("ed4542") if not side else Color("316bea")
	var wave=roundi(sin(t*9+id)*1.5)
	var swing=sin(PI*clampf(clock*1.45,0,1))
	var tilt=0.0
	if action=="hit":tilt=0.62*swing
	if action=="throw":tilt=-0.25*swing
	if action=="dash":tilt=-.14
	var body=pos+Vector2(0,wave*size_px*.75)
	draw_set_transform(body.round(),tilt*dir,Vector2(dir*size_px,size_px))
	for j in 9:
		var h=roundi(wave*j/9.0)
		box(-4-j,-2+h,1,7-int(j/4.0),outline)
		box(-4-j,-1+h,1,5-int(j/4.0),kit.darkened(.18))
	box(-7,-2,12,8,outline)
	box(-5,-2,9,6,kit)
	box(-5,0,10,1,Color("ffcf75"))
	box(-4,4,3,4,outline)
	box(3,4,4,4,outline)
	box(-15,4,8,5,outline)
	box(-14,5,6,3,Color("c77c36"))
	box(-9,4,1,5,GOLD)
	box(-8,5,23,3,outline)
	box(-7,5,21,1,Color("eda953"))
	box(-5,-11,12,11,outline)
	box(-7,-9,16,7,outline)
	box(-3,-12,8,2,outline)
	box(-6,-9,13,7,hair)
	box(-4,-10,10,4,hair)
	box(-2,-11,7,1,hair.lightened(.23))
	box(-2,-7,10,6,skin)
	box(-3,-6,2,3,skin)
	box(-1,-2,8,2,skin)
	box(-3,-8,4+id%4,2,hair)
	box(1,-6,2,3,outline)
	box(6,-6,1,3,outline)
	box(1,-6,1,1,TEXT)
	box(4,-2,2,1,Color("a75340"))
	if id%3==0:
		box(-9,-10,4,4,outline)
		box(-8,-9,4,3,hair)
	elif id%3==1:box(-6,-9,12,1,kit)
	if role==6:
		box(-4,-8,13,2,GOLD)
		box(0,-7,4,2,Color("86fcff"))
	if role in [3,4]:
		var a=Vector2(7,3)
		var b=a+Vector2(0,-11).rotated(-.36+1.72*swing if action=="bat" else .44)
		draw_line(a,b,outline,4)
		draw_line(a,b,Color("fcbe63"),2)
	var lift=roundi(8*swing) if action in ["throw","block","catch","bat"] else 0
	box(5,1-lift,6,5,outline)
	box(6,2-lift,4,3,skin if role!=5 else GOLD)
	if role==5:
		box(-4,1-lift,6,5,outline)
		box(-3,2-lift,4,3,GOLD)
	draw_set_transform(Vector2.ZERO)

func pitch() -> void:
	var seconds=m.tick+clock
	var rz=1.55 if zoom else 1.0
	var base=Vector2(27,145)
	var field_w=866.0*rz
	var ball=m.ball*7+m.holder
	if not paused and positions.size()==14:
		camera_x=lerpf(camera_x,clampf(positions[ball].x,.32,.68),minf(1,get_process_delta_time()*3))
	var x0=460-field_w*(camera_x if zoom else .5)
	draw_texture_rect(arena,Rect2(x0,145,field_w,413),false)
	var chalk=Color("deedbd")
	draw_rect(Rect2(x0+26,243,field_w-52,295),chalk,false,2)
	draw_line(Vector2(x0+field_w*.5,243),Vector2(x0+field_w*.5,538),chalk,2)
	draw_arc(Vector2(x0+field_w*.5,390),66,0,TAU,48,chalk,2)
	for side in 2:
		var x=x0+42 if not side else x0+field_w-42
		var sign_x=1 if not side else -1
		draw_arc(Vector2(x,390),110,(-PI/2 if not side else PI/2),(PI/2 if not side else PI*1.5),48,chalk,2)
		for k in [-1,0,1]:
			var pole=Vector2(x+sign_x*(12 if k==0 else 0),371+k*43)
			draw_line(pole,pole+Vector2(0,39),Color("54351a"),6)
			draw_line(pole,pole+Vector2(0,38),GOLD,2)
			draw_set_transform(pole,0,Vector2(.58,1))
			draw_arc(Vector2.ZERO,14,0,TAU,24,Color("56361d"),7)
			draw_arc(Vector2.ZERO,14,0,TAU,24,GOLD,3)
			draw_set_transform(Vector2.ZERO)
	var target=Vector2(.5+.29*sin(seconds*.61),.49+.32*cos(seconds*.64))
	var spots=[]
	var origin=Vector2(x0,235)
	var area=Vector2(field_w,282)
	var actor=m.get("actor",-1)
	var kind=m.get("action","")
	var sender=m.get("from",ball)
	for side in 2:
		for i in 7:
			var index=side*7+i
			var pos:Vector2=point(i,m.plans[side]) if side else l.s.formation[i]
			pos.x=pos.x*.72+(.21 if side==m.ball and i!=5 else 0.0)
			if not side and i<3:pos.x+=[0.0,.07,-.05][l.s.jobs[i]]
			if not side and i==5 and l.s.jobs[5]==1:pos.x+=.05
			if side:pos.x=1-pos.x
			pos+=Vector2(.049*sin(seconds*1.9+i*3+side),.09*cos(i*2.8+seconds+side))
			if i==6 and m.tick>=18 and not m.caught:pos=target+Vector2(.044 if side else -.044,.06)
			if index==actor and kind=="save":pos.y=.48+sin(clock*PI)*.15
			if index==sender and kind=="hit":pos.x+=.07*sin(clock*PI)*(1 if side else -1)
			if positions.size()<=index:positions.append(pos)
			var velocity=pos-positions[index]
			if not paused:positions[index]=positions[index].lerp(pos,minf(1,get_process_delta_time()*speed*5))
			var here=origin+positions[index]*area
			spots.append(here)
			var action="dash" if velocity.length()>.06 else "idle"
			if actor==index:action={"catch":"catch","hit":"bat","save":"block","pass":"throw","goal":"throw"}.get(kind,action)
			if sender==index and kind=="hit":action="hit"
			if sender==index and kind=="save":action="throw"
			var dir=1 if side==0 else -1
			if absf(velocity.x)>.09:dir=signi(roundi(velocity.x*100))
			box(here.x-12,here.y+25,24,5,Color("17351c99"))
			rider(m.sides[side][i],here,dir,side,1.75 if zoom else 1.5,i,seconds,action)
			if index==ball:
				box(here.x-55,here.y+24,110,22,Color("102137de"))
				label(m.sides[side][i].name,here.x-55,here.y+25,14,TEXT,110)
	var start:Vector2=spots[sender]
	var end:Vector2=spots[ball]+Vector2(17 if ball<7 else -17,0)
	var middle=end
	if kind=="goal":middle=Vector2(x0+field_w-42 if sender<7 else x0+42,371+(m.tick%3-1)*43)
	if kind=="save":middle=spots[actor]
	var f=clampf(clock/.57,0,1)
	var orb=start.lerp(middle,f) if clock<.57 else middle.lerp(end,(clock-.57)/.43)
	orb.y-=25*sin(PI*f)
	draw_circle(orb,8,BG)
	draw_circle(orb,6,Color("ff9230"))
	draw_circle(orb-Vector2(2,2),2,TEXT)
	var stone=spots[actor].lerp(start,f) if kind=="hit" else origin+area*Vector2(.5+.22*cos(seconds*1.7),.5+.28*sin(seconds))
	draw_circle(stone,6,BG)
	draw_circle(stone-Vector2(1,2),2,DIM)
	if m.tick>=18 and not m.caught:
		var star=origin+area*target
		draw_circle(star,10+sin(seconds*12)*4,Color("ffe88777"))
		draw_circle(star,5,GOLD)
	if zoom:
		box(0,145,27,413,BG)
		box(893,145,387,413,BG)
