extends Control
## หน้าจอหลักของเกม: เมนู, สนามเล่น, บอท, แอนิเมชัน

const CARD_SIZE := Vector2(82, 116)
const CARD_GAP := 92.0
const BOT_DELAY := 0.8

var gs: GameState
var vs_bot := false
var busy := false
var selected: Array = []
var hint_combo: Array = []

var font_bold: Font
var font_regular: Font
var characters: Array = []
var name_labels: Array = []
var hp_bars: Array = []
var hp_labels: Array = []
var hand_roots: Array = []
var draw_view: CardView
var discard_view: CardView
var draw_label: Label
var discard_label: Label
var info: RichTextLabel
var log_box: RichTextLabel
var action_btn: Button
var hint_btn: Button
var giveup_btn: Button
var menu_layer: Control
var choice_layer: Control
var choice_title: Label
var choice_row: HBoxContainer
var over_layer: Control
var over_title: Label
var game_root: Control


func _ready() -> void:
	# ฟอนต์สัญลักษณ์สำรอง (♠♥♣♦ ฯลฯ) ใช้ได้ทั้งบนเครื่องและบนเว็บ
	var symbols: Font = load("res://assets/fonts/SymbolsSubset.ttf")
	font_regular = load("res://assets/fonts/Kanit-Regular.ttf")
	font_regular.fallbacks = [symbols]
	font_bold = load("res://assets/fonts/Kanit-Bold.ttf")
	font_bold.fallbacks = [symbols]
	theme = _make_theme()
	_build_game_ui()
	_build_menu()
	_build_choice()
	_build_game_over()
	game_root.visible = false
	menu_layer.visible = true


# ================= สร้าง UI =================
func _make_theme() -> Theme:
	var th := Theme.new()
	th.default_font = font_regular
	th.default_font_size = 18
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(14)
		sb.content_margin_left = 14
		sb.content_margin_right = 14
		sb.content_margin_top = 6
		sb.content_margin_bottom = 6
		match st:
			"normal": sb.bg_color = Color("#ff8fab")
			"hover": sb.bg_color = Color("#ff6f96")
			"pressed": sb.bg_color = Color("#e05780")
			"disabled": sb.bg_color = Color("#d9cfd6")
			"focus":
				sb.draw_center = false
				sb.border_color = Color("#ffffff")
				sb.set_border_width_all(2)
		if st != "focus":
			sb.shadow_color = Color(0, 0, 0, 0.12)
			sb.shadow_size = 3
			sb.shadow_offset = Vector2(0, 3)
		th.set_stylebox(st, "Button", sb)
	th.set_color("font_color", "Button", Color.WHITE)
	th.set_color("font_hover_color", "Button", Color.WHITE)
	th.set_color("font_pressed_color", "Button", Color.WHITE)
	th.set_color("font_disabled_color", "Button", Color("#a89aa3"))
	th.set_color("font_color", "Label", Color("#4a3b55"))
	th.set_color("default_color", "RichTextLabel", Color("#4a3b55"))
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(1, 1, 1, 0.85)
	panel.set_corner_radius_all(18)
	panel.shadow_color = Color(0, 0, 0, 0.1)
	panel.shadow_size = 6
	panel.set_content_margin_all(14)
	th.set_stylebox("panel", "Panel", panel)
	th.set_stylebox("panel", "PanelContainer", panel)
	return th


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#fde8ef"))
	draw_rect(Rect2(0, 200, size.x, 320), Color("#fff4e6"))
	for i in 40:
		var p := Vector2(fmod(i * 173.0, 1280.0), fmod(i * 97.0, 720.0))
		draw_circle(p, 6 + (i % 3) * 3, Color(1, 1, 1, 0.5))


func _label(parent: Node, text: String, pos: Vector2, fsize := 18, bold := false) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", fsize)
	if bold:
		l.add_theme_font_override("font", font_bold)
	parent.add_child(l)
	return l


