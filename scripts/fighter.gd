class_name Fighter
extends Control
## ตัวละครนักสู้ วาดด้วยโค้ดล้วน (ไม่ใช้ไฟล์รูป)
## kind: "knight" = อัศวินชุดเกราะ, "mage" = จอมเวทชุดคลุม
## วาดในพิกัดของตัวเอง (เท้าอยู่ที่ 0,0 สูงประมาณ 165) แล้วย่อขยาย/กลับด้านตาม facing

enum Mood { IDLE, HAPPY, HURT, ATTACK, SAD }

@export var kind := "knight"
@export var facing := 1.0   # 1 = หันขวา, -1 = หันซ้าย

var mood := Mood.IDLE
var t := 0.0
var flash := 0.0
var shake := 0.0
var lunge := 0.0
var is_turn := false
var _mood_timer := 0.0
var _root := Transform2D.IDENTITY

const STEEL := Color("#aeb8c6")
const STEEL_LIGHT := Color("#d3dae4")
const STEEL_DARK := Color("#6b7686")
const GOLD := Color("#e0b44a")
const VISOR := Color("#151821")
const ROBE := Color("#3b2a5a")
const ROBE_DARK := Color("#24183a")
const HOOD := Color("#4a3570")
const ARCANE := Color("#6ef3ff")
const SKIN := Color("#e0ac7e")
const SKIN_DARK := Color("#b9835a")
const RING_COLORS := {"knight": Color("#e0b44a"), "mage": Color("#6ef3ff"), "warrior": Color("#ff7a3d"),
	"priest": Color("#fff1a8"), "archer": Color("#7bd88f"), "assassin": Color("#ff4d6d")}


func _process(delta: float) -> void:
	t += delta
	flash = max(0.0, flash - delta * 3.0)
	shake = max(0.0, shake - delta * 2.5)
	if _mood_timer > 0.0:
		_mood_timer -= delta
		if _mood_timer <= 0.0:
			mood = Mood.IDLE
	var dim := 0.55 if mood == Mood.SAD else 1.0
	modulate = Color(dim, dim * (1.0 - flash * 0.55), dim * (1.0 - flash * 0.55))
	queue_redraw()


func set_mood(m: int, duration := 1.2) -> void:
	mood = m
	_mood_timer = duration


func hurt() -> void:
	flash = 1.0
	shake = 1.0
	set_mood(Mood.HURT, 0.9)


func do_attack() -> void:
	set_mood(Mood.ATTACK, 0.8)
	var tw := create_tween()
	tw.tween_property(self, "lunge", 1.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "lunge", 0.0, 0.35).set_trans(Tween.TRANS_SINE)


# ---------- ตัวช่วยวาด (พิกัดภายในตัวละคร) ----------
func _xf(local := Transform2D.IDENTITY) -> void:
	draw_set_transform_matrix(_root * local)


func _ellipse(c: Vector2, rx: float, ry: float, col: Color, seg := 28) -> void:
	var pts := PackedVector2Array()
	for i in seg:
		var a := TAU * i / seg
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)


func _poly(pts: Array, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array(pts), col)


func _outline(pts: Array, col: Color, w := 2.0) -> void:
	var p := PackedVector2Array(pts)
	p.append(pts[0])
	draw_polyline(p, col, w, true)


func _draw() -> void:
	var s: float = min(size.x, size.y) / 185.0
	var sx := sin(t * 55.0) * 7.0 * shake
	var tilt := 0.0
	var drop := 0.0
	if mood == Mood.SAD:
		tilt = -0.12
		drop = 8.0
	elif mood == Mood.HURT:
		tilt = -0.08
	var feet := Vector2(size.x / 2.0, size.y * 0.95)
	# เงา + วงแหวนบอกเทิร์น (ไม่หมุนตามตัว)
	_root = Transform2D(0.0, Vector2(s, s), 0.0, feet)
	_xf()
	_ellipse(Vector2.ZERO, 52, 9, Color(0, 0, 0, 0.35))
	if is_turn:
		var pulse := 0.5 + 0.5 * sin(t * 4.0)
		var ring: Color = RING_COLORS.get(kind, GOLD)
		var pts := PackedVector2Array()
		for i in 41:
			var a := TAU * i / 40.0
			pts.append(Vector2(cos(a) * 62, sin(a) * 14))
		draw_polyline(pts, Color(ring, 0.35 + pulse * 0.45), 3.0, true)
		for i in 6:
			var a := t * 1.2 + i * TAU / 6.0
			_ellipse(Vector2(cos(a) * 62, sin(a) * 14), 3.5, 2.5, Color(ring, 0.9))
	# ตัวละคร (กลับด้านตาม facing)
	var forward := lunge * 34.0
	_root = Transform2D(tilt * facing, Vector2(s * facing, s), 0.0, feet + Vector2(sx + forward * facing * s, drop * s))
	_xf()
	match kind:
		"knight": _draw_knight()
		"mage": _draw_mage()
		"warrior": _draw_warrior()
		"priest": _draw_priest()
		"archer": _draw_archer()
		"assassin": _draw_assassin()
	draw_set_transform_matrix(Transform2D.IDENTITY)


