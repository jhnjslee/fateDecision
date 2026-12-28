extends RefCounted

const MAX_HEALTH := 34
const ENERGY_PER_TURN := 3
const HAND_SIZE := 5
const FIRST_HEALTH := 25

const CARDS := {
	"parry": {"title": "받아치기", "type": "방어", "cost": 1, "body": "방어 7\n완벽 방어 시 불씨 +1", "block": 7, "parry": true},
	"hammer": {"title": "모루 강타", "type": "공격", "cost": 2, "body": "피해 9\n방어 중 피해 +5", "attack": 9, "combo": 5},
	"jab": {"title": "끌 베기", "type": "공격", "cost": 1, "body": "피해 5", "attack": 5},
	"guard": {"title": "쇠판 들기", "type": "방어", "cost": 1, "body": "방어 6", "block": 6},
	"stoke": {"title": "풀무질", "type": "단조", "cost": 1, "body": "불씨 +1\n카드 1장 뽑기", "ember": 1, "draw": 1},
	"mirror": {"title": "되비침", "type": "방어", "cost": 1, "body": "방어 8\n완벽 방어 시 반격 6", "block": 8, "reflect": 6},
	"brand": {"title": "화염 망치", "type": "공격", "cost": 2, "body": "피해 12\n불씨 효과 두 배", "attack": 12, "fanned": true},
	"bellows": {"title": "숨은 풀무", "type": "단조", "cost": 0, "body": "방어 4\n카드 1장 뽑기", "block": 4, "draw": 1},
}

const START_DECK: Array[String] = ["parry", "hammer", "jab", "stoke", "guard", "jab", "guard", "jab", "parry", "hammer"]
const REWARDS: Array[String] = ["mirror", "brand", "bellows"]
const FIRST_INTENTS: Array[Dictionary] = [
	{"title": "녹슨 올려치기", "attack": 7},
	{"title": "틈새 베기", "attack": 9},
	{"title": "녹슨 판금", "armor": 7},
	{"title": "무게 실린 일격", "attack": 11},
]
const ELITE_INTENTS: Array[Dictionary] = [
	{"title": "황혼 쪼개기", "attack": 11},
	{"title": "유령 판금", "armor": 8},
	{"title": "재 내려치기", "attack": 15},
	{"title": "불씨 거두기", "attack": 8},
]

var health := MAX_HEALTH
var enemy_health := 0
var enemy_max := 0
var energy := 0
var turn := 0
var block := 0
var armor := 0
var ember := 0
var elite := false
var route := ""
var reward := ""
var rounds := 0
var blocked_damage := 0
var deck: Array[String] = []
var hand: Array[String] = []
var draw_pile: Array[String] = []
var discard: Array[String] = []
var parry := false
var reflect := 0


func start_run() -> void:
	health = MAX_HEALTH
	reward = ""
	route = ""
	rounds = 0
	blocked_damage = 0
	deck.assign(START_DECK)
	_setup(false, START_DECK.duplicate())


func add_reward(card_id: String) -> bool:
	if enemy_health > 0 or health <= 0 or elite or not reward.is_empty() or card_id not in REWARDS:
		return false
	reward = card_id
	deck.append(card_id)
	return true


func approach_elite(path: String) -> bool:
	if reward.is_empty() or elite or path not in ["workshop", "chimney"]:
		return false
	route = path
	var cards := deck.duplicate()
	cards.erase(reward)
	cards.shuffle()
	cards.push_front(reward)
	_setup(true, cards)
	if path == "workshop":
		health = mini(MAX_HEALTH, health + 9)
		armor = 6
	else:
		health = maxi(1, health - 5)
		ember = 1
	return true


func intent() -> Dictionary:
	var intents := ELITE_INTENTS if elite else FIRST_INTENTS
	return intents[maxi(0, turn - 1) % intents.size()]


func can_play(index: int) -> bool:
	return enemy_health > 0 and health > 0 and index >= 0 and index < hand.size() and energy >= int(CARDS[hand[index]].cost)


func attack_value(card_id: String) -> int:
	var card: Dictionary = CARDS[card_id]
	var damage: int = card.get("attack", 0)
	if damage > 0:
		if block > 0:
			damage += int(card.get("combo", 0))
		if ember > 0:
			damage += 8 if card.get("fanned", false) else 4
	return damage


func play(index: int) -> Dictionary:
	if not can_play(index):
		return {}
	var card_id := hand.pop_at(index) as String
	var card: Dictionary = CARDS[card_id]
	energy -= int(card.cost)
	var attack := attack_value(card_id)
	var dealt := 0
	if attack > 0:
		dealt = _damage_enemy(attack)
		ember = maxi(0, ember - 1)
	var guard_points: int = card.get("block", 0)
	block += guard_points
	ember += int(card.get("ember", 0))
	parry = parry or card.get("parry", false)
	reflect += int(card.get("reflect", 0))
	# A draw can reshuffle only previously discarded cards.
	_draw(int(card.get("draw", 0)))
	discard.append(card_id)
	return {"card": card_id, "attack": attack, "dealt": dealt, "block": guard_points}


func finish_turn() -> Dictionary:
	if enemy_health <= 0 or health <= 0:
		return {}
	var action := intent()
	var attack: int = action.get("attack", 0)
	var damage := maxi(0, attack - block)
	var absorbed := mini(attack, block)
	var perfect := attack > 0 and damage == 0
	var reflected := 0
	var kindled := perfect and parry
	if kindled:
		ember += 1
	if perfect and reflect > 0:
		reflected = _damage_enemy(reflect)
	blocked_damage += absorbed
	health = maxi(0, health - damage)
	var plates: int = action.get("armor", 0)
	armor += plates
	if health > 0 and enemy_health > 0:
		_begin_turn()
	return {"damage": damage, "absorbed": absorbed, "perfect": perfect, "kindled": kindled, "reflected": reflected, "plates": plates}


func _setup(final_fight: bool, cards: Array[String]) -> void:
	elite = final_fight
	enemy_max = 56 if final_fight else FIRST_HEALTH
	if final_fight and route == "chimney":
		enemy_max = 48
	enemy_health = enemy_max
	turn = 0
	armor = 0
	ember = 0
	hand.clear()
	discard.clear()
	draw_pile = cards
	_begin_turn()


func _begin_turn() -> void:
	turn += 1
	rounds += 1
	energy = ENERGY_PER_TURN
	block = 0
	parry = false
	reflect = 0
	discard.append_array(hand)
	hand.clear()
	_draw(HAND_SIZE)


func _draw(amount: int) -> void:
	for _i in amount:
		if draw_pile.is_empty():
			draw_pile.assign(discard)
			draw_pile.shuffle()
			discard.clear()
		if draw_pile.is_empty():
			return
		hand.append(draw_pile.pop_front())


func _damage_enemy(damage: int) -> int:
	var absorbed := mini(armor, damage)
	armor -= absorbed
	var dealt := mini(enemy_health, damage - absorbed)
	enemy_health -= dealt
	return dealt
