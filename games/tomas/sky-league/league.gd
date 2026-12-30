extends RefCounted
const Season=preload("season.gd")
const CLUBS = ["아크폴","로즈윈드","블루헤이븐","실버혼","그린우드","선스피어","레이븐힐","미스트","올드포트","윈터벨"]
const STYLE = ["우승 도전","균형 성장","공격 중심","철벽 수비","유스 육성","고속 돌파","전술 연구","인재 발굴","실리 운영","유망주 판매"]
const ROLES = ["A1","A2","A3","B1","B2","K","S"]
const PLANS = ["균형","측면 전개","중앙 집중"]
const SKILLS = ["슈팅","패스","타격","수색","선방","비행"]
const SLOT = [1,0,0,2,2,4,3]
var s: Dictionary
var rng:=RandomNumberGenerator.new()

func player(c:int, i:int, young:bool) -> Dictionary:
	s.seq+=1
	var stats=[]
	var potential=[]
	for j in 6:
		var base=rng.randi_range(42,76)+(7 if c==0 else 0)+(8 if c==j+2 else 0)
		if j==SLOT[i%7]:base+=9
		if young:base-=14
		if j==4 and i not in [5,11,20]:base=0
		stats.append(mini(96,base))
		potential.append(mini(100,base+rng.randi_range(6,24)))
	var rookie={"id":s.seq,"age":rng.randi_range(15,19) if young else rng.randi_range(21,31),"home":c if young else -1,"a":stats,"pot":potential,"wage":rng.randi_range(950,2000),"risk":rng.randf_range(0.01,0.055),"out":0,"xp":0,"rating":0.0,"energy":100,"goals":0,"assists":0}
	Season.identity(rookie,s.world)
	return rookie

func start(c:int, world:int) -> void:
	rng.seed=world
	s={"world":world,"club":c,"seq":0,"teams":[],"season":1,"round":0,"jobs":[0,0,0,0,0,0,0],"plan":0,"cash":18000,"income":[50000,50000,50000],"scouts":{},"trades":0,"focus":0,"calls":{},"day":0,"hired":[],"crew":[-1,-1,-1,-1,-1],"formation":DEFAULT_FORM.duplicate(),"academy":[],"last":[],"log":[],"table":[],"fixtures":[],"staff":[0,0]}
	for team in 10:
		var roster=[]
		var pool=range(15)
		for i in 15:roster.append(player(team,i,false))
		for k in 4:roster[pool.pop_at(rng.randi_range(0,pool.size()-1))].home=team
		s.teams.append(roster)
	for i in 10:s.academy.append(player(c,i+15,true))
	s.academy[5].a[4]=60
	s.academy[5].pot[4]=90
	calendar()
	market()

func calendar() -> void:
	s.table=[]
	s.fixtures=[]
	s.round=0
	s.day=0
	s.calls={}
	s.log=[]
	s.trades=0
	var ring=range(10)
	for i in 10:s.table.append([0,0,0,0,0])
	for r in 27:
		var games=[]
		for i in 5:
			var pair=[ring[i],ring[9-i]]
			if r>=9 and r<18:pair.reverse()
			games.append(pair)
		s.fixtures.append(games)
		ring.insert(1,ring.pop_back())

func team() -> Array:
	return s.teams[s.club]

func opponent() -> int:
	if s.round<27:
		for pair in s.fixtures[s.round]:
			if s.club in pair:return pair[0]+pair[1]-s.club
	return -1

func rank_order() -> Array:
	var ids=range(10)
	ids.sort_custom(func(a,b):
		var x=s.table[a]
		var y=s.table[b]
		return Vector3(x[0]*3+x[1],x[3]-x[4],x[3])>Vector3(y[0]*3+y[1],y[3]-y[4],y[3]))
	return ids

func cap() -> int:
	return int((s.income[0]*0.6+s.income[1]*0.3+s.income[2]*0.1)*0.65)