# ================= อัศวิน =================
func _draw_knight() -> void:
	var breath := sin(t * 2.2) * 1.5
	# ผ้าคลุมหลัง
	var wave := sin(t * 2.5) * 5.0
	_poly([Vector2(-20, -112), Vector2(16, -112), Vector2(6, -30), Vector2(-34 + wave, -4), Vector2(-52 + wave, -18)], Color("#7a1f2b"))
	_poly([Vector2(-20, -112), Vector2(-8, -112), Vector2(-30 + wave, -12), Vector2(-52 + wave, -18)], Color("#5c1520"))
	# ขา + รองเท้า
	draw_rect(Rect2(-19, -48, 14, 42), STEEL_DARK)
	draw_rect(Rect2(5, -48, 14, 42), STEEL_DARK)
	draw_rect(Rect2(-17, -36, 10, 6), STEEL)
	draw_rect(Rect2(7, -36, 10, 6), STEEL)
	draw_rect(Rect2(-22, -9, 19, 9), Color("#3a2f2a"))
	draw_rect(Rect2(4, -9, 21, 9), Color("#3a2f2a"))
	# ลำตัว (เกราะอก)
	var y0 := -114.0 + breath
	_poly([Vector2(-28, y0), Vector2(28, y0), Vector2(22, -46), Vector2(-22, -46)], STEEL)
	_poly([Vector2(-28, y0), Vector2(-4, y0), Vector2(-6, -46), Vector2(-22, -46)], STEEL_LIGHT)
	# เสื้อคลุมทับเกราะ + ตรา
	_poly([Vector2(-15, y0 + 12), Vector2(15, y0 + 12), Vector2(14, -38), Vector2(0, -28), Vector2(-14, -38)], Color("#2d4a8a"))
	draw_rect(Rect2(-2.5, y0 + 18, 5, 30), GOLD)
	draw_rect(Rect2(-10, y0 + 27, 20, 5), GOLD)
	# เข็มขัด
	draw_rect(Rect2(-24, -56, 48, 7), Color("#5a3d26"))
	draw_rect(Rect2(-5, -57, 10, 9), GOLD)
	# บ่าเกราะ
	_ellipse(Vector2(-30, y0 + 6), 14, 11, STEEL_DARK)
	_ellipse(Vector2(30, y0 + 6), 14, 11, STEEL_DARK)
	_ellipse(Vector2(-31, y0 + 3), 10, 6, STEEL)
	_ellipse(Vector2(31, y0 + 3), 10, 6, STEEL)
	# หมวกเกราะ
	var hy := -136.0 + breath
	var plume_wave := sin(t * 3.0) * 4.0
	_poly([Vector2(-2, hy - 20), Vector2(8, hy - 26), Vector2(-14, hy - 30 + plume_wave * 0.3),
		Vector2(-40, hy - 18 + plume_wave), Vector2(-46, hy - 2 + plume_wave), Vector2(-24, hy - 12)], Color("#c0392b"))
	_ellipse(Vector2(2, hy), 21, 23, STEEL)
	_ellipse(Vector2(-4, hy - 6), 12, 13, STEEL_LIGHT)
	_poly([Vector2(-19, hy + 4), Vector2(23, hy + 4), Vector2(18, hy + 22), Vector2(-14, hy + 22)], STEEL_DARK)
	# ช่องมอง (รูปตัว T)
	var visor_col := VISOR
	draw_rect(Rect2(-8, hy - 3, 30, 5), visor_col)
	draw_rect(Rect2(9, hy - 3, 5, 18), visor_col)
	if mood == Mood.HURT:
		draw_rect(Rect2(-6, hy - 2, 26, 3), Color("#ff4d4d"))
	elif mood != Mood.SAD:
		var glint := 0.6 + 0.4 * sin(t * 3.0)
		_ellipse(Vector2(4, hy - 0.5), 3, 1.6, Color(1, 1, 1, glint))
		_ellipse(Vector2(17, hy - 0.5), 3, 1.6, Color(1, 1, 1, glint))
	# รูหายใจ
	for i in 3:
		draw_rect(Rect2(14 + i * 3, hy + 9, 1.5, 6), VISOR)
	# โล่ (ด้านหน้า)
	var sh := Vector2(30, -74 + breath)
	if mood == Mood.HURT:
		sh += Vector2(4, -6)
	var shield := [sh + Vector2(-17, -24), sh + Vector2(17, -24), sh + Vector2(17, 4), sh + Vector2(0, 28), sh + Vector2(-17, 4)]
	_poly(shield, Color("#2d4a8a"))
	_outline(shield, GOLD, 3.0)
	_poly([sh + Vector2(0, -16), sh + Vector2(8, -4), sh + Vector2(0, 10), sh + Vector2(-8, -4)], GOLD)
	# แขนถือดาบ + ดาบ (ด้านหลัง ยกขึ้น)
	var angle := 0.35
	match mood:
		Mood.HAPPY: angle = -0.05
		Mood.SAD: angle = 2.5
	angle += lunge * 1.9
	var hand := Vector2(-30, -112 + breath)
	_ellipse(Vector2(-30, -100 + breath), 9, 14, STEEL_DARK)
	_xf(Transform2D(angle, hand))
	# ใบดาบ
	_poly([Vector2(-3.5, -4), Vector2(3.5, -4), Vector2(3.5, -66), Vector2(0, -76), Vector2(-3.5, -66)], Color("#e3e9f0"))
	draw_line(Vector2(0, -6), Vector2(0, -70), Color("#9aa6b5"), 1.5)
	draw_rect(Rect2(-13, -6, 26, 5), GOLD)
	draw_rect(Rect2(-2, -1, 4, 13), Color("#5a3d26"))
	_ellipse(Vector2(0, 14), 3.5, 3.5, GOLD)
	if lunge > 0.3:
		# แสงฟัน
		draw_arc(Vector2.ZERO, 70, -1.9, -0.6, 16, Color(1, 1, 1, lunge * 0.6), 5.0)
	_xf()
	_ellipse(hand, 7, 7, STEEL)


