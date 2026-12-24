extends RefCounted

const Quill = preload("res://scripts/quill.gd")
const Fate = preload("res://scripts/fates.gd")
const CARDS := ["돌파", "잠행", "연대", "배신", "매수", "수호"]
const ALIGNMENT := [0,0,1,-1,-1,1]
const CLUES := {
	"귀띔":"오늘 저녁 조사 목표 -1", "교대":"간수 교대 시각", "수로":"배수관 입구", "물때":"물이 빠지는 시각",
	"인장":"간수 인장", "수레":"세탁 수레 위치", "열쇠":"감옥 열쇠", "숟가락":"숟가락", "밧줄":"밧줄"
}
const NEEDS := [["수로","물때","숟가락","밧줄"],["열쇠","교대","인장"],["수레","밧줄","인장"]]
const SPOON_CLUE := ["열쇠","수로","교대","수레"]
const DAYS := ["벽 너머의 목소리","간수의 비밀","사라진 숟가락","폭우가 오기 전에","마지막 종"]
const DAWN := ["검은 밀랍으로 봉한 사형장이 문틈으로 들어왔다. 집행까지 닷새.",
	"낡은 열쇠 꾸러미가 간수의 허리에서 흔들린다.",
	"식당 바닥에 희미한 화살표가 새겨져 있다.",
	"빗물이 발목까지 차올랐다. 수색대가 내려온다.",
	"교수대에 밧줄이 걸렸다. 탈출할 길을 정하고 각자의 몫을 맡겨야 한다."]
const NIGHT := ["물소리가 멎자 벽 너머에서 두 번, 답이 돌아왔다.",
	"불이 꺼졌다. 누군가 바닥에 손가락으로 내일의 약속을 쓴다.",
	"빈 식기를 세는 소리가 가까워진다. 모두 숨을 죽였다.",
	"먼동이 트기 전, 마지막으로 탈출 계획을 맞춰 본다.",
	"종이 세 번 울린다. 간수들이 감방으로 뛰어든다."]
const ROLES := ["빗장을 살피는 검사","뿌리의 길을 읽는 드루이드","발소리를 외운 시인","선원들을 찾는 선장"]
const VOICES := [
	["“나도 검을 놓은 건 그날이 처음이었어.”","검사는 사형장 벽의 칼자국을 세었다. 하나는 스승이 남긴 것이었다."],
	["“이 씨앗을 햇빛에 한 번만 내놓을 수 있다면.”","드루이드의 손바닥에서 싹이 났다. 쇠창살 사이로 첫 잎이 펼쳐졌다."],
	["“내 노래의 끝을 아는 사람을 찾고 있어.”","음유시인은 집행관의 휘파람에서 잃어버린 후렴을 들었다."],
	["“내 선원들은 아직 부두에서 날 기다릴 거야.”","선장은 감옥 밖의 뱃고동을 알아들었다. 세 번. 아직 기다린다는 뜻이었다."]
]
const SPECIAL := ["숟가락을 갈아 자물쇠를 풀었다.","숟가락으로 뿌리 밑의 흙을 걷어냈다.","숟가락으로 교대 신호를 흉내 냈다.","숟가락으로 화물 상자의 못을 뽑았다."]
const ROUTES := ["배수관","정문","세탁 수레"]
const TITLES := ["마지막 점호","홀로 맞은 새벽","닫힌 문 너머","두 사람의 발자국","약속을 지킨 밤","남겨진 이름","빈 감방","빼앗은 자유"]
const EPILOGUE := ["아침 종이 울렸다. 형이 집행되고, 간수는 명부의 마지막 줄을 그었다.",
	"강둑에는 발자국이 한 줄뿐이었다. 뒤를 돌아보아도 따라오는 불빛은 없었다.",
	"동료의 주머니에는 검은 밀랍 조각이 남았다. 살아서 이름을 전해 달라는 약속이었다.",
	"성벽 너머에서 두 사람은 처음으로 서로의 진짜 이름을 물었다.",
	"셋은 물에 젖은 빵을 나눴다. 누구도 마지막 조각을 먼저 집지 않았다.",
	"바람이 두 사람의 등을 밀었다. 감옥에 남은 한 사람의 이름을 둘은 오래 불렀다.",
	"두 동료가 문 너머로 사라졌다. 뒤이어 아침 종이 울렸다.",
	"바깥에 선 사람은 하나였다. 문을 두드리는 소리는 한참 동안 그치지 않았다."]
