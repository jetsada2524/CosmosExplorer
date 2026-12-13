extends Node
# ==============================================================
#  cockpit_fx.gd — เอฟเฟกต์ห้องนักบินที่ลูกค้าขอ (13/12/2026)
#  1) ยานเอียงตามการเลี้ยว: เอียงภาพห้องนักบิน (CanvasLayer) + กล้อง 3D หมุนตาม
#  2) แสงความเร็วตอน BOOST: เส้นแสงพุ่งจากกลางจอ + ขอบจอเรืองฟ้า + มุมกล้องกว้างขึ้น
#  3) เตือนใกล้หมด: HP ≤ 30% ขอบจอกระพริบแดง · พลังบูสต์ ≤ 20% ขอบล่างกระพริบส้ม
#  สร้างโดย gameplay.gd — ใช้ CanvasLayer 7 (ใต้ภาพห้องนักบิน) และ 9 (เหนือภาพห้องนักบิน)
# ==============================================================

const TILT_MAX_DEG  := 2.6     # เอียงภาพห้องนักบินสูงสุด (องศา)
const TILT_SCALE    := 1.045   # ขยายเล็กน้อยกันขอบภาพโผล่ตอนเอียง
const TILT_SPEED    := 6.0
const FOV_NORMAL    := 80.0
const FOV_BOOST     := 88.0
const HP_WARN       := 30.0
const ENG_WARN      := 20.0
const STREAK_COUNT  := 46

var cockpit_layer: CanvasLayer = null   # ภาพห้องนักบิน + เกจ (gameplay.gd ตั้งให้)
var camera: Camera3D = null

var _tilt := 0.0          # -1..1
var _boost := 0.0         # 0..1 ความแรงเอฟเฟกต์บูสต์
var _speed_ctrl: Control = null
var _warn_ctrl: Control = null
var _streaks: Array = []  # [angle, dist(0..1), speed, length, width]


func _ready() -> void:
	var low := CanvasLayer.new()
	low.layer = 7
	add_child(low)
	_speed_ctrl = Control.new()
	_speed_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_speed_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speed_ctrl.draw.connect(_draw_speed)
	low.add_child(_speed_ctrl)

	var high := CanvasLayer.new()
	high.layer = 9
	add_child(high)
	_warn_ctrl = Control.new()
	_warn_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_warn_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_warn_ctrl.draw.connect(_draw_warn)
	high.add_child(_warn_ctrl)

	for i in STREAK_COUNT:
		_streaks.append(_new_streak(randf()))


func _new_streak(d: float) -> Array:
	# เส้นแสงเฉพาะด้านซ้าย/ขวา (มุม ±35° จากแนวนอน) — กลางจอโล่งไว้ให้มองอุปสรรค
	var ang := randf_range(-0.6, 0.6) + (PI if randf() < 0.5 else 0.0)
	return [ang, d, randf_range(0.9, 1.6), randf_range(0.10, 0.22), randf_range(1.5, 3.5)]

func _process(delta: float) -> void:
	var running := GameManager.is_game_running and not get_tree().paused
	# ── 1) เอียง ─────────────────────────────────────────────
	var dir := 0.0
	if running:
		dir = (-1.0 if TouchInput.is_steering_left else 0.0) + (1.0 if TouchInput.is_steering_right else 0.0)
	_tilt = lerpf(_tilt, dir, clampf(delta * TILT_SPEED, 0.0, 1.0))
	if cockpit_layer:
		var vs := get_viewport().get_visible_rect().size
		var c := vs * 0.5
		# เลี้ยวซ้าย (_tilt < 0) → ห้องนักบินเอียงซ้าย = ด้านซ้ายต่ำลง (หมุนทวนเข็มบนจอ = มุมติดลบ)
		var rot := deg_to_rad(TILT_MAX_DEG) * _tilt
		var sc := lerpf(1.0, TILT_SCALE, absf(_tilt))
		cockpit_layer.transform = Transform2D(rot, Vector2(sc, sc), 0.0, c) * Transform2D(0.0, -c)

	# ── 2) บูสต์ ─────────────────────────────────────────────
	var boosting := running and TouchInput.is_boosting and GameManager.can_boost()
	_boost = move_toward(_boost, 1.0 if boosting else 0.0, delta * (3.0 if boosting else 2.0))
	if camera:
		camera.fov = lerpf(FOV_NORMAL, FOV_BOOST, _boost)
	if _boost > 0.01:
		for s in _streaks:
			s[1] += s[2] * delta * 1.6
			if s[1] > 1.0:
				var ns := _new_streak(0.05)
				for k in ns.size():
					s[k] = ns[k]
	_speed_ctrl.queue_redraw()
	_warn_ctrl.queue_redraw()


# เส้นแสงความเร็วเฉพาะด้านข้างจอ + ขอบซ้าย/ขวาเรืองฟ้า (อยู่ใต้ภาพห้องนักบิน → เห็นเฉพาะนอกหน้าต่าง)
# กลางจอ (เลนที่อุปสรรคลอยมา) ไม่มีเส้นแสงรบกวน
const SIDE_CLEAR := 0.30   # ครึ่งความกว้างของช่องกลางจอที่ไม่วาดเส้นแสง (สัดส่วนของความกว้างจอ)

