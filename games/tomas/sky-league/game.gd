extends Node2D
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
const TABS=["감독실","선수단","전술판","아카데미","스카우팅","리그 순위"]
var save_path="user://tomas/sky-league/season.cfg"
var l=League.new()
var font=SystemFont.new()
var page=-1
var chosen=0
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
	font.font_names=PackedStringArray(["Malgun Gothic","Apple SD Gothic Neo","Noto Sans KR"])
	font.fallbacks=[preload("res://shared/assets/Journal.ttf")]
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
	open(0)

func open(id:int) -> void:
	page=id
	note=""
	select=0
	pick=0
	offset=0
	queue_redraw()

func _input(event:InputEvent) -> void:
	if event is InputEventMouseMotion:
		hover=get_local_mouse_position()
		queue_redraw()
	if event is InputEventMouseButton and event.pressed and event.button_index==1:
		var pos=get_local_mouse_position()
		for b in buttons:
			if b[0].has_point(pos):
				act(b[1],b[2])
				queue_redraw()
				break

func act(action:String,i:int) -> void:
	note=""
	match action:
		"back":get_tree().change_scene_to_file("res://library/Library.tscn")
		"open":
			if i==-4:
				l.s.deal_youth=page==3
				page=-4
			else:open(i)
		"cancel_deal":page=3 if l.s.deal_youth else 4
		"resume":load_game()
		"club":chosen=i
		"start":
			l.start(chosen,randi()%10000000)
			open(0)
			save_game()
		"player":select=i
		"pick":pick=i
		"offset":offset=i
		"swap":
			if l.swap(select,i):
				select=i
				note="배치를 바꿨습니다."
			else:note="선발의 골키퍼 자격과 부상 상태를 확인하세요."
		"plan":l.s.plan=i
		"focus":l.s.focus=i
		"job":l.s.jobs[select]=i
		"staff":
			if l.s.staff[i]>=3:note="최고 등급입니다."
			elif l.s.cash<1000 or l.staff_pay()+600>l.cap()*0.12:note="예산 또는 스태프 한도 부족"
			else:
				l.s.cash-=1000
				l.s.staff[i]+=1
		"call":note=l.call_up(pick,select)
		"week":
			if l.s.weeks>0:
				l.s.weeks-=1
				l.study()
		"scout":
			var id=l.s.market[i].id
			if l.s.scouts.has(id):l.s.scouts.erase(id)
			elif l.s.scouts.size()<3:l.s.scouts[id]=0
			else:note="동시 조사 한도는 3명입니다."
		"deal":
			page=3 if l.s.deal_youth else 4
			note=l.recruit(page==3,pick,select)
			pick=0
		"match":
			m=l.begin_match()
			positions=[]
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
	if page in [0,1,2,3,4,5] and action in ["swap","deal","plan","focus","job","staff","scout","year","week","call"]:save_game()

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
	draw_string(font,Vector2(x,y+n),str(v),HORIZONTAL_ALIGNMENT_CENTER if w>0 else HORIZONTAL_ALIGNMENT_LEFT,w,n,c)

func button(title:String,x:int,y:int,w:int,h:int,action:String,i:int=0,hot:bool=false) -> void:
	var r=Rect2(x,y,w,h)
	var over=r.has_point(hover)
	draw_rect(r,GOLD if hot else LIGHT.lightened(0.16) if over else LIGHT)
	if over:draw_rect(r,MINT,false,2)
	label(title,x,y+(h-21)*0.5,16,BG if hot else TEXT,w)
	buttons.append([r,action,i])

func badge(id:int,x:int,y:int,r:int) -> void:
	var c=Color(COLORS[id])
	draw_colored_polygon(PackedVector2Array([Vector2(x-r,y-r),Vector2(x+r,y-r),Vector2(x+r,y+3),Vector2(x,y+r+4),Vector2(x-r,y+3)]),c)
	label("ABCDEFGHIJ"[id],x-r,y-r+1,r+2,BG,2*r)

