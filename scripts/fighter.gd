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
		var ring := GOLD if kind == "knight" else ARCANE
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
	if kind == "knight":
		_draw_knight()
	else:
		_draw_mage()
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
