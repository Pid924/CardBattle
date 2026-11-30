extends SceneTree
## รัน: godot --headless --script res://tests/test_logic.gd

var fails := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		fails += 1
		if fails < 30:
			print("FAIL: ", msg)

func C(s: int, r: int) -> Dictionary:
	return GameState.make_card(s, r)

func _init() -> void:
	var S := GameState.Suit
	var e := GameState.evaluate([C(S.SPADE, 7), C(S.HEART, 9), C(S.CLUB, 13)])
	check(e.valid and e.damage == 29, "7+9+K(13) = 29 got %d" % e.damage)
	e = GameState.evaluate([C(S.SPADE, 13), C(S.HEART, 13), C(S.CLUB, 9)])
	check(e.valid and e.damage == 29 and e.values == [10, 10, 9], "K K 9 -> K=10 => 29 got %d %s" % [e.damage, e.values])
	e = GameState.evaluate([C(S.SPADE, 1), C(S.HEART, 7), C(S.CLUB, 13)])
	check(e.valid and e.damage == 19, "A+7+K -> 2+7+10 = 19 got %d" % e.damage)
	check(not GameState.evaluate([C(0, 2), C(1, 2), C(2, 3)]).valid, "2+2+3 = 7 invalid")
	e = GameState.evaluate([C(0, 1), C(1, 4), C(2, 4)])
	check(e.valid and e.damage == 9, "A+4+4: A=1 -> 9 got %d" % e.damage)
	e = GameState.evaluate([C(S.SPADE, 7), C(S.SPADE, 9), C(S.SPADE, 13)])
	check(e.damage == 32, "spade 29 -> 32 got %d" % e.damage)
	e = GameState.evaluate([C(S.HEART, 7), C(S.HEART, 9), C(S.HEART, 13)])
	check(e.self_heal == 5, "heart heal 5 got %d" % e.self_heal)
	# ตอง = 30 + ค่า
	check(GameState.evaluate([C(0, 1), C(1, 1), C(2, 1)]).damage == 31, "AAA 31")
	check(GameState.evaluate([C(0, 6), C(1, 6), C(2, 6)]).damage == 36, "666 36")
	check(GameState.evaluate([C(0, 13), C(1, 13), C(2, 13)]).damage == 43, "KKK 43")
	check(GameState.evaluate([C(0, 2), C(1, 2), C(2, 2)]).valid, "222 always valid")
	# เรียง
	e = GameState.evaluate([C(S.SPADE, 5), C(S.HEART, 6), C(S.CLUB, 7)])
	check(e.valid and e.straight and e.self_heal == 5, "5-6-7 = 18 straight heal")
	e = GameState.evaluate([C(0, 3), C(1, 4), C(2, 5)])
	check(not e.valid and e.straight_redraw, "3-4-5 = 12 -> redraw allowed")
	e = GameState.evaluate([C(0, 11), C(1, 12), C(2, 13)])
	check(not e.valid and e.straight_redraw, "J-Q-K no 8/9 -> redraw")
	e = GameState.evaluate([C(0, 1), C(1, 2), C(2, 3)])
	check(e.valid and e.sum == 8 and e.straight, "A-2-3 with A=3 -> 8 got %d" % e.sum)
	check(not GameState.evaluate([C(0, 12), C(1, 13), C(2, 1)]).straight, "QKA not straight")
	check(not GameState.evaluate([C(0, 2), C(1, 2), C(2, 3)]).straight_redraw, "non-straight can't redraw")
	e = GameState.evaluate([C(S.SPADE, 5), C(S.SPADE, 6), C(S.SPADE, 7)])
	check(e.damage == 20 and e.self_heal == 5, "spade straight")

	# ทิ้งไพ่เรียงแล้วจั่วใหม่ ไม่เสียเทิร์น
	var g2 := GameState.new()
	g2.setup(3)
	g2.phase = GameState.Phase.ATTACK
	var hand_before: Array = [C(0, 3), C(1, 4), C(2, 5), C(3, 9), C(0, 9), C(1, 9), C(2, 9)]
	g2.hands[g2.current] = hand_before
	g2.draw_pile = g2.draw_pile.filter(func(c): return not (c in hand_before or c in g2.hands[1 - g2.current]))
	g2.discard_pile = g2.discard_pile.filter(func(c): return not (c in hand_before or c in g2.hands[1 - g2.current]))
	var who := g2.current
	check(g2.redraw_straight([0, 1, 2]), "redraw straight ok")
	check(g2.current == who and g2.phase == GameState.Phase.ATTACK and g2.hands[who].size() == 7, "still my attack phase after redraw")

	# ดอกจิกที่มีไพ่สูงสุดเท่ากัน -> ต้องให้เลือก
	var gs := GameState.new()
	gs.setup(1)
	gs.phase = GameState.Phase.ATTACK
	gs.hands[gs.current] = [C(S.CLUB, 2), C(S.CLUB, 3), C(S.CLUB, 13), C(0, 1), C(0, 2), C(0, 3), C(0, 4)]
	gs.hands[1 - gs.current] = [C(S.SPADE, 12), C(S.HEART, 12), C(S.DIAMOND, 12), C(1, 1), C(1, 2), C(1, 3), C(1, 4)]
	gs.draw_pile = gs.draw_pile.filter(func(c): return not (c in gs.hands[0] or c in gs.hands[1]))
	gs.discard_pile = gs.discard_pile.filter(func(c): return not (c in gs.hands[0] or c in gs.hands[1]))
	var first := gs.current
	gs.attack([0, 1, 2])  # 2+3+13 = 18
	check(gs.phase == GameState.Phase.CHOOSE and gs.pending_choice.cards.size() == 3, "club tie asks (3 queens)")
	gs.choose(gs.pending_choice.cards[0])
	check(gs.phase == GameState.Phase.CHOOSE and gs.pending_choice.cards.size() == 2, "club 2nd pick asks")
	gs.choose(gs.pending_choice.cards[1])
	check(gs.current != first and gs.hands[1 - first].size() == 7, "foe refilled to 7, turn passed")

	# เลขลงท้ายตามอาชีพ
	e = GameState.evaluate([C(0, 13), C(1, 13), C(2, 9)], [1, 2])
	check(e.valid and e.sum == 32, "K K 9 for warrior(1,2) -> 13+10+9 = 32 got %d" % e.sum)
	check(not GameState.evaluate([C(0, 7), C(1, 9), C(2, 2)], [1, 2]).valid, "7+9+2=18 invalid for warrior")

	# จำลองเกมบอท vs บอท ทุกคู่อาชีพ ดูความสมดุลและว่าไพ่ 1 สำรับพอไหม
	var ids: Array = Rules.CLASSES.map(func(c): return c.id)
	var cwins := {}
	var cgames := {}
	for id in ids:
		cwins[id] = 0
		cgames[id] = 0
	var games := 0
	var finished := 0
	var total_turns := 0
	var max_turns := 0
	var reshuffles := 0
	var skips := 0
	var attacks := 0
	var st_redraws := 0
	var per_pair := 40
	for i in ids.size():
		for j in ids.size():
			for g in per_pair:
				games += 1
				gs = GameState.new()
				gs.set_classes(ids[i], ids[j])
				gs.setup(games)
				var guard := 0
				while gs.phase != GameState.Phase.GAME_OVER and guard < 3000:
					guard += 1
					var cur := gs.current
					var dg: Array = gs.digits[cur]
					check(gs.hands[cur].size() == 7, "hand 7 at turn start")
					gs.discard_cards(Bot.choose_discard(gs.hands[cur], dg))
					var combo := Bot.best_attack(gs.hands[cur], dg)
					var redraws := 0
					while combo.is_empty() and redraws < 20:
						var st := GameState.find_straight_redraws(gs.hands[cur], dg)
						if st.is_empty():
							break
						check(gs.redraw_straight(st[0]), "redraw in sim")
						redraws += 1
						combo = Bot.best_attack(gs.hands[cur], dg)
					if combo.is_empty():
						check(gs.give_up_hand(), "give up allowed")
					else:
						var r := gs.attack(combo)
						attacks += 1
						check(not r.is_empty(), "attack ok")
						while gs.phase == GameState.Phase.CHOOSE:
							gs.choose(Bot.choose_card(gs.pending_choice, gs.hands[gs.current]))
					check(gs.total_cards() == 52, "52 cards got %d" % gs.total_cards())
				if gs.phase == GameState.Phase.GAME_OVER:
					finished += 1
					total_turns += gs.turn_number
					max_turns = max(max_turns, gs.turn_number)
					reshuffles += gs.reshuffles
					skips += gs.skips[0] + gs.skips[1]
					st_redraws += gs.straight_redraws
					if i != j:
						cwins[gs.classes[gs.winner]] += 1
						cgames[ids[i]] += 1
						cgames[ids[j]] += 1
	check(finished == games, "all games finish (%d/%d)" % [finished, games])
	print("STATS games=%d avg_turns=%.1f max_turns=%d avg_reshuffles=%.2f skip_rate=%.2f%% straight_redraws/game=%.2f" % [
		games, float(total_turns) / finished, max_turns, float(reshuffles) / finished,
		100.0 * skips / max(1, skips + attacks), float(st_redraws) / finished])
	for id in ids:
		print("CLASS %s %s winrate=%.1f%%" % [id, str(Rules.class_by_id(id).digits), 100.0 * cwins[id] / max(1, cgames[id])])

	# โอกาสที่มือ 7 ใบสุ่ม ๆ ไม่มีชุดโจมตีเลย
	var none := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 20000:
		var deck: Array = []
		for s in 4:
			for r in range(1, 14):
				deck.append(C(s, r))
		var hand: Array = []
		for k in 7:
			hand.append(deck.pop_at(rng.randi_range(0, deck.size() - 1)))
		if GameState.find_valid_combos(hand).is_empty():
			none += 1
	print("random 7-card hand with no valid attack: %.2f%%" % (100.0 * none / 20000))
	print("TESTS DONE, fails = %d" % fails)
	quit(1 if fails > 0 else 0)
