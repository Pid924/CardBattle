class_name CuteCharacter
extends Control
## ตัวละครน่ารัก วาดด้วยโค้ดล้วน (ไม่ใช้ไฟล์รูป)
## kind: "cat" = แมวชมพู, "bunny" = กระต่ายฟ้า

enum Mood { IDLE, HAPPY, HURT, ATTACK, SAD }

@export var kind := "cat"
@export var body_color := Color("#ffb3c8")
@export var facing := 1.0   # 1 = หันขวา, -1 = หันซ้าย

var mood := Mood.IDLE
var t := 0.0
var flash := 0.0
var shake := 0.0
var lunge := 0.0
var is_turn := false
var _mood_timer := 0.0


func _process(delta: float) -> void:
	t += delta
	flash = max(0.0, flash - delta * 3.0)
	shake = max(0.0, shake - delta * 2.5)
	if _mood_timer > 0.0:
		_mood_timer -= delta
		if _mood_timer <= 0.0 and mood != Mood.SAD:
			mood = Mood.IDLE
	queue_redraw()


func set_mood(m: int, duration := 1.2) -> void:
	mood = m
	_mood_timer = duration


func hurt() -> void:
	flash = 1.0
	shake = 1.0
	set_mood(Mood.HURT, 1.0)


func do_attack() -> void:
	set_mood(Mood.ATTACK, 0.8)
	var tw := create_tween()
	tw.tween_property(self, "lunge", 1.0, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "lunge", 0.0, 0.3).set_trans(Tween.TRANS_SINE)


func _ellipse(c: Vector2, rx: float, ry: float, col: Color, seg := 32) -> void:
	var pts := PackedVector2Array()
	for i in seg:
		var a := TAU * i / seg
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)


