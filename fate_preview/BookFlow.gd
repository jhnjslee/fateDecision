extends "res://scripts/day_flow.gd"

const PRICE := [1,2,1,1,3]
const ESCAPE_ART := 32
const GATE_ART := 33
const CHECKPOINT_ART := 34
const MARKET_ART := 35
const EMPTY_ART := 36
const PATCHED_BOAT_ART := 37
const BOAT_TITLE := "응급 수리한 소형선"
const BOAT_STATUS := "소형선 보유 · 선체 손상 · 자유항구에서 추가 수리 필요"
const ART := {
	"roll":0,"dropped_key":1,"sleepy_guard":2,"prepare":3,"hidden_key":1,
	"prisoner":4,"echo":5,"tunnel":5,"drain":5,"current":6,"guide":7,"channel":7,
	"reinforce":8,"wheel":9,"diversion":9,"checkpoint":CHECKPOINT_ART,"unlock":3,"armory":10,
	"patrol":8,"gate":GATE_ART,"bypass":11,"dawn":MARKET_ART,"fisher":12,"rope":13,"net":13,
	"search":8,"loading":14,"manifest":21,"stowaway":14,"wharf":14,"signal":15,
	"departure":26,"passage":15,"sail":31,"empty":EMPTY_ART
}
# Target, prerequisite, combined event, art, missed opportunity, setup, reward.
const EXTRA := {
	"bars":["느슨한 창살","녹슨 쇠톱","잘린 쇠창살",16,17,"맨손으론 창살이 꿈쩍도 않는다.","침대 밑에서 쇠톱을 찾았다.","창살을 잘랐다. 소리에 경비가 깨어났다."],
	"help":["죄수의 부탁","배식 시간","탈옥의 약속",4,19,"굶주린 죄수가 등을 돌린다.","빵 한 조각을 남겼다.","빵을 나눈 죄수가 쪽문을 열어 준다."],
	"riot":["감옥 폭동","교대의 종","열린 감방",18,8,"경비가 폭동을 진압했다.","교대 종에 경비가 흩어진다.","소란 속에 빠져나왔다. 경계가 높아졌다."],
	"deal":["간수의 거래","밀서 발견","비밀 거래",20,21,"문을 열어 달라고 했지만 간수가 거절했다.","간수가 돈을 빼돌린 증거가 담긴 밀서를 찾았다.","내가 횡령을 눈감아 주는 대신 간수가 새벽에 문을 열어 주기로 했다."],
	"store":["잠긴 보급창","창고지기","여행자의 외투",22,4,"창고 문이 잠겨 있다.","옛 죄수가 샛길을 알려 준다.","외투로 얼굴을 가렸다. 검문을 피했다."],
	"square":["선원 모집","광장 게시판","선원의 증표",28,23,"모집 시간을 놓쳤다.","게시판에서 모집 시각을 봤다.","선원의 증표를 챙겼다."],
	"alley":["뒷골목 접선","암호 쪽지","밀수꾼의 소개",24,21,"사내가 어둠 속으로 사라졌다.","항구의 암호를 읽었다.","밀수꾼에게 보낼 신호를 배웠다."],
	"direct":["성문 봉쇄","군중의 행렬","성문 직행",CHECKPOINT_ART,23,"성문에서 짐 검사를 받았다.","장터에 인파가 몰린다.","군중에 섞여 일찍 항구에 닿았다."],
	"boat":["버려진 배","수리 도구","작은 돛단배",26,27,"물이 새는 배를 포기했다.","선착장에서 망치를 주웠다.","판자를 덧대 선체에 난 구멍을 막았다."],
	"crew":["선장의 면접","돛줄 손질","승선 계약",28,29,"선장이 다른 선원을 뽑았다.","돛줄을 손질해 솜씨를 보였다.","선원 승선 · 한 달간의 의무"],
	"pirate":["해적의 제안","부두의 보증인","검은 깃발",30,7,"해적들이 나를 의심한다.","부두에서 만난 이가 내 신원을 보증했다.","해적선 · 왕국의 추적"]
}

func begin(first_run: bool) -> void:
	start()
	state.owns_boat = false
	state.hull_damaged = false
	state.random_hand = not first_run
	state.seed_route = "key" if first_run else ["key","secret","bars","help","riot","deal"].pick_random()
	state.rolls = [0.0,randi_range(0,9999)/10000.0,randi_range(0,9999)/10000.0]
	prepare()

