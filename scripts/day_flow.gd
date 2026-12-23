extends RefCounted

const SAVE := "user://editor_v1.cfg"
const COST := {"warp": 1, "merge": 2}
const PAIRS := {
	"secret": ["prisoner", "echo", "tunnel"],
	"sewer": ["current", "guide", "channel"],
	"smuggler": ["departure", "signal", "passage"],
	"key": ["dropped_key", "sleepy_guard", "hidden_key"],
	"escort": ["reinforce", "wheel", "diversion"],
	"castle": ["armory", "patrol", "bypass"],
	"port": ["fisher", "rope", "net"],
	"ship": ["loading", "manifest", "stowaway"]
}
const EVENTS := {
	"prisoner": ["의문의 죄수", "옆방의 사내가 벽에 귀를 댄다."],
	"echo": ["지하의 소리", "바닥 아래로 물소리가 흐른다."],
	"tunnel": ["숨은 통로", "죄수가 물소리를 따라 비밀문을 찾았다."],
	"drain": ["지하 수로", "죄수와 함께 비밀문을 통과했다."],
	"current": ["급류", "물살에 휩쓸려 다쳤다. 체력 -3"],
	"guide": ["죄수의 안내", "죄수가 안전한 길과 밀수꾼의 신호를 알려줬다."],
	"channel": ["마른 수로", "죄수의 지름길로 나왔다. 밀수꾼의 신호를 배웠다."],
	"wharf": ["밀수 부두", "등불로 신호를 보내야 한다."],
	"departure": ["떠나는 밀수선", "사공이 빈 선착장을 떠났다."],
	"signal": ["세 번의 등불", "약속대로 등불을 세 번 깜박였다."],
	"passage": ["은밀한 승선", "사공에게 뱃삯을 빚졌다."],
	"roll": ["사형 전 점호", "내일 아침, 처형이 시작된다."],
	"dropped_key": ["떨어진 열쇠", "간수에게 들켰다. 체력 -3"],
	"sleepy_guard": ["간수의 졸음", "다음 사건까지 간수가 잠든다."],
	"hidden_key": ["잠든 간수의 열쇠", "몰래 감방 열쇠를 챙겼다."],
	"prepare": ["탈옥 준비", "내일 처형장으로 이송된다."],
	"reinforce": ["경비 증원", "호송 마차를 병사들이 에워쌌다."],
	"wheel": ["빠진 바퀴", "증원군이 길을 막았다. 검사가 붙잡혔다."],
	"diversion": ["뒤집힌 마차", "증원군이 마차에 몰린 틈에 탈출했다."],
	"unlock": ["감방 탈출", "감방 열쇠로 문을 열고 성 안으로 나왔다."],
	"armory": ["무기고 갈림길", "경비가 지키는 무기고를 지나 성문으로 직행했다."],
	"patrol": ["순찰 교대", "무기고 경비가 잠시 자리를 비웠다."],
	"bypass": ["비밀 계단", "교대하는 경비를 따라 계단으로 검문을 우회했다."],
	"checkpoint": ["성문 검문", "군중에 섞여 검문을 넘었다."],
	"gate": ["성문 밖", "항구에 닿았다. 내일 밤이 출항할 마지막 기회다."],
	"dawn": ["어시장", "그물이 찢어진 어부가 밧줄을 구하고 있다."],
	"fisher": ["어부의 부탁", "수리할 밧줄이 없어 어부가 혼자 떠났다."],
	"rope": ["밧줄 발견", "선착장에서 그물을 고칠 밧줄을 찾았다."],
	"net": ["기워진 그물", "함께 그물을 고쳤다. 어부가 자리를 내주었다."],
	"search": ["도난품 검문", "훔친 검 때문에 수배됐다. 화물칸에 숨어야 한다."],
	"loading": ["화물 선적", "화물 정보를 몰라 선적 기회를 놓쳤다."],
	"manifest": ["선적 명부", "경비가 비는 화물칸의 위치를 알아냈다."],
	"stowaway": ["화물칸의 그림자", "경비가 돌아오기 전에 상선에 숨어들었다."],
	"sail": ["마지막 출항", "배를 놓쳤다. 항구에 남은 검사가 체포됐다."],
	"empty": ["빈 시간", "두 사건이 하나로 합쳐졌다."]
}

var save_path := SAVE
var state: Dictionary
var records: Array = []

func start(secret := false) -> void:
	state = {"secret": secret, "tunnel": false, "ally": false, "day": 1, "hp": 20, "key": false, "stolen": false, "ship": "",
		"weapon": "", "failure": "", "history": [], "discard": [], "hand": [],
		"deck": ["warp", "merge", "warp", "merge", "warp", "warp", "merge", "warp", "merge", "warp"]}
	if secret:
		state.deck = ["merge", "warp", "merge", "warp", "merge", "warp", "merge", "warp", "merge", "warp"]
	open_day()