func _draw() -> void:
	buttons=[]
	box(0,0,1280,720,BG)
	if page==-4:
		var y=l.s.get("deal_youth",false)
		var target=l.s.academy[pick] if y else l.s.market[pick]
		label("선수 등록 확인",0,170,34,GOLD,1280)
		label(l.team()[select].name+" 방출   →   "+target.name+" 등록",0,260,26,TEXT,1280)
		label("계약금 %d G   ·   임시 출전 명단은 초기화됩니다."%(0 if y else target.wage*3),0,323,18,DIM,1280)
		button("취소",380,422,245,55,"cancel_deal")
		button("확정",655,422,245,55,"deal",0,true)
		return
	if page<0:
		welcome()
		return
	var s=l.s
	badge(s.club,47,36,18)
	label(League.CLUBS[s.club],82,16,24)
	label("SKY  /  LEAGUE    +    S%02d    ·    %02d / 27 R"%[s.season,s.round],275,23,16,MINT)
	label("보유   %d G     연봉   %d / %d"%[s.cash,l.payroll(),l.cap()],730,23,16,GOLD)
	if page!=6:button("메뉴",1150,16,103,40,"open",-1)
	if page<6:
		for i in 6:button(TABS[i],27+i*206,76,196,46,"open",i,page==i)
	match page:
		0:office()
		1:roster()
		2:tactics()
		3,4:market()
		5:standings()
		6:live()
		7:report()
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
			badge(i,x+43,y+38,22)
			label(League.CLUBS[i],x+86,y+11,21,BG if chosen==i else TEXT)
			label(League.STYLE[i],x+86,y+43,16,BG if chosen==i else DIM)
		box(853,137,370,447,PANEL)
		badge(chosen,1038,232,50)
		label(League.CLUBS[chosen],853,310,29,TEXT,370)
		label("정규팀 15명   /   유스 10명",853,371,18,DIM,370)
		label("자체 육성 4명   ·   첫 시즌",853,405,18,MINT,370)
		button("계약하고 시작",878,490,320,65,"open" if backup else "start",-3,true)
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
	label("MATCHDAY    /    %02d"%mini(s.round+1,27),49,161,17,GOLD)
	var done=s.round==27
	label("시즌 종료" if done else "중립" if s.round>=18 else "홈" if s.fixtures[s.round].any(func(p):return p[0]==s.club) else "원정",676,160,17,TEXT,114)
	box(60,244,720,113,Color("111736ce"))
	if not done:
		badge(s.club,120,298,27)
		badge(l.opponent(),722,298,27)
		label(League.CLUBS[s.club],154,273,31,TEXT,218)
		label("VS",372,274,29,GOLD,96)
		label(League.CLUBS[l.opponent()],468,273,31,TEXT,214)
		button("경기 관전",59,419,306,60,"match",0,true)
		button("빠른 결과",381,419,204,60,"match",1)
		button("전술 수정",601,419,177,60,"open",2)
	else:
		label("최종 %d위   /   우승  %s"%[l.rank_order().find(s.club)+1,League.CLUBS[l.rank_order()[0]]],60,271,32,GOLD,720)
		button("결산 후 다음 시즌",230,419,380,60,"year",0,true)
	box(27,526,787,132,PANEL)
	label("오늘의 지시    /    "+League.PLANS[s.plan]+"    ·    "+League.SKILLS[s.focus]+" 훈련",51,545,21,MINT)
	label("이적시장 개장   ·   스카우팅과 유스 승격을 확인하세요." if s.round in [0,14] else "중간 시장은 14경기 후 열립니다. 조사 한 회에 한 주가 걸립니다." if s.round<14 else "다음 이적시장은 새 시즌 개막 전입니다.",51,595,18)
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
	label("배치       선수               연령      적성     상태     평점       자리 교환",46,152,16,DIM)
	for i in 15:
		var y=184+31*i
		var p=t[i]
		button("",40,y,557,29,"player",i,i==select)
		var ink=BG if i==select else TEXT
		label(League.ROLES[i] if i<7 else "후보" if i<12 else "대기",52,y+3,15,ink)
		label(p.name+(" •" if p.home==l.s.club else ""),125,y+3,16,ink)
		label(p.age,270,y+3,16,ink)
		label("GK" if p.a[4] else League.SKILLS[p.a.find(p.a.max())],340,y+3,15,ink)
		label("부상 %d주"%p.out if p.out else "정상",419,y+3,15,RED if p.out else ink)
		label("%.1f"%p.rating if p.rating else "—",538,y+3,16,ink)
		if i!=select:button("교환",605,y,109,29,"swap",i)
	box(751,140,502,520,PANEL)
	stats(t[select],778,171)
	label("• 자체 육성 %d명    /    외부 출신 최대 12명"%l.home_count(),778,540,17,MINT)
	label("선수를 고른 뒤 원하는 자리의 교환을 누르세요.",778,591,16,DIM)