func _button(parent: Node, text: String, rect: Rect2, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.position = rect.position
	b.size = rect.size
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _build_game_ui() -> void:
	game_root = Control.new()
	game_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	game_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(game_root)

	# ผู้เล่น 0 = ล่าง, ผู้เล่น 1 = บน
	var char_rects := [Rect2(15, 525, 175, 175), Rect2(15, 15, 175, 175)]
	var info_pos := [Vector2(205, 520), Vector2(205, 8)]
	var hand_y := [580.0, 64.0]
	var kinds := ["cat", "bunny"]
	var colors := [Color("#ffb3c8"), Color("#a8d8f0")]
	for p in 2:
		var ch := CuteCharacter.new()
		ch.kind = kinds[p]
		ch.body_color = colors[p]
		ch.facing = 1.0 if p == 0 else -1.0
		ch.position = char_rects[p].position
		ch.size = char_rects[p].size
		ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		game_root.add_child(ch)
		characters.append(ch)

		name_labels.append(_label(game_root, Rules.PLAYER_NAMES[p], info_pos[p], 20, true))
		var bar := ProgressBar.new()
		bar.position = info_pos[p] + Vector2(150, 8)
		bar.size = Vector2(330, 22)
		bar.show_percentage = false
		bar.max_value = Rules.START_HP
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color("#f3d5de")
		bg.set_corner_radius_all(11)
		var fg := StyleBoxFlat.new()
		fg.bg_color = Color("#ff6f91") if p == 0 else Color("#5bb8e8")
		fg.set_corner_radius_all(11)
		bar.add_theme_stylebox_override("background", bg)
		bar.add_theme_stylebox_override("fill", fg)
		game_root.add_child(bar)
		hp_bars.append(bar)
		hp_labels.append(_label(game_root, "", info_pos[p] + Vector2(490, 2), 20, true))

		var hr := Control.new()
		hr.position = Vector2(205, hand_y[p])
		hr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		game_root.add_child(hr)
		hand_roots.append(hr)

	draw_view = CardView.new()
	draw_view.face_up = false
	draw_view.position = Vector2(215, 290)
	draw_view.size = CARD_SIZE
	draw_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game_root.add_child(draw_view)
	draw_label = _label(game_root, "", Vector2(205, 410), 15)
	discard_view = CardView.new()
	discard_view.position = Vector2(315, 290)
	discard_view.size = CARD_SIZE
	discard_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game_root.add_child(discard_view)
	discard_label = _label(game_root, "", Vector2(310, 410), 15)

	var info_panel := Panel.new()
	info_panel.position = Vector2(420, 215)
	info_panel.size = Vector2(520, 205)
	game_root.add_child(info_panel)
	info = RichTextLabel.new()
	info.bbcode_enabled = true
	info.position = Vector2(14, 10)
	info.size = Vector2(492, 185)
	info.add_theme_font_size_override("normal_font_size", 17)
	info.add_theme_font_override("bold_font", font_bold)
	info_panel.add_child(info)

	action_btn = _button(game_root, "ทิ้ง 2 ใบ", Rect2(420, 432, 170, 46), _on_action)
	hint_btn = _button(game_root, "คำใบ้", Rect2(600, 432, 120, 46), _on_hint)
	giveup_btn = _button(game_root, "ทิ้งทั้งมือ", Rect2(730, 432, 210, 46), _on_giveup)
	action_btn.add_theme_font_override("font", font_bold)

	var log_panel := Panel.new()
	log_panel.position = Vector2(960, 15)
	log_panel.size = Vector2(305, 690)
	game_root.add_child(log_panel)
	_label(log_panel, "บันทึกการต่อสู้", Vector2(16, 10), 18, true)
	_button(log_panel, "เมนู", Rect2(215, 8, 76, 34), _on_menu)
	log_box = RichTextLabel.new()
	log_box.bbcode_enabled = true
	log_box.scroll_following = true
	log_box.position = Vector2(12, 50)
	log_box.size = Vector2(285, 630)
	log_box.add_theme_font_size_override("normal_font_size", 14)
	log_panel.add_child(log_box)


func _overlay() -> Control:
	var layer := Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(layer)
	var dimmer := ColorRect.new()
	dimmer.color = Color(0.3, 0.2, 0.35, 0.45)
	dimmer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dimmer)
	return layer