func payroll() -> int:
	var sum_wage=0
	for p in team():sum_wage+=p.wage
	return sum_wage

func home_count() -> int:
	return team().filter(func(p):return p.home==s.club).size()

func position(p:Dictionary) -> String:
	if p.a[4]:return "K"
	var best=p.a.find(p.a.slice(0,4).max())
	return ["A","A","B","S"][best]

func condition(p:Dictionary) -> String:
	if p.out:return "결장"
	if p.energy<65:return "피로"
	if not p.rating:return "보통"
	return "좋음" if p.rating>=7.0 else "보통" if p.rating>=6.5 else "저조"

func eligible(p:Dictionary, slot:int) -> bool:
	return slot>=7 or ((slot==5)==(p.a[4]>0) and p.out==0)

func swap(a:int,b:int) -> bool:
	var t=team()
	if not eligible(t[a],b) or not eligible(t[b],a):return false
	var old=t[a]
	if a<12 and b<12:
		var eleven=lineup()
		if not eligible(eleven[a],b) or not eligible(eleven[b],a):return false
		var first=s.calls.get(a,-1)
		var second=s.calls.get(b,-1)
		s.calls.erase(a)
		s.calls.erase(b)
		if first>=0:s.calls[b]=first
		if second>=0:s.calls[a]=second
	elif a in s.calls or b in s.calls:return false
	t[a]=t[b]
	t[b]=old
	return true

func migrate() -> void:
	if not s.has("day"):
		s.day=Season.today(s)
		s.hired=[]
		s.crew=[-1,-1,-1,-1,-1]
		s.formation=DEFAULT_FORM.duplicate()
		s.progress={}
		for j in 2:
			if s.staff[j]>0:
				s.crew[j]=3*j+s.staff[j]-1
				s.hired.append(s.crew[j])
		var slot=2
		for id in s.scouts.keys():
			s.progress[id]=s.scouts[id]*7
			s.scouts[id]=slot
			s.crew[slot]=slot+4
			s.hired.append(slot+4)
			slot+=1
		s.erase("weeks")
	for group in s.teams+[s.market,s.academy]:
		for p in group:
			if not p.has("look"):Season.identity(p,s.world)
			p.energy=p.get("energy",100)
			p.goals=p.get("goals",0)
			p.assists=p.get("assists",0)
			p.country=Season.ORIGIN[posmod(p.id*317+s.world,10)]
			p.report=maxi(p.get("report",0),int(s.progress.get(p.id,0)/7.0))


func targets(source:int) -> Array:
	return s.market if source<0 else s.teams[source]

func fee(p:Dictionary,source:int) -> int:
	if source<0:return p.wage*3
	return p.wage*4+maxi(0,p.a.max()-70)*100+(900 if p.age<24 else 0)

func recruit(youth:bool,index:int,slot:int,source:int=-1,offer:int=100,raise_pct:int=0) -> String:
	if source==s.club:return "현재 구단 소속입니다."
	if not market_open():return "이적시장은 1~5주와 18~19주에 열립니다."
	if s.round==14 and s.trades>=3:return "중간 시장 등록 3명을 모두 사용했습니다."
	var p=s.academy[index] if youth else targets(source)[index]
	var old=team()[slot]
	var cost=0 if youth else roundi(fee(p,source)*offer/100.0)
	var wage=roundi(p.wage*(100+raise_pct)/100.0)
	if source>=0 and not youth:
		if offer<90+p.look%11:return "상대가 이적료를 거절했습니다. 제안 금액을 높이세요."
		if raise_pct<(p.look%3)*5:return "선수가 더 높은 연봉을 원합니다. 이적료는 차감되지 않았습니다."
	if not youth and p.get("report",0)<1:return "한 주 이상 조사한 선수를 영입하세요."
	if (p.a[4]>0)!=(old.a[4]>0):return "같은 골키퍼 자격을 가진 선수끼리만 교체할 수 있습니다."
	if old.home==s.club and p.home!=s.club and home_count()<=3:return "자체 육성 선수가 3명 필요합니다."
	if payroll()-old.wage+wage>cap():return "연봉 한도를 초과합니다."
	if p.out and slot<7:return "부상 선수는 후보나 대기 자리에 등록하세요."
	if cost>s.cash:return "영입 자금이 부족합니다."
	s.calls.clear()
	s.cash-=cost
	p.wage=wage
	team()[slot]=p
	if youth:
		s.academy.remove_at(index)
		if s.academy.is_empty():s.scouts.erase(YOUTH_SURVEY)
	else:
		if source<0:
			s.market.remove_at(index)
		else:
			rng.seed=s.world+s.seq
			var replacement=player(source,index,true)
			replacement.age=21
			replacement.wage=mini(p.wage,replacement.wage)
			s.teams[source][index]=replacement
		s.market.append(old)
		s.scouts.erase(p.id)
	if s.round==14:s.trades+=1
	return old.name+" 방출 · "+p.name+" 등록 완료"