func stats(p:Dictionary,x:int,y:int) -> void:
	label(p.name,x,y,26,GOLD)
	label("%d세   ·   연봉 %d G   ·   성장 %d%%"%[p.age,p.wage,p.xp],x,y+49,17,DIM)
	for k in 6:
		var v=roundi(p.a[k]/10.0)
		var row=y+106+k*39
		label(League.SKILLS[k],x,row,17)
		for j in 10:box(x+90+j*27,row+4,23,15,MINT if j<v else LIGHT)
		label(v,x+380,row,17)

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
	field(27,148,776,418)
	for i in 7:
		var p=point(i,l.s.plan)*Vector2(744,378)+Vector2(43,168)
		button(League.ROLES[i]+" "+l.lineup()[i].name,int(p.x)-69,int(p.y)-21,138,42,"player",i,i==select)
	for j in 3:button(League.PLANS[j],27+j*260,590,249,57,"plan",j,j==l.s.plan)
	box(820,148,433,500,PANEL)
	label("팀 전술  /  "+League.PLANS[l.s.plan],842,173,22,GOLD)
	label(["패스와 슈팅을 균형 있게 시도합니다.","슈팅 성공률 상승 · 긴 패스 실패 위험","패스 성공률 상승 · 위험구에 취약"][l.s.plan],842,220,16)
	var jobs=["기본","침투 슈팅","연계 패스"] if select<3 else ["기본","아군 호위","상대 견제"] if select<5 else ["골문 사수","전진 수비"] if select==5 else ["자유 탐색","집중 추격"]
	label(League.ROLES[select]+" 개인 지시",842,252,16,MINT)
	for j in jobs.size():button(jobs[j],840+j*130,280,120,35,"job",j,j==l.s.jobs[select])
	label("훈련   /   성장 100% 도달 시 적용",842,328,16,MINT)
	for i in 6:button(League.SKILLS[i],841+i%3*130,356+int(i/3.0)*47,119,40,"focus",i,i==l.s.focus)
	label("코치 영입    1,000 G  /  연봉 +600 G",842,460,17,GOLD)
	for i in 2:button(["공격","수비"][i]+" 코치  Lv.%d"%l.s.staff[i],841+i*198,507,186,48,"staff",i)
	label("스태프 연봉   %d / %d G"%[l.staff_pay(),int(l.cap()*0.12)],842,588,17,DIM)