func _build_menu() -> void:
	menu_layer = _overlay()
	var panel := Panel.new()
	panel.position = Vector2(290, 70)
	panel.size = Vector2(700, 580)
	menu_layer.add_child(panel)
	var title := _label(panel, "Cute Card Battle", Vector2(0, 18), 44, true)
	title.size = Vector2(700, 60)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color("#e05780"))
	var sub := _label(panel, "แมวมิวมิว  ปะทะ  กระต่ายปุยฝ้าย", Vector2(0, 78), 22)
	sub.size = Vector2(700, 30)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in 2:
		var ch := CuteCharacter.new()
		ch.kind = ["cat", "bunny"][i]
		ch.body_color = [Color("#ffb3c8"), Color("#a8d8f0")][i]
		ch.facing = 1.0 if i == 0 else -1.0
		ch.position = Vector2(60 + i * 450, 110)
		ch.size = Vector2(130, 130)
		ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(ch)
		ch.set_mood(CuteCharacter.Mood.HAPPY, 9999)
	var rules := RichTextLabel.new()
	rules.bbcode_enabled = true
	rules.position = Vector2(40, 250)
	rules.size = Vector2(620, 210)
	rules.add_theme_font_size_override("normal_font_size", 15)
	rules.text = ("[b]วิธีเล่น[/b]\n"
		+ "• เทิร์นของเรา: ทิ้ง 2 ใบ (บังคับ) แล้วจั่วใหม่\n"
		+ "• เลือก 3 ใบที่ผลรวมลงท้ายด้วย 8 หรือ 9 เพื่อโจมตี (A=1, J=11, Q=12, K=13)\n"
		+ "• ไม่มีชุดเลย = ทิ้งทั้งมือ จั่วใหม่ และข้ามเทิร์น\n"
		+ "• ดอกเดียวกัน 3 ใบ: ♠ ดาเมจ+10%  ♥ ฮีล 15%  ♣ ทิ้งไพ่สูงสุดศัตรู 2 ใบ  ♦ แลกไพ่ต่ำสุดกับใบสูงสุดในกองทิ้ง\n"
		+ "• เรียง = เลือด +5   ตอง = โจมตี +5   ใครเลือด 300 หมดก่อนแพ้!")
	panel.add_child(rules)
	_button(panel, "เล่น 2 คน (สลับกัน)", Rect2(60, 480, 280, 60), func(): _start_game(false))
	_button(panel, "เล่นกับบอท", Rect2(360, 480, 280, 60), func(): _start_game(true))


func _build_choice() -> void:
	choice_layer = _overlay()
	var panel := Panel.new()
	panel.position = Vector2(240, 220)
	panel.size = Vector2(700, 260)
	choice_layer.add_child(panel)
	choice_title = _label(panel, "", Vector2(0, 16), 22, true)
	choice_title.size = Vector2(700, 40)
	choice_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	choice_row = HBoxContainer.new()
	choice_row.position = Vector2(20, 90)
	choice_row.size = Vector2(660, 130)
	choice_row.alignment = BoxContainer.ALIGNMENT_CENTER
	choice_row.add_theme_constant_override("separation", 14)
	panel.add_child(choice_row)
	choice_layer.visible = false


