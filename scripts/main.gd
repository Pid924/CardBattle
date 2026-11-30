extends Control
## หน้าจอหลักของเกม: เมนู, ฉากเปิดเกม, สนามเล่น, บอท, แอนิเมชัน

const CARD_SIZE := Vector2(82, 116)
const CARD_GAP := 92.0
const BOT_STEP := 1.4          ## เวลาต่อขั้นของบอท (วินาที) ปรับให้เร็ว/ช้าได้

const C_BG := Color("#171a2b")
const C_ARENA := Color("#22263d")
const C_PANEL := Color("#11142a")
const C_TEXT := Color("#efe6d2")
const C_MUTED := Color("#9aa0b8")
const C_GOLD := Color("#f0b429")

var gs: GameState
var vs_bot := false
var busy := false
var selected: Array = []
var hint_combo: Array = []
var new_cards: Array = []
var bot_msg := ""
var last_action := ""     ## สรุปสิ่งที่เกิดในเทิร์นก่อน
var deal_shown := 7
var intro_running := false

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
var pile_btn: Button
var menu_layer: Control
var choice_layer: Control
var choice_title: Label
var choice_row: HBoxContainer
var over_layer: Control
var over_title: Label
var game_root: Control
var start_layer: Control
var start_title: Label
var start_cards: Array = []
var start_card_labels: Array = []
var start_result: RichTextLabel
var start_btn: Button
var pile_layer: Control
var pile_title: Label
var pile_grid: GridContainer
var banner: Label
var confirm_layer: Control
var confirm_text: RichTextLabel
var rules_layer: Control
var pending_redraw: Array = []
var select_layer: Control
var select_title: Label
var digit_labels: Array = []
var start_name_labels: Array = []
var chosen_classes: Array = ["knight", "mage"]
signal class_picked(id: String)

const RULES_TEXT := """[b][color=#f0b429]เป้าหมาย[/color][/b]
ทำให้เลือดศัตรู (เริ่ม 300) หมดก่อน

[b][color=#f0b429]เริ่มเกม[/color][/b]
แจกคนละ 7 ใบ แล้วจับคนละ 1 ใบ ใครแต้มสูงกว่าได้เริ่มก่อน (เสมอจับใหม่) ไพ่ทั้งสองฝั่งเปิดให้เห็นกัน

[b][color=#f0b429]ในเทิร์นของเรา[/color][/b]
1) ทิ้ง 2 ใบ (บังคับ) แล้วจั่วใหม่ให้ครบ 7
2) เลือก 3 ใบเพื่อโจมตี
    • ผลรวมลงท้ายด้วย [b]เลขของอาชีพตัวเอง[/b] (ดูตารางด้านล่าง) → ดาเมจ = ผลรวม
    • [b]ตอง[/b] (เลขเดียวกัน 3 ใบ) → โจมตีได้ทันทีแม้ไม่ลงท้ายเลขของตัวเอง
        ดาเมจ = 30 + ค่าไพ่ (AAA = 31, 222 = 32 … 10 10 10 = 40, JJJ = 41, QQQ = 42, KKK = 43)
    • [b]เรียง[/b] (เช่น 5-6-7, A-2-3 แต่ Q-K-A ไม่นับ)
        ลงท้ายเลขของตัวเอง → โจมตีได้ และเลือด +5
        ไม่ลงท้ายเลขของตัวเอง → ทิ้ง 3 ใบนั้นแล้วจั่วใหม่ได้ ไม่เสียเทิร์น (มีถามยืนยันก่อน)
    • ไม่มีชุดไหนใช้ได้เลย → ทิ้งทั้งมือ จั่วใหม่ 7 ใบ และข้ามเทิร์น
3) ไพ่ 3 ใบที่ใช้โจมตีลงกองทิ้ง แล้วจั่วให้ครบ 7

[b][color=#f0b429]ค่าของไพ่[/color][/b]
2–10 = ตามหน้าไพ่    A = 1, 2 หรือ 3    J = 10 หรือ 11    Q = 10 หรือ 12    K = 10 หรือ 13
เกมเลือกค่าที่ทำให้ลงท้ายเลขของอาชีพให้อัตโนมัติ ถ้าได้หลายแบบจะเลือกผลรวมที่มากที่สุด
ตัวอย่าง (จอมเวท ลงท้าย 8/9): K K 9 → 10 + 10 + 9 = 29

[b][color=#f0b429]อาชีพและเลขลงท้าย[/color][/b]
นักฆ่า 0, 1    นักรบ 1, 2    อัศวิน 3, 4    นักบวช 5, 6    นักธนู 7, 8    จอมเวท 8, 9

[b][color=#f0b429]ดอกเดียวกันทั้ง 3 ใบ[/color][/b]
♠ โพธิ์ดำ: ดาเมจ +10% (ปัดขึ้น)
♥ โพธิ์แดง: ฟื้นเลือด 15% ของดาเมจ (ปัดขึ้น) เลือดเกิน 300 ได้
♣ ดอกจิก: ทิ้งไพ่ใบสูงสุดของศัตรู 2 ใบ แล้วศัตรูจั่วใหม่ให้ครบ 7
♦ ข้าวหลามตัด: แลกไพ่ใบต่ำสุดในมือกับใบสูงสุดในกองทิ้ง
ถ้ามีไพ่แต้มเท่ากันหลายใบ ผู้โจมตีเป็นคนเลือก

[b][color=#f0b429]อื่น ๆ[/color][/b]
กองสุ่มหมดเมื่อไหร่ สับกองทิ้งทั้งหมดเป็นกองสุ่มใหม่ทันที"""

signal start_pressed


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
	_build_start()
	_build_pile_view()
	_build_choice()
	_build_select()
	_build_confirm()
	_build_rules()
	_build_game_over()
	game_root.visible = false
	menu_layer.visible = true


func _process(_delta: float) -> void:
	# ปุ่มหลักเต้นเบา ๆ เมื่อกดได้ ให้รู้ว่าต้องกดอะไรต่อ
	for b in [action_btn, giveup_btn, start_btn]:
		if b == null:
			continue
		b.pivot_offset = b.size / 2.0
		if not b.disabled and b.is_visible_in_tree():
			var k := 1.0 + 0.045 * (0.5 + 0.5 * sin(Time.get_ticks_msec() / 160.0))
			b.scale = Vector2(k, k)
		else:
			b.scale = Vector2.ONE