func open_day() -> void:
	var route := "secret" if state.get("secret", false) else "key"
	var ends := ["roll", "prepare"]
	if state.day == 2:
		route = "castle" if state.key else "escort"
		ends = ["unlock", "gate"]
		if state.get("tunnel", false):
			route = "sewer"
			ends[0] = "drain"
	elif state.day == 3:
		route = "ship" if state.stolen else "port"
		ends = ["search" if state.stolen else "dawn", "sail"]
		if state.get("ally", false):
			route = "smuggler"
			ends[0] = "wharf"
	var pair: Array = PAIRS[route]
	state.route = route
	state.slots = [ends[0], pair[0], pair[1], ends[1]]
	if route == "escort":
		state.slots = ["reinforce", "wheel", "checkpoint", "gate"]
	state.ink = 3
	state.phase = "edit"
	for i in 5:
		if state.deck.is_empty():
			state.deck = state.discard
			state.discard = []
			state.deck.shuffle()
		state.hand.append(state.deck.pop_front())

func targets() -> Array:
	return [0, 1] if state.route == "escort" else [1, 2]

func preview(index: int, picks: Array) -> Array:
	if state.phase != "edit" or index < 0 or index >= state.hand.size():
		return []
	var card: String = state.hand[index]
	if state.ink < COST[card] or picks.size() != 2 or picks[0] == picks[1]:
		return []
	var valid := targets()
	if not valid.has(picks[0]) or not valid.has(picks[1]):
		return []
	var slots: Array = state.slots.duplicate()
	var pair: Array = PAIRS[state.route]
	var a: int = valid[0]
	var b: int = valid[1]
	if not slots.has(pair[0]) or not slots.has(pair[1]):
		return []
	if card == "warp":
		slots[a] = state.slots[b]
		slots[b] = state.slots[a]
	else:
		slots[a] = pair[2]
		slots[b] = "empty"
	return slots

func apply(index: int, picks: Array) -> void:
	var slots := preview(index, picks)
	if slots.is_empty():
		return
	state.slots = slots
	var card: String = state.hand.pop_at(index)
	state.discard.append(card)
	state.ink -= COST[card]

func resolve(slots: Array) -> Dictionary:
	var result := state.duplicate(true)
	var lines := []
	var previous := ""
	for event in slots:
		var line: String = EVENTS[event][1]
		match event:
			"tunnel":
				result.tunnel = true
			"current":
				if previous == "guide":
					line = "죄수를 따라 급류를 피했다."
				else:
					result.hp -= 3
			"guide", "channel":
				result.ally = true
			"departure", "passage":
				if previous == "signal" or event == "passage":
					result.ship = "밀수선 · 사공에게 진 빚"
					line = EVENTS.passage[1]
			"dropped_key":
				if previous == "sleepy_guard":
					result.key = true
					line = EVENTS.hidden_key[1]
				else:
					result.hp -= 3
			"hidden_key":
				result.key = true
			"prepare":
				if result.get("tunnel", false):
					line = "새벽에 죄수와 수로로 내려간다."
				elif result.key:
					line = "내일 감방 문을 열 수 있다."
			"unlock":
				result.key = false
			"wheel":
				if previous == "reinforce":
					result.failure = line
				else:
					line = "마차가 기울었다. 증원군이 오기 전에 탈출했다."
			"reinforce":
				if previous == "wheel":
					line = "뒤늦게 도착한 병사들이 빈 마차를 수색한다."
			"armory":
				if previous == "patrol":
					result.weapon = "왕국 검 · 무기고 절도"
					result.stolen = true
					line = "경비가 없는 사이 검을 훔쳤다. 항구 검문이 강화된다."
			"fisher", "net":
				if previous == "rope" or event == "net":
					result.ship = "어선 · 어부와의 인연"
					line = EVENTS.net[1]
			"loading", "stowaway":
				if previous == "manifest" or event == "stowaway":
					result.ship = "상선 밀항 · 왕국 수배"
					line = EVENTS.stowaway[1]
			"sail":
				if result.ship.is_empty():
					result.failure = line
				else:
					line = "자유항구로 출항했다."
					if result.weapon.is_empty():
						result.weapon = "낡은 단검 · 승선 선물"
						line += " · 단검 획득"
		if result.hp <= 0:
			result.failure = "체력 소진"
		lines.append(line)
		if not result.failure.is_empty():
			break
		previous = event
	result.lines = lines
	return result

func commit_day() -> void:
	if state.phase != "edit":
		return
	state = resolve(state.slots)
	state.discard.append_array(state.hand)
	state.hand.clear()
	state.phase = "end" if state.day == 3 or not state.failure.is_empty() else "report"
	state.history.append("%d일  " % state.day + " ".join(state.lines))
	if state.phase == "end":
		records.append(state.ship if state.failure.is_empty() else state.failure)

func save_run() -> Error:
	var file := ConfigFile.new()
	file.set_value("editor", "records", records)
	if state.phase != "end":
		file.set_value("editor", "run", state)
	return file.save(save_path)

func restore() -> bool:
	var file := ConfigFile.new()
	if file.load(save_path) != OK:
		return false
	records = file.get_value("editor", "records", [])
	state = file.get_value("editor", "run", {})
	return not state.is_empty()
