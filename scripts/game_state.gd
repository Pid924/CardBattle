class_name GameState
extends RefCounted
## ตรรกะของเกมทั้งหมด (ไม่มีส่วนแสดงผล) ทดสอบแบบ headless ได้

enum Suit { SPADE, HEART, CLUB, DIAMOND }
enum Phase { DISCARD, ATTACK, CHOOSE, GAME_OVER }

var draw_pile: Array = []
var discard_pile: Array = []
var hands: Array = [[], []]
var hp: Array = [Rules.START_HP, Rules.START_HP]
var current := 0
var phase := Phase.DISCARD
var winner := -1
var turn_number := 0
var rng := RandomNumberGenerator.new()
var log_lines: Array = []
var names: Array = Rules.PLAYER_NAMES.duplicate()   ## ชื่อที่แสดงของแต่ละฝั่ง
var digits: Array = [Rules.VALID_LAST_DIGITS, Rules.VALID_LAST_DIGITS]  ## เลขลงท้ายของแต่ละฝั่ง
var classes: Array = ["", ""]
var reshuffles := 0          ## สถิติ: สับกองทิ้งกี่ครั้ง
var skips: Array = [0, 0]    ## สถิติ: ข้ามเทิร์นเพราะไม่มีชุดกี่ครั้ง
var straight_redraws := 0    ## สถิติ: ทิ้งไพ่เรียงจั่วใหม่กี่ครั้ง


# ---------- การ์ด ----------
static func make_card(suit: int, rank: int) -> Dictionary:
	return {"suit": suit, "rank": rank}

static func rank_text(rank: int) -> String:
	match rank:
		1: return "A"
		11: return "J"
		12: return "Q"
		13: return "K"
	return str(rank)

static func card_text(c: Dictionary) -> String:
	return "%s%s" % [rank_text(c.rank), ["♠", "♥", "♣", "♦"][c.suit]]

static func ceil_percent(value: int, percent: int) -> int:
	# ปัดเศษขึ้นด้วยเลขจำนวนเต็ม (กันปัญหาทศนิยม เช่น 20*1.1 = 22.000000004)
	return (value * percent + 99) / 100


# ---------- เริ่มเกม ----------
## ตั้งอาชีพของทั้งสองฝั่ง (เรียกก่อน setup)
func set_classes(c0: String, c1: String) -> void:
	classes = [c0, c1]
	for p in 2:
		var c: Dictionary = Rules.class_by_id(classes[p])
		digits[p] = c.digits
		names[p] = c.name
	if c0 == c1:
		names = [names[0] + " (1)", names[1] + " (2)"]


func setup(seed_value: int = -1) -> Dictionary:
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	draw_pile.clear()
	discard_pile.clear()
	hands = [[], []]
	hp = [Rules.START_HP, Rules.START_HP]
	winner = -1
	turn_number = 0
	log_lines.clear()
	steps.clear()
	pending_choice = {}
	phase = Phase.DISCARD
	reshuffles = 0
	skips = [0, 0]
	for s in 4:
		for r in range(1, 14):
			draw_pile.append(make_card(s, r))
	_shuffle(draw_pile)
	for i in Rules.HAND_SIZE:
		for p in 2:
			hands[p].append(draw_card())
	# จั่วคนละใบเพื่อดูว่าใครเริ่มก่อน เสมอ = จั่วใหม่
	var rounds: Array = []
	while true:
		var a = draw_card()
		var b = draw_card()
		discard_pile.append(a)
		discard_pile.append(b)
		rounds.append([a, b])
		_log("จั่วเลือกคนเริ่ม: %s ได้ %s, %s ได้ %s" % [names[0], card_text(a), names[1], card_text(b)])
		if a.rank != b.rank:
			var p1_higher: bool = a.rank > b.rank
			current = 0 if p1_higher == Rules.HIGHER_CARD_STARTS else 1
			break
		_log("เสมอ! จั่วใหม่")
	_log("%s ได้เริ่มก่อน" % names[current])
	start_turn()
	return {"rounds": rounds, "first": current}


