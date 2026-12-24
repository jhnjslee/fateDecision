extends RefCounted

# Compose from the resolved day. Never infer success from the card alone.
const CHAPTERS := {1:"지하 감옥",2:"왕국의 성문",3:"왕국 항구"}
const MISSED := {
	"key":"감방 문은 끝내 열리지 않았다.",
	"secret":"감방 벽을 더듬었지만 빠져나갈 길은 찾지 못했다.",
	"bars":"창살은 한 뼘도 벌어지지 않았다.",
	"help":"옆방 죄수의 도움을 얻지 못했다.",
	"riot":"경비가 감방 앞을 지키는 한 달아날 틈은 없었다.",
	"deal":"간수는 끝내 문을 열어 주지 않았다.",
	"port":"그물을 제때 깁지 못해 어선을 놓쳤다.",
	"ship":"선적이 끝날 때까지 화물칸에 숨어들지 못했다.",
	"smuggler":"밀수선과 신호가 엇갈려 부두에 홀로 남았다.",
	"boat":"해가 저물 때까지 바다에 띄울 만한 배를 구하지 못했다.",
	"crew":"선원 명부에 내 이름을 올리기도 전에 모집이 끝났다.",
	"pirate":"해적들은 끝내 나를 믿지 않았다."
}

static func title(s: Dictionary) -> String:
	if s.failure:
		return "항구에서 붙잡히다" if s.day == 3 else "멈춰 버린 탈출"
	if s.ship:
		return s.ship
	if s.day == 1:
		if s.get("tunnel",false):
			return "돌벽 너머의 물소리"
		if s.key:
			return "손안의 열쇠"
		return "새벽의 탈출 계획" if s.get("exit","") else "마지막 기회는 호송길에"
	if s.day == 2:
		return "검 한 자루의 대가" if s.stolen else "밀수선에 보낼 신호" if s.get("ally",false) else "성벽 너머의 불빛"
	return CHAPTERS.get(s.day,"항해 일지")

static func write(s: Dictionary) -> String:
	if s.failure == "체력 소진" or (s.day == 1 and s.failure):
		return s.failure
	match s.day:
		1: return prison(s)
		2: return city(s)
		3: return harbor(s)
	# Future chapters can provide their own prose without exposing timeline placeholders.
	return s.get("journal_text","오늘의 항해를 마치고 일지를 덮었다.")

static func prison(s: Dictionary) -> String:
	var events: Array = s.slots
	if s.get("tunnel",false):
		return "내일 아침이면 처형된다는 말을 듣고 돌아온 감방에서 희미한 물소리가 들렸다. 옆방 죄수가 그 소리를 따라 비밀문을 찾아냈다. 새벽에 그와 함께 수로로 내려가기로 했다."
	if s.key:
		return "점호 때 내일 아침 형이 집행된다는 말을 들었다. 간수가 꾸벅 조는 사이 바닥에 떨어진 열쇠를 챙겼다. 첫 순찰이 지나가면 감방 문을 열 생각이다."
	if s.get("exit",""):
		match s.route:
			"bars": return "침대 밑에서 찾은 쇠톱으로 창살 하나를 잘라 냈다. 쇳소리를 들은 경비가 돌아오기 전에 빠져나가야 한다."
			"riot": return "교대 종이 울리자 감옥이 발칵 뒤집혔다. 경비가 폭동을 진압하러 간 사이 감방 문이 열렸다. 날이 밝기 전에 이곳을 떠나야 한다."
			"help": return "마지막 배식을 옆방 죄수와 나눴다. 그가 빈 그릇을 돌려주며 속삭였다. “새벽에 쪽문을 열어 둘게.”"
			"deal":
				if s.get("signal_code",false):
					return "밀서를 내밀자 간수는 횡령을 눈감아 주면 새벽에 감방 문을 열어 주겠다고 했다. 돌아서다 그가 뱃사공에게 보낼 암호를 말하는 걸 들었다. 엿듣다 들켜 매를 맞았지만 암호는 기억해 뒀다."
				return "간수가 돈을 빼돌린 증거가 담긴 밀서를 찾았다. 내가 입을 다무는 대신 간수는 새벽에 감방 문을 열어 주기로 했다. 첫 순찰이 끝나면 빠져나갈 생각이다."
	var setback: String = MISSED[s.route]
	if s.route == "key" and "dropped_key" in events:
		setback = "열쇠에 손을 뻗다 들켰다. 주먹은 피했지만 문은 여전히 잠겨 있다." if s.get("protected_slot","") == "dropped_key" else "떨어진 열쇠에 손을 뻗다 간수에게 얻어맞았다."
	return setback+" 동이 트면 처형장으로 끌려간다. 호송길에 마지막 기회를 노려야겠다."