# Each action defines a card, story, immediate changes, and optional 2d6 target.
const EVENTS := [
	["의문의 죄수",2,[
		[2,"빵을 나눴다. 물소리 이야기에 둘 다 웃었다.",{"신뢰":1,"귀띔":1}],
		[1,"말없이 간수의 순찰을 세었다.",{"교대":1}],
		[3,"속삭임을 고자질하고 간수의 표식을 받았다.",{"신뢰":-1,"인장":1}]]],
	["지하의 소리",7,[
		[0,"물길을 따라 헐거운 배수관을 찾았다.",{"수로":1},7],
		[1,"물이 잦아드는 시각을 외웠다.",{"물때":1}],
		[4,"담배를 건네고 수로 도면을 샀다.",{"수로":1,"경계":2}]]],
	["열쇠 꾸러미",1,[
		[0,"밀랍에 열쇠 자국을 떴다.",{"열쇠":1},8],
		[5,"매질을 막아 옆방 죄수의 마음을 얻었다.",{"신뢰":1,"경계":1}],
		[4,"간수에게 빚을 지고 열쇠를 받았다.",{"열쇠":1,"경계":2}]]],
	["세탁실의 쪽지",15,[
		[2,"같이 나가자는 쪽지를 보냈다.",{"신뢰":1,"수레":1}],
		[1,"세탁물이 나가는 시각을 적었다.",{"수레":1,"교대":1}],
		[3,"쪽지를 넘기고 내 이름만 명부에서 지웠다.",{"인장":1,"신뢰":-1,"경계":-1}]]],
	["배식 시간",14,[
		[0,"식판 밑으로 숟가락을 빼돌렸다.",{"숟가락":1,"경계":1}],
		[2,"배고픈 소년에게 수프를 건넸다.",{"신뢰":1,"체력":1}],
		[1,"빈 그릇을 돌려주며 보초를 안심시켰다.",{"경계":-1}]]],
	["벽 속의 녹",3,[
		[0,"벽돌을 떼어 하수도 입구를 열었다.",{"수로":1},8],
		[5,"갇힌 인부를 꺼냈다. 그가 짐칸을 비워 줬다.",{"수레":1,"신뢰":1,"체력":-1}],
		[1,"복도의 어둠 속에서 상처를 감쌌다.",{"체력":2}]]],
	["불시 수색",9,[
		[1,"흔적을 지우고 수색대를 흘려보냈다.",{"경계":-2}],
		[3,"다른 감방을 지목하고 통행증을 챙겼다.",{"인장":1,"신뢰":-2}],
		[5,"대신 벌을 받고 동료의 도구를 지켰다.",{"신뢰":1,"체력":-1,"경계":-1}]]],
	["폭우 속 작업장",10,[
		[0,"공구함을 열어 예비 열쇠를 얻었다.",{"열쇠":1},7],
		[2,"침대보를 함께 꼬아 밧줄을 만들었다.",{"밧줄":1,"신뢰":1}],
		[4,"감독을 매수해 수레 밑을 비웠다.",{"수레":1,"경계":1}]]],
	["마지막 교대",0,[
		[0,"종을 일찍 울려 추격을 늦췄다.",{"경계":-3},7],
		[1,"한 사람 분의 발자국을 지웠다.",{"경계":-1}],
		[5,"부상자의 짐을 나눠 들었다.",{"신뢰":1,"지원":1}]]],
	["문턱",11,[
		[0,"열린 길을 따라 뛰었다.",{}],
		[2,"뒤에 남아 문을 붙잡았다.",{"엄호":1}],
		[3,"동료를 밀치고 먼저 달렸다.",{"신뢰":-2,"경계":1}]]]
]

static func start(hero: int, careful: bool) -> Dictionary:
	var others := [0,1,2,3]
	others.erase(hero)
	others.shuffle()
	return {"prison":true,"hero":hero,"party":[hero],"others":others,"careful":careful,
		"day":1,"phase":"edit","hp":6,"health":[6,6,6,6],"facts":{},"history":[],
		"route":0,"remaining":180.0,"orders":{},"dice":[],"moral":0,"ink":0}