func _build_game_over() -> void:
	over_layer = _overlay()
	var panel := Panel.new()
	panel.position = Vector2(390, 220)
	panel.size = Vector2(500, 260)
	over_layer.add_child(panel)
	over_title = _label(panel, "", Vector2(0, 40), 40, true)
	over_title.size = Vector2(500, 60)
	over_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	over_title.add_theme_color_override("font_color", Color("#e05780"))
	_button(panel, "เล่นอีกครั้ง", Rect2(50, 160, 190, 56), func(): _start_game(vs_bot))
	_button(panel, "กลับเมนู", Rect2(260, 160, 190, 56), _on_menu)
	over_layer.visible = false


# ================= การเล่น =================
func _start_game(bot: bool) -> void:
	vs_bot = bot
	busy = false
	gs = GameState.new()
	gs.setup()
	selected.clear()
	hint_combo.clear()
	name_labels[0].text = Rules.PLAYER_NAMES[0] + (" (คุณ)" if bot else " (P1)")
	name_labels[1].text = Rules.PLAYER_NAMES[1] + (" (บอท)" if bot else " (P2)")
	for ch in characters:
		ch.mood = CuteCharacter.Mood.IDLE
	menu_layer.visible = false
	over_layer.visible = false
	choice_layer.visible = false
	game_root.visible = true
	_refresh()
	_maybe_bot()


func _is_human_turn() -> bool:
	return not (vs_bot and gs.current == 1)


func _refresh() -> void:
	for p in 2:
		hp_bars[p].max_value = max(Rules.START_HP, gs.hp[p])
		hp_bars[p].value = gs.hp[p]
		hp_labels[p].text = "❤ %d" % gs.hp[p]
		characters[p].is_turn = gs.current == p and gs.phase != GameState.Phase.GAME_OVER
		_build_hand(p)
	draw_label.text = "กองสุ่ม %d" % gs.draw_pile.size()
	discard_label.text = "กองทิ้ง %d" % gs.discard_pile.size()
	draw_view.visible = not gs.draw_pile.is_empty()
	discard_view.visible = not gs.discard_pile.is_empty()
	if not gs.discard_pile.is_empty():
		discard_view.card = gs.discard_pile.back()
	log_box.text = "\n".join(gs.log_lines.slice(max(0, gs.log_lines.size() - 80)))
	_update_info()


func _build_hand(p: int) -> void:
	var root: Control = hand_roots[p]
	for c in root.get_children():
		c.queue_free()
	var hand: Array = gs.hands[p]
	var mine := gs.current == p and _is_human_turn() and not busy \
		and gs.phase in [GameState.Phase.DISCARD, GameState.Phase.ATTACK]
	for i in hand.size():
		var v := CardView.new()
		v.card = hand[i]
		v.position = Vector2(i * CARD_GAP, 0)
		v.size = CARD_SIZE
		v.clickable = mine
		v.selected = mine and i in selected
		v.highlight = mine and i in hint_combo
		v.dim = gs.current != p
		v.set_meta("index", i)
		v.clicked.connect(_on_card_clicked)
		root.add_child(v)