func _draw_speed() -> void:
	if _boost <= 0.01:
		return
	var sz := _speed_ctrl.size
	var c := Vector2(sz.x * 0.5, sz.y * 0.37)   # จุดหายลับ ≈ ขอบฟ้า (กล้องก้ม 12°)
	var reach := sz.length() * 0.6
	var clear_x := sz.x * SIDE_CLEAR
	for s in _streaks:
		var dirv := Vector2(cos(s[0]), sin(s[0]) * 0.75)
		var d0: float = s[1]
		var p0: Vector2 = c + dirv * reach * d0 * d0
		var p1: Vector2 = c + dirv * reach * minf(1.0, d0 + s[3]) * minf(1.0, d0 + s[3])
		if absf(p1.x - c.x) < clear_x:
			continue
		if absf(p0.x - c.x) < clear_x:   # ตัดส่วนที่ล้ำเข้ากลางจอ
			p0 = p0.lerp(p1, (clear_x - absf(p0.x - c.x)) / maxf(1.0, absf(p1.x - p0.x)))
		var a := _boost * clampf(d0 * 2.5, 0.0, 1.0) * 0.85
		_speed_ctrl.draw_line(p0, p1, Color(0.70, 0.92, 1.0, a), s[4] * (0.5 + d0), true)
	# ขอบซ้าย/ขวาเรืองฟ้า
	var g := 0.22 * _boost
	for i in 14:
		var f := float(i) / 14.0
		var cc := Color(0.30, 0.75, 1.0, g * (1.0 - f) * (1.0 - f))
		var d := 160.0 * f
		_speed_ctrl.draw_rect(Rect2(d, 0, 160.0 / 14.0 + 1.0, sz.y), cc)
		_speed_ctrl.draw_rect(Rect2(sz.x - d - 160.0 / 14.0 - 1.0, 0, 160.0 / 14.0 + 1.0, sz.y), cc)


# ขอบจอกระพริบเตือนเมื่อ HP/พลังบูสต์ใกล้หมด (เหนือภาพห้องนักบิน)
func _draw_warn() -> void:
	if not GameManager.is_game_running:
		return
	var sz := _warn_ctrl.size
	var t := Time.get_ticks_msec() * 0.001
	if GameManager.current_hp <= HP_WARN and GameManager.current_hp > 0.0:
		# ยิ่ง HP น้อย ยิ่งกระพริบเร็วและเข้ม
		var k := 1.0 - GameManager.current_hp / HP_WARN
		var pulse := 0.5 + 0.5 * sin(t * lerpf(5.0, 9.0, k))
		_edge_glow(_warn_ctrl, sz, Color(1.0, 0.10, 0.08, lerpf(0.45, 0.75, k) * (0.25 + 0.75 * pulse)), 230.0)
		_warn_text(sz, "⚠ HP ใกล้หมด! ระวังการชน", Color(1.0, 0.35, 0.30, 0.6 + 0.4 * pulse), 0.20)
	if GameManager.current_energy <= ENG_WARN or GameManager.boost_locked:
		var pulse2 := 0.5 + 0.5 * sin(t * 6.0)
		var col := Color(1.0, 0.62, 0.10, 0.55 * pulse2)
		# แถบเรืองส้มที่ขอบล่าง (ใกล้เกจ BOOST)
		var h := 120.0
		for i in 12:
			var f := float(i) / 12.0
			_warn_ctrl.draw_rect(Rect2(0, sz.y - h * (1.0 - f), sz.x, h / 12.0 + 1.0),
				Color(col.r, col.g, col.b, col.a * f * f))
		if GameManager.current_hp > HP_WARN:
			_warn_text(sz, "⚡ พลังบูสต์ใกล้หมด", Color(1.0, 0.75, 0.30, 0.55 + 0.45 * pulse2), 0.20)


func _warn_text(sz: Vector2, txt: String, col: Color, y_frac: float) -> void:
	var font := _warn_ctrl.get_theme_default_font()
	var fs := 34
	var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p := Vector2((sz.x - w) * 0.5, sz.y * y_frac)
	_warn_ctrl.draw_string_outline(font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, Color(0, 0, 0, col.a * 0.8))
	_warn_ctrl.draw_string(font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


# แสงไล่จากขอบจอเข้าด้านใน (วาดเป็นแถบบาง ๆ หลายชั้น)
func _edge_glow(ci: CanvasItem, sz: Vector2, col: Color, width: float) -> void:
	var steps := 14
	for i in steps:
		var f := float(i) / float(steps)
		var a := col.a * (1.0 - f) * (1.0 - f)
		var d := width * f
		var th := width / steps + 1.0
		var cc := Color(col.r, col.g, col.b, a)
		ci.draw_rect(Rect2(0, d, sz.x, th), cc)                 # บน
		ci.draw_rect(Rect2(0, sz.y - d - th, sz.x, th), cc)     # ล่าง
		ci.draw_rect(Rect2(d, 0, th, sz.y), cc)                 # ซ้าย
		ci.draw_rect(Rect2(sz.x - d - th, 0, th, sz.y), cc)     # ขวา
