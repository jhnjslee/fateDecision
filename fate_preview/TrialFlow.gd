extends "res://fate_preview/BookFlow.gd"

const Check = preload("res://scripts/fate_check.gd")
const GRADES = Check.RANKS
const RESET := ["risk","dice","charm","fixed","retried","locked","grade","trial_line","trial_story","signal_dice","rolled_note","treated"]

func prepare() -> void:
	super.prepare()
	for field in RESET:
		state.erase(field)

# Risk is an explicit alternative to editing, never a second gate on an edit.
func can_risk() -> bool:
	return state.phase=="edit" and not state.get("locked",false) and state.route in ["key","escort","boat"] and state.used.is_empty()

func toggle_risk() -> void:
	if state.get("locked",false) or state.phase!="edit":
		return
	if needs_trial():
		if state.has("charm"):
			state.ink+=Check.COST[state.charm]
		for card in [2,3]:
			if card in state.used:
				state.used.erase(card)
				state.ink+=PRICE[card]
		state.protected_slot=""
		for field in ["risk","charm","fixed"]:
			state.erase(field)
	elif can_risk():
		state.risk=true

func needs_trial() -> bool:
	return state.get("risk",false) or state.has("dice")

func trial_index() -> int:
	return targets()[0]

func valid(card: int, i: int) -> bool:
	if state.get("locked",false):
		return false
	if needs_trial():
		return card in [2,3] and card not in state.used and state.ink >= PRICE[card] and i in targets() and state.slots[i] != "empty"
	return super.valid(card,i)

func can_charm(index: int) -> bool:
	return index >= 0 and index < Check.COST.size() and needs_trial() and state.phase=="edit" and not state.has("charm") and not state.get("locked",false) and state.ink >= Check.COST[index] and (index!=2 or state.day<3) and (index!=4 or state.hp>3)

func charm(index: int, face: int = 6) -> void:
	if not can_charm(index) or face < 1 or face > 6:
		return
	state.ink -= Check.COST[index]
	state.charm = index
	if index in [1,5]:
		state.fixed = 6 if index==1 else face

func lock_day() -> void:
	if state.phase=="edit":
		state.locked = true

func throw_dice() -> void:
	if not state.get("locked",false) or not needs_trial() or state.has("dice") or state.phase!="edit":
		return
	state.dice = [state.fixed if state.has("fixed") else roll_die(),roll_die()]
	if state.get("charm",-1)==3:
		state.dice.append(roll_die())

func can_retry() -> bool:
	return state.phase=="edit" and state.has("dice") and not state.has("retried") and state.ink>=1

func retry(index: int) -> void:
	if not can_retry() or index<0 or index>=state.dice.size() or (index==0 and state.has("fixed")):
		return
	state.ink -= 1
	state.retried = true
	state.dice[index] = roll_die()

func treat() -> void:
	if state.phase!="edit" or state.get("locked",false) or not state.get("fracture",false) or state.ink < 1:
		return
	state.ink -= 1
	state.fracture = false
	state.treated = true

func hint() -> String:
	if not needs_trial():
		var r := resolve(state.slots)
		var mode := "사건 결합" if 1 in state.used else "순서 교환" if 0 in state.used else "사건 삭제" if 4 in state.used else "예정된 흐름"
		var outcome: String = r.failure if r.failure else r.ship
		if not outcome:
			if state.day==1:
				outcome="비밀 수로 발견" if r.get("tunnel",false) else "감방 열쇠 확보" if r.key else "새벽 탈출" if r.get("exit","") else "처형장으로 이송"
			else:
				outcome="왕국 검 획득 · 수배" if r.stolen else "밀수선 소개" if r.get("ally",false) else "검문 우회" if "bypass" in r.slots else "성문 통과"
		return mode+"   ·   "+outcome+("   /   생명력 %+d"%(r.hp-state.hp) if r.hp!=state.hp else "")
	return "%s   /   합계 %d 이상   ·   성공 %d%%   ·   보정 %+d"%[Check.action(state),Check.target(state),Check.odds(state),Check.bonus(state)]

func commit_day() -> void:
	if state.phase!="edit" or not state.get("locked",false) or (needs_trial() and not state.has("dice")):
		return
	super.commit_day()
	if state.has("dice"):
		state.history[-1] += "  "+state.rolled_note+" · "+state.trial_line

