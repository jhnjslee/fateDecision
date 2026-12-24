extends RefCounted

const Prison = preload("res://scripts/prison.gd")
const Fate = preload("res://scripts/fates.gd")
var badges: Array = []
var unlocked: Array = [0]
var fresh: Array = []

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

func start(secret := false, _hero := 0) -> void:
	fresh.clear()
	state = {"hero": 0, "bread": false, "friend": false, "secret": secret, "tunnel": false, "ally": false, "day": 1, "hp": 20, "key": false, "stolen": false, "ship": "",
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
	state.erase("remaining")
	state.decided = false
	state.note = ""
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
					if result.get("bread",false):
						line = "어젯밤 빵을 받은 이가 호송대를 유인했다."
					else:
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
				var helped: bool = result.get("friend", false) or result.get("bread", false) or result.get("lantern", false)
				if result.ship.is_empty() and helped:
					result.ship = "부두의 뗏목" if result.get("friend", false) else "등불 아래의 조각배"
					line = "등불 아래, 내 몫의 노가 남아 있었다."
					result.rescue = true
				if result.ship.is_empty():
					result.failure = line
				else:
					if not result.get("rescue", false):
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

func day_summary() -> String:
	return preload("res://scripts/day_journal.gd").write(state)

func day_title() -> String:
	return preload("res://scripts/day_journal.gd").title(state)

func commit_day() -> void:
	if state.phase != "edit":
		return
	state = resolve(state.slots)
	state.discard.append_array(state.hand)
	state.hand.clear()
	state.phase = "end" if state.failure else "final" if state.day == 3 else "report"
	if state.get("tunnel", false):
		award("tunnel")
	if state.phase == "final":
		if state.get("rescue", false):
			award("rescue")
		if not state.stolen:
			award("free")
	state.history.append("%d일  " % state.day + day_summary())
	if state.phase == "end":
		records.append(Fate.NAMES[state.hero] + " · " + state.failure)

func award(id: String) -> void:
	if id not in badges:
		badges.append(id)
		fresh.append(Fate.BADGES[id][0])

func roll_die() -> int:
	return randi_range(1,6)

func threshold() -> int:
	return (3 if state.bread else 5) - int(state.stolen)

func local_note(day: int) -> String:
	if day == 1:
		return "옆방의 죄수에게 빵을 반쪽 건넸다." if state.bread else "빵을 챙겼다. 복도에 발소리만 남았다."
	if not state.get("roll",0):
		return "빵을 나눈 죄수가 부두에 뗏목을 매어 두었다." if state.friend else "혼자 부두로 향했다."
	var outcome := "뱃사공이 신호를 보고 뗏목을 준비했다." if state.friend else "신호가 묻혔다. 대신 항구에 등불을 남겼다."
	return "주사위 %d / 목표 %d   "%[state.roll,threshold()]+outcome

func decide(active: bool) -> void:
	if state.phase != "report" or state.get("decided", false):
		return
	state.decided = true
	if state.day == 1:
		state.bread = active
		if active:
			award("bread")
	else:
		state.roll = roll_die() if active else 0
		state.friend = state.roll >= threshold() if active else state.bread
		if state.friend:
			award("friend")
		elif active:
			state.lantern = true
	state.note = local_note(state.day)
	state.history.append(state.note)
	state.get_or_add("encounters", []).append(state.note)

func finish() -> void:
	if state.phase != "final":
		return
	state.phase = "end"
	state.ending = "제1장 완료   ·   자유항구로 출항\n"+state.ship+"\n"+state.weapon
	records.append("해적 검사 · "+state.ending+("\n"+state.tradeoff if state.get("chart",false) else "")+"\n"+"\n".join(state.get("encounters",[])))

# Old chapter-one drafts tied local assistance to a future protagonist.
func restore_chapter() -> void:
	if not state.has("guest") and not state.has("third") and not state.has("letter_owner") and not state.has("winner"):
		return
	state.hero = 0
	for key in ["guest","third","letter_owner","winner"]:
		state.erase(key)
	var notes := []
	for day in [1,2]:
		if day > state.day or (day == state.day and (state.phase != "report" or not state.decided)):
			break
		var note := local_note(day)
		notes.append(note)
		var index: int = day*2-1
		if state.history.size() > index:
			state.history[index] = note
	state.encounters = notes
	state.note = notes.back() if state.phase == "report" and state.decided and not notes.is_empty() else ""
	if state.get("ship","") == "동료의 뗏목":
		state.ship = "부두의 뗏목"
	if state.has("ending") and state.ship:
		state.ending = "제1장 완료   ·   자유항구로 출항\n"+state.ship+"\n"+state.weapon

func unlock_survivors(survivors: Array) -> void:
	for who in survivors:
		if who not in unlocked:
			unlocked.append(who)
			fresh.append(Prison.NAMES[who]+" 해금")

const SLOT_COUNT := 3
var slot := 0
var runs := [{}, {}, {}]
var load_error := false

func save_run() -> Error:
	if load_error:
		return ERR_FILE_CORRUPT
	var file := ConfigFile.new()
	file.set_value("editor", "records", records)
	file.set_value("editor", "badges", badges)
	file.set_value("editor", "unlocked", unlocked)
	file.set_value("editor","survivor_unlocks",true)
	var next := runs.duplicate()
	next[slot] = {} if state.phase == "end" else state.duplicate(true)
	if not next[slot].is_empty():
		next[slot].saved_at = Time.get_datetime_string_from_system(false, true).left(16)
	file.set_value("editor", "runs", next)
	file.set_value("editor", "slot", slot)
	var path := ProjectSettings.globalize_path(save_path)
	var err := file.save(path + ".tmp")
	if err == OK:
		err = DirAccess.rename_absolute(path + ".tmp", path)
	if err == OK:
		runs = next
	return err

func restore() -> bool:
	var file := ConfigFile.new()
	var path := save_path
	if path == SAVE and not FileAccess.file_exists(path) and not OS.has_feature("web"):
		path = OS.get_data_dir().path_join("Godot/app_userdata/FateDecision/editor_v1.cfg")
	if not FileAccess.file_exists(path):
		return false
	load_error = file.load(path) != OK
	if load_error:
		return false
	var data: Variant = file.get_value("editor", "runs", [file.get_value("editor", "run", {}), {}, {}])
	if not data is Array or data.size() != SLOT_COUNT:
		load_error = true
		return false
	for entry in data:
		if not entry is Dictionary or not valid_run(entry):
			load_error = true
			return false
	badges = file.get_value("editor", "badges", [])
	unlocked = file.get_value("editor", "unlocked", [0])
	records = file.get_value("editor", "records", [])
	if not file.get_value("editor","survivor_unlocks",false):
		restore_survivors()
	runs = data
	slot = clampi(file.get_value("editor", "slot", 0), 0, SLOT_COUNT - 1)
	return resume_slot(slot)

# Early five-day saves only recorded escaped names in the ending paragraph.
func restore_survivors() -> void:
	for record in records:
		if not record is String or not record.begins_with("탈옥 일지 #"):
			continue
		for line in record.split("\n"):
			if line.begins_with("탈출  "):
				for survivor in line.trim_prefix("탈출  ").split(" · "):
					var who := Prison.NAMES.find(survivor)
					if who < 0:
						who = Fate.NAMES.find(survivor)
					if who >= 0 and who not in unlocked:
						unlocked.append(who)
				break

func resume_slot(index: int) -> bool:
	slot = index
	state = runs[slot].duplicate(true)
	state.erase("saved_at")
	if state.has("prison"):
		for i in state.history.size():
			state.history[i] = local_prison_text(state.history[i])
	elif not state.is_empty():
		state.merge({"hero":0, "bread":false, "friend":false, "decided":false, "note":""})
		restore_chapter()
	return not state.is_empty()


func local_prison_text(body: String) -> String:
	for i in range(1,4):
		body = body.replace(Fate.NAMES[i],Prison.NAMES[i])
	return body

func valid_run(entry: Dictionary) -> bool:
	if entry.is_empty():
		return true
	if entry.has("prison"):
		return preload("res://scripts/prison.gd").valid(entry)
	if entry.get("day") not in [1,2,3] or entry.get("phase") not in ["edit","report","final"]:
		return false
	if entry.get("hero",0) not in range(4) or entry.get("guest",1) not in range(4):
		return false
	if not entry.has_all(["slots","route","deck","hp","ink","hand","discard","history","failure","weapon","key","ship","stolen"]):
		return false
	if entry.route not in PAIRS or not entry.slots is Array or entry.slots.size() != 4:
		return false
	for event in entry.slots:
		if event not in EVENTS:
			return false
	return entry.phase == "edit" or entry.has("lines")
