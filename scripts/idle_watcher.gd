extends CanvasLayer
# ==============================================================
#  idle_watcher.gd  —  Autoload Singleton  ชื่อ "IdleWatcher"
#  Auto-Reset ทั้งเกม: ไม่มีการแตะ/คลิก/กดปุ่มครบ GameSettings.idle_timeout วินาที
#  → หยุดเกม + นับถอยหลังเตือน WARN_SECONDS วินาที → กลับหน้า Attract
#  แตะจอระหว่างนับถอยหลัง = เล่นต่อ (หน้า Attract มีตัวจับเวลาของตัวเองอยู่แล้ว)
# ==============================================================

const WARN_SECONDS: float = 10.0
const ATTRACT_SCENE: String = "res://scenes/attract.tscn"

var _idle_time:   float = 0.0
var _warning:     bool  = false
var _warn_left:   float = 0.0
var _we_paused:   bool  = false   # หยุดเกมเองตอนเตือน → คืนค่าตอนยกเลิก
var _held_points: Dictionary = {} # นิ้ว/ปุ่มเมาส์ที่กดค้างอยู่ (กดค้างเลี้ยว = ยังเล่นอยู่)

var _panel: Control = null
var _count_label: Label = null

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_panel.visible = false
	# รับ input ที่ระดับหน้าต่าง (ก่อนกระจายไปฉาก) — ฉากที่ set_input_as_handled เองก็ยังนับเป็นการใช้งาน
	get_tree().root.window_input.connect(_on_window_input)

func _on_window_input(event: InputEvent) -> void:
	var activity := false
	if event is InputEventScreenTouch:
		if event.pressed: _held_points["t%d" % event.index] = true
		else: _held_points.erase("t%d" % event.index)
		activity = true
	elif event is InputEventMouseButton:
		if event.pressed: _held_points["m%d" % event.button_index] = true
		else: _held_points.erase("m%d" % event.button_index)
		activity = true
	elif event is InputEventScreenDrag or event is InputEventKey or event is InputEventJoypadButton:
		activity = true
	elif event is InputEventMouseMotion and event.button_mask != 0:
		activity = true
	if not activity:
		return
	_idle_time = 0.0
	if _warning:
		_cancel_warning()   # แผงคำเตือน (MOUSE_FILTER_STOP) บังปุ่มข้างหลังไว้ระหว่างเตือน

func _process(delta: float) -> void:
	if _on_attract():
		_idle_time = 0.0
		if _warning:
			_cancel_warning()
		return
	if not _held_points.is_empty():
		_idle_time = 0.0
		return
	if _warning:
		_warn_left -= delta
		_count_label.text = str(ceili(maxf(_warn_left, 0.0)))
		if _warn_left <= 0.0:
			_reset_to_attract()
		return
	_idle_time += delta
	if _idle_time >= GameSettings.idle_timeout:
		_start_warning()

func _on_attract() -> bool:
	var scene := get_tree().current_scene
	return scene == null or scene.scene_file_path == ATTRACT_SCENE

func _start_warning() -> void:
	_warning   = true
	_warn_left = WARN_SECONDS
	_we_paused = not get_tree().paused
	get_tree().paused = true
	_count_label.text = str(ceili(WARN_SECONDS))
	_panel.visible = true

func _cancel_warning() -> void:
	_warning = false
	# ซ่อนแผงหลังจบการกระจาย input เฟรมนี้ — แตะที่ปิดคำเตือนจะไม่ทะลุไปกดปุ่มข้างหลัง
	_panel.set_deferred("visible", false)
	if _we_paused:
		get_tree().paused = false
	_we_paused = false

func _reset_to_attract() -> void:
	_warning   = false
	_we_paused = false
	_idle_time = 0.0
	_held_points.clear()
	_panel.visible = false
	get_tree().paused = false
	GameManager.is_game_running = false
	GameManager.go_to_scene("attract")

# ── UI คำเตือน ─────────────────────────────────────────────────
func _build_ui() -> void:
	_panel = ColorRect.new()
	(_panel as ColorRect).color = Color(0, 0, 0, 0.7)
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_panel)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical   = Control.GROW_DIRECTION_BOTH
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 24)
	_panel.add_child(box)

	var msg := Label.new()
	msg.text = "ยังเล่นอยู่ไหม?\nเกมจะกลับสู่หน้าแรกใน"
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.add_theme_font_size_override("font_size", 56)
	msg.add_theme_color_override("font_color", Color.WHITE)
	box.add_child(msg)

	_count_label = Label.new()
	_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count_label.add_theme_font_size_override("font_size", 160)
	_count_label.add_theme_color_override("font_color", UITheme.C_ACCENT_GOLD)
	box.add_child(_count_label)

	var hint := Label.new()
	hint.text = "แตะหน้าจอเพื่อเล่นต่อ"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 44)
	hint.add_theme_color_override("font_color", UITheme.C_ACCENT_CYAN)
	box.add_child(hint)