func market() -> void:
	s.market=[]
	s.scouts={}
	s.progress={}
	for t in s.teams:
		for p in t:p.report=0
	for i in 9:
		var p=player((s.club+i+1)%10,i,false)
		p.home=-1
		s.market.append(p)

func lineup() -> Array:
	var result=team().slice(0,12)
	for slot in s.calls:result[slot]=s.academy[s.calls[slot]]
	return result

func call_up(i:int,slot:int) -> String:
	if slot>=12:return "선발 또는 후보 자리를 선택하세요."
	if s.calls.get(slot,-1)==i:
		s.calls.erase(slot)
		return "정규 선수가 복귀합니다."
	if s.academy[i].out or not eligible(s.academy[i],slot):return "선발 자격이 맞지 않습니다."
	if i in s.calls.values():s.calls.erase(s.calls.find_key(i))
	s.calls[slot]=i
	return "다음 경기만 출전 명단에 등록합니다."

const DEFAULT_FORM=[Vector2(.58,.5),Vector2(.78,.22),Vector2(.78,.78),Vector2(.38,.22),Vector2(.32,.68),Vector2(.12,.5),Vector2(.54,.86)]
const STAFF_NAMES=["이세진","마르코 빈","한유나","엘라 문","강재민","루카 로렌","김지호","린 메이","아론 벨","미아 호프","서지안","렌 카이"]
const POSTS=["공격 코치","수비 코치","스카우터 1","스카우터 2","스카우터 3"]

func salary(id:int) -> int:
	return 600*(1+id%3) if id<6 else 300

func hire(id:int) -> String:
	if id in s.hired:return "이미 고용한 스태프입니다."
	if s.cash<1000 or staff_pay()+salary(id)>int(cap()*0.12):return "잔액 또는 스태프 연봉 한도가 부족합니다."
	s.hired.append(id)
	s.cash-=1000
	return STAFF_NAMES[id]+" 영입 완료 · 담당 자리를 선택하고 배치하세요."

func place(id:int,slot:int) -> String:
	if id not in s.hired or (slot<2)!=(id<6):return "직무에 맞는 스태프를 먼저 고용하세요."
	var old=s.crew.find(id)
	if old>=2 and old in s.scouts.values():return "진행 중인 조사를 먼저 해제하세요."
	if slot>=2 and slot in s.scouts.values():return "진행 중인 조사를 먼저 해제하세요."
	if old>=0:s.crew[old]=-1
	s.crew[slot]=-1 if old==slot else id
	for j in 2:s.staff[j]=0 if s.crew[j]<0 else s.crew[j]%3+1
	return "배치 해제" if old==slot else POSTS[slot]+" 배치 완료"

func release(id:int) -> String:
	if id in s.crew:return "먼저 배치를 해제하세요."
	s.hired.erase(id)
	return "계약을 종료했습니다."

const YOUTH_SURVEY=-2
const SURVEY_DAYS=7