static func manuscript(hero: int) -> Dictionary:
	var s := start(hero,false)
	s.merge({"color":0,"seen":[],"strokes":[0,0,0,0,0]})
	Quill.deal(s)
	s.phase = "book"
	return s

static func event(s: Dictionary, hour: int) -> Array:
	return EVENTS[(s.day-1)*2+hour]

static func order(s: Dictionary, actor: int, hour: int) -> int:
	return s.orders.get(actor*2+hour,-1)

static func value(s: Dictionary, key: String) -> int:
	return s.facts.get(key,0)

static func target(s: Dictionary, action: Array, actor: int) -> int:
	if action.size()<4:
		return 0
	var bonus := int(s.color==3) if s.has("color") else int(not s.careful)
	bonus += int(s.day == 1 and value(s,"귀띔")>0)
	if s.day == 2 and value(s,"교대")>0:
		bonus += 1
	if s.day == 3 and value(s,"물때")>0:
		bonus += 1
	if actor == 0 and s.day == 4:
		bonus += 1
	return maxi(3,action[3]-bonus)

static func effect_text(effects: Dictionary) -> String:
	var parts := []
	for key in effects:
		if CLUES.has(key):
			parts.append(CLUES[key])
		elif key=="지원":
			parts.append("부상자 이동 지원")
		elif key=="엄호":
			parts.append("동료 경계 -2")
		else:
			parts.append("%s %+d" % [key,effects[key]])
	return "  ·  ".join(parts)

static func missing(s: Dictionary, route: int) -> Array:
	var need: Array = NEEDS[route]
	var result := []
	if value(s,need[0])==0:
		result.append(CLUES[need[0]])
	var options := []
	for key in need.slice(1):
		if value(s,key)>0:
			return result
		options.append(CLUES[key])
	result.append(" / ".join(options)+" 중 하나")
	return result

static func route_ready(s: Dictionary, route: int) -> bool:
	return missing(s,route).is_empty()

static func action_effects(s: Dictionary, actor: int, hour: int, index: int) -> Dictionary:
	var effects: Dictionary = event(s,hour)[2][index][2].duplicate()
	if s.day==3 and hour==0 and index==0:
		effects[SPOON_CLUE[actor]] = 1
	if s.has("hand"):
		var id := Quill.card(s,actor,hour)
		if id>=0:
			var extra: Dictionary = Quill.CARDS[id][3]
			for key in extra:
				effects[key]=effects.get(key,0)+extra[key]
	return effects

static func description(s: Dictionary, actor: int, h: int, index: int) -> String:
	if s.has("hand") and s.day==1 and h==0:
		return Quill.OPENING[Quill.card(s,actor,h)]
	if s.day==3 and h==0 and index==0:
		return SPECIAL[actor]
	return event(s,h)[2][index][1]

static func apply_action(s: Dictionary, actor: int, hour: int, preview: bool) -> String:
	var index := order(s,actor,hour)
	if index < 0:
		return ""
	var action: Array = event(s,hour)[2][index]
	var goal := target(s,action,actor)
	var id := Quill.card(s,actor,hour) if s.has("hand") else -1
	var title: String = Quill.CARDS[id][0] if id>=0 else CARDS[action[0]]
	var line := "%s · %s  " % [Fate.NAMES[actor],title]
	var effects := action_effects(s,actor,hour,index)
	var story := description(s,actor,hour,index)
	if s.day==1 and hour==0 and index==0:
		story += " "+VOICES[s.others[0]][0]
	if s.day==2 and hour==1 and index==0 and value(s,"귀띔")>0:
		story = "어제 웃던 목소리다. 쪽지에 수레가 오는 시간을 적어 돌려줬다."
	if s.day==4 and hour==1 and index==1 and value(s,"숟가락")>0:
		story = "숟가락 자루에 침대보를 감아 갈고리 밧줄을 만들었다."
	if s.day == 3 and hour == 0 and index == 0:
		story = SPECIAL[actor]
	if goal > 0:
		if preview:
			return line+"합계 %d 이상  ·  실패 체력 -2" % goal
		var pair := [randi_range(1,6),randi_range(1,6)]
		if s.has("hand"):
			var key := actor*2+hour
			pair = s.rolls.get(key,pair)
			s.rolls[key]=pair
		s.dice.append(pair)
		line += "%d+%d / 목표 %d  " % [pair[0],pair[1],goal]
		if pair[0]+pair[1]<goal:
			story = "발소리에 놀라 돌아서다 손을 다쳤다."
			effects = {"체력":-2}
	if id>=0:
		s.moral += [0,0,1,-1,-1][Quill.CARDS[id][1]]
	else:
		s.moral += ALIGNMENT[action[0]]
	for key in effects:
		if key == "체력":
			s.health[actor] = clampi(s.health[actor]+effects[key],0,6)
		else:
			s.facts[key] = 1 if CLUES.has(key) else value(s,key)+effects[key]
	s.facts["경계"] = maxi(0,value(s,"경계"))
	var change := Quill.tint(s,id) if id>=0 else ""
	return line+story+"  "+effect_text(effects)+change