func _draw() -> void:
	var s: float = min(size.x, size.y) / 180.0
	var bob := sin(t * (6.0 if is_turn else 2.5)) * 4.0 * s
	var squash := 1.0 + sin(t * (6.0 if is_turn else 2.5)) * 0.03
	var sx := sin(t * 60.0) * 8.0 * shake * s
	var base := Vector2(size.x / 2.0 + sx + lunge * 40.0 * facing * s, size.y * 0.58 + bob)
	var col := body_color.lerp(Color.WHITE, flash * 0.7)
	if flash > 0.0:
		col = col.lerp(Color("#ff4d6d"), flash * 0.35)
	var dark := body_color.darkened(0.25)

	# เงา
	_ellipse(Vector2(size.x / 2.0, size.y * 0.92), 55 * s, 10 * s, Color(0, 0, 0, 0.12))

	# ป้ายเทิร์น (ประกายวิบวับ)
	if is_turn:
		for i in 3:
			var a := t * 1.5 + i * TAU / 3.0
			var p := base + Vector2(cos(a) * 85 * s, sin(a) * 30 * s - 50 * s)
			_star(p, 7 * s, Color("#ffd166"))

	# หู
	if kind == "cat":
		for side in [-1, 1]:
			var ex: float = base.x + side * 38 * s
			var ey: float = base.y - 50 * s
			draw_colored_polygon(PackedVector2Array([
				Vector2(ex - 22 * s, ey + 10 * s), Vector2(ex + side * 8 * s, ey - 38 * s), Vector2(ex + 22 * s, ey + 10 * s)]), col)
			draw_colored_polygon(PackedVector2Array([
				Vector2(ex - 11 * s, ey + 4 * s), Vector2(ex + side * 5 * s, ey - 22 * s), Vector2(ex + 11 * s, ey + 4 * s)]), Color("#ff8fab"))
	else:
		for side in [-1, 1]:
			var wig := sin(t * 3.0 + side) * 0.12
			var ex: float = base.x + side * 26 * s
			var ey: float = base.y - 70 * s
			draw_set_transform(Vector2(ex, ey), side * 0.18 + wig, Vector2.ONE)
			_ellipse(Vector2.ZERO, 15 * s, 42 * s, col)
			_ellipse(Vector2(0, 4 * s), 8 * s, 30 * s, Color("#ffc2d4"))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# หาง
	if kind == "cat":
		var tail_pts := PackedVector2Array()
		for i in 12:
			var k := i / 11.0
			tail_pts.append(base + Vector2(-facing * (55 + k * 25) * s, (20 - k * 45 + sin(t * 3 + k * 3) * 6) * s))
		draw_polyline(tail_pts, col, 12 * s, true)
	else:
		_ellipse(base + Vector2(-facing * 58 * s, 25 * s), 16 * s, 16 * s, Color.WHITE)

	# ตัว
	_ellipse(base, 66 * s, 58 * s * squash, col, 48)
	_ellipse(base + Vector2(0, 22 * s), 38 * s, 26 * s, col.lightened(0.35), 32)

	# มือเล็ก ๆ
	var arm_up := lunge * 14.0
	_ellipse(base + Vector2(-50 * s, (18 - (arm_up if facing < 0 else 0.0)) * s), 13 * s, 11 * s, dark.lightened(0.15))
	_ellipse(base + Vector2(50 * s, (18 - (arm_up if facing > 0 else 0.0)) * s), 13 * s, 11 * s, dark.lightened(0.15))

	# หน้า
	var face := base + Vector2(facing * 8 * s, -8 * s)
	var eye_dx := 22 * s
	var eye_y := face.y - 4 * s
	match mood:
		Mood.HURT:
			for side in [-1, 1]:
				var ec := Vector2(face.x + side * eye_dx, eye_y)
				draw_line(ec + Vector2(-8, -6) * s, ec + Vector2(side * 6, 0) * s, Color("#3d2c3e"), 3.5 * s)
				draw_line(ec + Vector2(-8, 6) * s, ec + Vector2(side * 6, 0) * s, Color("#3d2c3e"), 3.5 * s)
		Mood.HAPPY:
			for side in [-1, 1]:
				draw_arc(Vector2(face.x + side * eye_dx, eye_y + 3 * s), 8 * s, PI, TAU, 12, Color("#3d2c3e"), 3.5 * s)
		Mood.SAD:
			for side in [-1, 1]:
				_ellipse(Vector2(face.x + side * eye_dx, eye_y), 7 * s, 8 * s, Color("#3d2c3e"))
				_ellipse(Vector2(face.x + side * eye_dx + 4 * s, eye_y + 14 * s + fmod(t * 20, 10) * s), 3 * s, 5 * s, Color("#7ec8e3"))
		_:
			var blink := fmod(t, 3.2) < 0.12
			for side in [-1, 1]:
				var ec := Vector2(face.x + side * eye_dx, eye_y)
				if blink:
					draw_line(ec - Vector2(8, 0) * s, ec + Vector2(8, 0) * s, Color("#3d2c3e"), 3.5 * s)
				else:
					var big := 1.15 if mood == Mood.ATTACK else 1.0
					_ellipse(ec, 9 * s * big, 11 * s * big, Color("#3d2c3e"))
					_ellipse(ec + Vector2(-3, -4) * s, 3.5 * s, 3.5 * s, Color.WHITE)
					_ellipse(ec + Vector2(3, 3) * s, 1.8 * s, 1.8 * s, Color.WHITE)

	# แก้มแดง
	for side in [-1, 1]:
		_ellipse(Vector2(face.x + side * 36 * s, face.y + 12 * s), 10 * s, 6 * s, Color(1.0, 0.45, 0.55, 0.45))

	# ปาก
	var m := Vector2(face.x, face.y + 12 * s)
	match mood:
		Mood.HURT, Mood.SAD:
			draw_arc(m + Vector2(0, 7 * s), 6 * s, PI + 0.3, TAU - 0.3, 10, Color("#3d2c3e"), 2.5 * s)
		Mood.ATTACK, Mood.HAPPY:
			draw_colored_polygon(PackedVector2Array([m + Vector2(-8, -1) * s, m + Vector2(8, -1) * s, m + Vector2(0, 9) * s]), Color("#e05780"))
		_:
			if kind == "cat":
				draw_arc(m + Vector2(-5 * s, 0), 5 * s, 0.2, PI - 0.2, 10, Color("#3d2c3e"), 2.5 * s)
				draw_arc(m + Vector2(5 * s, 0), 5 * s, 0.2, PI - 0.2, 10, Color("#3d2c3e"), 2.5 * s)
			else:
				_ellipse(m + Vector2(0, -2 * s), 4 * s, 3 * s, Color("#ff8fab"))
				draw_arc(m + Vector2(0, 2 * s), 5 * s, 0.3, PI - 0.3, 10, Color("#3d2c3e"), 2.5 * s)

	# หนวดแมว
	if kind == "cat":
		for side in [-1, 1]:
			for k in [-1, 1]:
				var p0 := Vector2(face.x + side * 44 * s, face.y + 8 * s)
				draw_line(p0, p0 + Vector2(side * 18, k * 5 - 2) * s, Color("#3d2c3e", 0.6), 1.5 * s)
	else:
		# โบว์บนหัวกระต่าย
		var bw := base + Vector2(0, -56 * s)
		draw_colored_polygon(PackedVector2Array([bw, bw + Vector2(-16, -10) * s, bw + Vector2(-16, 10) * s]), Color("#ffd166"))
		draw_colored_polygon(PackedVector2Array([bw, bw + Vector2(16, -10) * s, bw + Vector2(16, 10) * s]), Color("#ffd166"))
		_ellipse(bw, 5 * s, 5 * s, Color("#f4a261"))


func _star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2 + i * PI / 5
		var rr := r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(pts, col)