func survey_youth(slot:int) -> String:
	if s.scouts.has(YOUTH_SURVEY):
		s.scouts.erase(YOUTH_SURVEY)
		return "유스 조사를 중단했습니다. 이번 시즌 조사 일수는 유지됩니다."
	if s.academy.all(func(p):return p.get("assessed",false)):return "조사할 유스 선수가 없습니다."
	if slot<2 or slot>4 or s.crew[slot]<6:return "스카우터를 먼저 배치하세요."
	if slot in s.scouts.values():return "대기 중인 스카우터를 선택하세요."
	s.scouts[YOUTH_SURVEY]=slot
	s.progress[YOUTH_SURVEY]=s.progress.get(YOUTH_SURVEY,0)
	return STAFF_NAMES[s.crew[slot]]+" · 유스 전체 조사를 시작합니다."

func investigate(p:Dictionary,slot:int) -> String:
	if s.scouts.has(p.id):
		s.scouts.erase(p.id)
		return "조사를 중단했습니다. 기존 기록은 유지됩니다."
	if slot<2 or slot>4 or s.crew[slot]<6:return "스카우터를 고용하고 배치하세요."
	if slot in s.scouts.values():return "이미 조사 중입니다. 다른 스카우터를 선택하세요."
	if p.get("report",0)>=4:return "최종 보고서가 완성됐습니다."
	s.scouts[p.id]=slot
	s.progress[p.id]=s.progress.get(p.id,p.get("report",0)*7)
	return STAFF_NAMES[s.crew[slot]]+" 담당 · 7일마다 보고서를 받습니다."

func market_open() -> bool:
	return s.day<35 or (s.day>=119 and s.day<133)

func match_today() -> bool:
	return s.round<27 and s.day==Season.dates()[s.round]

func next_day() -> String:
	if match_today():return "오늘 경기를 먼저 진행하세요."
	if s.day>=217:return "감독실에서 다음 시즌을 시작하세요."
	s.day+=1
	var reports=[]
	if s.scouts.has(YOUTH_SURVEY):
		s.progress[YOUTH_SURVEY]+=1
		if s.progress[YOUTH_SURVEY]>=SURVEY_DAYS:
			for p in s.academy:p.assessed=true
			s.scouts.erase(YOUTH_SURVEY)
			reports.append("유스 전체 잠재 등급")
	for group in s.teams+[s.market]:
		for p in group:
			if not s.scouts.has(p.id):continue
			s.progress[p.id]+=1
			if s.progress[p.id]%7==0:
				p.report=int(s.progress[p.id]/7.0)
				reports.append(p.name+" "+str(p.report)+"차")
				if p.report>=4:s.scouts.erase(p.id)
	for p in team()+s.academy:
		p.energy=mini(100,p.energy+6+int(Season.detail(p,6)/20.0))
		if s.day%7==0:p.out=maxi(0,p.out-1)
		if not p.out:train(p,1)
	if reports.size():return "조사 보고서 도착   ·   "+"   /   ".join(reports)
	if s.day in [34,132]:return "오늘은 이적시장 마지막 날입니다. 내일부터 등록이 마감됩니다."
	return ""

func train(p:Dictionary,amount:int) -> void:
	p.xp+=amount
	if p.xp>=100:
		p.xp-=100
		var skill=5 if s.focus==4 and not p.a[4] else s.focus
		p.a[skill]=mini(p.pot[skill],p.a[skill]+1)

func begin_match() -> Dictionary:
	if not match_today():return {}
	var rivals=opponent()
	var sides=[lineup().slice(0,7),s.teams[rivals].slice(0,7)]
	var m={"tick":0,"score":[0,0],"ball":0,"holder":0,"rival":rivals,"sides":sides,"plans":[s.plan,(rivals+s.round)%3],"caught":false,"subs":0,"used":[],"minutes":{},"goals":{},"assists":{},"passer":-1,"credit":{},"events":[],"text":"경기 시작","end":false}
	return m