# ================= จอมเวท =================
func _draw_mage() -> void:
	var fl := -10.0 + sin(t * 2.0) * 5.0   # ลอยตัว
	var o := Vector2(0, fl)
	# ชายเสื้อคลุม
	var robe := [o + Vector2(-20, -110), o + Vector2(20, -110), o + Vector2(40, -8), o + Vector2(27, -2),
		o + Vector2(14, -9), o + Vector2(0, -1), o + Vector2(-13, -9), o + Vector2(-27, -2), o + Vector2(-40, -8)]
	_poly(robe, ROBE)
	_poly([o + Vector2(-6, -100), o + Vector2(6, -100), o + Vector2(13, -6), o + Vector2(-13, -6)], ROBE_DARK)
	draw_polyline(PackedVector2Array(robe.slice(2)), GOLD, 2.0, true)
	draw_line(o + Vector2(-6, -100), o + Vector2(-13, -6), GOLD, 1.5)
	draw_line(o + Vector2(6, -100), o + Vector2(13, -6), GOLD, 1.5)
	# สายคาด
	draw_rect(Rect2(o.x - 21, o.y - 72, 42, 6), Color("#7b3fa0"))
	_ellipse(o + Vector2(0, -69), 5, 5, ARCANE)
	# ฮู้ด
	var hood_top := o + Vector2(-6 + sin(t * 1.5) * 2.0, -168)
	_poly([o + Vector2(-27, -108), o + Vector2(-25, -138), hood_top, o + Vector2(12, -150), o + Vector2(26, -130), o + Vector2(27, -106)], HOOD)
	_ellipse(o + Vector2(0, -126), 24, 23, HOOD)
	_poly([o + Vector2(-27, -110), o + Vector2(27, -110), o + Vector2(20, -100), o + Vector2(-20, -100)], ROBE)
	# ใบหน้าในเงา
	_ellipse(o + Vector2(5, -124), 15, 16, Color("#0e0a18"))
	var eye_l := o + Vector2(-1, -126)
	var eye_r := o + Vector2(12, -126)
	var glow := 0.75 + 0.25 * sin(t * 3.5)
	if mood == Mood.SAD:
		glow = 0.25
	if mood == Mood.HURT:
		for e in [eye_l, eye_r]:
			draw_line(e + Vector2(-3, -3), e + Vector2(3, 3), ARCANE, 2.0)
			draw_line(e + Vector2(-3, 3), e + Vector2(3, -3), ARCANE, 2.0)
	elif fmod(t, 3.7) < 0.12:
		for e in [eye_l, eye_r]:
			draw_line(e + Vector2(-3, 0), e + Vector2(3, 0), ARCANE, 2.0)
	else:
		for e in [eye_l, eye_r]:
			_ellipse(e, 6, 4, Color(ARCANE, 0.25 * glow))
			_ellipse(e, 3, 2.2, Color(ARCANE, glow))
	# ไม้เท้า (ด้านหน้า)
	var angle := 0.08
	match mood:
		Mood.HAPPY: angle = -0.25
		Mood.SAD: angle = 0.9
	angle += lunge * 0.9
	var hand := o + Vector2(36, -72)
	# แขนเสื้อ
	_poly([o + Vector2(10, -104), o + Vector2(24, -100), hand + Vector2(6, 4), hand + Vector2(-8, 8)], ROBE)
	draw_line(hand + Vector2(-8, 8), hand + Vector2(6, 4), GOLD, 2.0)
	_xf(Transform2D(angle, hand))
	draw_line(Vector2(0, 68), Vector2(0, -66), Color("#6b4a2b"), 5.0)
	draw_line(Vector2(-1, 68), Vector2(-1, -66), Color("#8a6440"), 1.5)
	# ปลายไม้เท้า
	_poly([Vector2(-8, -64), Vector2(0, -72), Vector2(8, -64), Vector2(4, -60), Vector2(-4, -60)], GOLD)
	var orb_c := Vector2(0, -82)
	var power := 1.0 + lunge * 1.2 + 0.08 * sin(t * 5.0)
	_ellipse(orb_c, 18 * power, 18 * power, Color(ARCANE, 0.15))
	_ellipse(orb_c, 12 * power, 12 * power, Color(ARCANE, 0.35))
	_ellipse(orb_c, 8, 8, ARCANE)
	_ellipse(orb_c + Vector2(-2, -2), 3.5, 3.5, Color.WHITE)
	for i in 3:
		var a := t * 3.0 + i * TAU / 3.0
		_ellipse(orb_c + Vector2(cos(a) * 20, sin(a) * 8), 2.2, 2.2, Color(ARCANE, 0.8))
	_xf()
	_ellipse(hand, 6, 6, Color("#c8bfae"))
	if lunge > 0.2:
		# ลูกพลังพุ่งออกไป
		var bolt := hand + Vector2(30 + lunge * 90, -30)
		_ellipse(bolt, 14 * lunge, 10 * lunge, Color(ARCANE, 0.5))
		_ellipse(bolt, 7 * lunge, 5 * lunge, Color.WHITE)