static func city(s: Dictionary) -> String:
	var events: Array = s.slots
	if s.failure:
		return "마차는 한 번도 멈추지 않았다. 빗장을 풀 틈도 없이 처형장에 도착했다." if "wheel" not in events else "바퀴가 빠졌을 때는 이미 증원군이 마차를 에워싼 뒤였다. 뛰어내리자마자 병사들에게 붙잡혔다."
	var text := ""
	match s.route:
		"escort":
			if "diversion" in events:
				text = "마차가 뒤집히자 병사들이 말고삐를 잡으러 몰려갔다. 그 틈에 짐칸을 기어 나와 성문을 넘었다."
			elif events[0] == "reinforce":
				text = "어젯밤 빵을 나눈 죄수가 호송대의 시선을 끌었다. 덕분에 바퀴가 빠진 마차에서 빠져나와 성문을 넘었다."
			else:
				text = "마차가 한쪽으로 기울었다. 병사들이 바퀴를 살피는 사이 수레 밑으로 몸을 굴려 성문을 빠져나왔다."
		"sewer":
			if not s.get("ally",false):
				text = "비밀문 너머로 내려가 혼자 물길을 더듬었다. 가까스로 항구에 닿았지만 밀수선에 보낼 신호는 알아내지 못했다."
			elif "channel" in events:
				text = "죄수가 가리킨 마른 수로 끝에 부두가 보였다. 그는 헤어지기 전 밀수선을 부르는 등불 신호를 가르쳐 줬다."
			elif events[1] == "current" and s.get("protected_slot","") != "current":
				text = "급류에 휩쓸려 바위에 부딪혔다. 나를 건져 준 죄수는 항구까지 길을 안내하며 밀수선에 보낼 신호를 알려 줬다."
			else:
				text = "죄수의 발자국을 따라 무사히 수로를 빠져나왔다. 부두에서 등불을 세 번 깜박이면 밀수선이 온다고 한다."
		"castle":
			if s.stolen:
				text = "순찰이 바뀌는 틈에 무기고에서 검 한 자루를 훔쳤다. 성문은 넘었지만 항구까지 수배령이 따라붙었다."
			elif "bypass" in events:
				text = "교대하는 병사들의 뒤를 밟아 비밀 계단을 찾았다. 검문소를 거치지 않고 항구로 내려갈 수 있었다."
			else:
				text = "무기고에 들를 기회는 놓쳤다. 무장도 못 한 채 인파에 섞여 성문을 넘었다."
		"store": text = "창고지기가 알려 준 샛길로 들어가 외투를 꺼냈다. 옷깃을 세워 얼굴을 가리니 경비가 그대로 통과시켰다." if s.get("coat",false) else "보급창 문이 열리지 않았다. 죄수복 차림으로 인파에 숨어 검문소를 빠져나왔다."
		"square": text = "광장 게시판에서 모집 시각을 알아낸 덕에 선원의 증표를 받았다. 이제 항구에서 일할 배를 찾아볼 수 있다." if s.get("recruit",false) else "광장에 도착했을 때는 선원 모집이 끝나 있었다. 다른 배편을 찾아 항구로 발길을 돌렸다."
		"direct": text = "장터에서 쏟아져 나온 사람들 틈에 섞였다. 검문을 피한 덕에 해가 지기도 전에 항구에 닿았다." if s.get("early",false) else "성문을 통과하는 데 반나절이 걸렸다. 언덕 아래 항구에는 벌써 등불이 켜져 있었다."
		"alley": text = "쪽지에 적힌 암호를 대자 골목 안에서 사내가 나왔다. 밀수선을 부를 때는 등불을 세 번 깜박이라고 했다." if s.get("ally",false) else "골목에서 접선에 실패했다. 항구까지는 왔지만 밀수선을 부를 방법이 없다."
	if s.get("alert",false) and not s.get("coat",false):
		text += " 뒤쫓아 온 경비를 따돌리다 다쳤다."
	if s.get("doctor",false):
		text += " 부두에선 쫓기던 의사를 숨겨 주느라 약속 시각을 놓쳤다."
	return text

static func harbor(s: Dictionary) -> String:
	if s.failure or s.get("rescue",false):
		var setback: String = MISSED[s.route]
		if s.route == "boat" and "boat_a" in s.slots:
			setback = "버려진 배를 물에 밀어 넣자마자 바닥에 물이 찼다. 그대로는 바다에 나갈 수 없었다."
		if s.failure:
			return setback+" 마지막 배가 떠나고 얼마 뒤, 부두를 수색하던 병사들에게 붙잡혔다."
		if s.friend:
			return setback+" 다행히 부두 끝에 약속한 뗏목이 있었다. 밧줄을 풀고 어둠 속으로 노를 저었다."
		return setback+" 그때 등불 아래 작은 배 한 척이 보였다. 남겨진 노를 잡고 항구를 벗어났다."
	match s.route:
		"boat": return "부두 끝에서 버려진 소형선을 발견했다. 선착장에서 구한 도구로 구멍 난 선체에 판자를 덧대고, 새벽바람을 타고 왕국 항구를 빠져나왔다. 자유항구에 닿으면 선체를 제대로 손봐야 한다."
		"port": return "선착장에서 구한 밧줄로 어부와 함께 그물을 기웠다. 어부는 품삯 대신 배에 자리를 내줬고, 날이 밝기 전에 항구를 벗어났다."
		"ship": return "검을 찾는 병사들이 부두를 뒤지고 있었다. 명부에서 확인한 화물칸에 몸을 숨긴 채 상선이 닻을 올리는 소리를 들었다."
		"smuggler": return "약속대로 등불을 세 번 깜박이자 밀수선이 다가왔다. 뱃삯은 다음에 갚기로 하고 소리 없이 부두를 떠났다."
		"crew": return "풀린 돛줄을 다시 매는 걸 본 선장이 한 달간 갑판에서 일하라는 조건을 걸었다. 고개를 끄덕이고 내 손으로 닻을 올렸다."
		"pirate": return "부두의 보증인이 내 신원을 확인해 주자 해적들이 사다리를 내렸다. 검은 깃발 아래서 왕국의 추격을 받으며 항구를 벗어났다."
	return "마지막 배에 올라 자유항구로 떠났다."