func escort_index(tick:int) -> int:
	return 4-tick%2

func credit(m:Dictionary,p:Dictionary,amount:float) -> void:
	m.credit[p.id]=m.credit.get(p.id,0.0)+amount

func step(m:Dictionary) -> void:
	if m.end:return
	rng.seed=s.world+s.season*100000+s.round*100+m.tick
	m.tick+=1
	m.plans[0]=s.plan
	for p in m.sides[0]:m.minutes[p.id]=m.minutes.get(p.id,0)+1
	var side:int=m.ball
	var other=1-side
	var atk=m.sides[side]
	var defense=m.sides[other]
	var plan=m.plans[side]
	m.from=side*7+m.holder
	m.action="pass"
	m.actor=m.from
	var carrier=atk[m.holder]
	var guard=defense[3+m.tick%2]
	var escort=atk[escort_index(m.tick)]
	var bonus=s.staff[0]*2 if side==0 else -s.staff[1]*2
	var depth:float=(s.formation[0].x+s.formation[1].x+s.formation[2].x)/3.0
	bonus+=roundi((depth-.70)*20)
	var turn=false
	var job=s.jobs[m.holder] if side==0 else 0
	if side==0 and s.jobs[escort_index(m.tick)]==1:bonus+=5
	if other==0 and s.jobs[3+m.tick%2]==2:bonus-=6
	if m.tick>=18 and not m.caught and rng.randf()<0.046:
		var a=m.sides[0][6]
		var b=m.sides[1][6]
		var winner=0 if Season.skill(a,3)+(6 if s.jobs[6]==1 else 0)+rng.randi_range(-40,40)>=Season.skill(b,3) else 1
		m.action="catch"
		m.actor=winner*7+6
		m.caught=true
		m.score[winner]+=30
		var finder=m.sides[winner][6]
		credit(m,finder,2.0)
		m.text=finder.name+" · 별빛 포획 +30"
	elif rng.randi_range(0,99)<15+(Season.skill(guard,2)-Season.skill(escort,2))*0.42+(8 if plan==2 else 0)-bonus:
		turn=true
		m.action="hit"
		m.actor=other*7+3+m.tick%2
		m.text=guard.name+" · 위험구로 공격 차단"
		credit(m,guard,0.55)
	elif rng.randf()<(0.34 if m.holder==0 else 0.58)+[0.0,0.22,-0.18][job]:
		var keeper=defense[5]
		if other==0 and s.jobs[5]==1:bonus+=-8 if m.holder==0 else 4
		bonus+=int((Season.skill(carrier,5)-Season.skill(defense[4],5))/6.0)
		turn=true
		if rng.randi_range(0,99)<45+(Season.skill(carrier,0)-Season.skill(keeper,4))*0.68+bonus+(7 if plan==1 else 0):
			m.action="goal"
			m.score[side]+=10
			m.goals[carrier.id]=m.goals.get(carrier.id,0)+1
			if m.passer>=0 and m.passer!=carrier.id:
				m.assists[m.passer]=m.assists.get(m.passer,0)+1
			m.text=carrier.name+" · 골! +10"
			credit(m,carrier,0.85)
		else:
			m.action="save"
			m.actor=other*7+5
			m.text=keeper.name+" · 슈팅 선방"
			credit(m,keeper,0.36)
	else:
		if rng.randi_range(0,99)<36+Season.skill(carrier,1)*0.66+bonus+[-1,-10,9][plan]+[0,-7,6][job]:
			m.passer=carrier.id
			m.holder=(m.holder+rng.randi_range(1,2))%3
			m.text=carrier.name+" → "+atk[m.holder].name+" 패스"
			credit(m,carrier,0.18)
			credit(m,escort,0.12)
		else:
			m.action="lost"
			m.text=carrier.name+" · 패스 차단당함"
			turn=true
	if turn:
		m.passer=-1
		m.ball=other
		m.holder=rng.randi_range(0,2)
	m.events.push_front("%02d:%02d  "%[int(m.tick/6.0),m.tick%6*10]+m.text)
	m.end=m.tick>=60

