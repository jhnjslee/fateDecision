extends RefCounted
const ROOTS=[
	["김 이 박 최 정 한 윤 강 신 임 서 조","서준 유진 민재 도윤 하린 지호 연우 나은 시우 수현 태민 예린"],
	["한 오 송 권 장 문 차 백 유 배 남 홍","도현 지우 민서 재윤 지안 하준 세빈 다은 건우 나윤 준호 현우"],
	["리 왕 천 린 장 저우 쑨 우 쉬 류","메이 샤오 첸 밍 룽 안 위 레이 타오 진"],
	["사토 이토 모리 아베 가토 우에다 오노 하라 후지 나카","렌 유이 켄 미오 준 하루 소라 아키 유토 리나"],
	["밀러 스톤 벨 하트 킹 그린 스콧 리드 콜 포드","노아 엘라 리암 로즈 테오 메이 제이 에바 루크 아론"],
	["실바 코스타 소자 로페스 리마 산토스 알베스 고메스 파즈 레이스","루카 이네스 주앙 루나 마르코 안나 엔조 파울로 레오 리타"],
	["뒤퐁 로랑 르루 모로 가르니에 블랑 포레 페랭 시몽 노엘","루이 레아 뤽 조에 앙리 엠마 폴 클로에 마리 위고"],
	["로시 비안키 리치 폰티 로마노 그라시 모레티 콘티 페리 만초","줄리아 니코 알도 루카 마테오 레오 디노 안나 리나 카를로"],
	["칸 싱 메타 라오 다스 샤 파텔 보스 자인 안드레","아샤 라비 데브 니샤 미라 아룬 라니 키란 조야 비르"],
	["뮐러 바흐 슐츠 클라인 슈미트 베버 슈타인 호프만 코흐 마이어","레온 막스 미아 핀 한나 카를 에밀 레니 노아 안톤"]]
const ORIGIN=["하늘연","해오름","운령국","시라네","에르반","솔레아","벨루아","루체른타","카르딘","노르발"]
const DOUBLE=[9,15,25]

static func identity(p:Dictionary,world:int) -> void:
	var key:int=posmod(p.id*317+world,1000)
	var country=key%10
	var names=ROOTS[country]
	var family=names[0].split(" ")[int(key/10.0)%10]
	var given=names[1].split(" ")[int(key/100.0)]
	p.name=family+given if country<3 else family+" "+given if country==3 else given+" "+family
	p.country=ORIGIN[country]
	p.look=posmod(world+p.id*7919,999983)

static func dates() -> Array:
	var days=[]
	for week in range(6,32):
		if week in [18,19]:continue
		if week in DOUBLE:days.append((week-1)*7+2)
		days.append((week-1)*7+5)
	return days

static func today(s:Dictionary) -> int:
	if s.has("day"):return s.day
	if s.round==27:return 217
	if s.weeks>0:return (5-s.weeks)*7 if s.round==0 else (19-s.weeks)*7
	return dates()[s.round]

static func week(day:int) -> int:
	return 1+int(day/7.0)

static func phase(w:int) -> String:
	if w<=5:return "메인 이적시장"
	if w<=17:return "전반기"
	if w<=19:return "중간 이적시장"
	return "후반기" if w<=31 else "결산"

const GRADES=["F","F","F","E","E","D","C","B","A","S","SS"]

static func overall(players:Array,peak:bool=false) -> String:
	if players.is_empty():return "—"
	var total=0.0
	for p in players:
		var count=29 if p.a[4] else 24
		var sum=0
		for i in count:sum+=detail(p,i,peak)
		total+=float(sum)/count
	return GRADES[roundi(total/players.size()/10.0)]

static func grade(value:int,weeks:int,id:int) -> String:
	if weeks==0:return "미조사"
	var grades=GRADES
	var n=clampi(roundi(float(value+(id%7)-3)/10.0),0,10)
	if weeks>=4:return grades[n]
	var lo=grades[maxi(0,n-1 if weeks==1 or id%2==0 else n)]
	var hi=grades[mini(10,n+1 if weeks==1 or id%2==1 else n)]
	if lo==hi:return lo
	return lo+" ~ "+hi+("   ·   "+grades[n]+" 유력" if weeks==3 else "")


const GROUPS=["신체","기술","정신","골키퍼"]
const DETAILS=["비행 속도","가속력","민첩성","균형감각","체력","힘","회복력","슈팅","패스","캐치","볼 컨트롤","돌파","타격","가로채기","추적","판단력","시야","예측력","집중력","침착성","위치선정","팀워크","적극성","반응속도","선방","반사신경","골문 장악력","일대일 방어","펀칭"]
const GROUP_START=[0,7,15,24,29]
const BASE=[5,5,5,5,5,2,5,0,1,1,0,0,2,2,3,1,3,2,3,0,3,1,2,3,4,4,4,4,4]
const WEIGHTS=[[7,7,10,11,19,22],[8,8,9,10,15,16,21],[12,12,5,13,17,23],[14,14,0,2,9,16,18,20],[24,24,25,26,27,28,15],[0,1,2,3,4,6]]

static func detail(p:Dictionary,i:int,peak:bool=false) -> int:
	var base=BASE[i]
	if base==4 and p.a[4]==0:return 0
	var shift=posmod((p.look+i*31)*(i+13),23)-11
	return clampi((p.pot[base] if peak else p.a[base])+shift,1,100)

static func skill(p:Dictionary,k:int) -> int:
	if k==4 and not p.a[4]:return 0
	var total=0
	for i in WEIGHTS[k]:total+=detail(p,i)
	return roundi(float(total)/WEIGHTS[k].size())
