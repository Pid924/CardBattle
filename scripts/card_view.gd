class_name CardView
extends Control
## การ์ด 1 ใบ วาดด้วยโค้ด

signal clicked(view: CardView)

const RED := Color("#e8505b")
const DARK := Color("#3d3553")

var card: Dictionary = {}
var face_up := true
var selected := false
var highlight := false     ## ไฮไลต์คำใบ้
var clickable := false
var dim := false
var is_new := false        ## ป้าย "ใหม่" สำหรับไพ่ที่เพิ่งจั่ว
var _hover := false
var _lift := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(func(): _hover = true)
	mouse_exited.connect(func(): _hover = false)


func _process(delta: float) -> void:
	var target := 0.0
	if selected:
		target = 1.0
	elif _hover and clickable:
		target = 0.35
	_lift = move_toward(_lift, target, delta * 6.0)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if clickable and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(self)
		accept_event()


func _draw() -> void:
	var k := size.x / 82.0
	var off := Vector2(0, -_lift * 18.0 * k)
	var rect := Rect2(off, size)
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(10)
	sb.shadow_color = Color(0, 0, 0, 0.18)
	sb.shadow_size = 4 if _lift < 0.5 else 8
	sb.shadow_offset = Vector2(0, 3)
	if not face_up:
		sb.bg_color = Color("#2d3f73")
		sb.border_color = Color("#e0b44a")
		sb.set_border_width_all(4)
		draw_style_box(sb, rect)
		for i in 4:
			for j in 5:
				var p := off + Vector2(16 + i * 18, 18 + j * 22)
				if p.x < size.x - 8 and p.y - off.y < size.y - 8:
					draw_suit(self, (i + j) % 4, p, 10, Color(1, 1, 1, 0.35))
		return
	sb.bg_color = Color("#fffdf7")
	sb.border_color = Color("#e6dccf")
	sb.set_border_width_all(2)
	if highlight:
		sb.border_color = Color("#7bdcb5")
		sb.set_border_width_all(4)
	if selected:
		sb.border_color = Color("#ffb703")
		sb.set_border_width_all(5)
	draw_style_box(sb, rect)
	var col := RED if card.suit in [GameState.Suit.HEART, GameState.Suit.DIAMOND] else DARK
	var font := get_theme_default_font()
	var txt := GameState.rank_text(card.rank)
	draw_string(font, off + Vector2(8, 26) * k, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(22 * k), col)
	draw_suit(self, card.suit, off + Vector2(16, 40) * k, 14 * k, col)
	draw_suit(self, card.suit, off + size / 2 + Vector2(0, 8) * k, 34 * k, col)
	if card.rank == 1 or card.rank > 10:
		draw_string(font, off + Vector2(0, size.y - 8 * k), "/".join(GameState.card_values(card.rank).map(func(v): return str(v))), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 8 * k, int(14 * k), col.lerp(Color.WHITE, 0.3))
	if is_new:
		var tag := Rect2(off + Vector2(size.x - 38 * k, -6 * k), Vector2(42, 20) * k)
		var sbt := StyleBoxFlat.new()
		sbt.bg_color = Color("#f0b429")
		sbt.set_corner_radius_all(int(8 * k))
		draw_style_box(sbt, tag)
		draw_string(font, tag.position + Vector2(0, 15 * k), "ใหม่", HORIZONTAL_ALIGNMENT_CENTER, tag.size.x, int(13 * k), Color("#2b1d00"))
	if dim:
		var sb2 := StyleBoxFlat.new()
		sb2.set_corner_radius_all(10)
		sb2.bg_color = Color(0.08, 0.09, 0.16, 0.38)
		draw_style_box(sb2, rect)


## วาดรูปดอกไพ่ (ไม่ต้องพึ่งฟอนต์)
static func draw_suit(ci: CanvasItem, suit: int, c: Vector2, s: float, col: Color) -> void:
	match suit:
		GameState.Suit.HEART:
			ci.draw_circle(c + Vector2(-0.25, -0.15) * s, 0.27 * s, col)
			ci.draw_circle(c + Vector2(0.25, -0.15) * s, 0.27 * s, col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.51, -0.06) * s, c + Vector2(0.51, -0.06) * s, c + Vector2(0, 0.5) * s]), col)
		GameState.Suit.DIAMOND:
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -0.52) * s, c + Vector2(0.38, 0) * s, c + Vector2(0, 0.52) * s, c + Vector2(-0.38, 0) * s]), col)
		GameState.Suit.SPADE:
			ci.draw_circle(c + Vector2(-0.24, 0.08) * s, 0.25 * s, col)
			ci.draw_circle(c + Vector2(0.24, 0.08) * s, 0.25 * s, col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.48, 0.0) * s, c + Vector2(0, -0.5) * s, c + Vector2(0.48, 0.0) * s]), col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, 0.1) * s, c + Vector2(0.16, 0.5) * s, c + Vector2(-0.16, 0.5) * s]), col)
		GameState.Suit.CLUB:
			ci.draw_circle(c + Vector2(0, -0.24) * s, 0.21 * s, col)
			ci.draw_circle(c + Vector2(-0.24, 0.06) * s, 0.21 * s, col)
			ci.draw_circle(c + Vector2(0.24, 0.06) * s, 0.21 * s, col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -0.05) * s, c + Vector2(0.15, 0.5) * s, c + Vector2(-0.15, 0.5) * s]), col)