func prepare() -> void:
	var pool := [state.route]
	if state.day == 1:
		pool = [state.seed_route]
	elif state.route == "castle":
		pool.append_array(["square","direct"])
		if state.bread or state.get("helper",false):
			pool.append_array(["store","alley"])
	elif state.route == "port":
		pool.append("boat")
		if state.get("recruit",false) or state.get("early",false):
			pool.append("crew")
		if state.friend:
			pool.append("pirate")
	var route: String = pool[mini(pool.size()-1,floori(state.rolls[state.day-1]*pool.size()))]
	state.route = route
	if route in EXTRA:
		state.slots[1] = route+"_a"
		state.slots[2] = route+"_b"
	elif route == "secret":
		state.slots = ["roll","prisoner","echo","prepare"]
	if state.day == 2 and state.get("exit","") != "":
		state.slots[0] = "escape"
		state.key = false
	state.used = []
	state.protected_slot = ""
	state.cards = [0,1,2,3,4]
	if state.day > 1 or state.get("random_hand",false):
		state.cards.shuffle()

func event(id: String) -> Array:
	if id == "escape":
		return ["새벽 탈출","간수가 약속대로 문을 열어 줘 감옥을 빠져나왔다." if state.get("debt",false) else state.exit,ESCAPE_ART]
	if id in EVENTS:
		return EVENTS[id]+[ART[id]]
	var data: Array = EXTRA[state.route]
	var k := ["a","b","c"].find(id.right(1))
	return [data[k],data[5+k],data[4 if k==1 else 3]]

func valid(card: int, i: int) -> bool:
	if card < 0 or card in state.used or state.ink < PRICE[card]:
		return false
	var id: String = state.slots[i]
	match card:
		0,1:
			var pair: Array = PAIRS.get(state.route,[state.route+"_a",state.route+"_b"])
			return i in targets() and pair[0] in state.slots and pair[1] in state.slots
		2: return id in ["current","dropped_key"] and resolve(state.slots).hp < state.hp
		3: return i == 3
		4: return i in targets() and id != "empty" and not id.ends_with("_c") and not id in ["tunnel","channel","hidden_key","diversion","bypass","passage","net","stowaway"]
	return false

func edited(card: int, i: int) -> Dictionary:
	if not valid(card,i):
		return {}
	var copy := state.duplicate(true)
	var a: int = targets()[0]
	match card:
		0:
			copy.slots[a] = state.slots[a+1]
			copy.slots[a+1] = state.slots[a]
		1:
			copy.slots[a] = state.route+"_c" if state.route in EXTRA else PAIRS[state.route][2]
			copy.slots[a+1] = "empty"
		2: copy.protected_slot = state.slots[i]
		4: copy.slots[i] = "empty"
	copy.used.append(card)
	copy.ink -= PRICE[card]
	return copy

func resolve(slots: Array) -> Dictionary:
	var base := slots.duplicate()
	var route: String = state.route
	var extra := route in EXTRA
	var success: bool = extra and (slots[1] == route+"_c" or (slots[1] == route+"_b" and slots[2] == route+"_a"))
	for i in 4:
		if not slots[i] in EVENTS:
			base[i] = "empty"
	# Resolve ordinary events first, including fallback boats for missed meetings.
	var result := super.resolve(base)
	if slots[0] == "escape":
		result.lines[0] = event("escape")[1]
		result.key = false
	for i in result.lines.size():
		if slots[i] == "empty":
			result.lines[i] = "잉크가 마른 빈 시간이다."
		if slots[i] == state.protected_slot and result.hp < state.hp:
			result.hp = state.hp
			result.lines[i] = "운명의 보호로 상처를 피했다."
	if extra:
		var data: Array = EXTRA[route]
		for i in [1,2]:
			if slots[i] != "empty":
				result.lines[i] = data[6] if slots[i].ends_with("_b") else data[7 if success else 5]
		if success:
			match state.day:
				1:
					result.exit = data[7]
					result.helper = route == "help"
					result.alert = route in ["bars","riot"]
					result.debt = route == "deal"
					result.lines[3] = "동이 트기 전 성 안으로 달아난다."
				2:
					result.coat = route == "store"
					result.recruit = route == "square"
					result.ally = route == "alley"
					result.early = route == "direct"
				3:
					result.failure = ""
					result.ship = data[7]
					result.rescue = false
					result.lines[3] = "새벽 바람을 타고 출항했다."
					if route == "boat":
						mark_boat(result)
					if result.weapon == "":
						result.weapon = "낡은 단검"
	if state.route == "escort" and "wheel" not in slots and not "diversion" in slots:
		result.failure = "마차가 멈추지 않아 처형장에 도착했다."
		result.lines = result.lines.slice(0,2)
		result.lines[1] = result.failure
	if state.route == "escort" and not result.failure and "reinforce" not in slots and "wheel" in slots:
		result.lines[slots.find("wheel")] = "호송 마차가 멈춘 틈에 달아났다."
	if state.day == 2 and state.get("alert",false) and not result.get("coat",false):
		result.hp -= 2
		result.lines[-1] += " 추격에 체력 -2."
	resolve_cost(result,slots)
	return result