# ================= นักรบ (ขวานยักษ์) =================
func _draw_warrior() -> void:
	var breath := sin(t * 2.0) * 1.5
	var fur := Color("#6b4f3a")
	var leather := Color("#7a5232")
	var metal := Color("#9aa4b1")
	# ขา
	draw_rect(Rect2(-22, -48, 17, 42), Color("#4a3a2c"))
	draw_rect(Rect2(5, -48, 17, 42), Color("#4a3a2c"))
	draw_rect(Rect2(-25, -12, 22, 12), Color("#3a2a20"))
	draw_rect(Rect2(3, -12, 24, 12), Color("#3a2a20"))
	_poly([Vector2(-24, -30), Vector2(-4, -30), Vector2(-6, -22), Vector2(-22, -22)], fur)
	_poly([Vector2(4, -30), Vector2(24, -30), Vector2(22, -22), Vector2(6, -22)], fur)
	# ลำตัวกล้ามใหญ่
	var y0 := -118.0 + breath
	_poly([Vector2(-34, y0), Vector2(34, y0), Vector2(26, -48), Vector2(-26, -48)], SKIN)
	_poly([Vector2(-34, y0), Vector2(-8, y0), Vector2(-10, -48), Vector2(-26, -48)], SKIN_DARK)
	draw_line(Vector2(0, y0 + 14), Vector2(0, -60), SKIN_DARK, 2.0)
	draw_line(Vector2(-14, y0 + 30), Vector2(14, y0 + 30), SKIN_DARK, 1.5)
	# สายสะพายหนัง
	draw_line(Vector2(-30, y0 + 4), Vector2(22, -54), leather, 7.0)
	# ผ้าเตี่ยว + เข็มขัด
	draw_rect(Rect2(-28, -56, 56, 10), leather)
	_ellipse(Vector2(0, -51), 7, 6, metal)
	_poly([Vector2(-14, -48), Vector2(14, -48), Vector2(10, -26), Vector2(-10, -26)], Color("#8c2f2f"))
	# บ่าขนสัตว์
	_ellipse(Vector2(-32, y0 + 4), 18, 12, fur)
	_ellipse(Vector2(32, y0 + 4), 18, 12, fur)
	# หัว
	var hy := -138.0 + breath
	_ellipse(Vector2(4, hy), 17, 18, SKIN)
	# เครา
	_poly([Vector2(-8, hy + 4), Vector2(20, hy + 4), Vector2(14, hy + 24), Vector2(4, hy + 28), Vector2(-4, hy + 22)], Color("#8a4b23"))
	# ตา
	if mood == Mood.HURT:
		draw_line(Vector2(6, hy - 4), Vector2(14, hy), Color("#2a1a10"), 3.0)
	else:
		draw_rect(Rect2(6, hy - 5, 8, 4), Color("#2a1a10"))
		draw_line(Vector2(3, hy - 9), Vector2(15, hy - 7), Color("#5a3015"), 3.0)
	# หมวกเขา
	_poly([Vector2(-15, hy - 6), Vector2(22, hy - 6), Vector2(18, hy - 18), Vector2(-11, hy - 18)], metal)
	draw_rect(Rect2(-15, hy - 8, 37, 4), Color("#6b7686"))
	_poly([Vector2(-12, hy - 14), Vector2(-26, hy - 30), Vector2(-20, hy - 36), Vector2(-6, hy - 18)], Color("#efe3c8"))
	_poly([Vector2(18, hy - 14), Vector2(30, hy - 32), Vector2(24, hy - 36), Vector2(12, hy - 18)], Color("#efe3c8"))
	# แขน + ขวานยักษ์ (ยกไว้ด้านหลัง)
	var angle := -0.5
	match mood:
		Mood.HAPPY: angle = -0.15
		Mood.SAD: angle = 2.4
	angle += lunge * 2.3
	var hand := Vector2(-26, -118 + breath)
	_poly([Vector2(-36, y0 + 10), Vector2(-24, y0 + 6), hand + Vector2(6, 4), hand + Vector2(-6, 4)], SKIN)
	_xf(Transform2D(angle, hand))
	draw_line(Vector2(0, 16), Vector2(0, -86), Color("#5a3d26"), 6.0)
	var head := [Vector2(-2, -80), Vector2(-30, -98), Vector2(-36, -78), Vector2(-30, -58), Vector2(-2, -70)]
	_poly(head, metal)
	_poly([Vector2(-30, -98), Vector2(-36, -78), Vector2(-30, -58), Vector2(-26, -78)], Color("#dfe6ee"))
	_poly([Vector2(2, -84), Vector2(14, -90), Vector2(16, -66), Vector2(2, -70)], metal)
	_xf()
	_ellipse(hand, 8, 8, SKIN_DARK)
	# แขนหน้า กำหมัด
	_poly([Vector2(26, y0 + 6), Vector2(38, y0 + 10), Vector2(34, -72), Vector2(24, -74)], SKIN)
	_ellipse(Vector2(30, -70), 8, 7, SKIN_DARK)