func resolve(slots: Array) -> Dictionary:
	if not needs_trial():
		var plain := super.resolve(slots)
		plain.intel = 0
		plain.deadline = false
		plain.postponed = false
		return plain
	if not state.has("dice"):
		return forecast(slots)
	var n := Check.total(state)
	var success := n >= Check.target(state)
	var effective := slots.duplicate()
	var a: int = targets()[0]
	var b: int = targets()[1]
	var natural: bool = not (0 in state.used or 1 in state.used)
	if success and natural:
		effective[a] = slots[b]
		effective[b] = slots[a]
	if not success:
		effective[a] = "empty"
		effective[b] = "empty"
	var result := super.resolve(effective)
	result.slots = slots.duplicate()
	result.grade = n-7
	result.rolled_note = "%s  %s  %+d → %d  ·  %s"%[Check.action(state),str(state.dice),Check.bonus(state),n,GRADES[n-2]]
	result.intel = 0
	result.deadline = false
	result.postponed = false
	result.trial_line = Check.detail(state,n)
	if state.get("charm",-1)==4:
		result.hp -= 3
	if success:
		if natural or 0 in state.used:
			result.lines[a] = Check.action(state)+"에 성공했다."
			result.lines[b] = Check.detail(state,n)
		if state.route=="key":
			result.pass_token = n==11
			result.master = n==12
			if n>=11:
				result.trial_story = "순찰이 끊긴 틈에 간수의 허리춤에서 무기고 출입증과 감방 열쇠를 빼냈다. 새벽에 문을 열고 나가 경비 앞에서 출입증을 내밀 생각이다." if n==11 else "간수가 잠든 사이 열쇠 꾸러미에서 왕실 문장이 새겨진 만능열쇠를 빼냈다. 이제 감방은 물론 성 안의 잠긴 문도 열 수 있다."
		elif n >= 11:
			result.fracture = false
			result.hp = 20 if n==12 else mini(20,result.hp+3)
		else:
			result.hp = mini(20,result.hp+n-8)
		if state.route=="escort" and 1 not in state.used:
			result.trial_story = "호송 마차가 기울자 수레 밑으로 몸을 굴렸다. 뒤늦게 달려온 병사들을 따돌리고 성문을 넘었다."
		elif natural and state.route=="sewer":
			result.trial_story = "거센 물살을 헤치고 건너편에 닿았다. 나를 기다리던 죄수가 부두에서 쓸 등불 신호를 알려 줬다."
	else:
		failed_action(result,n,a,b)
	if result.hp<=0:
		result.hp=0
		result.failure="체력 소진"
		result.lines[-1]="부상을 견디지 못하고 쓰러졌다."
		result.trial_story=result.lines[-1]
		result.ship=""
		result.owns_boat=false
		result.hull_damaged=false
	if state.get("charm",-1)==4:
		result.trial_line += " · 등가 교환 -3"
	return result

func forecast(slots: Array) -> Dictionary:
	var r := state.duplicate(true)
	var a: int = targets()[0]
	var b: int = targets()[1]
	r.lines=[]
	r.tradeoff=""
	for i in 4:
		var line: String = event(slots[i])[1]
		if i==a:
			line = Check.action(state)+"에 도전한다."
		elif i==b:
			line = "잉크가 마른 빈 시간이다." if slots[i]=="empty" else "주사위 결과에 따라 운명이 갈린다."
		elif i==3:
			line = ["새벽까지 탈출할 길을 찾아야 한다.","해가 지기 전에 성문을 넘어야 한다.","마지막 배가 떠나기 전에 승선해야 한다."][state.day-1]
		r.lines.append(line)
	return r

