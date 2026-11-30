class_name AttackFx
extends Control
## เอฟเฟกต์ตอนโจมตีของแต่ละอาชีพ (วาดด้วยโค้ด ลบตัวเองเมื่อจบ)

var fx := "slash"
var from := Vector2.ZERO
var to := Vector2.ZERO
var p := 0.0          # ความคืบหน้า 0..1
var duration := 0.6

## เวลาที่เอฟเฟกต์ "โดน" เป้าหมาย (ใช้จังหวะเลขดาเมจ)
static func impact_time(kind: String) -> float:
	match kind:
		"arrow", "bolt": return 0.32
		"holy": return 0.3
	return 0.18


func play(kind: String, a: Vector2, b: Vector2) -> void:
	fx = kind
	from = a
	to = b
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	duration = 0.75 if kind in ["arrow", "bolt", "holy"] else 0.6
	var tw := create_tween()
	tw.tween_property(self, "p", 1.0, duration)
	tw.tween_callback(queue_free)


func _process(_d: float) -> void:
	queue_redraw()


func _burst(c: Vector2, k: float, col: Color, rays := 10, r := 60.0) -> void:
	var a := clampf(1.0 - k, 0.0, 1.0)
	draw_arc(c, r * (0.3 + k), 0, TAU, 32, Color(col, a), 6.0 * a + 1.0)
	for i in rays:
		var ang := TAU * i / rays + 0.3
		var d := Vector2(cos(ang), sin(ang))
		draw_line(c + d * r * 0.4 * (0.5 + k), c + d * r * (0.8 + k * 0.6), Color(col, a), 3.0)


func _draw() -> void:
	var it := impact_time(fx) / duration   # สัดส่วนเวลาที่โดน
	var after := clampf((p - it) / (1.0 - it), 0.0, 1.0)
	match fx:
		"slash":
			for i in 3:
				var k := clampf(p * 3.0 - i * 0.35, 0.0, 1.0)
				if k <= 0.0:
					continue
				var a := 1.0 - clampf(p * 1.4 - 0.4, 0.0, 1.0)
				var off := Vector2(-20 + i * 20, -10 + i * 10)
				draw_arc(to + off, 55, -2.4, -2.4 + k * 2.2, 18, Color(1, 1, 1, a), 5.0)
				draw_arc(to + off, 55, -2.4, -2.4 + k * 2.2, 18, Color(0.9, 0.8, 0.4, a * 0.6), 10.0)
		"axe":
			if after > 0.0:
				_burst(to, after, Color("#ff7a3d"), 12, 70)
				var a := 1.0 - after
				for i in 5:
					var ang := -0.4 + i * 0.2 + PI * 0.5
					var d := Vector2(cos(ang), sin(ang))
					draw_line(to + Vector2(0, 50), to + Vector2(0, 50) + d * 50 * (0.4 + after), Color(0.3, 0.15, 0.05, a), 3.0)
			else:
				var k := p / it
				draw_line(to + Vector2(-70, -90) * (1.0 - k), to, Color(1, 0.6, 0.3, 0.8), 8.0 * k + 2.0)
		"holy":
			var a := sin(clampf(p, 0.0, 1.0) * PI)
			var w := 40.0 + 20.0 * a
			var top := Vector2(to.x, to.y - 220)
			draw_rect(Rect2(top.x - w / 2.0, top.y, w, 260), Color(1, 0.95, 0.6, 0.35 * a))
			draw_rect(Rect2(top.x - w / 4.0, top.y, w / 2.0, 260), Color(1, 1, 0.9, 0.55 * a))
			if after > 0.0:
				_burst(to, after, Color("#fff1a8"), 8, 60)
			for i in 6:
				var y := fmod(p * 300.0 + i * 45.0, 260.0)
				draw_circle(Vector2(to.x - 18 + (i % 3) * 18, top.y + y), 3, Color(1, 1, 0.8, a))
		"arrow":
			var k := clampf(p / it, 0.0, 1.0)
			if after <= 0.0:
				var pos := from.lerp(to, k)
				var dir := (to - from).normalized()
				var n := Vector2(-dir.y, dir.x)
				draw_line(pos - dir * 40, pos, Color("#d9d2c0"), 3.0)
				draw_colored_polygon(PackedVector2Array([pos + dir * 10, pos + n * 5, pos - n * 5]), Color("#cfd6df"))
				draw_line(pos - dir * 40 + n * 6, pos - dir * 32, Color("#c0392b"), 3.0)
				draw_line(pos - dir * 40 - n * 6, pos - dir * 32, Color("#c0392b"), 3.0)
				for j in 3:
					draw_line(pos - dir * (50 + j * 14), pos - dir * (56 + j * 14), Color(1, 1, 1, 0.4), 2.0)
			else:
				_burst(to, after, Color("#7bd88f"), 8, 45)
		"bolt":
			var k := clampf(p / it, 0.0, 1.0)
			if after <= 0.0:
				var pos := from.lerp(to, k)
				for j in 6:
					var tp := from.lerp(to, max(0.0, k - j * 0.04))
					draw_circle(tp, 14 - j * 2, Color(0.43, 0.95, 1.0, 0.5 - j * 0.07))
				draw_circle(pos, 16, Color(0.43, 0.95, 1.0, 0.6))
				draw_circle(pos, 8, Color.WHITE)
			else:
				_burst(to, after, Color("#6ef3ff"), 14, 70)
				draw_circle(to, 30 * (1.0 - after), Color(0.8, 1, 1, 0.6 * (1.0 - after)))
		"daggers":
			for i in 4:
				var start := i * 0.12
				var k := clampf((p - start) / 0.25, 0.0, 1.0)
				if k <= 0.0:
					continue
				var a := 1.0 - clampf((p - start - 0.25) / 0.3, 0.0, 1.0)
				var c := to + Vector2([-22, 18, -10, 24][i], [-20, -6, 16, 22][i])
				var d := Vector2(1, -1).normalized() if i % 2 == 0 else Vector2(1, 1).normalized()
				draw_line(c - d * 34 * k, c + d * 34 * k, Color(1, 0.3, 0.4, a), 4.0)
				draw_line(c - d * 34 * k, c + d * 34 * k, Color(1, 1, 1, a), 1.5)