func mark_boat(result: Dictionary) -> void:
	result.ship = BOAT_TITLE
	result.owns_boat = true
	result.hull_damaged = true
	result.lines[3] = "응급 수리를 마치고 새벽바람을 타고 왕국 항구를 빠져나왔다."

func resolve_cost(result: Dictionary, slots: Array) -> void:
	result.tradeoff = ""
	if result.failure:
		return
	if state.day == 3 and state.get("doctor",false) and 0 in state.used and 1 not in state.used:
		var healed := mini(4,20-int(result.hp))
		result.hp += healed
		result.tradeoff = "어제 구한 의사가 부두에서 상처를 치료했다. 생명력 +%d" % healed if healed else "어제 구한 의사가 기다렸지만 치료할 상처가 없다."
	if 1 not in state.used:
		return
	match state.day:
		1:
			if "deal_c" not in slots:
				return
			result.lines[slots.find("deal_c")] = "횡령을 눈감아 주면 간수가 새벽에 문을 열어 준다. 뱃사공의 암호도 엿들었다."
			result.hp -= 2
			result.signal_code = true
			result.tradeoff = "암호를 엿듣다 간수에게 맞았다. 생명력 −2. 내일 뱃사공에게 신호를 보낼 때 필요한 주사위 합이 1 낮아진다."
			if result.hp <= 0:
				result.failure = "암호를 알아냈지만 부상으로 쓰러졌다."
				result.lines[-1] = result.failure
		2:
			result.doctor = true
			result.lines[-1] += " 부두에서 쫓기던 의사를 숨겨 줬다."
			result.tradeoff = "신호 성공 기준 1 증가 · 내일 시간 왜곡으로 출항하면 의사가 생명력을 최대 4 회복해 준다."
		3:
			result.tradeoff = "밀항로 해도를 받는 조건으로 출항 명부에서 내 이름을 지웠다."
			result.unregistered = true
			result.chart = true

func threshold() -> int:
	return super.threshold() - int(state.get("signal_code",false)) + int(state.get("doctor",false))

func restore_chapter() -> void:
	if state.has("letter_owner"):
		state.chart = true
		state.unregistered = true
		state.tradeoff = "밀항로 해도를 받는 조건으로 출항 명부에서 내 이름을 지웠다."
		if state.history.size() >= 5:
			state.history[4] = "3일  "+day_summary()+" "+state.tradeoff
	super.restore_chapter()
	if state.route == "boat" and state.ship == "소형선 · 수리가 더 필요하다":
		var old_title: String = state.ship
		mark_boat(state)
		var repair_index: int = state.slots.find("boat_c") if "boat_c" in state.slots else state.slots.find("boat_a")
		if repair_index >= 0:
			state.lines[repair_index] = EXTRA.boat[7]
		if state.has("ending"):
			state.ending = state.ending.replace(old_title,BOAT_TITLE)
	state.merge({"owns_boat":false,"hull_damaged":false})
	# Undo the old blanket penalty only on the first day's open report.
	if state.day == 1 and state.phase == "report" and state.get("signal_code",false) and "deal_c" not in state.slots:
		state.hp = mini(20,state.hp+2)
		state.erase("signal_code")
		state.tradeoff = ""
	if state.phase != "edit":
		var index: int = (state.day-1)*2
		if index < state.history.size():
			var extra: String = state.get("tradeoff","")
			state.history[index] = ("%d일  "%state.day)+day_summary()+(" "+extra if extra else "")

func commit_day() -> void:
	if state.phase != "edit":
		return
	super.commit_day()
	if state.tradeoff:
		state.history[-1] += " "+state.tradeoff

func finish() -> void:
	if state.phase != "final":
		return
	super.finish()
	if state.get("hull_damaged",false):
		records[-1] += "\n"+BOAT_STATUS

func advance() -> void:
	if state.phase != "report" or not state.decided:
		return
	state.day += 1
	if state.day == 2 and state.get("exit","") != "":
		state.key = true
	open_day()
	prepare()

func prophecy() -> String:
	var future = get_script().new()
	future.state = resolve(state.slots)
	if future.state.failure != "":
		return future.state.failure
	if state.day == 3:
		return future.state.ship
	future.state.phase = "report"
	future.state.decided = true
	future.advance()
	return "현재 조건의 내일   ·   "+future.event(future.state.slots[1])[0]+" / "+future.event(future.state.slots[2])[0]