func market() -> void:
	var youth=page==3
	var s=l.s
	var pool=s.academy if youth else s.market
	box(27,143,350,517,PANEL)
	label("유스팀  /  %d명"%pool.size() if youth else "FA 조사   %d / 3"%s.scouts.size(),45,160,22,GOLD)
	for i in pool.size():
		var p=pool[i]
		var report_text="미조사"
		if s.scouts.has(p.id):report_text="%d주"%s.scouts[p.id]
		button(p.name+"     "+("GK" if p.a[4] else "필드")+"    "+("%d세"%p.age if youth else report_text),42,212+i*43,319,38,"pick",i,i==pick)
	if pool.is_empty():return
	var p=pool[pick]
	box(393,143,473,517,PANEL)
	if youth:stats(p,417,170)
	else:
		label(p.name,417,164,23,GOLD)
		label("연봉 %d G     계약금 %d G"%[p.wage,p.wage*3],417,212,17)
		var weeks=s.scouts.get(p.id,0)
		for i in 6:
			var level=roundi(p.a[i]/10.0)
			var grades=["F","F","F","E","E","D","C","B","A","S","SS"]
			var lower=grades[maxi(0,level-4+weeks)]
			var upper=grades[mini(10,level+4-weeks)]
			label(League.SKILLS[i],417,270+38*i,17,DIM)
			label("?" if not weeks else lower if lower==upper else lower+" ~ "+upper,645,270+38*i,18,MINT)
		button("조사 해제" if s.scouts.has(p.id) else "스카우트 배정",417,550,415,53,"scout",pick)
	label("시즌 중 한 경기당 1주   ·   최대 4주 조사" if not youth else "임시 출전 %d명   ·   선수 교환 시 해제"%s.calls.size(),417,616,16,DIM)
	box(882,143,371,517,PANEL)
	label("교체할 정규팀 선수",899,165,20)
	for i in 15:button(l.team()[i].name,898+i%3*115,220+int(i/3.0)*53,109,45,"player",i,select==i)
	label("방출   "+l.team()[select].name+"   /   %d G"%l.team()[select].wage,900,508,17,RED)
	if youth:
		button("출전 취소" if s.calls.get(select,-1)==pick else "다음 경기만 출전",900,540,334,45,"call")
	elif s.weeks>0:button("조사 1주 진행   ·   남은 %d주"%s.weeks,900,540,334,45,"week")
	button("방출 후 승격" if youth else "방출 후 영입",900,596,334,45,"open",-4,true)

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
	field(27,145,866,413)
	var target=Vector2(458+sin(m.tick*.4)*270,343+cos(m.tick*.5)*134)
	var ball_pos=Vector2.ZERO
	for side in 2:
		for i in 7:
			var pos=point(i,m.plans[side])
			pos.x=pos.x*.72+(.22 if side==m.ball and i!=5 else 0.0)
			if side:pos.x=1-pos.x
			if side==0 and i<3:pos.x+=[0.0,.07,-.05][l.s.jobs[i]]
			if side==0 and i==5 and l.s.jobs[5]==1:pos.x+=.05
			var dest=Vector2(27,145)+pos*Vector2(866,413)+Vector2(sin(m.tick+i)*24,cos(i*2+m.tick)*24)
			if i==6 and m.tick>=18 and not m.caught:dest=target+Vector2(42 if side else -42,17)
			var index=side*7+i
			if positions.size()<=index:positions.append(dest)
			if not paused:positions[index]=positions[index].lerp(dest,minf(1,get_process_delta_time()*speed*6))
			var here:Vector2=positions[index]
			var c=MINT if side==0 else RED
			draw_circle(here+Vector2(0,13),12,Color("09132588"))
			var dir=1 if side==0 else -1
			draw_line(here-Vector2(24*dir,-7),here+Vector2(19*dir,0),GOLD,3)
			draw_colored_polygon(PackedVector2Array([here+Vector2(0,-9),here+Vector2(-24*dir,1),here+Vector2(6*dir,7)]),c)
			draw_circle(here+Vector2(4*dir,-9),6,Color("ffdbbc"))
			label(League.ROLES[i],here.x-23,here.y+10,13,c,46)
			if m.ball==side and m.holder==i:ball_pos=here+Vector2(16*dir,-12)
	draw_circle(ball_pos,8,TEXT)
	if m.tick>=18 and not m.caught:draw_circle(target,7,GOLD)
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