func failed_action(r: Dictionary,n: int,a: int,b: int) -> void:
	var missed: String = Check.ROUTES[state.route][2]
	r.tradeoff=""
	r.doctor = state.get("doctor",false)
	r.unregistered = false
	r.chart = false
	if state.day==3:
		r.hp=state.hp-(3 if state.get("charm",-1)==4 else 0)
	if state.route=="castle" and 1 in state.used:
		missed="비밀 계단은 병사들이 이미 지키고 있었다."
	if state.day==1:
		r.signal_code=false
		r.hp=state.hp-(3 if state.get("charm",-1)==4 else 0)
	if n<7 and state.get("charm",-1)==2:
		r.postponed=true
	else:
		r.hp -= Check.damage(state,n)
		match n:
			2:
				if state.route=="key":
					r.deadline=true
				else:
					r.watched=true
			3: r.fracture=true
			4: r.hook=state.day<3
			6: r.watched=true
			8,9: r.intel=n-7
	var end := ""
	match state.day:
		1:
			end="새벽 호송길에 마지막 기회를 노려야 한다."
			if state.route=="key" and not r.postponed:
				missed = [
					"열쇠 고리가 바닥에 부딪혔다. 소리에 놀라 깬 간수가 첫 호송차에 내 이름을 올렸다.",
					"창살 사이로 손을 뻗는 순간 간수가 손목을 내리쳤다. 손가락에 힘이 들어가지 않는다.",
					"간수가 나를 독방으로 끌고 갔다.",
					"간수가 내 손을 낚아채고 몽둥이를 휘둘렀다." if Check.damage(state,n) else "간수가 휘두른 몽둥이를 피하느라 열쇠를 놓쳤다.",
					"열쇠가 달그락거리자 순찰병이 감방 앞에 자리를 잡았다.",
					"간수가 뒤척였다. 잠이 깰까 봐 빈손으로 팔을 거둬들였다.",
					"열쇠는 손에 닿지 않았지만 순찰병의 교대 시각을 알아냈다.",
					"간수가 호송용 족쇄 열쇠를 마부석 아래에 감추는 모습을 봤다."
				][n-2]
			if n==4 and r.hook and not r.postponed:
				end="독방 침상 아래에서 갈고리를 주웠다. 내일 마차를 벗어날 때 쓸 수 있겠다."
		2:
			if state.route=="escort" and not (state.bread and n>=5):
				r.failure="호송대에 붙잡혀 처형장으로 끌려갔다."
				end=r.failure
			elif state.route=="escort":
				r.failure=""
				end="빵을 나눈 죄수가 병사들을 유인해 겨우 성문을 넘었다."
			else:
				end="더 머물 수 없어 빈손으로 항구까지 달렸다."
		3:
			if n<=6 or not r.get("rescue",false):
				r.failure="항구에서 붙잡혔다."
				r.ship=""
				r.weapon=state.weapon
				r.rescue=false
				end="부두가 봉쇄됐다. 마지막 배가 떠난 뒤 병사들에게 붙잡혔다."
			else:
				end="미리 준비한 뗏목으로 간신히 탈출했다." if state.friend else "등불 아래 작은 배를 찾아 항구를 빠져나왔다."
	if state.day==2 and state.get("alert",false):
		missed+=" 추격을 피하다 다쳤다."
	r.trial_story=missed+" "+end
	r.lines.resize(4)
	r.lines[a]=missed
	r.lines[b]="잉크가 마른 빈 시간이다." if state.slots[b]=="empty" else r.trial_line
	if state.route=="escort":
		r.lines[2]="검문소를 지나쳤다."
		if r.failure:
			r.lines.resize(2)
	r.lines[-1]=end

func day_summary() -> String:
	return state.trial_story if state.has("trial_story") else super.day_summary()

func day_title() -> String:
	if state.failure=="체력 소진":
		return "탈출을 앞두고 쓰러지다"
	if state.has("grade") and state.grade+7 < Check.target(state) and not state.failure and not state.ship:
		return "호송길에 남은 기회" if state.day==1 else "가까스로 넘은 성문"
	return super.day_title()


func warning() -> String:
	if state.get("charm",-1)==2:
		return "6 이하의 판정 피해와 상태 이상을 피하는 대신 내일 합계가 2 낮아진다. 목표 미달과 체포는 막지 못한다."
	if state.route=="key":
		return "2면 처형이 앞당겨지고, 3이면 손목이 부러진다. 8~9면 정보만 얻고 호송길로 넘어간다."
	if state.day==1:
		return "실패하면 호송 마차에서 다시 탈출을 시도한다. 3이면 손목 골절, 4면 독방에서 갈고리를 얻는다."
	if state.route=="escort":
		return "4 이하면 체포된다. 5~7이면 빵을 나눈 죄수가 돕는다." if state.bread else "실패하면 호송대에 붙잡혀 처형된다."
	if state.day==2:
		return "실패하면 기회를 놓친 채 항구로 향한다. 3이면 손목이 부러져 이후 판정에 불리해진다."
	return "6 이하면 체포된다. 7이면 미리 마련한 탈출 수단이 있어야 살아남는다."

func threshold() -> int:
	return super.threshold()+4

func roll_die() -> int:
	if state.get("phase","")=="report" and state.day==2:
		state.signal_dice=[super.roll_die(),super.roll_die()]
		return state.signal_dice[0]+state.signal_dice[1]
	return super.roll_die()

func restore_chapter() -> void:
	# Retain a purchased intervention from the earlier mandatory-roll preview.
	if state.phase=="edit" and state.has("charm") and not state.has("risk") and not state.get("locked",false):
		if state.route in ["key","escort","boat"] and 0 not in state.used and 1 not in state.used and 4 not in state.used:
			state.risk=true
		else:
			state.ink=mini(3,state.ink+Check.COST[state.charm])
			state.erase("charm")
			state.erase("fixed")
	if state.get("locked",false) or state.has("rolled_note"):
		return
	super.restore_chapter()