# ================= นักบวช (แสงศักดิ์สิทธิ์) =================
func _draw_priest() -> void:
	var breath := sin(t * 1.8) * 1.5
	var robe := Color("#f2eee3")
	var robe_shade := Color("#cfc7b4")
	var hy := -134.0 + breath
	# รัศมีหลังหัว
	var glow := 0.55 + 0.25 * sin(t * 2.5) + lunge * 0.4
	if mood == Mood.SAD:
		glow = 0.15
	_ellipse(Vector2(2, hy - 6), 30, 30, Color(1.0, 0.95, 0.65, 0.18 * glow))
	draw_arc(Vector2(2, hy - 6), 26, 0, TAU, 32, Color(1.0, 0.9, 0.5, glow), 3.0)
	# เสื้อคลุมยาว
	var robe_pts := [Vector2(-22, -114 + breath), Vector2(22, -114 + breath), Vector2(36, 0), Vector2(-36, 0)]
	_poly(robe_pts, robe)
	_poly([Vector2(-22, -114 + breath), Vector2(-6, -114 + breath), Vector2(-14, 0), Vector2(-36, 0)], robe_shade)
	# ผ้าคาดยาวสีทอง/แดง
	_poly([Vector2(-7, -110 + breath), Vector2(7, -110 + breath), Vector2(10, 0), Vector2(-10, 0)], Color("#9b2335"))
	draw_line(Vector2(-7, -110 + breath), Vector2(-10, 0), GOLD, 2.0)
	draw_line(Vector2(7, -110 + breath), Vector2(10, 0), GOLD, 2.0)
	draw_rect(Rect2(-3, -84 + breath, 6, 20), GOLD)
	draw_rect(Rect2(-9, -78 + breath, 18, 5), GOLD)
	draw_line(Vector2(-36, 0), Vector2(36, 0), GOLD, 3.0)
	draw_rect(Rect2(-24, -66 + breath, 48, 6), GOLD)
	# หน้า
	_ellipse(Vector2(4, hy), 15, 17, SKIN)
	if mood == Mood.HURT:
		draw_line(Vector2(2, hy - 3), Vector2(8, hy + 1), Color("#3a2a20"), 2.5)
		draw_line(Vector2(12, hy - 3), Vector2(18, hy + 1), Color("#3a2a20"), 2.5)
	else:
		draw_arc(Vector2(5, hy - 1), 3.5, 0.2, PI - 0.2, 8, Color("#3a2a20"), 2.0)
		draw_arc(Vector2(14, hy - 1), 3.5, 0.2, PI - 0.2, 8, Color("#3a2a20"), 2.0)
	draw_line(Vector2(7, hy + 8), Vector2(13, hy + 8), Color("#9a5a4a"), 1.5)
	# หมวกทรงสูง
	_poly([Vector2(-12, hy - 12), Vector2(20, hy - 12), Vector2(14, hy - 44), Vector2(4, hy - 52), Vector2(-6, hy - 44)], robe)
	draw_rect(Rect2(-12, hy - 14, 32, 5), GOLD)
	draw_rect(Rect2(2.5, hy - 42, 3, 22), GOLD)
	draw_rect(Rect2(-3, hy - 35, 14, 3), GOLD)
	# ไม้เท้าศักดิ์สิทธิ์
	var angle := 0.05
	match mood:
		Mood.HAPPY: angle = -0.2
		Mood.SAD: angle = 0.8
	angle -= lunge * 0.35
	var hand := Vector2(32, -74 + breath)
	_poly([Vector2(12, -108 + breath), Vector2(24, -104 + breath), hand + Vector2(6, 4), hand + Vector2(-8, 8)], robe)
	_xf(Transform2D(angle, hand))
	draw_line(Vector2(0, 72), Vector2(0, -60), Color("#c9a24a"), 5.0)
	_ellipse(Vector2(0, -74), 13 + lunge * 6, 13 + lunge * 6, Color(1, 0.95, 0.6, 0.35))
	draw_arc(Vector2(0, -74), 10, 0, TAU, 20, GOLD, 3.0)
	draw_rect(Rect2(-2, -92, 4, 34), GOLD)
	draw_rect(Rect2(-9, -80, 18, 4), GOLD)
	_xf()
	_ellipse(hand, 6, 6, SKIN)


