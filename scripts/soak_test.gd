extends Node
# ==============================================================
#  soak_test.gd  —  Autoload "SoakTest"  (T-20 ทดสอบเปิดเกมต่อเนื่องทั้งวัน)
#  ทำงานเฉพาะเมื่อเปิดเกมด้วยอาร์กิวเมนต์  -- --soak  เท่านั้น เช่น
#     CosmosExplorer.exe -- --soak
#     CosmosExplorer.exe -- --soak --soak-interval=60 --soak-planet=moon
#  เล่นเองวนรอบ: เริ่มด่าน → บังคับยานสุ่ม → ตอบ quiz → จบ (ชนะ/แพ้) → เริ่มใหม่
#  บันทึก FPS / หน่วยความจำ / จำนวน object ทุก --soak-interval วินาที (ค่าเริ่มต้น 600)
#  ลงไฟล์ user://soak_log.csv — ไม่บันทึกคะแนนลง Leaderboard ระหว่างทดสอบ
# ==============================================================

const LOG_PATH := "user://soak_log.csv"

var active: bool = false
var _interval: float = 600.0
var _planet_id: String = "moon"
var _elapsed: float = 0.0
var _next_log: float = 0.0
var _rounds: int = 0
var _scene_time: float = 0.0
var _last_scene: String = ""
var _steer_timer: float = 0.0
var _quiz_timer: float = 0.0

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--soak":
			active = true
		elif a.begins_with("--soak-interval="):
			_interval = maxf(5.0, a.get_slice("=", 1).to_float())
		elif a.begins_with("--soak-planet="):
			_planet_id = a.get_slice("=", 1)
	if not active:
		set_process(false)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	LeaderboardManager.save_enabled = false
	IdleWatcher.process_mode = Node.PROCESS_MODE_DISABLED   # ไม่ให้ Auto-Reset ขัดการทดสอบ
	var f := FileAccess.open(LOG_PATH, FileAccess.WRITE)
	if f:
		f.store_line("elapsed_min,rounds,fps,static_mem_mb,video_mem_mb,objects,nodes,orphan_nodes,resources")
	print("SoakTest: เริ่มทดสอบ interval=%ss planet=%s log=%s" % [_interval, _planet_id, ProjectSettings.globalize_path(LOG_PATH)])

func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _next_log:
		_next_log += _interval
		_write_log()

	var scene := get_tree().current_scene
	var path := scene.scene_file_path if scene else ""
	if path != _last_scene:
		_last_scene = path
		_scene_time = 0.0
		if path.ends_with("gameplay.tscn"):
			_rounds += 1
	_scene_time += delta

	if path.ends_with("gameplay.tscn"):
		_drive_gameplay(delta)
	elif path.ends_with("landing.tscn"):
		if _scene_time > 20.0:   # ฉากลงจอดเล่นแอนิเมชันเอง เผื่อค้างให้ข้ามไป
			_start_round()
	elif _scene_time > 4.0 and path != "":
		_start_round()   # attract / win / game_over / leaderboard / ฯลฯ → เริ่มรอบใหม่

func _start_round() -> void:
	_scene_time = 0.0
	get_tree().paused = false
	TouchInput.reset()
	GameManager.player_name = "SOAK"
	GameManager.player_avatar = _rounds % 3   # สลับยานทุกรอบ
	var planet := PlanetData.get_planet(_planet_id)
	if planet.is_empty():
		planet = PlanetData.planets[0]
	GameManager.start_mission(planet)
	GameManager.go_to_scene("gameplay")

func _drive_gameplay(delta: float) -> void:
	# quiz เปิดอยู่ (เกม pause) → กดคำตอบแรก แล้วรอปิดเอง
	if get_tree().paused:
		_quiz_timer += delta
		if _quiz_timer > 2.0:
			_quiz_timer = 0.0
			_press_quiz_answer()
		return
	_quiz_timer = 0.0
	_steer_timer -= delta
	if _steer_timer <= 0.0:
		_steer_timer = randf_range(0.3, 1.2)
		for a in ["steer_left", "steer_right", "boost"]:
			Input.action_release(a)
		var r := randf()
		if r < 0.35:
			Input.action_press("steer_left")
		elif r < 0.70:
			Input.action_press("steer_right")
		if randf() < 0.15:
			Input.action_press("boost")

func _press_quiz_answer() -> void:
	var quiz := get_tree().current_scene.get_node_or_null("QuizPopup")
	if quiz == null or not quiz.visible:
		return
	for b in quiz.find_children("*", "Button", true, false):
		var btn := b as Button
		if btn.is_visible_in_tree() and not btn.disabled:
			btn.pressed.emit()
			return

func _write_log() -> void:
	var row := "%.1f,%d,%d,%.1f,%.1f,%d,%d,%d,%d" % [
		_elapsed / 60.0, _rounds,
		Performance.get_monitor(Performance.TIME_FPS),
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.OBJECT_COUNT),
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)]
	print("SOAK ", row)
	var f := FileAccess.open(LOG_PATH, FileAccess.READ_WRITE)
	if f:
		f.seek_end()
		f.store_line(row)
