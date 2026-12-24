extends RefCounted

const RANKS := ["재앙","위기","실패","불리","작은 손해","중립","작은 이득","유리","성공","대성공","기적"]
# Action, successful outcome, missed opportunity.
const ROUTES := {
	"key":["잠든 간수의 빈틈","감방 열쇠 확보","열쇠를 챙기지 못했다."],
	"secret":["비밀문 수색","지하 수로 발견","돌벽을 아무리 밀어도 꿈쩍하지 않았다."],
	"bars":["창살 절단","쇠창살 틈으로 탈출","쇠톱이 부러져 창살을 자르지 못했다."],
	"riot":["폭동 속 탈출","감방 탈출","혼란을 틈타 뛰었지만 감방으로 끌려왔다."],
	"help":["죄수와 협상","쪽문 통행 약속","옆방 죄수는 내 제안을 거절했다."],
	"deal":["간수와 거래","통행 허가","간수는 내 말을 듣고도 문을 잠갔다."],
	"escort":["호송 마차 탈출","호송대 돌파","마차에서 뛰어내리려다 포위됐다."],
	"castle":["무기고 잠입","왕국 검 획득","발소리가 들려 무기고에서 물러났다."],
	"sewer":["급류 건너기","밀수선 신호 습득","급류에 휩쓸려 안내자를 놓쳤다."],
	"store":["보급창 잠입","외투 획득","창고지기가 문을 걸어 잠갔다."],
	"square":["선원 모집 지원","선원의 증표 획득","줄을 서 있는 사이 모집이 끝났다."],
	"alley":["뒷골목 접선","밀수선 신호 습득","접선 상대가 골목으로 사라졌다."],
	"direct":["검문 돌파","항구에 일찍 도착","성문에서 발이 묶여 시간을 잃었다."],
	"port":["어부의 그물 수선","어선 승선","찢어진 그물을 제때 깁지 못했다."],
	"boat":["선체 응급 수리","응급 수리 후 출항","덧댄 판자 사이로 다시 물이 샜다."],
	"ship":["화물칸 잠입","상선 밀항","경비가 화물칸 앞을 막았다."],
	"smuggler":["밀수선 접선","뱃삯을 빚지고 승선","밀수선이 내 신호를 놓쳤다."],
	"crew":["갑판 일손 시험","선원으로 승선","선장이 다른 선원을 골랐다."],
	"pirate":["해적과 협상","해적선 승선","해적이 사다리를 걷어 올렸다."]
}
const CARDS := ["행운의 손길","기적의 순간","불행의 전가","운명의 도박","등가 교환","운명의 고정"]
const HINTS := ["합계 +2","첫째 눈을 6으로","합계 6 이하 시 판정 피해 대신 내일 -2","세 개 중 높은 두 눈","생명력 3 소모 · 합계 +3","첫째 눈을 직접 지정"]
const COST := [1,3,2,2,1,2]
const KEY := ["처형이 앞당겨진다 · 내일 판정 -2","손목 골절 · 생명력 -4","독방 이송 · 낡은 갈고리 발견","간수의 구타 · 생명력 -3","소음으로 경계 상승","간수가 뒤척여 포기","교대 시간 파악 · 내일 +1","족쇄 열쇠 위치 파악 · 내일 +2","감방 열쇠 확보","열쇠와 무기고 출입증","간수장의 만능열쇠"]

static func target(s: Dictionary) -> int:
	return 10 if s.route == "key" else 8

static func action(s: Dictionary) -> String:
	if s.route == "castle" and 1 in s.used:
		return "비밀 계단으로 우회"
	if s.route == "key":
		return "간수의 열쇠 훔치기"
	return ROUTES[s.route][0]

static func mods(s: Dictionary) -> Dictionary:
	var m := {}
	if s.get("fracture",false):
		m["손목 골절"] = -2
	if s.get("watched",false):
		m["경계"] = -1
	if s.get("deadline",false):
		m["처형 임박"] = -2
	if s.get("intel",0):
		m["사전 정보"] = s.intel
	if s.get("hook",false) and s.route in ["escort","ship","boat","port","crew","sewer"]:
		m["갈고리"] = 2
	if s.day == 2 and s.get("pass_token",false):
		m["출입증"] = 2
	if s.day == 2 and s.get("master",false):
		m["만능열쇠"] = 3
	if s.route == "escort" and s.bread:
		m["죄수의 도움"] = 1
	if s.day == 3:
		if s.stolen:
			m["도난품 검문"] = -1
			m["왕국 검"] = 2
		if s.get("coat",false):
			m["변장"] = 1
		if s.get("recruit",false) and s.route == "crew":
			m["선원 증표"] = 2
		if s.get("early",false):
			m["시간 여유"] = 1
		if s.friend:
			m["부두 지원"] = 1
	if s.get("postponed",false):
		m["미룬 불행"] = -2
	match s.get("charm",-1):
		0: m[CARDS[0]] = 2
		4: m[CARDS[4]] = 3
	return m

static func bonus(s: Dictionary) -> int:
	var n := 0
	for v in mods(s).values():
		n += v
	return n

static func breakdown(s: Dictionary) -> String:
	var parts := PackedStringArray()
	var m := mods(s)
	for key in m:
		parts.append("%s %+d"%[key,m[key]])
	return "   ·   ".join(parts) if parts.size() else "보정 없음"

static func total(s: Dictionary) -> int:
	var dice: Array = s.dice.duplicate()
	dice.sort()
	return clampi(dice[-1]+dice[-2]+bonus(s),2,12)

static func damage(s: Dictionary, n: int) -> int:
	var amount: int = {2:5,3:4,5:3}.get(n,0)
	if s.route == "key" and n == 2:
		amount = 0
	return maxi(0,amount-(3 if 2 in s.used else 0))

static func detail(s: Dictionary, n: int) -> String:
	if n < 7 and s.get("charm",-1) == 2:
		return "판정 피해와 상태 이상 회피 · 내일 -2"
	if s.route == "key" and n not in [3,5]:
		return KEY[n-2]
	if n < 8:
		var penalties := ["경계 상승","손목 골절","갈고리 발견","부상","경계 상승","기회 놓침"]
		var desc: String = penalties[n-2]
		if n == 4:
			desc = "독방에서 갈고리 발견" if s.day == 1 else "도주 중 갈고리 발견" if s.day == 2 else "도구를 잃고 후퇴"
		if n == 5:
			desc = "간수의 구타" if s.route == "key" else "부상"
		if n in [2,3,5]:
			desc += " · 생명력 -%d"%damage(s,n) if damage(s,n) else " · 피해 방어"
		return desc
	var gain: String = "검문 우회" if s.route == "castle" and 1 in s.used else ROUTES[s.route][1]
	return gain + [""," · 최대 1 회복"," · 최대 2 회복"," · 골절 치료 및 최대 3 회복"," · 완전 회복"][n-8]

static func odds(s: Dictionary) -> int:
	var wins := 0
	var count := 0
	var charm: int = s.get("charm",-1)
	var need := target(s)-bonus(s)
	for a in range(1,7):
		for b in range(1,7):
			for c in range(1,7 if charm==3 else 2):
				var first: int = s.get("fixed",a) if charm in [1,5] else a
				var sum_value := first+b
				if charm==3:
					sum_value += c-mini(c,mini(a,b))
				if sum_value>=need:
					wins+=1
				count+=1
	return roundi(100.0*wins/count)