func _update_info() -> void:
	var who: String = Rules.PLAYER_NAMES[gs.current]
	var t := ""
	if gs.phase == GameState.Phase.GAME_OVER:
		t = "[b]จบเกม![/b] %s ชนะ!" % Rules.PLAYER_NAMES[gs.winner]
		info.text = t
		action_btn.disabled = true
		hint_btn.disabled = true
		giveup_btn.disabled = true
		return
	var human := _is_human_turn() and not busy
	t = "[b]เทิร์นที่ %d — %s[/b]\n" % [gs.turn_number, who]
	if not _is_human_turn():
		t += "บอทกำลังคิด..."
	elif gs.phase == GameState.Phase.DISCARD:
		t += "① เลือกไพ่ %d ใบเพื่อทิ้ง (บังคับ) แล้วกด [b]ทิ้ง[/b]\nเลือกแล้ว %d/%d" % [Rules.DISCARD_PER_TURN, selected.size(), Rules.DISCARD_PER_TURN]
	elif gs.phase == GameState.Phase.ATTACK:
		var combos := GameState.find_valid_combos(gs.hands[gs.current])
		if combos.is_empty():
			t += "[color=#e05780]ไม่มีชุดไหนรวมได้ลงท้าย 8 หรือ 9 เลย[/color]\nต้องกด [b]ทิ้งทั้งมือ[/b] จั่วใหม่และข้ามเทิร์น"
		else:
			t += "② เลือก 3 ใบที่ผลรวมลงท้ายด้วย 8 หรือ 9 (มี %d ชุดที่ทำได้)\n" % combos.size()
			if selected.size() == 3:
				var cards: Array = []
				for i in selected:
					cards.append(gs.hands[gs.current][i])
				var ev := GameState.evaluate(cards)
				if ev.valid:
					t += "[color=#2a9d8f]รวม %d ✔ ดาเมจ [b]%d[/b][/color]" % [ev.sum, ev.damage]
					if ev.self_heal > 0:
						t += " [color=#e05780]ฮีล +%d[/color]" % ev.self_heal
					for n in ev.notes:
						t += "\n✦ " + n
				else:
					t += "[color=#e76f51]รวม %d ✘ ต้องลงท้ายด้วย 8 หรือ 9[/color]" % ev.sum
			else:
				t += "เลือกแล้ว %d/3" % selected.size()
	info.text = t

	action_btn.text = "ทิ้ง %d ใบ" % Rules.DISCARD_PER_TURN if gs.phase == GameState.Phase.DISCARD else "⚔ โจมตี!"
	var can_act := false
	if human and gs.phase == GameState.Phase.DISCARD:
		can_act = selected.size() == Rules.DISCARD_PER_TURN
	elif human and gs.phase == GameState.Phase.ATTACK and selected.size() == 3:
		var cs: Array = []
		for i in selected:
			cs.append(gs.hands[gs.current][i])
		can_act = GameState.evaluate(cs).valid
	action_btn.disabled = not can_act
	hint_btn.disabled = not (human and gs.phase == GameState.Phase.ATTACK)
	giveup_btn.disabled = not (human and gs.phase == GameState.Phase.ATTACK
		and GameState.find_valid_combos(gs.hands[gs.current]).is_empty())


func _on_card_clicked(v: CardView) -> void:
	if busy:
		return
	var i: int = v.get_meta("index")
	var limit := Rules.DISCARD_PER_TURN if gs.phase == GameState.Phase.DISCARD else Rules.ATTACK_CARDS
	if i in selected:
		selected.erase(i)
	elif selected.size() < limit:
		selected.append(i)
	else:
		selected.pop_front()
		selected.append(i)
	_refresh()


func _on_hint() -> void:
	var b := Bot.best_attack(gs.hands[gs.current])
	hint_combo = b
	selected = b.duplicate()
	_refresh()


func _on_action() -> void:
	if busy:
		return
	if gs.phase == GameState.Phase.DISCARD:
		_do_discard(selected.duplicate())
	elif gs.phase == GameState.Phase.ATTACK:
		_do_attack(selected.duplicate())


func _on_giveup() -> void:
	if busy:
		return
	_do_giveup()


func _do_discard(idx: Array) -> void:
	if gs.discard_cards(idx):
		selected.clear()
		hint_combo.clear()
		_refresh()


func _do_giveup() -> void:
	var p := gs.current
	if gs.give_up_hand():
		characters[p].set_mood(CuteCharacter.Mood.SAD, 1.5)
		_float_text(p, "ข้ามเทิร์น...", Color("#7a6c8f"))
		selected.clear()
		hint_combo.clear()
		_refresh()
		_maybe_bot()


