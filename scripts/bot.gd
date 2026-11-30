class_name Bot
extends RefCounted
## บอทง่าย ๆ: เลือกทิ้ง 2 ใบที่ทำให้มือที่เหลือโจมตีได้แรงที่สุด แล้วโจมตีด้วยชุดที่คุ้มที่สุด


## คะแนนของชุดโจมตี (ดาเมจ + ฮีล + มูลค่าความสามารถ)
static func score(ev: Dictionary) -> float:
	if not ev.valid:
		return -1.0
	var s: float = ev.damage + ev.self_heal * 0.8
	if ev.flush_suit == GameState.Suit.CLUB:
		s += 6.0
	elif ev.flush_suit == GameState.Suit.DIAMOND:
		s += 4.0
	return s


static func best_attack(hand: Array, dg: Array = Rules.VALID_LAST_DIGITS) -> Array:
	var best: Array = []
	var best_s := -1.0
	for combo in GameState.find_valid_combos(hand, dg):
		var s := score(GameState.evaluate([hand[combo[0]], hand[combo[1]], hand[combo[2]]], dg))
		if s > best_s:
			best_s = s
			best = combo
	return best


static func best_attack_score(hand: Array, dg: Array = Rules.VALID_LAST_DIGITS) -> float:
	var b := best_attack(hand, dg)
	if b.is_empty():
		return 0.0
	return score(GameState.evaluate([hand[b[0]], hand[b[1]], hand[b[2]]], dg))


## เลือก index 2 ใบที่จะทิ้ง
static func choose_discard(hand: Array, dg: Array = Rules.VALID_LAST_DIGITS) -> Array:
	var best: Array = [0, 1]
	var best_s := -INF
	for a in hand.size():
		for b in range(a + 1, hand.size()):
			var rest: Array = []
			var combos_left := 0
			for i in hand.size():
				if i != a and i != b:
					rest.append(hand[i])
			var s := best_attack_score(rest, dg)
			combos_left = GameState.find_valid_combos(rest, dg).size()
			# เก็บมือที่มีชุดโจมตีแรง + มีหลายทางเลือก ทิ้งใบที่ใช้น้อย
			s += combos_left * 0.5
			if s > best_s:
				best_s = s
				best = [a, b]
	return best


## เลือกไพ่ตอนต้องตัดสินใจ (ดอกจิก/ข้าวหลามตัด)
static func choose_card(choice: Dictionary, my_hand: Array) -> Dictionary:
	var cards: Array = choice.cards
	if choice.kind == "diamond_take":
		# เอาดอกที่ไพ่ในมือมีเยอะที่สุด เผื่อทำดอกเหมือนกัน
		var count := [0, 0, 0, 0]
		for c in my_hand:
			count[c.suit] += 1
		var best = cards[0]
		for c in cards:
			if count[c.suit] > count[best.suit]:
				best = c
		return best
	return cards[0]