static func forecast(s: Dictionary, hour: int) -> Dictionary:
	var copy := s.duplicate(true)
	var first := int(s.get("reversed",false))
	if hour != first:
		for member in s.party:
			apply_action(copy,member,first,true)
	return copy

static func finish(s: Dictionary) -> String:
	var escaped := []
	var left := []
	var open := route_ready(s,s.route)
	var danger := value(s,"경계") - 2*value(s,"엄호")
	var support := value(s,"지원")+value(s,"엄호")
	for actor in s.party:
		var intent := order(s,actor,1)
		var limit := 3 + int(s.careful) + int(s.moral>=4) + int(intent==2)*2
		var fit: bool = s.health[actor]>0 or support>0
		if open and intent!=1 and fit and danger<=limit:
			escaped.append(actor)
		else:
			left.append(actor)
	var causes := []
	for who in left:
		var why := "탈출로 미완성"
		if order(s,who,1)==1:
			why = "동료를 위해 남았다"
		elif open:
			why = "부상으로 뒤처졌다" if s.health[who]==0 and support==0 else "경계망에 걸렸다"
		causes.append(Fate.NAMES[who]+" · "+why)
	var n := escaped.size()
	var id := 1
	if n == 1:
		id = 3 if not escaped.has(s.hero) else (8 if s.party.size()>1 else 2)
	elif n == 2:
		id = 4 if left.is_empty() else (6 if escaped.has(s.hero) else 7)
	elif n == 3:
		id = 5
	s.number = id
	s.escaped = escaped
	s.phase = "end"
	var reason := "길을 열었다." if open else "준비가 모자라 길이 막혔다."
	var note := "%s · %s  최종 경계 %d\n탈출  %s\n남은 사람  %s" % [ROUTES[s.route],reason,maxi(0,danger),names(escaped),names(left)]
	if causes:
		note += "\n"+"\n".join(causes)
	for survivor in escaped:
		note += "\n"+["검사는 해안을 향해 칼집을 고쳐 맸다.","드루이드는 첫 흙에 씨앗을 묻었다.","음유시인은 살아남은 이들의 이름으로 후렴을 지었다.","거인 선장은 부두에 세 번 신호를 보냈다."][survivor]
	if not escaped.has(s.hero) and n>0:
		note += "\n새벽, 주인공의 형이 집행됐다. 일지는 %s에게 넘어갔다." % Fate.NAMES[escaped[0]]
	if s.moral >= 4:
		note += "\n빵을 얻어먹던 소년이 그들의 이름을 벽에 새겼다."
	elif s.moral <= -2:
		note += "\n밀고를 기억한 인부가 헌병에게 행선지를 귀띔했다."
	s.ending = "제%02d화  %s\n%s\n%s" % [id,TITLES[id-1],note,EPILOGUE[id-1]]
	return s.ending

static func names(ids: Array) -> String:
	var list := []
	for i in ids:
		list.append(Fate.NAMES[i])
	return " · ".join(list) if list else "없음"