func _do_attack(idx: Array) -> void:
	var me := gs.current
	var foe := 1 - me
	var my_gs := gs
	var res := gs.attack(idx)
	if res.is_empty():
		return
	busy = true
	selected.clear()
	hint_combo.clear()
	_refresh()
	characters[me].do_attack()
	await get_tree().create_timer(0.18).timeout
	characters[foe].hurt()
	_float_text(foe, "-%d" % res.damage, Color("#e63946"), 44)
	if res.eval.flush_suit != -1:
		_float_text(me, ["♠ แรงขึ้น!", "♥ ฮีล!", "♣ ป่วนมือ!", "♦ แลกไพ่!"][res.eval.flush_suit], Color("#8e5bd8"), 22, Vector2(0, -40))
	if res.healed > 0:
		await get_tree().create_timer(0.35).timeout
		characters[me].set_mood(CuteCharacter.Mood.HAPPY, 1.2)
		_float_text(me, "+%d" % res.healed, Color("#2a9d8f"), 36)
	await get_tree().create_timer(0.5).timeout
	if gs != my_gs:
		return
	busy = false
	if res.game_over:
		characters[me].set_mood(CuteCharacter.Mood.HAPPY, 9999)
		characters[foe].set_mood(CuteCharacter.Mood.SAD, 9999)
		_refresh()
		over_title.text = "%s ชนะ!" % Rules.PLAYER_NAMES[me]
		over_layer.visible = true
		return
	_refresh()
	_handle_choice()


## ถ้ามีไพ่แต้มเท่ากันให้เลือก (ดอกจิก/ข้าวหลามตัด)
func _handle_choice() -> void:
	if gs.phase != GameState.Phase.CHOOSE:
		choice_layer.visible = false
		_refresh()
		_maybe_bot()
		return
	if not _is_human_turn():
		await get_tree().create_timer(BOT_DELAY * 0.6).timeout
		gs.choose(Bot.choose_card(gs.pending_choice, gs.hands[gs.current]))
		_refresh()
		_handle_choice()
		return
	choice_title.text = "%s: %s" % [Rules.PLAYER_NAMES[gs.current], gs.pending_choice.prompt]
	for c in choice_row.get_children():
		c.queue_free()
	for card in gs.pending_choice.cards:
		var v := CardView.new()
		v.card = card
		v.custom_minimum_size = CARD_SIZE
		v.clickable = true
		v.clicked.connect(func(view: CardView):
			gs.choose(view.card)
			_refresh()
			_handle_choice())
		choice_row.add_child(v)
	choice_layer.visible = true


func _maybe_bot() -> void:
	if not vs_bot or gs.current != 1 or gs.phase == GameState.Phase.GAME_OVER:
		return
	var my_gs := gs
	busy = true
	_refresh()
	await get_tree().create_timer(BOT_DELAY).timeout
	if gs != my_gs:
		return
	var discard := Bot.choose_discard(gs.hands[1])
	selected = discard.duplicate()
	busy = false
	_build_hand(1)
	busy = true
	await get_tree().create_timer(BOT_DELAY * 0.7).timeout
	if gs != my_gs:
		return
	gs.discard_cards(discard)
	selected.clear()
	_refresh()
	await get_tree().create_timer(BOT_DELAY).timeout
	if gs != my_gs:
		return
	var combo := Bot.best_attack(gs.hands[1])
	busy = false
	if combo.is_empty():
		_do_giveup()
	else:
		_do_attack(combo)


func _float_text(p: int, text: String, col: Color, fsize := 32, extra := Vector2.ZERO) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font_bold)
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color.WHITE)
	l.add_theme_constant_override("outline_size", 8)
	var ch: Control = characters[p]
	l.position = ch.position + Vector2(ch.size.x * 0.5 - 30, ch.size.y * 0.2) + extra
	add_child(l)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 60, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 1.1).set_delay(0.4)
	tw.chain().tween_callback(l.queue_free)


func _on_menu() -> void:
	game_root.visible = false
	over_layer.visible = false
	choice_layer.visible = false
	menu_layer.visible = true
	gs = GameState.new()
	gs.setup()
	busy = false