func sub(m:Dictionary,a:int,b:int) -> bool:
	if m.end or m.subs>=5 or b in m.used or not eligible(lineup()[b],a):return false
	m.sides[0][a]=lineup()[b]
	m.used.append(b)
	m.subs+=1
	return true


func finish(m:Dictionary) -> void:
	if not m.end or m.get("done",false):return
	m.done=true
	rng.seed=s.world+s.round+500*s.season
	s.last=[]
	for pair in s.fixtures[s.round]:
		var score=[0,0]
		if s.club in pair:
			score=m.score.duplicate()
			if pair[1]==s.club:score.reverse()
		else:
			for side in 2:
				var t=s.teams[pair[side]]
				score[side]=10*maxi(0,rng.randi_range(0,9)+int((Season.skill(t[1],0)-Season.skill(s.teams[pair[1-side]][5],4))/10.0))
			score[rng.randi_range(0,1)]+=30
		for side in 2:
			var row=s.table[pair[side]]
			var diff=score[side]-score[1-side]
			row[0 if diff>0 else 1 if diff==0 else 2]+=1
			row[3]+=score[side]
			row[4]+=score[1-side]
		s.last.append("%s   %d : %d   %s"%[CLUBS[pair[0]],score[0],score[1],CLUBS[pair[1]]])
	s.log.push_front("%02dR   %s    %d : %d"%[s.round+1,CLUBS[m.rival],m.score[0],m.score[1]])
	s.round+=1
	s.cash+=500 if m.score[0]>m.score[1] else 200
	s.calls.clear()
	for p in team()+s.academy:
		var time=m.minutes.get(p.id,0)/60.0
		p.goals+=m.goals.get(p.id,0)
		p.assists+=m.assists.get(p.id,0)
		p.energy=maxi(0,p.energy-roundi(time*42))
		p.rating=minf(10,6+m.credit.get(p.id,0.0)) if time>0 else 0
		train(p,int(time*p.rating*4))
		if rng.randf()<p.risk*time and p.a[4]==0 and team().filter(func(x):return x.out==0 and x.a[4]==0).size()>7:p.out=rng.randi_range(1,3)
	for i in 7:
		if team()[i].out:
			for j in range(7,15):
				if swap(i,j):break
	if s.round==14:s.trades=0

func offseason() -> void:
	if s.round!=27 or s.day<217:return
	rng.seed=s.world+s.season*912
	var pos=rank_order().find(s.club)
	s.income.push_front(60000-pos*1900)
	s.income.pop_back()
	s.cash+=s.income[0]-payroll()-staff_pay()
	for t in s.teams:
		for p in t:
			p.age+=1
			p.out=0
			if p.age>31:
				for k in 6:
					if p.a[k]>0:p.a[k]=maxi(1,p.a[k]-2)
	for i in s.academy.size():
		s.academy[i].age+=1
		if s.academy[i].age>20:s.academy[i]=player(s.club,15+i,true)
	while s.academy.size()<10:s.academy.append(player(s.club,15+s.academy.size(),true))
	for group in s.teams+[s.academy]:
		for p in group:
			p.energy=100
			p.goals=0
			p.assists=0
			p.rating=0.0
	s.season+=1
	s.last=[]
	calendar()
	market()

func staff_pay() -> int:
	var total=0
	for id in s.hired:total+=salary(id)
	return total

func forecast_order() -> Array:
	var power=[]
	for roster in s.teams:
		var score=0
		for i in 7:
			score+=Season.skill(roster[i],SLOT[i])*4+Season.skill(roster[i],5)
		power.append(score)
	var ids=range(CLUBS.size())
	ids.sort_custom(func(a:int,b:int) -> bool:return power[a]>power[b] if power[a]!=power[b] else a<b)
	return ids