# ================= สไตล์ =================
func _btn_style(bg: Color, border: Color, bw := 3) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 5
	sb.shadow_offset = Vector2(0, 4)
	return sb


## สีปุ่ม: kind = "gold" (ปุ่มหลัก), "blue", "red"
func _style_button(b: Button, kind := "gold", fsize := 20) -> void:
	var c: Array = {"gold": [Color("#f0b429"), Color("#ffcf5a"), Color("#c98d00"), Color("#7a4f01"), Color("#2b1d00")],
		"blue": [Color("#3a7bd5"), Color("#5a95e8"), Color("#2a5fae"), Color("#c9dcff"), Color.WHITE],
		"red": [Color("#d64545"), Color("#ea6161"), Color("#a83232"), Color("#ffd0d0"), Color.WHITE]}[kind]
	b.add_theme_stylebox_override("normal", _btn_style(c[0], c[3]))
	b.add_theme_stylebox_override("hover", _btn_style(c[1], Color.WHITE))
	b.add_theme_stylebox_override("pressed", _btn_style(c[2], c[3]))
	b.add_theme_stylebox_override("disabled", _btn_style(Color("#2c3047"), Color("#3c4160"), 2))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", c[4])
	b.add_theme_color_override("font_hover_color", c[4])
	b.add_theme_color_override("font_pressed_color", c[4])
	b.add_theme_color_override("font_disabled_color", Color("#5c627e"))
	b.add_theme_font_override("font", font_bold)
	b.add_theme_font_size_override("font_size", fsize)


func _make_theme() -> Theme:
	var th := Theme.new()
	th.default_font = font_regular
	th.default_font_size = 18
	th.set_color("font_color", "Label", C_TEXT)
	th.set_color("default_color", "RichTextLabel", C_TEXT)
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(C_PANEL, 0.92)
	panel.border_color = Color("#8a6d2f")
	panel.set_border_width_all(2)
	panel.set_corner_radius_all(14)
	panel.shadow_color = Color(0, 0, 0, 0.4)
	panel.shadow_size = 8
	panel.set_content_margin_all(14)
	th.set_stylebox("panel", "Panel", panel)
	th.set_stylebox("panel", "PanelContainer", panel)
	return th


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), C_BG)
	draw_rect(Rect2(0, 0, 950, 200), Color("#1f1a33"))     # ฝั่งจอมเวท
	draw_rect(Rect2(0, 520, 950, 200), Color("#1a2238"))   # ฝั่งอัศวิน
	draw_rect(Rect2(0, 200, 950, 320), C_ARENA)
	draw_line(Vector2(0, 200), Vector2(950, 200), Color("#8a6d2f"), 2)
	draw_line(Vector2(0, 520), Vector2(950, 520), Color("#8a6d2f"), 2)
	for i in 14:
		var x := 40.0 + i * 68.0
		draw_line(Vector2(x, 205), Vector2(x + 30, 515), Color(1, 1, 1, 0.025), 2)


func _label(parent: Node, text: String, pos: Vector2, fsize := 18, bold := false) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", fsize)
	if bold:
		l.add_theme_font_override("font", font_bold)
	parent.add_child(l)
	return l


func _button(parent: Node, text: String, rect: Rect2, cb: Callable, kind := "gold", fsize := 20) -> Button:
	var b := Button.new()
	b.text = text
	b.position = rect.position
	b.size = rect.size
	b.pressed.connect(cb)
	_style_button(b, kind, fsize)
	parent.add_child(b)
	return b


# ================= สร้าง UI =================
func _build_game_ui() -> void:
	game_root = Control.new()
	game_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	game_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(game_root)

	# ผู้เล่น 0 = ล่าง (อัศวิน), ผู้เล่น 1 = บน (จอมเวท)
	var char_rects := [Rect2(12, 522, 180, 180), Rect2(12, 12, 180, 180)]
	var info_pos := [Vector2(205, 524), Vector2(205, 8)]
	var hand_y := [580.0, 66.0]
	var kinds := ["knight", "mage"]
	var bar_colors := [Color("#e2504c"), Color("#9b5de5")]
	for p in 2:
		var ch := Fighter.new()
		ch.kind = kinds[p]
		ch.facing = 1.0 if p == 0 else -1.0
		ch.position = char_rects[p].position
		ch.size = char_rects[p].size
		ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		game_root.add_child(ch)
		characters.append(ch)

		name_labels.append(_label(game_root, Rules.PLAYER_NAMES[p], info_pos[p], 20, true))
		var bar := ProgressBar.new()
		bar.position = info_pos[p] + Vector2(215, 8)
		bar.size = Vector2(260, 22)
		bar.show_percentage = false
		bar.max_value = Rules.START_HP
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color("#30344d")
		bg.set_corner_radius_all(6)
		bg.border_color = Color("#8a6d2f")
		bg.set_border_width_all(2)
		var fg := StyleBoxFlat.new()
		fg.bg_color = bar_colors[p]
		fg.set_corner_radius_all(6)
		bar.add_theme_stylebox_override("background", bg)
		bar.add_theme_stylebox_override("fill", fg)
		game_root.add_child(bar)
		hp_bars.append(bar)
		hp_labels.append(_label(game_root, "", info_pos[p] + Vector2(485, 2), 20, true))
		var dl := _label(game_root, "", info_pos[p] + Vector2(590, 4), 17, true)
		dl.add_theme_color_override("font_color", C_GOLD)
		digit_labels.append(dl)

		var hr := Control.new()
		hr.position = Vector2(205, hand_y[p])
		hr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		game_root.add_child(hr)
		hand_roots.append(hr)

	draw_view = CardView.new()
	draw_view.face_up = false
	draw_view.position = Vector2(215, 228)
	draw_view.size = CARD_SIZE
	draw_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game_root.add_child(draw_view)
	draw_label = _label(game_root, "", Vector2(212, 348), 15)
	discard_view = CardView.new()
	discard_view.position = Vector2(315, 228)
	discard_view.size = CARD_SIZE
	discard_view.clickable = true
	discard_view.tooltip_text = "คลิกเพื่อดูกองทิ้งทั้งหมด"
	discard_view.clicked.connect(func(_v): _open_pile())
	game_root.add_child(discard_view)
	discard_label = _label(game_root, "", Vector2(312, 348), 15)
	pile_btn = _button(game_root, "ดูกองทิ้ง", Rect2(207, 384, 198, 48), _open_pile, "blue", 18)

	var info_panel := Panel.new()
	info_panel.position = Vector2(420, 212)
	info_panel.size = Vector2(520, 212)
	game_root.add_child(info_panel)
	info = RichTextLabel.new()
	info.bbcode_enabled = true
	info.position = Vector2(14, 10)
	info.size = Vector2(492, 194)
	info.add_theme_font_size_override("normal_font_size", 17)
	info.add_theme_font_size_override("bold_font_size", 18)
	info.add_theme_font_override("bold_font", font_bold)
	info_panel.add_child(info)

	action_btn = _button(game_root, "ทิ้ง 2 ใบ", Rect2(420, 438, 240, 66), _on_action, "gold", 24)
	hint_btn = _button(game_root, "คำใบ้", Rect2(672, 438, 120, 66), _on_hint, "blue", 20)
	giveup_btn = _button(game_root, "ทิ้งทั้งมือ", Rect2(804, 438, 136, 66), _on_giveup, "red", 19)
	pile_btn.position.y = 438
	pile_btn.size.y = 66

	var log_panel := Panel.new()
	log_panel.position = Vector2(960, 12)
	log_panel.size = Vector2(308, 696)
	game_root.add_child(log_panel)
	_button(log_panel, "กติกา", Rect2(12, 10, 166, 48), func(): rules_layer.visible = true, "gold", 20)
	_button(log_panel, "เมนู", Rect2(188, 10, 108, 48), _on_menu, "blue", 18)
	var lt := _label(log_panel, "บันทึกการต่อสู้", Vector2(16, 68), 18, true)
	lt.add_theme_color_override("font_color", C_GOLD)
	log_box = RichTextLabel.new()
	log_box.bbcode_enabled = true
	log_box.scroll_following = true
	log_box.position = Vector2(12, 100)
	log_box.size = Vector2(288, 584)
	log_box.add_theme_font_size_override("normal_font_size", 14)
	log_panel.add_child(log_box)

	banner = Label.new()
	banner.position = Vector2(0, 318)
	banner.size = Vector2(950, 70)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_theme_font_override("font", font_bold)
	banner.add_theme_font_size_override("font_size", 46)
	banner.add_theme_color_override("font_color", C_GOLD)
	banner.add_theme_color_override("font_outline_color", Color("#0b0d18"))
	banner.add_theme_constant_override("outline_size", 14)
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.modulate.a = 0.0
	game_root.add_child(banner)


