extends RefCounted

# Values select a response in each of the ten events, in chronological order.
const CARDS := [
	["연대",2,"0010112121",{"신뢰":1}],
	["설득",2,"0110112020",{"경계":-1}],
	["희생",2,"0010112121",{"체력":-1,"신뢰":2}],
	["용서",2,"0110110020",{"신뢰":1,"경계":-1}],
	["보호",2,"0110212121",{"지원":1}],
	["신뢰",2,"0010102120",{"신뢰":1}],
	["관찰",1,"1101220010",{"교대":1}],
	["탐색",1,"1001000010",{"물때":1}],
	["인내",1,"1111220011",{"체력":1}],
	["도전",1,"0001000000",{}],
	["거래",1,"0220011220",{"인장":1,"경계":1}],
	["잠행",1,"1101200010",{"경계":-1}],
	["협박",3,"2022001202",{"열쇠":1,"경계":2}],
	["배신",4,"2222021122",{"인장":1,"신뢰":-1}],
	["기만",4,"2102200010",{"경계":-1}],
	["강탈",3,"2022001002",{"밧줄":1,"경계":2}],
	["매수",4,"1222021220",{"수레":1,"경계":1}],
	["이용",4,"2222101122",{"신뢰":-1,"경계":-1}]
]
const HINTS := [
	["빵 나누기","순찰 관찰","밀고"],["입구 조사","물때 파악","도면 구입"],
	["열쇠 복제","매질 저지","열쇠 매입"],["동행 제안","수레 관찰","쪽지 밀고"],
	["숟가락","수프 나눔","흔적 지우기"],["벽돌 조사","인부 구출","치료"],
	["수색 회피","밀고","대신 벌받기"],["공구함","밧줄","수레 매수"],
	["종 울리기","흔적 지우기","부상자 지원"],["탈출","남아 엄호","먼저 탈출"]
]
const NAMES := ["흑색","청색","금색","적색","자색"]
const COLORS := ["182635","36bdf5","f5b740","e53837","bb67f4"]
const GIFTS := ["같은 색의 카드를 두 번 쓰면 잉크가 물든다.","물때를 읽어 배수관 조사를 돕는다.","동료와 신뢰가 깊어진다.","위험한 행동의 주사위 목표가 1 낮아진다.","위조한 인장으로 통행로가 열린다."]
const TALES := ["","푸른 잉크가 번지자 지도에 물이 빠질 시각이 떠올랐다.","옆자리에서 따뜻한 빵이 건너왔다. 신뢰가 올랐다.","붉은 얼룩을 본 간수가 한 발 물러났다.","보랏빛으로 그린 문장이 간수장의 인장과 꼭 닮았다."]
const OPENING_HINTS := [
	"빵 나누기","물소리 묻기","빵 건네기","도둑 용서","시선 가리기","통성명",
	"동선 읽기","녹 자국 조사","발소리 세기","탈옥 제안","지도 교환","순찰 관찰",
	"열쇠 요구","계획 밀고","잠든 척","밧줄 강탈","수레 예약","경비 유인"
]
const OPENING := [
	"빵을 반으로 갈랐다. 벽 너머로 웃음이 새었다.","낯선 이를 달래 물소리의 정체를 물었다.","마지막 한 입까지 내어 주자 작은 귀띔이 돌아왔다.",
	"빵을 훔친 이를 용서하고 그의 이야기를 들었다.","간수의 시선을 가려 주며 옆방에 빵을 건넸다.","먼저 이름을 밝혔다. 그가 벽을 두 번 두드렸다.",
	"죄수의 시선을 따라 간수의 동선을 읽었다.","소매의 녹 자국을 보고 물길을 짐작했다.","먼저 말할 때까지 기다리며 발소리를 세었다.",
	"벽에 귀를 대고 먼저 탈옥을 제안했다.","빵과 지도를 맞바꾸고 인장을 챙겼다.","숨을 죽이고 순찰이 비는 시간을 익혔다.",
	"죄수에게 열쇠를 내놓으라며 간수를 불렀다.","옆방의 계획을 팔아 인장을 손에 넣었다.","잠든 척하며 순찰이 끝나는 시간을 들었다.",
	"옆방의 죄수를 밀고하고 밧줄을 빼앗았다.","야경꾼에게 돈을 찔러 주고 수레를 예약했다.","죄수의 속삭임을 미끼로 경비를 따돌렸다."
]

static func deal(s: Dictionary) -> void:
	s.ink = 3
	s.hand = []
	s.assigned = {}
	s.reversed = false
	s.peek = false
	s.rolls = {}
	s.auto_keys = []
	var pool := range(CARDS.size())
	pool.shuffle()
	# Always offer cooperation, caution and a chance to take a risk.
	for card in [0,9,11]:
		s.hand.append(card)
		pool.erase(card)
	while s.hand.size()<4+s.party.size():
		s.hand.append(pool.pop_back())
	s.hand.shuffle()

static func card(s: Dictionary, who: int, h: int) -> int:
	var pos: int = s.assigned.get(who*2+h,-1)
	return s.hand[pos] if pos>=0 else -1

static func response(s: Dictionary, id: int, h: int) -> int:
	return int(CARDS[id][2][(s.day-1)*2+h])

static func assign(s: Dictionary, who: int, h: int, pos: int) -> void:
	var key := who*2+h
	if s.phase!="edit" or s.has("proof") or pos<0 or pos>=s.hand.size() or who not in s.party:
		return
	if pos in s.assigned.values():
		return
	s.assigned[key]=pos
	s.orders[key]=response(s,s.hand[pos],h)

static func fill(s: Dictionary) -> void:
	var free := range(s.hand.size())
	for pos in s.assigned.values():
		free.erase(pos)
	free.shuffle()
	for who in s.party:
		for h in 2:
			var key: int = who*2+h
			if not s.orders.has(key):
				assign(s,who,h,free.pop_back())
				s.auto_keys.append(key)
	if s.day==5 and not s.get("picked_route",false):
		s.route = randi_range(0,2)
		s.picked_route = true
		s.auto_keys.append(-1)

static func edit(s: Dictionary, kind: String, pos: int) -> bool:
	var cost: int = {"draw":1,"peek":1,"copy":2,"swap":2}.get(kind,0)
	if s.phase!="edit" or s.has("proof") or cost==0 or s.ink<cost:
		return false
	match kind:
		"draw","copy":
			if pos<0 or pos>=s.hand.size() or pos in s.assigned.values():
				return false
			if kind=="draw":
				var pool := range(CARDS.size())
				for held in s.hand:
					pool.erase(held)
				s.hand[pos]=pool.pick_random()
			elif s.hand.size()<8:
				s.hand.append(s.hand[pos])
			else:
				return false
		"peek":
			if s.day==5 or s.peek:
				return false
			s.peek=true
		"swap":
			if s.reversed:
				return false
			s.reversed=true
	s.ink-=cost
	return true

static func tint(s: Dictionary, id: int) -> String:
	var color: int = CARDS[id][1]
	s.strokes[color]+=1
	var strongest: int = s.strokes.max()
	if strongest<2 or s.strokes[s.color]==strongest:
		return ""
	s.color=s.strokes.find(strongest)
	if s.color in s.seen:
		return ""
	s.seen.append(s.color)
	match s.color:
		1: s.facts["물때"]=1
		2: s.facts["신뢰"]=s.facts.get("신뢰",0)+1
		4: s.facts["인장"]=1
	return "\n"+TALES[s.color]
