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
	check(e.valid and e.sum == 29 and e.damage == 29, "7+9+K = 29 valid")
	check(not GameState.evaluate([C(0, 1), C(1, 2), C(2, 4)]).valid, "7 invalid")
	e = GameState.evaluate([C(S.SPADE, 7), C(S.SPADE, 9), C(S.SPADE, 13)])
	check(e.damage == 32, "spade 29 -> 32 got %d" % e.damage)
	e = GameState.evaluate([C(S.SPADE, 2), C(S.SPADE, 3), C(S.SPADE, 13)])
	check(e.damage == 20, "spade 18 -> 20 got %d" % e.damage)
	e = GameState.evaluate([C(S.HEART, 7), C(S.HEART, 9), C(S.HEART, 13)])
	check(e.self_heal == 5, "heart heal 5 got %d" % e.self_heal)
	e = GameState.evaluate([C(S.SPADE, 5), C(S.HEART, 6), C(S.CLUB, 7)])
	check(e.valid and e.straight and e.self_heal == 5, "straight heal")
	check(GameState.evaluate([C(0, 1), C(1, 2), C(2, 3)]).straight, "A23 straight")
	check(not GameState.evaluate([C(0, 12), C(1, 13), C(2, 1)]).straight, "QKA not straight")
	e = GameState.evaluate([C(S.SPADE, 6), C(S.HEART, 6), C(S.CLUB, 6)])
	check(e.triple and e.damage == 23, "triple 18 -> 23 got %d" % e.damage)
	e = GameState.evaluate([C(S.SPADE, 5), C(S.SPADE, 6), C(S.SPADE, 7)])
	check(e.damage == 20 and e.self_heal == 5, "spade straight")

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

	# จำลองเกมบอท vs บอท ดูว่าไพ่ 1 สำรับพอไหม
	var games := 2000
	var finished := 0
	var total_turns := 0
	var max_turns := 0
	var reshuffles := 0
	var skips := 0
	var attacks := 0
	var wins := [0, 0]
	for g in games:
		gs = GameState.new()
		gs.setup(g)
		var guard := 0
		while gs.phase != GameState.Phase.GAME_OVER and guard < 3000:
			guard += 1
			check(gs.hands[gs.current].size() == 7, "hand 7 at turn start")
			gs.discard_cards(Bot.choose_discard(gs.hands[gs.current]))
			var combo := Bot.best_attack(gs.hands[gs.current])
			if combo.is_empty():
				check(gs.give_up_hand(), "give up allowed")
			else:
				var r := gs.attack(combo)
				attacks += 1
				check(not r.is_empty(), "attack ok")
				while gs.phase == GameState.Phase.CHOOSE:
					gs.choose(Bot.choose_card(gs.pending_choice, gs.hands[gs.current]))
			check(gs.total_cards() == 52, "52 cards (game %d) got %d" % [g, gs.total_cards()])
			if gs.phase != GameState.Phase.GAME_OVER:
				check(gs.hands[0].size() == 7 and gs.hands[1].size() == 7, "both hands 7 between turns")
		if gs.phase == GameState.Phase.GAME_OVER:
			finished += 1
			total_turns += gs.turn_number
			max_turns = max(max_turns, gs.turn_number)
			reshuffles += gs.reshuffles
			skips += gs.skips[0] + gs.skips[1]
			wins[gs.winner] += 1
	check(finished == games, "all games finish (%d)" % finished)
	print("STATS games=%d avg_turns=%.1f max_turns=%d avg_reshuffles=%.2f skip_rate=%.1f%% avg_damage_per_attack=?" % [
		games, float(total_turns) / finished, max_turns, float(reshuffles) / finished,
		100.0 * skips / max(1, skips + attacks)])
	print("wins P1=%d P2=%d" % wins)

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