# ================= นักธนู =================
func _draw_archer() -> void:
	var breath := sin(t * 2.2) * 1.5
	var green := Color("#2f6b45")
	var green_dark := Color("#1f4a30")
	var tunic := Color("#7a5a3a")
	# ซองธนูด้านหลัง
	_xf(Transform2D(-0.35, Vector2(-16, -96 + breath)))
	draw_rect(Rect2(-6, -10, 12, 44), Color("#5a3d26"))
	for i in 3:
		draw_line(Vector2(-3 + i * 3, -10), Vector2(-3 + i * 3, -24), Color("#d9d2c0"), 1.5)
		_poly([Vector2(-6 + i * 3, -24), Vector2(-3 + i * 3, -30), Vector2(i * 3, -24)], Color("#c0392b"))
	_xf()
	# ขา
	draw_rect(Rect2(-17, -48, 13, 42), Color("#4b3a2a"))
	draw_rect(Rect2(4, -48, 13, 42), Color("#4b3a2a"))
	draw_rect(Rect2(-19, -16, 16, 16), Color("#5a3d26"))
	draw_rect(Rect2(3, -16, 18, 16), Color("#5a3d26"))
	# เสื้อ + ผ้าคลุม
	var y0 := -112.0 + breath
	_poly([Vector2(-20, y0), Vector2(20, y0), Vector2(24, -40), Vector2(-24, -40)], tunic)
	_poly([Vector2(-24, y0 - 2), Vector2(-4, y0 - 2), Vector2(-24, -30), Vector2(-40, -34)], green)
	draw_rect(Rect2(-22, -60, 44, 6), Color("#3a2a20"))
	draw_line(Vector2(-18, y0 + 2), Vector2(18, -56), Color("#3a2a20"), 4.0)
	# หัว + ฮู้ด
	var hy := -132.0 + breath
	_poly([Vector2(-22, hy + 16), Vector2(-20, hy - 12), Vector2(-4, hy - 28), Vector2(14, hy - 22), Vector2(24, hy - 2), Vector2(22, hy + 18)], green)
	_ellipse(Vector2(6, hy + 2), 13, 15, SKIN)
	_poly([Vector2(-8, hy - 10), Vector2(20, hy - 14), Vector2(22, hy - 4), Vector2(-6, hy - 2)], green_dark)
	if mood == Mood.HURT:
		draw_line(Vector2(8, hy), Vector2(14, hy + 3), Color("#2a1a10"), 2.5)
	else:
		_ellipse(Vector2(12, hy + 1), 2.5, 2.8, Color("#2a1a10"))
		draw_line(Vector2(8, hy - 3), Vector2(16, hy - 4), Color("#5a3015"), 2.0)
	draw_line(Vector2(9, hy + 10), Vector2(15, hy + 9), Color("#9a5a4a"), 1.5)
	# คันธนู (ด้านหน้า) — ดึงสายตอนโจมตี
	var bow_c := Vector2(30, -88 + breath)
	if mood == Mood.SAD:
		bow_c = Vector2(26, -50)
	var pull := 10.0 + lunge * 16.0 if mood != Mood.SAD else 2.0
	var bow_pts := PackedVector2Array()
	for i in 17:
		var a := -1.2 + 2.4 * i / 16.0
		bow_pts.append(bow_c + Vector2(cos(a) * 14 - 8, sin(a) * 40))
	draw_polyline(bow_pts, Color("#6b4a2b"), 5.0, true)
	var top := bow_pts[0]
	var bot := bow_pts[16]
	var string_mid := bow_c + Vector2(-8 - pull, 0)
	draw_line(top, string_mid, Color("#efe6d2"), 1.5)
	draw_line(bot, string_mid, Color("#efe6d2"), 1.5)
	if lunge < 0.5 and mood != Mood.SAD:
		draw_line(string_mid, bow_c + Vector2(26, 0), Color("#d9d2c0"), 2.0)
		_poly([bow_c + Vector2(26, -4), bow_c + Vector2(34, 0), bow_c + Vector2(26, 4)], Color("#9aa4b1"))
	# มือ
	_poly([Vector2(14, y0 + 4), Vector2(22, y0 + 8), bow_c + Vector2(4, 4), bow_c + Vector2(-2, -4)], tunic)
	_ellipse(bow_c + Vector2(2, 0), 5, 5, SKIN)
	_ellipse(string_mid, 5, 5, SKIN)


