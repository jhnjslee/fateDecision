extends RefCounted

const NAMES := ["해적 검사", "드루이드", "음유시인", "거인 선장"]
const OPEN := ["내일 아침, 형이 집행된다.", "숲의 병을 옮겼다는 죄로 갇혔다.", "금지된 노래를 부르다 붙잡혔다.", "선원들을 풀어 주고 대신 잡혔다."]
const TRAIT := ["왕국 검으로 신호 판정 목표를 1 낮춘다.", "나무뿌리로 호송 마차를 멈춘다.", "신호 판정의 목표가 1 낮아진다.", "배를 놓쳐도 폐선을 고쳐 탈출한다."]
const MARK := ["칼자국", "마른 씨앗", "찢긴 악보", "매듭진 밧줄"]
const HELP := ["검끝으로 빗장을 끊었다.", "드루이드가 담쟁이덩굴로 추격을 막았다.", "자장가에 보초가 잠들었다.", "닻줄을 당겨 다리를 놓았다."]
const TRAGEDY := ["섬의 마지막 결투에서 숨졌다.", "저주가 심장까지 뿌리를 내렸다.", "자신이 누구였는지 잊었다.", "선원들을 구하고 배와 함께 가라앉았다."]
const WISH := ["결투를 살아 나와 자유인이 됐다.", "저주를 거두고 숲에 봄을 돌려줬다.", "잃었던 노래에서 제 이름을 되찾았다.", "선원 모두와 함께 고향으로 돌아갔다."]
const MEMORY := ["스승의 얼굴", "숲으로 돌아가는 길", "어머니의 목소리", "첫 배의 이름"]
const BADGES := {
	"bread": ["반쪽의 빵", "감방에서 빵을 나눈다."],
	"friend": ["도움의 손길", "현지인의 도움을 얻는다."],
	"tunnel": ["돌벽 너머", "숨은 수로를 연다."],
	"rescue": ["마지막 등불", "놓친 배 대신 도움을 받는다."],
	"free": ["빈 칼집", "왕국 검 없이 출항한다."],
	"wish": ["단 하나의 교정", "한 사람의 운명을 고친다."],
	"written": ["쓰인 결말", "마지막 페이지를 그대로 둔다."]
}

static func encounter(hero: int) -> int:
	return (hero + randi_range(1,3)) % 4

static func ending(s: Dictionary, winner: int) -> String:
	var cost: int = s.guest if winner == s.hero else s.hero
	var lines := []
	for i in 4:
		var role := "주인공" if i == s.hero else "동료" if i == s.guest and s.friend else "스쳐 간 이" if i == s.guest else "편지의 주인" if i == s.get("third",-1) else "다른 항로"
		lines.append("%s  ·  %s\n%s" % [NAMES[i], role, WISH[i] if winner == i else TRAGEDY[i]])
	if winner >= 0:
		lines.append("잃어버린 기억  ·  %s / %s" % [NAMES[cost],MEMORY[cost]])
	return "\n\n".join(lines)