func _shuffle(arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = arr[i]
		arr[i] = arr[j]
		arr[j] = t


func draw_card():
	if draw_pile.is_empty():
		reshuffle_discard()
	if draw_pile.is_empty():
		return null
	return draw_pile.pop_back()


func reshuffle_discard() -> void:
	if discard_pile.is_empty():
		return
	draw_pile.append_array(discard_pile)
	discard_pile.clear()
	_shuffle(draw_pile)
	reshuffles += 1
	_log("กองสุ่มหมด! สับกองทิ้งกลับเป็นกองสุ่ม (%d ใบ)" % draw_pile.size())


func refill_hand(p: int) -> int:
	var n := 0
	while hands[p].size() < Rules.HAND_SIZE:
		var c = draw_card()
		if c == null:
			break
		hands[p].append(c)
		n += 1
	return n


# ---------- เทิร์น ----------
func start_turn() -> void:
	turn_number += 1
	phase = Phase.DISCARD
	var n := refill_hand(current)
	if n > 0:
		_log("%s จั่วเพิ่ม %d ใบให้ครบมือ" % [names[current], n])


## ทิ้งไพ่บังคับตอนต้นเทิร์น แล้วจั่วใหม่
func discard_cards(indices: Array) -> bool:
	if phase != Phase.DISCARD or indices.size() != Rules.DISCARD_PER_TURN:
		return false
	var hand: Array = hands[current]
	var sorted_idx := indices.duplicate()
	sorted_idx.sort()
	sorted_idx.reverse()
	var names: Array = []
	for i in sorted_idx:
		if i < 0 or i >= hand.size():
			return false
	for i in sorted_idx:
		var c = hand[i]
		hand.remove_at(i)
		discard_pile.append(c)
		names.append(card_text(c))
	refill_hand(current)
	_log("%s ทิ้ง %s แล้วจั่วใหม่" % [names[current], ", ".join(names)])
	phase = Phase.ATTACK
	return true


## ค่าที่ไพ่ใบนี้ใช้ได้ (A = 1/2/3, J = 10/11, Q = 10/12, K = 10/13)
static func card_values(rank: int) -> Array:
	match rank:
		1: return Rules.ACE_VALUES
		11: return Rules.JACK_VALUES
		12: return Rules.QUEEN_VALUES
		13: return Rules.KING_VALUES
	return [rank]


## วิเคราะห์ไพ่ 3 ใบ
## valid = โจมตีได้, values = ค่าที่ใช้จริงของแต่ละใบ, straight_redraw = เรียงแต่ไม่ลงท้าย 8/9 (ทิ้งจั่วใหม่ได้)
static func evaluate(cards: Array, dg: Array = Rules.VALID_LAST_DIGITS) -> Dictionary:
	var r := {"valid": false, "sum": 0, "values": [], "flush_suit": -1, "straight": false,
		"triple": false, "damage": 0, "self_heal": 0, "notes": [], "straight_redraw": false}
	if cards.size() != Rules.ATTACK_CARDS:
		return r
	var ranks: Array = []
	for c in cards:
		ranks.append(c.rank)
	var sorted_ranks := ranks.duplicate()
	sorted_ranks.sort()
	var same_suit := true
	for c in cards:
		if c.suit != cards[0].suit:
			same_suit = false
	if same_suit:
		r.flush_suit = cards[0].suit
	r.triple = sorted_ranks[0] == sorted_ranks[1] and sorted_ranks[1] == sorted_ranks[2]
	r.straight = _is_straight(sorted_ranks)

	var dmg := 0
	if r.triple and Rules.TRIPLE_ALWAYS_ATTACKS:
		# ตอง: โจมตีได้ทันที แรง 30 + ค่าไพ่ (A=1 ... K=13)
		r.valid = true
		dmg = Rules.TRIPLE_BASE_DAMAGE + sorted_ranks[0]
		r.sum = dmg
		r.values = ranks.duplicate()
		r.notes.append("ตอง! โจมตี %d + %d = %d" % [Rules.TRIPLE_BASE_DAMAGE, sorted_ranks[0], dmg])
	else:
		# ลองทุกค่าที่เป็นไปได้ เลือกผลรวมที่ลงท้าย 8/9 ที่มากที่สุด
		var best := -1
		var best_vals: Array = []
		for v0 in card_values(ranks[0]):
			for v1 in card_values(ranks[1]):
				for v2 in card_values(ranks[2]):
					var total: int = v0 + v1 + v2
					if (total % 10) in dg and total > best:
						best = total
						best_vals = [v0, v1, v2]
		if best < 0:
			r.sum = ranks[0] + ranks[1] + ranks[2]
			r.values = ranks.duplicate()
			r.straight_redraw = r.straight and Rules.STRAIGHT_REDRAW_ON_FAIL
			return r
		r.valid = true
		r.sum = best
		r.values = best_vals
		dmg = best

	if r.flush_suit == Suit.SPADE:
		var before := dmg
		dmg = ceil_percent(dmg, 100 + Rules.SPADE_DAMAGE_BONUS_PERCENT)
		r.notes.append("โพธิ์ดำ! ดาเมจ +%d%% (+%d)" % [Rules.SPADE_DAMAGE_BONUS_PERCENT, dmg - before])
	r.damage = dmg
	var heal := 0
	var bonuses_ok: bool = Rules.BONUSES_STACK_WITH_SUIT or r.flush_suit == -1
	if r.straight and bonuses_ok:
		heal += Rules.STRAIGHT_HEAL
		r.notes.append("เรียง! เลือด +%d" % Rules.STRAIGHT_HEAL)
	if r.flush_suit == Suit.HEART:
		var h := ceil_percent(dmg, Rules.HEART_HEAL_PERCENT)
		heal += h
		r.notes.append("โพธิ์แดง! ฮีล %d%% (+%d)" % [Rules.HEART_HEAL_PERCENT, h])
	if r.flush_suit == Suit.CLUB:
		r.notes.append("ดอกจิก! ทิ้งไพ่ใบสูงสุดของศัตรู %d ใบ" % Rules.CLUB_REMOVE_COUNT)
	if r.flush_suit == Suit.DIAMOND:
		r.notes.append("ข้าวหลามตัด! สลับไพ่ต่ำสุดในมือกับใบสูงสุดในกองทิ้ง")
	r.self_heal = heal
	return r


## ข้อความอธิบายค่าที่ใช้ เช่น "K(10) + K(10) + 9 = 29"
static func explain(cards: Array, ev: Dictionary) -> String:
	if ev.triple and ev.valid:
		return "ตอง %s = %d" % [rank_text(cards[0].rank), ev.sum]
	var parts: Array = []
	for i in cards.size():
		var c: Dictionary = cards[i]
		var v: int = ev.values[i]
		if card_values(c.rank).size() > 1:
			parts.append("%s(%d)" % [rank_text(c.rank), v])
		else:
			parts.append(str(v))
	return "%s = %d" % [" + ".join(parts), ev.sum]


## ชุดไพ่เรียงที่ไม่ลงท้าย 8/9 (ทิ้งแล้วจั่วใหม่ได้)
static func find_straight_redraws(hand: Array, dg: Array = Rules.VALID_LAST_DIGITS) -> Array:
	var out: Array = []
	var n := hand.size()
	for a in n:
		for b in range(a + 1, n):
			for c in range(b + 1, n):
				if evaluate([hand[a], hand[b], hand[c]], dg).straight_redraw:
					out.append([a, b, c])
	return out


## ทิ้งไพ่เรียง 3 ใบที่ลงท้าย 8/9 ไม่ได้ แล้วจั่วใหม่ (ไม่เสียเทิร์น ยังอยู่ขั้นโจมตี)
func redraw_straight(indices: Array) -> bool:
	if phase != Phase.ATTACK or indices.size() != Rules.ATTACK_CARDS:
		return false
	var hand: Array = hands[current]
	var cards: Array = []
	for i in indices:
		cards.append(hand[i])
	if not evaluate(cards, digits[current]).straight_redraw:
		return false
	var sorted_idx := indices.duplicate()
	sorted_idx.sort()
	sorted_idx.reverse()
	for i in sorted_idx:
		hand.remove_at(i)
	discard_pile.append_array(cards)
	refill_hand(current)
	var t: Array = []
	for c in cards:
		t.append(card_text(c))
	_log("%s ทิ้งไพ่เรียง %s (ไม่ลงท้ายเลขของตัวเอง) แล้วจั่วใหม่" % [names[current], " ".join(t)])
	straight_redraws += 1
	return true


static func _is_straight(ranks: Array) -> bool:
	# ranks เรียงจากน้อยไปมากแล้ว
	if ranks[0] + 1 == ranks[1] and ranks[1] + 1 == ranks[2]:
		return true
	if Rules.STRAIGHT_ACE_HIGH and ranks == [1, 12, 13]:
		return true
	if Rules.STRAIGHT_WRAP and (ranks == [1, 2, 13] or ranks == [1, 12, 13]):
		return true
	return false


static func find_valid_combos(hand: Array, dg: Array = Rules.VALID_LAST_DIGITS) -> Array:
	var out: Array = []
	var n := hand.size()
	for a in n:
		for b in range(a + 1, n):
			for c in range(b + 1, n):
				if evaluate([hand[a], hand[b], hand[c]], dg).valid:
					out.append([a, b, c])
	return out


## โจมตีด้วยไพ่ 3 ใบ คืนค่าเหตุการณ์ให้ UI เล่นแอนิเมชัน
## ถ้ามีไพ่แต้มเท่ากันให้เลือก phase จะเป็น CHOOSE และต้องเรียก choose()
func attack(indices: Array) -> Dictionary:
	if phase != Phase.ATTACK or indices.size() != Rules.ATTACK_CARDS:
		return {}
	var hand: Array = hands[current]
	var cards: Array = []
	for i in indices:
		cards.append(hand[i])
	var ev := evaluate(cards, digits[current])
	if not ev.valid:
		return {}
	var me := current
	var foe := 1 - current
	var sorted_idx := indices.duplicate()
	sorted_idx.sort()
	sorted_idx.reverse()
	for i in sorted_idx:
		hand.remove_at(i)
	var texts: Array = []
	for c in cards:
		texts.append(card_text(c))
	_log("%s โจมตีด้วย %s → %s" % [names[me], " ".join(texts), explain(cards, ev)])
	for n in ev.notes:
		_log("  ✦ " + n)

	hp[foe] = max(0, hp[foe] - ev.damage)
	_log("  %s โดน %d ดาเมจ (เหลือ %d)" % [names[foe], ev.damage, hp[foe]])
	discard_pile.append_array(cards)
	last_played = cards

	var result := {"attacker": me, "cards": cards, "eval": ev, "damage": ev.damage,
		"healed": 0, "game_over": false}

	if hp[foe] <= 0:
		winner = me
		phase = Phase.GAME_OVER
		result.game_over = true
		_log("★ %s ชนะ!" % names[me])
		return result

	if ev.self_heal > 0:
		var before: int = hp[me]
		hp[me] = hp[me] + ev.self_heal
		if Rules.MAX_HP > 0:
			hp[me] = min(Rules.MAX_HP, hp[me])
		result.healed = hp[me] - before
		_log("  %s ฟื้นเลือด +%d (เป็น %d)" % [names[me], result.healed, hp[me]])

	# ขั้นตอนหลังโจมตี (บางขั้นอาจต้องให้ผู้โจมตีเลือก)
	steps.clear()
	if ev.flush_suit == Suit.CLUB:
		for k in Rules.CLUB_REMOVE_COUNT:
			steps.append("club")
		steps.append("refill_foe")
	steps.append("refill_me")
	if ev.flush_suit == Suit.DIAMOND:
		for k in Rules.DIAMOND_SWAP_COUNT:
			steps.append("diamond_hand")
			steps.append("diamond_take")
	steps.append("end")
	_advance()
	return result


## ตัวเลือกที่รอผู้โจมตีเลือกอยู่ (ใช้ตอน phase == CHOOSE)
var pending_choice: Dictionary = {}
var steps: Array = []
var last_played: Array = []
var _diamond_low = null


func _advance() -> void:
	while not steps.is_empty():
		var step: String = steps[0]
		var me := current
		var foe := 1 - current
		var cands: Array = []
		match step:
			"club":
				cands = _extreme_cards(hands[foe], true)
				if cands.is_empty():
					steps.pop_front()
					continue
				if cands.size() > 1:
					_ask(step, cands, "ไพ่สูงสุดของศัตรูมีหลายใบ เลือกใบที่จะทิ้ง")
					return
				_apply_choice(step, cands[0])
			"diamond_hand":
				cands = _extreme_cards(hands[me], false)
				if cands.is_empty():
					steps.clear()
					break
				if cands.size() > 1:
					_ask(step, cands, "ไพ่ต่ำสุดในมือมีหลายใบ เลือกใบที่จะเอาไปแลก")
					return
				_apply_choice(step, cands[0])
			"diamond_take":
				var pool: Array = []
				for c in discard_pile:
					if not (Rules.DIAMOND_EXCLUDE_JUST_PLAYED and c in last_played):
						pool.append(c)
				cands = _extreme_cards(pool, true)
				if cands.is_empty():
					steps.pop_front()
					continue
				if cands.size() > 1:
					_ask(step, cands, "ไพ่สูงสุดในกองทิ้งมีหลายใบ เลือกใบที่จะหยิบ")
					return
				_apply_choice(step, cands[0])
			"refill_foe":
				var n := refill_hand(foe)
				if n > 0:
					_log("  %s จั่วเพิ่ม %d ใบให้ครบ %d" % [names[foe], n, Rules.HAND_SIZE])
				steps.pop_front()
			"refill_me":
				refill_hand(me)
				steps.pop_front()
			"end":
				steps.pop_front()
				pending_choice = {}
				end_turn()
				return


func _ask(kind: String, cands: Array, prompt: String) -> void:
	phase = Phase.CHOOSE
	pending_choice = {"kind": kind, "cards": cands, "prompt": prompt, "player": current}


## ผู้โจมตีเลือกไพ่จาก pending_choice.cards
func choose(card: Dictionary) -> bool:
	if phase != Phase.CHOOSE or not (card in pending_choice.cards):
		return false
	_apply_choice(pending_choice.kind, card)
	phase = Phase.ATTACK
	pending_choice = {}
	_advance()
	return true


func _apply_choice(kind: String, card: Dictionary) -> void:
	var me := current
	var foe := 1 - current
	match kind:
		"club":
			hands[foe].erase(card)
			discard_pile.append(card)
			_log("  ดอกจิก: ทิ้ง %s ของ %s" % [card_text(card), names[foe]])
		"diamond_hand":
			_diamond_low = card
		"diamond_take":
			var hi: int = hands[me].find(_diamond_low)
			var di: int = discard_pile.find(card)
			hands[me][hi] = card
			discard_pile[di] = _diamond_low
			_log("  ข้าวหลามตัด: เอา %s ไปแลก %s จากกองทิ้ง" % [card_text(_diamond_low), card_text(card)])
	steps.pop_front()


func _extreme_cards(arr: Array, highest: bool) -> Array:
	var best := -1
	for c in arr:
		if best < 0 or (highest and c.rank > best) or (not highest and c.rank < best):
			best = c.rank
	var out: Array = []
	for c in arr:
		if c.rank == best:
			out.append(c)
	return out


## ไม่มีชุดที่โจมตีได้: ทิ้งทั้งมือ จั่วใหม่ และข้ามเทิร์น
func give_up_hand() -> bool:
	if phase != Phase.ATTACK or not find_valid_combos(hands[current], digits[current]).is_empty():
		return false
	skips[current] += 1
	discard_pile.append_array(hands[current])
	hands[current] = []
	refill_hand(current)
	_log("%s ไม่มีชุดโจมตี! ทิ้งทั้งมือ จั่วใหม่ 7 ใบ และข้ามเทิร์น" % names[current])
	end_turn()
	return true


func end_turn() -> void:
	if phase == Phase.GAME_OVER:
		return
	current = 1 - current
	start_turn()


func total_cards() -> int:
	return draw_pile.size() + discard_pile.size() + hands[0].size() + hands[1].size()


func _log(s: String) -> void:
	log_lines.append(s)