# ================= นักฆ่า (มีดคู่) =================
func _draw_assassin() -> void:
	var breath := sin(t * 2.6) * 1.2
	var cloth := Color("#25222e")
	var cloth_light := Color("#3a3646")
	var scarf := Color("#b0233a")
	var crouch := 10.0
	# ผ้าพันคอปลิว
	var w := sin(t * 4.0) * 5.0
	_poly([Vector2(-6, -108 + crouch), Vector2(4, -104 + crouch), Vector2(-40, -92 + crouch + w), Vector2(-54, -100 + crouch + w * 1.4)], scarf)
	# ขา (ย่อตัว)
	_poly([Vector2(-18, -46 + crouch), Vector2(-4, -46 + crouch), Vector2(-10, -18), Vector2(-26, 0), Vector2(-34, 0), Vector2(-20, -20)], cloth)
	_poly([Vector2(4, -46 + crouch), Vector2(18, -46 + crouch), Vector2(26, -20), Vector2(30, 0), Vector2(18, 0), Vector2(12, -22)], cloth)
	draw_rect(Rect2(-36, -6, 14, 6), Color("#141219"))
	draw_rect(Rect2(16, -6, 16, 6), Color("#141219"))
	# ลำตัว
	var y0 := -106.0 + crouch + breath
	_poly([Vector2(-20, y0), Vector2(20, y0), Vector2(16, -44 + crouch), Vector2(-16, -44 + crouch)], cloth_light)
	_poly([Vector2(-20, y0), Vector2(-4, y0), Vector2(-6, -44 + crouch), Vector2(-16, -44 + crouch)], cloth)
	draw_rect(Rect2(-18, -58 + crouch, 36, 5), scarf)
	for i in 3:
		draw_rect(Rect2(-12 + i * 9, y0 + 14, 5, 12), Color("#5a5466"))
	# หัว + ฮู้ด + หน้ากาก
	var hy := -124.0 + crouch + breath
	_poly([Vector2(-20, hy + 14), Vector2(-18, hy - 12), Vector2(0, hy - 26), Vector2(18, hy - 16), Vector2(22, hy + 14)], cloth)
	_ellipse(Vector2(5, hy), 13, 14, SKIN)
	_poly([Vector2(-8, hy + 2), Vector2(19, hy + 2), Vector2(16, hy + 14), Vector2(-6, hy + 14)], cloth_light)
	_poly([Vector2(-8, hy - 12), Vector2(19, hy - 12), Vector2(19, hy - 6), Vector2(-8, hy - 6)], cloth)
	if mood == Mood.HURT:
		draw_line(Vector2(6, hy - 4), Vector2(14, hy), Color("#ff4d6d"), 2.5)
	else:
		var glint := 0.7 + 0.3 * sin(t * 5.0)
		draw_line(Vector2(6, hy - 3), Vector2(15, hy - 2), Color(1, 0.3, 0.4, glint), 3.0)
	# มีดคู่
	for side in [0, 1]:
		var hand := Vector2(26, -78 + crouch) if side == 0 else Vector2(-22, -74 + crouch)
		var angle := (0.9 if side == 0 else -2.4)
		if mood == Mood.SAD:
			angle = 2.6
		angle += lunge * (1.6 if side == 0 else 2.2)
		_poly([Vector2(14 if side == 0 else -14, y0 + 6), Vector2(20 if side == 0 else -20, y0 + 10), hand + Vector2(3, 3), hand + Vector2(-3, -3)], cloth)
		_xf(Transform2D(angle, hand))
		_poly([Vector2(-2.5, -2), Vector2(2.5, -2), Vector2(0, -34)], Color("#dfe6ee"))
		draw_rect(Rect2(-7, -3, 14, 3), Color("#8a8f9c"))
		draw_rect(Rect2(-2, 0, 4, 9), Color("#3a2a20"))
		_xf()
		_ellipse(hand, 5, 5, cloth_light)