static func resolve(s: Dictionary, auto_fill: bool) -> Dictionary:
	if s.phase!="edit":
		return s
	var result := s.duplicate(true)
	var lines := ["제%d일  %s\n%s" % [s.day,DAYS[s.day-1],DAWN[s.day-1]]]
	result.dice = []
	if s.day==4:
		for who in s.party:
			lines.append(VOICES[who][1])
	if s.day==5 and auto_fill and not s.get("picked_route",false):
		result.route = randi_range(0,2)
		lines.append("시간 초과 · 탈출로 무작위 선택")
	if -1 in s.get("auto_keys",[]):
		lines.append("시간 초과 · 탈출로 무작위 선택")
	for time in 2:
		var hour: int = 1-time if s.get("reversed",false) else time
		lines.append(["오후","저녁"][time]+" · "+event(s,hour)[0])
		for actor in s.party:
			if actor*2+hour in s.get("auto_keys",[]):
				lines.append("시간 초과 · 무작위 선택")
			if order(result,actor,hour)<0:
				if not auto_fill:
					return s
				result.orders[actor*2+hour] = randi_range(0,2)
				lines.append("시간 초과 · 무작위 선택")
			lines.append(apply_action(result,actor,hour,false))
	result.hp = result.health[s.hero]
	lines.append(NIGHT[s.day-1])
	result.phase = "report"
	if s.day in [2,3]:
		var needed := 2 if s.day==2 else 4
		var candidate: int = s.others[s.day-2]
		if value(result,"신뢰")>=needed:
			result.party.append(candidate)
			lines.append(VOICES[candidate][0])
			lines.append("%s 합류 · 내일부터 함께 행동한다." % Fate.NAMES[candidate])
		else:
			lines.append("%s · 고개를 돌렸다. 신뢰 %d 필요." % [Fate.NAMES[candidate],needed])
	if result.has("color"):
		lines.append(Quill.NAMES[result.color]+" 잉크 · "+Quill.GIFTS[result.color])
	if s.day==5:
		lines.append(finish(result))
		if result.has("color") and result.color>0:
			var ending: String = ["","물때를 새긴 지도가 다음 죄수에게 전해졌다.","옆방의 소년은 평생 그 이름을 기억했다.","붉은 수배지가 항구를 뒤덮었다.","간수장의 가짜 인장이 진품으로 기록됐다."][result.color]
			result.ending += "\n"+ending
			lines.append(ending)
	result.history.append("\n".join(lines))
	return result

static func draft(s: Dictionary, timeout: bool) -> void:
	if s.phase!="edit" or s.has("proof"):
		return
	if timeout:
		Quill.fill(s)
	if s.day==5 and not s.get("picked_route",false):
		return
	var result := resolve(s,false)
	if result.phase=="edit":
		return
	s.rolls = result.rolls.duplicate(true)
	s.proof = result

static func revise(s: Dictionary, key: int) -> void:
	if not s.has("proof"):
		return
	if key==-1 and s.ink==3:
		s.erase("proof")
		s.ink=0
		s.remaining=maxf(s.remaining,30.0)
		s.orders.clear()
		s.assigned.clear()
		s.auto_keys.clear()
		s.erase("picked_route")
	elif s.ink>=1 and s.rolls.has(key):
		s.ink-=1
		s.rolls.erase(key)
		s.erase("proof")
		draft(s,false)

static func next_day(s: Dictionary) -> void:
	if s.phase=="report":
		s.day += 1
		s.phase = "edit"
		s.orders = {}
		s.remaining = 180.0
		s.dice = []
		if s.has("hand"):
			Quill.deal(s)
			s.phase="book"

static func valid(s: Dictionary) -> bool:
	if not s.has_all(["day","phase","hero","party","orders","health","hp","route","remaining","history","facts","dice","careful","others","moral"]):
		return false
	if s.day not in [1,2,3,4,5] or s.phase not in ["book","edit","report"] or s.route not in [0,1,2]:
		return false
	if s.has("hand"):
		if not s.has_all(["assigned","rolls","auto_keys","reversed","peek","ink","strokes","color","seen"]):
			return false
		if not s.hand is Array or s.hand.size()<5 or s.hand.size()>8 or s.color not in range(5):
			return false
		for id in s.hand:
			if id not in range(Quill.CARDS.size()):
				return false
		if s.orders.size()!=s.assigned.size():
			return false
		for key in s.assigned:
			var pos: int = s.assigned[key]
			if pos<0 or pos>=s.hand.size() or not s.orders.has(key):
				return false
	elif s.phase=="book":
		return false
	if not s.party is Array or s.hero not in s.party or s.health.size()!=4 or s.others.size()!=3:
		return false
	for member in s.party:
		if member not in [0,1,2,3]:
			return false
	for choice in s.orders.values():
		if choice not in [0,1,2]:
			return false
	return s.phase in ["book","edit"] or (s.day<5 and not s.history.is_empty())