func _overlay() -> Control:
	var layer := Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(layer)
	var dimmer := ColorRect.new()
	dimmer.color = Color(0.03, 0.03, 0.08, 0.7)
	dimmer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dimmer)
	return layer


func _centered_label(parent: Node, text: String, y: float, w: float, fsize: int, bold := true) -> Label:
	var l := _label(parent, text, Vector2(0, y), fsize, bold)
	l.size = Vector2(w, fsize * 1.6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _build_menu() -> void:
	menu_layer = _overlay()
	var panel := Panel.new()
	panel.position = Vector2(240, 50)
	panel.size = Vector2(800, 620)
	menu_layer.add_child(panel)
	var title := _centered_label(panel, "CARD BATTLE", 16, 800, 52)
	title.add_theme_color_override("font_color", C_GOLD)
	_centered_label(panel, "เลือก 1 ใน 6 อาชีพ แล้วมาประลองกัน", 86, 800, 22)
	for i in Rules.CLASSES.size():
		var ch := Fighter.new()
		ch.kind = Rules.CLASSES[i].id
		ch.facing = 1.0 if i < 3 else -1.0
		ch.position = Vector2(28 + i * 124, 124)
		ch.size = Vector2(124, 124)
		ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(ch)
	var rules := RichTextLabel.new()
	rules.bbcode_enabled = true
	rules.position = Vector2(50, 282)
	rules.size = Vector2(700, 230)
	rules.add_theme_font_size_override("normal_font_size", 16)
	rules.add_theme_font_override("bold_font", font_bold)
	rules.text = ("[b][color=#f0b429]วิธีเล่นแบบย่อ[/color][/b]\n"
		+ "• ทุกเทิร์น: ทิ้ง 2 ใบ (บังคับ) จั่วใหม่ แล้วเลือก 3 ใบที่ผลรวมลงท้ายด้วยเลขของอาชีพตัวเอง เพื่อโจมตี\n"
		+ "• A = 1/2/3, J = 10/11, Q = 10/12, K = 10/13 เกมเลือกค่าที่ดีที่สุดให้เอง\n"
		+ "• ตอง โจมตีได้ทันที แรง 30 + ค่าไพ่   • เรียงที่ใช้ได้ เลือด +5 ถ้าใช้ไม่ได้ ทิ้งจั่วใหม่ได้\n"
		+ "• ดอกเดียวกัน 3 ใบ: ♠ ดาเมจ +10%   ♥ ฮีล 15%   ♣ ทิ้งไพ่สูงสุดศัตรู 2 ใบ   ♦ แลกไพ่กับกองทิ้ง\n"
		+ "• ใครเลือด 300 หมดก่อนแพ้!   [color=#9aa0b8](อ่านกติกาเต็มได้ที่ปุ่ม กติกา)[/color]")
	panel.add_child(rules)
	_button(panel, "เล่น 2 คน (สลับกัน)", Rect2(40, 530, 280, 66), func(): _start_game(false), "gold", 22)
	_button(panel, "เล่นกับบอท", Rect2(336, 530, 250, 66), func(): _start_game(true), "gold", 22)
	_button(panel, "กติกา", Rect2(602, 530, 158, 66), func(): rules_layer.visible = true, "blue", 22)


func _build_start() -> void:
	start_layer = _overlay()
	var panel := Panel.new()
	panel.position = Vector2(240, 110)
	panel.size = Vector2(800, 500)
	start_layer.add_child(panel)
	start_title = _centered_label(panel, "จับไพ่คนละ 1 ใบ เพื่อดูว่าใครได้เริ่มก่อน", 18, 800, 26)
	start_title.add_theme_color_override("font_color", C_GOLD)
	_centered_label(panel, "ใครได้แต้มสูงกว่าเริ่มก่อน (A=1 … K=13) ถ้าเสมอจับใหม่", 62, 800, 17, false).add_theme_color_override("font_color", C_MUTED)
	for p in 2:
		var x := 130.0 + p * 360.0
		var nm := _label(panel, Rules.PLAYER_NAMES[p], Vector2(x - 20, 104), 22, true)
		nm.size = Vector2(220, 34)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		start_name_labels.append(nm)
		var v := CardView.new()
		v.position = Vector2(x + 31, 146)
		v.size = Vector2(118, 167)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(v)
		start_cards.append(v)
		var lab := _label(panel, "", Vector2(x, 320), 20, true)
		lab.size = Vector2(180, 32)
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		start_card_labels.append(lab)
	var vs := _label(panel, "VS", Vector2(372, 200), 40, true)
	vs.add_theme_color_override("font_color", C_GOLD)
	start_result = RichTextLabel.new()
	start_result.bbcode_enabled = true
	start_result.position = Vector2(40, 360)
	start_result.size = Vector2(720, 70)
	start_result.add_theme_font_size_override("normal_font_size", 19)
	start_result.add_theme_font_size_override("bold_font_size", 20)
	start_result.add_theme_font_override("bold_font", font_bold)
	panel.add_child(start_result)
	start_btn = _button(panel, "เริ่มเล่น!", Rect2(275, 424, 250, 60), func(): start_pressed.emit(), "gold", 24)
	start_layer.visible = false


func _build_pile_view() -> void:
	pile_layer = _overlay()
	var panel := Panel.new()
	panel.position = Vector2(140, 50)
	panel.size = Vector2(1000, 620)
	pile_layer.add_child(panel)
	pile_title = _centered_label(panel, "", 14, 1000, 24)
	pile_title.add_theme_color_override("font_color", C_GOLD)
	_centered_label(panel, "เรียงจากใบล่าสุด (ซ้ายบน) ไปใบเก่าสุด", 52, 1000, 15, false).add_theme_color_override("font_color", C_MUTED)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(24, 88)
	scroll.size = Vector2(952, 450)
	panel.add_child(scroll)
	pile_grid = GridContainer.new()
	pile_grid.columns = 13
	pile_grid.add_theme_constant_override("h_separation", 8)
	pile_grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(pile_grid)
	_button(panel, "ปิด", Rect2(420, 548, 160, 56), func(): pile_layer.visible = false, "gold", 22)
	pile_layer.visible = false


func _open_pile() -> void:
	if gs == null:
		return
	for c in pile_grid.get_children():
		c.queue_free()
	var pile: Array = gs.discard_pile.duplicate()
	pile.reverse()
	pile_title.text = "กองทิ้ง %d ใบ" % pile.size()
	for card in pile:
		var v := CardView.new()
		v.card = card
		v.custom_minimum_size = Vector2(64, 90)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pile_grid.add_child(v)
	pile_layer.visible = true


func _build_choice() -> void:
	choice_layer = _overlay()
	var panel := Panel.new()
	panel.position = Vector2(240, 220)
	panel.size = Vector2(700, 260)
	choice_layer.add_child(panel)
	choice_title = _centered_label(panel, "", 16, 700, 22)
	choice_title.add_theme_color_override("font_color", C_GOLD)
	choice_row = HBoxContainer.new()
	choice_row.position = Vector2(20, 90)
	choice_row.size = Vector2(660, 130)
	choice_row.alignment = BoxContainer.ALIGNMENT_CENTER
	choice_row.add_theme_constant_override("separation", 14)
	panel.add_child(choice_row)
	choice_layer.visible = false


func _build_select() -> void:
	select_layer = _overlay()
	var panel := Panel.new()
	panel.position = Vector2(80, 24)
	panel.size = Vector2(1120, 672)
	select_layer.add_child(panel)
	select_title = _centered_label(panel, "", 12, 1120, 28)
	select_title.add_theme_color_override("font_color", C_GOLD)
	_centered_label(panel, "แต่ละอาชีพโจมตีได้เมื่อผลรวม 3 ใบลงท้ายด้วยเลขของตัวเอง", 56, 1120, 17, false).add_theme_color_override("font_color", C_MUTED)
	for i in Rules.CLASSES.size():
		var c: Dictionary = Rules.CLASSES[i]
		var b := Button.new()
		b.position = Vector2(40 + (i % 3) * 352, 96 + int(i / 3) * 282)
		b.size = Vector2(336, 268)
		_style_button(b, "blue", 18)
		var n := _btn_style(Color("#1d2240"), Color("#3c4a80"), 2)
		var h := _btn_style(Color("#27305a"), C_GOLD, 3)
		b.add_theme_stylebox_override("normal", n)
		b.add_theme_stylebox_override("hover", h)
		b.add_theme_stylebox_override("pressed", h)
		b.pressed.connect(func(): class_picked.emit(c.id))
		panel.add_child(b)
		var ch := Fighter.new()
		ch.kind = c.id
		ch.facing = 1.0
		ch.position = Vector2(88, 4)
		ch.size = Vector2(160, 160)
		ch.is_turn = true
		ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(ch)
		var nm := _centered_label(b, c.name, 164, 336, 24)
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var dg := _centered_label(b, "ลงท้าย %s" % Rules.digits_text(c.digits), 200, 336, 20)
		dg.add_theme_color_override("font_color", C_GOLD)
		dg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ds := _centered_label(b, c.desc, 232, 336, 15, false)
		ds.add_theme_color_override("font_color", C_MUTED)
		ds.mouse_filter = Control.MOUSE_FILTER_IGNORE
	select_layer.visible = false


func _build_confirm() -> void:
	confirm_layer = _overlay()
	var panel := Panel.new()
	panel.position = Vector2(290, 230)
	panel.size = Vector2(600, 250)
	confirm_layer.add_child(panel)
	var title := _centered_label(panel, "ยืนยันทิ้งไพ่เรียง?", 16, 600, 24)
	title.add_theme_color_override("font_color", C_GOLD)
	confirm_text = RichTextLabel.new()
	confirm_text.bbcode_enabled = true
	confirm_text.position = Vector2(30, 66)
	confirm_text.size = Vector2(540, 90)
	confirm_text.add_theme_font_size_override("normal_font_size", 18)
	confirm_text.add_theme_font_override("bold_font", font_bold)
	panel.add_child(confirm_text)
	_button(panel, "ยืนยัน ทิ้งแล้วจั่วใหม่", Rect2(40, 166, 300, 62), _on_confirm_redraw, "gold", 20)
	_button(panel, "ยกเลิก", Rect2(360, 166, 200, 62), func(): confirm_layer.visible = false, "blue", 20)
	confirm_layer.visible = false


func _build_rules() -> void:
	rules_layer = _overlay()
	var panel := Panel.new()
	panel.position = Vector2(140, 30)
	panel.size = Vector2(1000, 660)
	rules_layer.add_child(panel)
	var title := _centered_label(panel, "กติกา", 12, 1000, 28)
	title.add_theme_color_override("font_color", C_GOLD)
	var txt := RichTextLabel.new()
	txt.bbcode_enabled = true
	txt.position = Vector2(36, 62)
	txt.size = Vector2(928, 520)
	txt.add_theme_font_size_override("normal_font_size", 17)
	txt.add_theme_font_size_override("bold_font_size", 18)
	txt.add_theme_font_override("bold_font", font_bold)
	txt.text = RULES_TEXT
	panel.add_child(txt)
	_button(panel, "ปิด", Rect2(420, 590, 160, 56), func(): rules_layer.visible = false, "gold", 22)
	rules_layer.visible = false


func _build_game_over() -> void:
	over_layer = _overlay()
	var panel := Panel.new()
	panel.position = Vector2(390, 220)
	panel.size = Vector2(500, 260)
	over_layer.add_child(panel)
	over_title = _centered_label(panel, "", 40, 500, 40)
	over_title.add_theme_color_override("font_color", C_GOLD)
	_button(panel, "เล่นอีกครั้ง", Rect2(40, 160, 200, 62), func(): _begin_game(chosen_classes), "gold", 22)
	_button(panel, "กลับเมนู", Rect2(260, 160, 200, 62), _on_menu, "blue", 22)
	over_layer.visible = false


# ================= เริ่มเกมทีละขั้น =================
## เลือกโหมด -> เลือกอาชีพ -> เริ่มเกม
func _start_game(bot: bool) -> void:
	vs_bot = bot
	menu_layer.visible = false
	over_layer.visible = false
	select_title.text = "ผู้เล่น 1 เลือกอาชีพ" if not bot else "เลือกอาชีพของคุณ"
	select_layer.visible = true
	var c0: String = await class_picked
	var c1: String
	if bot:
		var others: Array = Rules.CLASSES.map(func(c): return c.id).filter(func(i): return i != c0)
		c1 = others[randi() % others.size()]
	else:
		select_title.text = "ผู้เล่น 2 เลือกอาชีพ"
		c1 = await class_picked
	select_layer.visible = false
	_begin_game([c0, c1])


func _begin_game(cls: Array) -> void:
	chosen_classes = cls
	var bot := vs_bot
	gs = GameState.new()
	gs.set_classes(cls[0], cls[1])
	var my_gs := gs
	var setup := gs.setup()
	for p in 2:
		characters[p].kind = cls[p]
		start_name_labels[p].text = gs.names[p]
		digit_labels[p].text = "ลงท้าย %s" % Rules.digits_text(gs.digits[p])
	selected.clear()
	hint_combo.clear()
	new_cards.clear()
	bot_msg = ""
	last_action = ""
	name_labels[0].text = gs.names[0] + (" (คุณ)" if bot else " (P1)")
	name_labels[1].text = gs.names[1] + (" (บอท)" if bot else " (P2)")
	for ch in characters:
		ch.mood = Fighter.Mood.IDLE
	menu_layer.visible = false
	over_layer.visible = false
	choice_layer.visible = false
	pile_layer.visible = false
	game_root.visible = true
	busy = true
	intro_running = true

	# ขั้นที่ 1: แจกไพ่คนละ 7 ใบ
	deal_shown = 0
	_refresh()
	info.text = "[b]เตรียมเกม[/b]\nสับไพ่ 52 ใบ แล้วแจกให้คนละ %d ใบ\n[color=#9aa0b8]ไพ่ทั้งสองฝั่งเปิดหน้าให้เห็นกันหมด[/color]" % Rules.HAND_SIZE
	await get_tree().create_timer(0.6).timeout
	for k in Rules.HAND_SIZE:
		if gs != my_gs:
			return
		deal_shown = k + 1
		_refresh_hands_only()
		await get_tree().create_timer(0.22).timeout
	await get_tree().create_timer(0.6).timeout
	if gs != my_gs:
		return

	# ขั้นที่ 2: จับไพ่เลือกคนเริ่ม
	start_layer.visible = true
	start_btn.visible = false
	for r in setup.rounds:
		start_result.text = ""
		for p in 2:
			start_cards[p].face_up = false
			start_cards[p].card = r[p]
			start_card_labels[p].text = ""
		await get_tree().create_timer(0.8).timeout
		for p in 2:
			if gs != my_gs:
				return
			start_cards[p].face_up = true
			start_card_labels[p].text = "%s  =  %d แต้ม" % [GameState.card_text(r[p]), r[p].rank]
			await get_tree().create_timer(0.7).timeout
		var a: int = r[0].rank
		var b: int = r[1].rank
		if a == b:
			start_result.text = "[center][b]เสมอ! (%d = %d)[/b]\nทิ้งไพ่ทั้งสองใบลงกองทิ้ง แล้วจับใหม่[/center]" % [a, b]
			await get_tree().create_timer(1.8).timeout
		else:
			var first: int = setup.first
			start_result.text = "[center][b][color=#f0b429]%s เริ่มก่อน![/color][/b]  เพราะ %d มากกว่า %d\n[color=#9aa0b8]ไพ่ที่จับทั้ง 2 ใบลงกองทิ้ง[/color][/center]" % [
				gs.names[first], max(a, b), min(a, b)]
	if gs != my_gs:
		return
	start_btn.visible = true
	await start_pressed
	if gs != my_gs:
		return
	start_layer.visible = false
	intro_running = false
	busy = false
	_next_turn()


## เริ่มเทิร์นใหม่: ขึ้นป้ายบอกว่าตาใคร แล้วให้บอทเล่นถ้าเป็นตาบอท
func _next_turn() -> void:
	new_cards.clear()
	bot_msg = ""
	_refresh()
	if gs.phase == GameState.Phase.GAME_OVER:
		return
	var who: String = gs.names[gs.current]
	_show_banner("เทิร์นของ%s" % who + (" (บอท)" if not _is_human_turn() else ""))
	_maybe_bot()


func _show_banner(text: String) -> void:
	banner.text = text
	var tw := create_tween()
	banner.modulate.a = 0.0
	tw.tween_property(banner, "modulate:a", 1.0, 0.2)
	tw.tween_interval(0.9)
	tw.tween_property(banner, "modulate:a", 0.0, 0.35)


func _is_human_turn() -> bool:
	return not (vs_bot and gs.current == 1)


func _refresh() -> void:
	for p in 2:
		hp_bars[p].max_value = max(Rules.START_HP, gs.hp[p])
		hp_bars[p].value = gs.hp[p]
		hp_labels[p].text = "❤ %d" % gs.hp[p]
		var active: bool = gs.current == p and gs.phase != GameState.Phase.GAME_OVER and not intro_running
		characters[p].is_turn = active
		name_labels[p].add_theme_color_override("font_color", C_GOLD if active else C_TEXT)
	_refresh_hands_only()
	var shown_draw := gs.draw_pile.size() + (2 * Rules.HAND_SIZE - 2 * deal_shown)
	draw_label.text = "กองสุ่ม %d" % shown_draw
	var show_discard := not intro_running and not gs.discard_pile.is_empty()
	discard_label.text = "กองทิ้ง %d" % (gs.discard_pile.size() if not intro_running else 0)
	discard_view.visible = show_discard
	pile_btn.disabled = not show_discard
	if show_discard:
		discard_view.card = gs.discard_pile.back()
	log_box.text = "\n".join(gs.log_lines.slice(max(0, gs.log_lines.size() - 80))) if not intro_running else ""
	_update_info()


func _refresh_hands_only() -> void:
	for p in 2:
		_build_hand(p)


func _build_hand(p: int) -> void:
	var root: Control = hand_roots[p]
	for c in root.get_children():
		c.queue_free()
	var hand: Array = gs.hands[p]
	var mine := gs.current == p and _is_human_turn() and not busy \
		and gs.phase in [GameState.Phase.DISCARD, GameState.Phase.ATTACK]
	var n: int = min(hand.size(), deal_shown)
	for i in n:
		var v := CardView.new()
		v.card = hand[i]
		v.position = Vector2(i * CARD_GAP, 0)
		v.size = CARD_SIZE
		v.clickable = mine
		v.selected = gs.current == p and i in selected and not intro_running
		v.highlight = mine and i in hint_combo
		v.is_new = gs.current == p and hand[i] in new_cards
		v.dim = gs.current != p and not intro_running
		v.set_meta("index", i)
		v.clicked.connect(_on_card_clicked)
		root.add_child(v)


func _cards_text(idx: Array) -> String:
	var t: Array = []
	for i in idx:
		t.append(GameState.card_text(gs.hands[gs.current][i]))
	return ", ".join(t)


func _update_info() -> void:
	if intro_running:
		action_btn.disabled = true
		hint_btn.disabled = true
		giveup_btn.disabled = true
		return
	var who: String = gs.names[gs.current]
	var t := ""
	if gs.phase == GameState.Phase.GAME_OVER:
		info.text = "[b]จบเกม![/b] %s ชนะ!" % gs.names[gs.winner]
		action_btn.disabled = true
		hint_btn.disabled = true
		giveup_btn.disabled = true
		return
	var human := _is_human_turn() and not busy
	t = "[b][color=#f0b429]เทิร์นที่ %d — %s[/color][/b]\n" % [gs.turn_number, who]
	if not _is_human_turn():
		t += bot_msg if bot_msg != "" else "บอทกำลังคิด..."
	elif gs.phase == GameState.Phase.DISCARD:
		t += "[b]ขั้นที่ 1:[/b] เลือกไพ่ %d ใบเพื่อทิ้ง (บังคับ) แล้วกดปุ่ม [b]ทิ้ง[/b]\nเลือกแล้ว %d/%d" % [Rules.DISCARD_PER_TURN, selected.size(), Rules.DISCARD_PER_TURN]
	elif gs.phase == GameState.Phase.ATTACK:
		var combos := GameState.find_valid_combos(gs.hands[gs.current], gs.digits[gs.current])
		if not new_cards.is_empty():
			var nt: Array = []
			for c in new_cards:
				nt.append(GameState.card_text(c))
			t += "[color=#9aa0b8]จั่วได้: %s[/color]\n" % ", ".join(nt)
		var straights := GameState.find_straight_redraws(gs.hands[gs.current], gs.digits[gs.current])
		if combos.is_empty():
			t += "[color=#ff7b7b]ไม่มีชุดไหนโจมตีได้เลย[/color]\n"
			if not straights.is_empty():
				t += "แต่มีไพ่เรียง เลือก 3 ใบเรียงแล้วกด [b]ทิ้งเรียง จั่วใหม่[/b] ได้ (ไม่เสียเทิร์น)\nหรือกด [b]ทิ้งทั้งมือ[/b] เพื่อจั่วใหม่และข้ามเทิร์น"
			else:
				t += "ต้องกด [b]ทิ้งทั้งมือ[/b] จั่วใหม่และข้ามเทิร์น"
		else:
			t += "[b]ขั้นที่ 2:[/b] เลือก 3 ใบโจมตี: ลงท้าย %s, ตอง หรือเรียง (มี %d ชุดที่ทำได้)\n" % [Rules.digits_text(gs.digits[gs.current]), combos.size()]
		if selected.size() == 3:
			var cards: Array = []
			for i in selected:
				cards.append(gs.hands[gs.current][i])
			var ev := GameState.evaluate(cards, gs.digits[gs.current])
			if ev.valid:
				t += "[color=#5ee0a0]%s ✔ ดาเมจ [b]%d[/b][/color]" % [GameState.explain(cards, ev), ev.damage]
				if ev.self_heal > 0:
					t += " [color=#ff9bb0]ฮีล +%d[/color]" % ev.self_heal
				for n in ev.notes:
					t += "\n✦ " + n
			elif ev.straight_redraw:
				t += "[color=#ffcf5a]ไพ่เรียงแต่ลงท้าย %s ไม่ได้ (รวม %d)[/color]\nกด [b]ทิ้งเรียง จั่วใหม่[/b] เพื่อทิ้ง 3 ใบนี้แล้วจั่วใหม่ ไม่เสียเทิร์น" % [Rules.digits_text(gs.digits[gs.current]), ev.sum]
			else:
				t += "[color=#ff7b7b]รวม %d ✘ ลงท้าย %s ไม่ได้ ไม่ใช่ตองหรือเรียง[/color]" % [ev.sum, Rules.digits_text(gs.digits[gs.current])]
		elif not combos.is_empty():
			t += "เลือกแล้ว %d/3" % selected.size()
	if last_action != "" and gs.phase == GameState.Phase.DISCARD:
		t += "\n\n[color=#9aa0b8]เทิร์นก่อน: %s[/color]" % last_action
	info.text = t

	action_btn.text = ("ทิ้ง %d ใบ" % Rules.DISCARD_PER_TURN) if gs.phase == GameState.Phase.DISCARD else "⚔ โจมตี!"
	var can_act := false
	if human and gs.phase == GameState.Phase.DISCARD:
		can_act = selected.size() == Rules.DISCARD_PER_TURN
	elif human and gs.phase == GameState.Phase.ATTACK and selected.size() == 3:
		var cs: Array = []
		for i in selected:
			cs.append(gs.hands[gs.current][i])
		var e2 := GameState.evaluate(cs, gs.digits[gs.current])
		can_act = e2.valid or e2.straight_redraw
		if e2.straight_redraw:
			action_btn.text = "ทิ้งเรียง จั่วใหม่"
	action_btn.disabled = not can_act
	hint_btn.disabled = not (human and gs.phase == GameState.Phase.ATTACK)
	giveup_btn.disabled = not (human and gs.phase == GameState.Phase.ATTACK
		and GameState.find_valid_combos(gs.hands[gs.current], gs.digits[gs.current]).is_empty())


# ================= การกระทำ =================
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
	var b := Bot.best_attack(gs.hands[gs.current], gs.digits[gs.current])
	if b.is_empty():
		var st := GameState.find_straight_redraws(gs.hands[gs.current], gs.digits[gs.current])
		if not st.is_empty():
			b = st[0]
	hint_combo = b
	selected = b.duplicate()
	_refresh()


func _on_action() -> void:
	if busy:
		return
	if gs.phase == GameState.Phase.DISCARD:
		_do_discard(selected.duplicate())
	elif gs.phase == GameState.Phase.ATTACK:
		var cs: Array = []
		for i in selected:
			cs.append(gs.hands[gs.current][i])
		if GameState.evaluate(cs, gs.digits[gs.current]).straight_redraw:
			_ask_redraw(selected.duplicate())
		else:
			_do_attack(selected.duplicate())


func _ask_redraw(idx: Array) -> void:
	pending_redraw = idx
	confirm_text.text = "[center]ทิ้ง [b]%s[/b] ลงกองทิ้ง\nแล้วจั่วใหม่ 3 ใบ เพื่อเลือกโจมตีใหม่ (ไม่เสียเทิร์น)[/center]" % _cards_text(idx)
	confirm_layer.visible = true


func _on_confirm_redraw() -> void:
	confirm_layer.visible = false
	_do_redraw(pending_redraw)


func _do_redraw(idx: Array) -> bool:
	var before: Array = gs.hands[gs.current].duplicate()
	if not gs.redraw_straight(idx):
		return false
	new_cards.clear()
	for c in gs.hands[gs.current]:
		if not (c in before):
			new_cards.append(c)
	selected.clear()
	hint_combo.clear()
	_refresh()
	return true


func _on_giveup() -> void:
	if busy:
		return
	_do_giveup()


func _do_discard(idx: Array) -> bool:
	var before: Array = gs.hands[gs.current].duplicate()
	if not gs.discard_cards(idx):
		return false
	new_cards.clear()
	for c in gs.hands[gs.current]:
		if not (c in before):
			new_cards.append(c)
	selected.clear()
	hint_combo.clear()
	_refresh()
	return true


func _do_giveup() -> void:
	var p := gs.current
	var my_gs := gs
	if gs.give_up_hand():
		last_action = "%s ไม่มีชุดโจมตี ทิ้งทั้งมือและข้ามเทิร์น" % gs.names[p]
		characters[p].set_mood(Fighter.Mood.SAD, 1.5)
		_float_text(p, "ข้ามเทิร์น", Color("#b8bdd6"))
		selected.clear()
		hint_combo.clear()
		busy = true
		_refresh()
		await get_tree().create_timer(1.0).timeout
		if gs != my_gs:
			return
		busy = false
		_next_turn()


func _do_attack(idx: Array) -> void:
	var me := gs.current
	var foe := 1 - me
	var my_gs := gs
	var res := gs.attack(idx)
	if res.is_empty():
		return
	var ct: Array = []
	for c in res.cards:
		ct.append(GameState.card_text(c))
	last_action = "%s โจมตีด้วย %s (%s) ดาเมจ %d" % [gs.names[me], " ".join(ct), GameState.explain(res.cards, res.eval), res.damage]
	if res.healed > 0:
		last_action += " ฮีล +%d" % res.healed
	busy = true
	selected.clear()
	hint_combo.clear()
	new_cards.clear()
	_refresh()
	characters[me].do_attack()
	var fx_kind: String = Rules.class_by_id(gs.classes[me]).fx
	var fx := AttackFx.new()
	game_root.add_child(fx)
	var a_ch: Control = characters[me]
	var d_ch: Control = characters[foe]
	fx.play(fx_kind, a_ch.position + a_ch.size * Vector2(0.6, 0.5), d_ch.position + d_ch.size * Vector2(0.5, 0.55))
	await get_tree().create_timer(AttackFx.impact_time(fx_kind)).timeout
	characters[foe].hurt()
	_float_text(foe, "-%d" % res.damage, Color("#ff4d4d"), 46)
	if res.eval.flush_suit != -1:
		_float_text(me, ["♠ พลังโจมตีเพิ่ม!", "♥ ฟื้นพลัง!", "♣ ทำลายไพ่ศัตรู!", "♦ แลกไพ่!"][res.eval.flush_suit], Color("#c9a8ff"), 22, Vector2(0, -40))
	if res.healed > 0:
		await get_tree().create_timer(0.4).timeout
		characters[me].set_mood(Fighter.Mood.HAPPY, 1.2)
		_float_text(me, "+%d" % res.healed, Color("#5ee0a0"), 38)
	await get_tree().create_timer(0.8).timeout
	if gs != my_gs:
		return
	busy = false
	if res.game_over:
		characters[me].set_mood(Fighter.Mood.HAPPY, 9999)
		characters[foe].set_mood(Fighter.Mood.SAD, 9999)
		_refresh()
		over_title.text = "%s ชนะ!" % gs.names[me]
		over_layer.visible = true
		return
	_refresh()
	_handle_choice()


## ถ้ามีไพ่แต้มเท่ากันให้เลือก (ดอกจิก/ข้าวหลามตัด)
func _handle_choice() -> void:
	if gs.phase != GameState.Phase.CHOOSE:
		choice_layer.visible = false
		_next_turn()
		return
	if not _is_human_turn():
		var my_gs := gs
		var pick := Bot.choose_card(gs.pending_choice, gs.hands[gs.current])
		bot_msg = "%s\nบอทเลือก: [b]%s[/b]" % [gs.pending_choice.prompt, GameState.card_text(pick)]
		busy = true
		_refresh()
		await get_tree().create_timer(BOT_STEP).timeout
		if gs != my_gs:
			return
		busy = false
		gs.choose(pick)
		_handle_choice()
		return
	choice_title.text = "%s: %s" % [gs.names[gs.current], gs.pending_choice.prompt]
	for c in choice_row.get_children():
		c.queue_free()
	for card in gs.pending_choice.cards:
		var v := CardView.new()
		v.card = card
		v.custom_minimum_size = CARD_SIZE
		v.clickable = true
		v.clicked.connect(func(view: CardView):
			gs.choose(view.card)
			_handle_choice())
		choice_row.add_child(v)
	choice_layer.visible = true


## บอทเล่นทีละขั้น พร้อมบอกว่าเลือกอะไร
func _maybe_bot() -> void:
	if not vs_bot or gs.current != 1 or gs.phase == GameState.Phase.GAME_OVER:
		return
	var my_gs := gs
	busy = true
	bot_msg = "กำลังคิดว่าจะทิ้งใบไหน..."
	_refresh()
	await get_tree().create_timer(BOT_STEP).timeout
	if gs != my_gs:
		return
	# ขั้นที่ 1: เลือกทิ้ง
	var discard := Bot.choose_discard(gs.hands[1], gs.digits[1])
	selected = discard.duplicate()
	bot_msg = "[b]ขั้นที่ 1:[/b] เลือกทิ้ง [b]%s[/b]\n[color=#9aa0b8](เก็บใบที่รวมโจมตีได้ดีไว้)[/color]" % _cards_text(discard)
	_refresh()
	await get_tree().create_timer(BOT_STEP).timeout
	if gs != my_gs:
		return
	_do_discard(discard)
	var nt: Array = []
	for c in new_cards:
		nt.append(GameState.card_text(c))
	bot_msg = "ทิ้งแล้ว จั่วใหม่ได้ [b]%s[/b]" % ", ".join(nt)
	_refresh()
	await get_tree().create_timer(BOT_STEP).timeout
	if gs != my_gs:
		return
	# ขั้นที่ 2: เลือกโจมตี (ถ้าไม่มีชุดแต่มีไพ่เรียง ทิ้งเรียงแล้วจั่วใหม่)
	var combo := Bot.best_attack(gs.hands[1], gs.digits[1])
	while combo.is_empty():
		var st := GameState.find_straight_redraws(gs.hands[1], gs.digits[1])
		if st.is_empty():
			break
		selected = st[0].duplicate()
		bot_msg = "ไม่มีชุดโจมตี แต่มีไพ่เรียง [b]%s[/b]\nที่ลงท้ายเลขของตัวเองไม่ได้ → ทิ้งแล้วจั่วใหม่ (ไม่เสียเทิร์น)" % _cards_text(st[0])
		_refresh()
		await get_tree().create_timer(BOT_STEP).timeout
		if gs != my_gs:
			return
		_do_redraw(st[0])
		var nt2: Array = []
		for c in new_cards:
			nt2.append(GameState.card_text(c))
		bot_msg = "จั่วใหม่ได้ [b]%s[/b]" % ", ".join(nt2)
		_refresh()
		await get_tree().create_timer(BOT_STEP).timeout
		if gs != my_gs:
			return
		combo = Bot.best_attack(gs.hands[1], gs.digits[1])
	if combo.is_empty():
		bot_msg = "[color=#ff7b7b]ไม่มีชุดไหนรวมได้ลงท้าย %s[/color]" % Rules.digits_text(gs.digits[1]) + "\nต้องทิ้งทั้งมือ จั่วใหม่ และข้ามเทิร์น"
		_refresh()
		await get_tree().create_timer(BOT_STEP).timeout
		if gs != my_gs:
			return
		busy = false
		_do_giveup()
		return
	var cards: Array = []
	for i in combo:
		cards.append(gs.hands[1][i])
	var ev := GameState.evaluate(cards, gs.digits[gs.current])
	selected = combo.duplicate()
	bot_msg = "[b]ขั้นที่ 2:[/b] โจมตีด้วย [b]%s[/b]\n%s → ดาเมจ [b]%d[/b]" % [
		_cards_text(combo), GameState.explain(cards, ev), ev.damage]
	for n in ev.notes:
		bot_msg += "\n✦ " + n
	_refresh()
	await get_tree().create_timer(BOT_STEP * 1.2).timeout
	if gs != my_gs:
		return
	busy = false
	_do_attack(combo)


func _float_text(p: int, text: String, col: Color, fsize := 32, extra := Vector2.ZERO) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font_bold)
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color("#0b0d18"))
	l.add_theme_constant_override("outline_size", 10)
	var ch: Control = characters[p]
	l.position = ch.position + Vector2(ch.size.x * 0.5 - 30, ch.size.y * 0.2) + extra
	game_root.add_child(l)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 60, 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 1.2).set_delay(0.5)
	tw.chain().tween_callback(l.queue_free)


func _on_menu() -> void:
	game_root.visible = false
	over_layer.visible = false
	choice_layer.visible = false
	start_layer.visible = false
	pile_layer.visible = false
	confirm_layer.visible = false
	select_layer.visible = false
	menu_layer.visible = true
	gs = GameState.new()
	gs.setup()
	intro_running = false
	busy = false
