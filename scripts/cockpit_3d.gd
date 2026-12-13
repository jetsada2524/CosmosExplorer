extends Node3D
# ==============================================================
#  cockpit_3d.gd  —  3D First-Person Cockpit Controller
#
#  กล้อง (ยาน) เคลื่อนที่ไปข้างหน้าตาม -Z ตลอดเวลา
#  อุกกาบาตอยู่คงที่ในโลก  ผู้เล่นหลบด้วยการเลี้ยวซ้าย/ขวา
#  Cockpit 3D จาก Blender (spaceship.glb) เชื่อมกับ game state
# ==============================================================

signal quiz_triggered
signal shield_changed(active: bool)

# ── Field ────────────────────────────────────────────────────────
const SPAWN_AHEAD      := 80.0    # มองเห็นล่วงหน้า ~2–3 แถว (แถวห่างขึ้นแล้ว)
const KILL_BEHIND      :=  6.0
const HIT_DEPTH        :=  2.5
const HIT_RADIUS_BASE  :=  2.0

const SPREAD_X         :=  8.0    # กว้างเท่า STEER_RANGE → ครอบคลุมเต็มสนาม
const SPREAD_Y_MIN     := -2.2
const SPREAD_Y_MAX     :=  3.2

# ── Cockpit viewport zone ─────────────────────────────────────────
# spawn เฉพาะในกรอบมองเห็นของ cockpit
const ZONE_MID_MIN     :=  0.4    # ใกล้ระดับกล้อง (CAM_Y 1.2) → ชนได้จริง
const ZONE_MID_MAX     :=  2.0
const FPS_PITCH_DEG    := -12.0   # ก้มกล้อง → อุปสรรค/ไอเทม (ระดับสายตา) อยู่กึ่งกลางความสูงของหน้าต่าง (~37% จากบนจอ)


# ── Spawn intervals (difficulty-scaled) ──────────────────────────
# ถี่ขึ้นเพื่อให้มีหลายแถวข้างหน้า → เกิด pattern หลบแบบ weaving
const MID_INTERVAL_BASE_MIN := 1.20  # difficulty 1 → 3-4 แถวข้างหน้า
const MID_INTERVAL_BASE_MAX := 1.80
const MID_INTERVAL_HARD_MIN := 0.50  # difficulty 5 → 7-10 แถวข้างหน้า
const MID_INTERVAL_HARD_MAX := 0.80

# ── Spawn count per wave ──────────────────────────────────────────
const WAVE_COUNT_MIN    :=  1    # 1–2 ก้อนต่อแถว (เหลือช่องให้ลอดผ่าน)
const WAVE_COUNT_MAX    :=  2

# ── Row / Bar spawn system (ตาม top-view design) ─────────────────
# สนามคือเลนกว้าง ±LANE_HALF (= ขอบที่ยานเลี้ยวไปได้สุด)
# อุกกาบาตเกิดเป็น "แถว" ตามแกน Z ทุก ๆ ROW_GAP หน่วย
# แต่ละแถวมี 1–2 "แท่ง" (bar) = อุกกาบาตหลายก้อนเรียงเป็นกำแพงแนวนอน
# ทุกแถวรับประกันว่ามี "ทางรอด" (safe corridor) ที่เลี้ยวไปทันเสมอ
const LANE_HALF          := 8.0     # = STEER_RANGE (ขอบซ้าย/ขวาสุดที่ยานไปได้)
const ROW_GAP_EASY       := 58.0    # ระยะห่างแถว (difficulty 1) — ห่างขึ้น 2 เท่า = spawn น้อยลงครึ่งหนึ่ง
const ROW_GAP_HARD       := 38.0    # ระยะห่างแถว (difficulty 5)
const SAFE_HALF_EASY     := 2.50    # ครึ่งความกว้างทางรอด (easy)
const SAFE_HALF_HARD     := 1.90    # ครึ่งความกว้างทางรอด (hard)
const BAR_W_MIN_EASY     := 0.20    # ความกว้าง bar เป็นสัดส่วนของเลน
const BAR_W_MAX_EASY     := 0.30
const BAR_W_MIN_HARD     := 0.25
const BAR_W_MAX_HARD     := 0.40
const BAR_W_SHORT        := 0.15    # bar สั้น (ใช้ในแถวคู่)
const DOUBLE_CHANCE_EASY := 0.15    # โอกาสแถวที่มี 2 bar
const DOUBLE_CHANCE_HARD := 0.35
const BAR_STEP           := 1.40    # ระยะห่างก้อนใน bar
const BAR_Y              := 1.2     # = CAM_Y → อยู่บนเส้นขอบฟ้า กลางช่องมองพอดี
const BAR_DEPTH          := 1.0     # ความหนา hitbox ตามแกน Z
const SHIP_HALF_W        := 0.40    # ครึ่งความกว้าง hitbox ยาน (ผู้เล่นมองเห็นยานเป็นจุดกลางจอ — เดิม 0.7 เฉียดแล้วโดน)
const ITEM_CHANCE        := 0.35    # โอกาสมี item อยู่บนทางรอด
# กล่องคำถามออกตามรอบ: ช่วงห่าง = เวลาด่าน ÷ จำนวนคำถามของดาว (ไม่สุ่มแล้ว)
# QUIZ_MIN_INTERVAL กันไม่ให้ถี่เกินไปถ้า admin ตั้งเวลาด่านสั้นมาก
const QUIZ_MIN_INTERVAL    := 10.0
const ITEM_EMISSION      := 0.6     # ความเรืองแสงของผิว item (เดิม 5.0)
const ITEM_PICKUP_R      := 1.80    # รัศมีเก็บ item (แกน X) — ขยายตาม item ที่ใหญ่ขึ้น 3 เท่า
const STEER_SAFETY       := 0.65    # เผื่อเวลาเลี้ยว (0–1)

# ── อุปสรรค 5 ชนิดตาม storyboard (Scene 04) ─────────────────────
# ดาวเคราะห์น้อย / เศษยาน  = กำแพงในแถว (นิ่ง) — ทุกแถวยังมีทางรอดเสมอ
# อุกกาบาต / ดาวหาง        = พุ่งเข้าหายาน (อุกกาบาตเล็งตรง, ดาวหางเฉียงข้ามเลน)
# ฝุ่นดาว                  = เมฆบนเส้นทาง ไม่เสีย HP แต่บังการมองเห็นชั่วคราว
const OBSTACLE_DAMAGE: Dictionary = {
    "asteroid": 25.0,   # ก้อนใหญ่ ชนแล้วเสียมาก
    "debris":   15.0,
    "meteor":   20.0,
    "comet":    20.0,
}
const DEBRIS_CHANCE_EASY  := 0.25    # โอกาสที่ bar เป็นเศษยาน (ที่เหลือเป็นดาวเคราะห์น้อย)
const DEBRIS_CHANCE_HARD  := 0.45
const DUST_CHANCE_EASY    := 0.10    # โอกาสมีฝุ่นดาวบนทางรอดต่อแถว
const DUST_CHANCE_HARD    := 0.20
const MOVER_INTERVAL_EASY := 16.0    # ช่วงห่างอุกกาบาต/ดาวหางพุ่งเข้าหา (วินาที)
const MOVER_INTERVAL_HARD := 8.0
const COMET_CHANCE_EASY   := 0.25    # ที่เหลือเป็นอุกกาบาต
const COMET_CHANCE_HARD   := 0.50
const METEOR_SPEED_MIN    := 20.0    # ความเร็วพุ่งเข้าหา (เพิ่มจากความเร็วยาน)
const METEOR_SPEED_MAX    := 28.0
const COMET_SPEED_MIN     := 14.0
const COMET_SPEED_MAX     := 20.0
const COMET_DRIFT_MIN     := 1.2     # ความเร็วเฉียงข้ามเลน
const COMET_DRIFT_MAX     := 2.2
const MOVER_HIT_R         := 1.0     # รัศมีชนของอุกกาบาต/ดาวหาง (แกน X) ≈ ขนาดก้อนที่เห็น
const DUST_HAZE_HOLD      := 1.5     # ฝุ่นบังเต็มที่กี่วินาที แล้วค่อยจางใน DUST_HAZE_FADE
const DUST_HAZE_FADE      := 2.0

# ── Movement ─────────────────────────────────────────────────────
const STEER_RANGE     :=  8.0
const STEER_SPEED     := 12.0
const CAM_Y           :=  1.2

const FLY_SPEED_BASE  := 18.0   # (legacy — ใช้ _fly_speed() แทน)
const FLY_SPEED_BOOST := 32.0
# ── ความเร็วยานตามระดับความยาก (ยานบินไปข้างหน้าเอง) ─────────────
const FLY_SPEED_EASY  := 14.0   # difficulty 1
const FLY_SPEED_HARD  := 26.0   # difficulty 5
const BOOST_MULT      := 1.75   # BOOST = ความเร็วปกติ × 1.75
const BOOST_DRAIN     := 20.0
const ENERGY_REGEN    :=  6.0    # energy per second when not boosting

# ── Obstacle type weights ─────────────────────────────────────────
const TYPE_WEIGHTS := {
    "threat": 0.55,
    "quiz":   0.15,
    "shield": 0.12,
    "energy": 0.10,
    "score":  0.08,
}

const TINT_COLORS := {
    "threat": Color(1.00, 0.55, 0.30),
    "quiz":   Color(0.30, 0.70, 1.00),
    "shield": Color(0.55, 0.30, 1.00),
    "energy": Color(0.15, 1.00, 0.55),
    "score":  Color(1.00, 0.88, 0.20),
}

# ── Ship cockpit constants ────────────────────────────────────────
# ตำแหน่งยาน relative to camera (camera child) — ปรับตรงนี้เพื่อ frame cockpit
const SHIP_SCALE  := 0.60
const SHIP_OFFSET := Vector3(0.0, -0.76, 0.0)

# ── Powerup 3D model mapping ──────────────────────────────────────
# เมื่อ spawn type ≠ threat ให้ใช้ GLB โมเดลจริง แทนก้อนหินสีทา
const TYPE_TO_POWERUP_MODEL: Dictionary = {
    "quiz":   "mystery_box",
    "shield": "roman_shield",
    "energy": "energy_tank",
    "score":  "star",
}
# สเกลในโลก 3D สำหรับแต่ละโมเดล (พอดีให้เห็นชัด + hit-box สมเหตุสมผล)
const POWERUP_SCALE_3D: Dictionary = {
    "mystery_box":  3.30,
    "roman_shield": 3.00,
    "energy_tank":  3.30,
    "star":         2.70,
}
# ── Capsule GLB (ใหม่) — ถ้ามีไฟล์จะใช้แทนโมเดลเดิมอัตโนมัติ ─────
# ใช้วัสดุจาก Blender ตามเดิม (ไม่ทาสีทับ) และปรับขนาดให้สูง CAPSULE_HEIGHT
const TYPE_TO_CAPSULE_MODEL: Dictionary = {
    "quiz":   "quiz_capsule",
    "shield": "shield_capsule",
    "energy": "energy_capsule",
    "score":  "star_capsule",
}
const CAPSULE_HEIGHT := 2.0    # ความสูงในโลก 3D (≈ 3 เท่าของ item เดิม)
const CAPSULE_LIGHT_COLOR: Dictionary = {
    "quiz_capsule":   Color(0.70, 0.35, 1.00),   # ม่วง
    "shield_capsule": Color(0.35, 0.70, 1.00),   # ฟ้า
    "energy_capsule": Color(1.00, 0.85, 0.25),   # เหลือง
    "star_capsule":   Color(1.00, 0.80, 0.20),   # ทอง
}

# สีแสงเรืองรองของแต่ละ powerup (emissive + OmniLight)
const POWERUP_GLOW_COLOR: Dictionary = {
    "mystery_box":  Color(0.30, 0.70, 1.00),   # ฟ้า — quiz
    "roman_shield": Color(0.60, 0.25, 1.00),   # ม่วง — shield
    "energy_tank":  Color(0.10, 1.00, 0.55),   # เขียว — energy
    "star":         Color(1.00, 0.88, 0.15),   # ทอง — score
}

# gauge needle rotation range (radians) — ซ้ายสุด=0%  ขวาสุด=100%
const NEEDLE_MIN_ANGLE := -0.75   # radians (≈ -43°)
const NEEDLE_MAX_ANGLE :=  0.75   # radians (≈ +43°)

# ── Node refs ─────────────────────────────────────────────────────
@onready var camera:      Camera3D = $Camera3D
@onready var meteor_root: Node3D   = $MeteoriteRoot

# ── State ─────────────────────────────────────────────────────────
var quiz_active:    bool  = false
var _quiz_slots:    int   = 0      # จำนวนกล่องคำถามทั้งหมดในด่านนี้
var _quiz_spawned:  int   = 0      # สร้างกล่องคำถามไปแล้วกี่กล่อง
var _quiz_interval: float = 0.0    # วินาทีระหว่างกล่องคำถาม
var _shield_active: bool  = false

var _spawn_timer:   float = 0.0   # middle zone timer
var _next_interval: float = 1.5   # set properly in _ready after difficulty read
var _deco_timer:    float = 0.0   # decorative (top/bottom) zone timer
var _deco_next:     float = 0.35
var _next_row_z:    float = -SPAWN_AHEAD   # Z ของแถวถัดไปที่จะ spawn
var _mover_timer:   float = 6.0            # อุกกาบาต/ดาวหางตัวแรกพุ่งมาหลังเริ่ม 6 วิ
var _path_x:        float = 0.0            # กลางทางรอดของแถวล่าสุด
var _prev_cam_z:    float = 0.0            # กันทะลุ hitbox ตอน fps ต่ำ

var _active_meteors: Array[Node3D] = []
var _ship_glb: PackedScene = null
var _powerup_packed: Dictionary = {}   # model_id → PackedScene

# ── Zone system ───────────────────────────────────────────────────
var _zone_idx:        int              = 0
var _zone_pitch:      float            = 0.0
var _zone_roll_extra: float            = 0.0   # wormhole oscillation offset
var _zone_roll_acc:   float            = 0.0   # accumulator for sin oscillation
var _env:             Environment      = null
var _we:              WorldEnvironment = null
# ── Background scene ──────────────────────────────────────────────
var _star_root: Node3D         = null
var _bg_planet: MeshInstance3D = null

# ยาน 3 แบบ: avatar 0 = Rocket (spaceship.glb), 1 = UFO (ufo.glb), 2 = Comet (ship_comet.glb)
const COMET_SHIP_PATH := "res://assets/models/ship_comet.glb"
var _is_ufo:     bool = false
var _is_special: bool = false

# Ship cockpit node refs (populated after GLB instantiate)
var _ship_node:        Node3D         = null
# ── Rocket-specific refs ────────────────────────────────────────────────
var _needle_hp:        Node3D         = null
var _needle_energy:    Node3D         = null
var _progress_fill:    Node3D         = null
var _screen_shield:    MeshInstance3D = null
var _thruster_l:       MeshInstance3D = null
var _thruster_r:       MeshInstance3D = null
var _btn_boost:        Node3D         = null
var _btn_left:         Node3D         = null
var _btn_right:        Node3D         = null
# ── UFO-specific refs ──────────────────────────────────────────────────
var _ufo_hp_gauge:     MeshInstance3D = null   # UFO_HPGauge
var _ufo_eng_gauge:    MeshInstance3D = null   # UFO_EnergyGauge
var _ufo_progress:     Node3D         = null   # UFO_MissionProgressBar
var _ufo_shield:       MeshInstance3D = null   # UFO_ShieldScreen
var _ufo_engine:       MeshInstance3D = null   # UFO_EngineGlow
var _ufo_btn_boost:    Node3D         = null   # UFO_BoostButton
var _ufo_btn_left:     Node3D         = null   # UFO_TurnLeftButton
var _ufo_btn_right:    Node3D         = null   # UFO_TurnRightButton
# ── Special-specific refs ──────────────────────────────────────────────
var _spc_hp_gauge:     MeshInstance3D = null   # Special_HPGauge
var _spc_eng_gauge:    MeshInstance3D = null   # Special_EnergyGauge
var _spc_progress:     Node3D         = null   # Special_MissionProgressBar
var _spc_shield:       MeshInstance3D = null   # Special_ShieldScreen
var _spc_nozzle_l:     MeshInstance3D = null   # Special_EngineNozzleL
var _spc_nozzle_r:     MeshInstance3D = null   # Special_EngineNozzleR
var _spc_btn_boost:    Node3D         = null   # Special_BoostButton
var _spc_btn_left:     Node3D         = null   # Special_TurnLeftButton
var _spc_btn_right:    Node3D         = null   # Special_TurnRightButton

# Cached "rest" positions for button press offset
var _btn_boost_rest_y:  float = 0.0
var _btn_left_rest_y:   float = 0.0
var _btn_right_rest_y:  float = 0.0
var _fill_rest_x:       float = 0.0
var _fill_half_width:   float = 0.0

# Materials for live updates (Rocket)
var _mat_thruster_l: StandardMaterial3D = null
var _mat_thruster_r: StandardMaterial3D = null
var _mat_shield:     StandardMaterial3D = null
# Materials for live updates (UFO)
var _mat_ufo_hp:     StandardMaterial3D = null
var _mat_ufo_energy: StandardMaterial3D = null
var _mat_ufo_shield: StandardMaterial3D = null
var _mat_ufo_engine: StandardMaterial3D = null
# Materials for live updates (Special)
var _mat_spc_hp:       StandardMaterial3D = null
var _mat_spc_energy:   StandardMaterial3D = null
var _mat_spc_shield:   StandardMaterial3D = null
var _mat_spc_nozzle_l: StandardMaterial3D = null
var _mat_spc_nozzle_r: StandardMaterial3D = null

# ── Ready ──────────────────────────────────────────────────────────
func _ready() -> void:
    # อุกกาบาตสร้างแบบ procedural (AsteroidFactory) — ไม่ใช้ meteorites.glb แล้ว (texture เรียบ ดูเป็นดินน้ำมัน)
    # เลือกโมเดลยานตาม avatar (0=Rocket, 1=UFO, 2=Special)
    var _avatar := GameManager.player_avatar
    _is_ufo     = (_avatar == 1)
    _is_special = (_avatar == 2)
    var ship_path: String
    match _avatar:
        1: ship_path = "res://assets/models/ufo.glb"
        2: ship_path = COMET_SHIP_PATH if ResourceLoader.exists(COMET_SHIP_PATH) else "res://assets/models/star.glb"
        _: ship_path = "res://assets/models/spaceship.glb"
    _ship_glb  = load(ship_path)
    # โหลด powerup GLBs (energy_tank / mystery_box / roman_shield / star)
    for model_id: String in TYPE_TO_POWERUP_MODEL.values():
        var path := "res://assets/models/powerups/%s.glb" % model_id
        if ResourceLoader.exists(path):
            _powerup_packed[model_id] = load(path)
        else:
            push_warning("cockpit_3d: powerup GLB missing: %s" % path)
    for model_id: String in TYPE_TO_CAPSULE_MODEL.values():
        var cpath := "res://assets/models/powerups/%s.glb" % model_id
        if ResourceLoader.exists(cpath):
            _powerup_packed[model_id] = load(cpath)
    camera.position = Vector3(0.0, CAM_Y, 0.0)
    _next_interval  = randf_range(_mid_interval_min(), _mid_interval_max())
    _setup_quiz_schedule()
    _spawn_cockpit_ship()
    _register_keyboard_inputs()
    _apply_camera_mode()
    _setup_nebula_sky()
    _setup_starfield()
    _setup_deco_field()
    _setup_bg_comet_pool()
    _setup_bg_planets()
    _build_route()
    _update_route(0.0)
    _setup_dust_haze()
    _warm_up_shaders()

# ────────────────────────────────────────────────────────────────
# COCKPIT SHIP SETUP
# ────────────────────────────────────────────────────────────────

func _spawn_cockpit_ship() -> void:
    if _ship_glb == null:
        push_warning("cockpit_3d: spaceship.glb not found")
        return

    _ship_node = _ship_glb.instantiate() as Node3D
    _ship_node.scale    = Vector3.ONE * SHIP_SCALE
    _ship_node.position = SHIP_OFFSET
    camera.add_child(_ship_node)   # ship เป็น child ของ camera → เคลื่อนที่ตามกล้อง

    _cache_ship_nodes()
    _setup_ship_materials()

func _cache_ship_nodes() -> void:
    if _is_ufo:
        # ── UFO node names ───────────────────────────────────────────────
        _ufo_hp_gauge   = _ship_node.find_child("UFO_HPGauge",            true, false) as MeshInstance3D
        _ufo_eng_gauge  = _ship_node.find_child("UFO_EnergyGauge",        true, false) as MeshInstance3D
        _ufo_progress   = _ship_node.find_child("UFO_MissionProgressBar", true, false)
        _ufo_shield     = _ship_node.find_child("UFO_ShieldScreen",       true, false) as MeshInstance3D
        _ufo_engine     = _ship_node.find_child("UFO_EngineGlow",         true, false) as MeshInstance3D
        _ufo_btn_boost  = _ship_node.find_child("UFO_BoostButton",        true, false)
        _ufo_btn_left   = _ship_node.find_child("UFO_TurnLeftButton",     true, false)
        _ufo_btn_right  = _ship_node.find_child("UFO_TurnRightButton",    true, false)
        # Cache rest positions (reuse same float vars)
        if _ufo_btn_boost:  _btn_boost_rest_y = _ufo_btn_boost.position.y
        if _ufo_btn_left:   _btn_left_rest_y  = _ufo_btn_left.position.y
        if _ufo_btn_right:  _btn_right_rest_y = _ufo_btn_right.position.y
        if _ufo_progress:
            _fill_rest_x     = _ufo_progress.position.x
            _fill_half_width = _ufo_progress.scale.x * 0.155
    elif _is_special:
        # ── Special (star.glb) node names ────────────────────────────────
        _spc_hp_gauge   = _ship_node.find_child("Special_HPGauge",            true, false) as MeshInstance3D
        _spc_eng_gauge  = _ship_node.find_child("Special_EnergyGauge",        true, false) as MeshInstance3D
        _spc_progress   = _ship_node.find_child("Special_MissionProgressBar", true, false)
        _spc_shield     = _ship_node.find_child("Special_ShieldScreen",       true, false) as MeshInstance3D
        _spc_nozzle_l   = _ship_node.find_child("Special_EngineNozzleL",      true, false) as MeshInstance3D
        _spc_nozzle_r   = _ship_node.find_child("Special_EngineNozzleR",      true, false) as MeshInstance3D
        _spc_btn_boost  = _ship_node.find_child("Special_BoostButton",        true, false)
        _spc_btn_left   = _ship_node.find_child("Special_TurnLeftButton",     true, false)
        _spc_btn_right  = _ship_node.find_child("Special_TurnRightButton",    true, false)
        if _spc_btn_boost:  _btn_boost_rest_y = _spc_btn_boost.position.y
        if _spc_btn_left:   _btn_left_rest_y  = _spc_btn_left.position.y
        if _spc_btn_right:  _btn_right_rest_y = _spc_btn_right.position.y
        if _spc_progress:
            _fill_rest_x     = _spc_progress.position.x
            _fill_half_width = _spc_progress.scale.x * 0.155
    else:
        # ── Rocket (spaceship.glb) node names ───────────────────────────
        _needle_hp     = _ship_node.find_child("Gauge_HP_Needle",          true, false)
        _needle_energy = _ship_node.find_child("Gauge_Energy_Needle",      true, false)
        _progress_fill = _ship_node.find_child("ProgressBar_Mission_Fill", true, false)
        _screen_shield = _ship_node.find_child("Screen_ShieldReady",       true, false) as MeshInstance3D
        _thruster_l    = _ship_node.find_child("ThrusterGlow_L",           true, false) as MeshInstance3D
        _thruster_r    = _ship_node.find_child("ThrusterGlow_R",           true, false) as MeshInstance3D
        _btn_boost     = _ship_node.find_child("Button_Boost",             true, false)
        _btn_left      = _ship_node.find_child("Button_TurnLeft",          true, false)
        _btn_right     = _ship_node.find_child("Button_TurnRight",         true, false)
        if _btn_boost:  _btn_boost_rest_y  = _btn_boost.position.y
        if _btn_left:   _btn_left_rest_y   = _btn_left.position.y
        if _btn_right:  _btn_right_rest_y  = _btn_right.position.y
        if _progress_fill:
            _fill_rest_x     = _progress_fill.position.x
            _fill_half_width = _progress_fill.scale.x * 0.155

func _setup_ship_materials() -> void:
    if _is_ufo:
        # ── UFO materials ─────────────────────────────────────────────────
        # HP Gauge face — glow color changes green→red with HP level
        _mat_ufo_hp = StandardMaterial3D.new()
        _mat_ufo_hp.albedo_color              = Color(0.95, 0.95, 0.90)
        _mat_ufo_hp.emission_enabled          = true
        _mat_ufo_hp.emission                  = Color(0.2, 1.0, 0.3)
        _mat_ufo_hp.emission_energy_multiplier = 2.0
        if _ufo_hp_gauge: _ufo_hp_gauge.material_override = _mat_ufo_hp

        # Energy Gauge face — glow color changes cyan→dim with energy level
        _mat_ufo_energy = StandardMaterial3D.new()
        _mat_ufo_energy.albedo_color              = Color(0.92, 0.95, 0.98)
        _mat_ufo_energy.emission_enabled          = true
        _mat_ufo_energy.emission                  = Color(0.1, 0.7, 1.0)
        _mat_ufo_energy.emission_energy_multiplier = 2.0
        if _ufo_eng_gauge: _ufo_eng_gauge.material_override = _mat_ufo_energy

        # Shield screen — green ready / red inactive
        _mat_ufo_shield = StandardMaterial3D.new()
        _mat_ufo_shield.albedo_color              = Color(0.02, 0.06, 0.12)
        _mat_ufo_shield.emission_enabled          = true
        _mat_ufo_shield.emission                  = Color(0.15, 0.15, 0.15)
        _mat_ufo_shield.emission_energy_multiplier = 0.4
        if _ufo_shield: _ufo_shield.material_override = _mat_ufo_shield

        # Engine glow — single cyan plasma disc
        _mat_ufo_engine = StandardMaterial3D.new()
        _mat_ufo_engine.albedo_color              = Color(0.2, 0.9, 1.0, 0.9)
        _mat_ufo_engine.emission_enabled          = true
        _mat_ufo_engine.emission                  = Color(0.1, 0.85, 1.0)
        _mat_ufo_engine.emission_energy_multiplier = 5.0
        _mat_ufo_engine.transparency              = BaseMaterial3D.TRANSPARENCY_ALPHA
        if _ufo_engine: _ufo_engine.material_override = _mat_ufo_engine
    elif _is_special:
        # ── Special (star.glb) materials ─────────────────────────────────
        # HP gauge — green at full health, changes at runtime
        _mat_spc_hp = StandardMaterial3D.new()
        _mat_spc_hp.albedo_color               = Color(0.1, 0.95, 0.5)
        _mat_spc_hp.emission_enabled           = true
        _mat_spc_hp.emission                   = Color(0.1, 1.0, 0.4)
        _mat_spc_hp.emission_energy_multiplier = 6.0
        if _spc_hp_gauge: _spc_hp_gauge.material_override = _mat_spc_hp

        # Energy gauge — bright cyan at full energy
        _mat_spc_energy = StandardMaterial3D.new()
        _mat_spc_energy.albedo_color               = Color(0.0, 0.85, 1.0)
        _mat_spc_energy.emission_enabled           = true
        _mat_spc_energy.emission                   = Color(0.0, 0.9, 1.0)
        _mat_spc_energy.emission_energy_multiplier = 6.0
        if _spc_eng_gauge: _spc_eng_gauge.material_override = _mat_spc_energy

        # Shield screen — dim until activated
        _mat_spc_shield = StandardMaterial3D.new()
        _mat_spc_shield.albedo_color               = Color(0.02, 0.03, 0.05)
        _mat_spc_shield.emission_enabled           = true
        _mat_spc_shield.emission                   = Color(0.15, 0.15, 0.15)
        _mat_spc_shield.emission_energy_multiplier = 0.4
        if _spc_shield: _spc_shield.material_override = _mat_spc_shield

        # Engine nozzles — white-hot glow (both L+R share similar material)
        _mat_spc_nozzle_l = StandardMaterial3D.new()
        _mat_spc_nozzle_l.albedo_color               = Color(0.95, 0.97, 1.0, 0.9)
        _mat_spc_nozzle_l.emission_enabled           = true
        _mat_spc_nozzle_l.emission                   = Color(1.0, 1.0, 1.0)
        _mat_spc_nozzle_l.emission_energy_multiplier = 8.0
        _mat_spc_nozzle_l.transparency               = BaseMaterial3D.TRANSPARENCY_ALPHA
        _mat_spc_nozzle_r = _mat_spc_nozzle_l.duplicate() as StandardMaterial3D
        if _spc_nozzle_l: _spc_nozzle_l.material_override = _mat_spc_nozzle_l
        if _spc_nozzle_r: _spc_nozzle_r.material_override = _mat_spc_nozzle_r
    else:
        # ── Rocket (spaceship.glb) materials ─────────────────────────────
        var t_mat := StandardMaterial3D.new()
        t_mat.albedo_color              = Color(0.45, 0.70, 1.0, 0.9)
        t_mat.emission_enabled          = true
        t_mat.emission                  = Color(0.30, 0.60, 1.0)
        t_mat.emission_energy_multiplier = 1.5
        t_mat.transparency              = BaseMaterial3D.TRANSPARENCY_ALPHA
        _mat_thruster_l = t_mat
        _mat_thruster_r = t_mat.duplicate() as StandardMaterial3D
        if _thruster_l: _thruster_l.material_override = _mat_thruster_l
        if _thruster_r: _thruster_r.material_override = _mat_thruster_r

        var s_mat := StandardMaterial3D.new()
        s_mat.albedo_color              = Color(0.10, 0.10, 0.10)
        s_mat.emission_enabled          = true
        s_mat.emission                  = Color(0.15, 0.15, 0.15)
        s_mat.emission_energy_multiplier = 0.4
        _mat_shield = s_mat
        if _screen_shield: _screen_shield.material_override = _mat_shield

# ────────────────────────────────────────────────────────────────
# COCKPIT UPDATE (every frame)
# ────────────────────────────────────────────────────────────────

func _update_ship_cockpit(delta: float) -> void:
    if _ship_node == null or not _ship_node.visible:
        return   # ไม่ต้องอัปเดต animation เมื่อ ship ซ่อนอยู่ (FPS mode)

    var hp_pct   := GameManager.current_hp     / 100.0
    var eng_pct  := GameManager.current_energy / 100.0
    var progress := clampf(GameManager.journey_progress, 0.0, 1.0)
    var boosting := TouchInput.is_boosting and GameManager.can_boost()

    if _is_ufo:
        # ── UFO: gauge faces change emission color to indicate level ──────
        if _mat_ufo_hp:
            # HP: green (full) → yellow → red (critical)
            var hp_col: Color
            if hp_pct > 0.5:
                hp_col = Color(0.2, 1.0, 0.3).lerp(Color(1.0, 0.85, 0.0), 1.0 - (hp_pct - 0.5) * 2.0)
            else:
                hp_col = Color(1.0, 0.85, 0.0).lerp(Color(1.0, 0.08, 0.05), 1.0 - hp_pct * 2.0)
            _mat_ufo_hp.emission = _mat_ufo_hp.emission.lerp(hp_col, delta * 4.0)
            var hp_intensity := lerpf(1.0, 3.5, hp_pct)
            _mat_ufo_hp.emission_energy_multiplier = lerpf(
                _mat_ufo_hp.emission_energy_multiplier, hp_intensity, delta * 4.0)

        if _mat_ufo_energy:
            # Energy: bright cyan (full) → dim grey (empty)
            var eng_col := Color(0.05, 0.15, 0.2).lerp(Color(0.1, 0.7, 1.0), eng_pct)
            _mat_ufo_energy.emission = _mat_ufo_energy.emission.lerp(eng_col, delta * 4.0)
            var eng_intensity := lerpf(0.2, 3.0, eng_pct)
            _mat_ufo_energy.emission_energy_multiplier = lerpf(
                _mat_ufo_energy.emission_energy_multiplier, eng_intensity, delta * 4.0)

        # ── UFO: mission progress bar scale ──────────────────────────────
        if _ufo_progress:
            var target_sx := maxf(0.01, progress)
            _ufo_progress.scale.x = lerpf(_ufo_progress.scale.x, target_sx, delta * 3.0)
            _ufo_progress.position.x = _fill_rest_x - _fill_half_width * (1.0 - _ufo_progress.scale.x)

        # ── UFO: engine glow ─────────────────────────────────────────────
        if _mat_ufo_engine:
            var eng_boost := 12.0 if boosting else 5.0
            _mat_ufo_engine.emission_energy_multiplier = lerpf(
                _mat_ufo_engine.emission_energy_multiplier, eng_boost, delta * 8.0)

        # ── UFO: shield screen ───────────────────────────────────────────
        if _mat_ufo_shield:
            var target_emit := Color(0.20, 0.90, 0.50) if _shield_active else Color(0.50, 0.10, 0.10)
            var target_energy := 3.0 if _shield_active else 0.4
            _mat_ufo_shield.emission = _mat_ufo_shield.emission.lerp(target_emit, delta * 5.0)
            _mat_ufo_shield.emission_energy_multiplier = lerpf(
                _mat_ufo_shield.emission_energy_multiplier, target_energy, delta * 5.0)

        # ── UFO: button press animations ─────────────────────────────────
        if _ufo_btn_boost:
            var ty := _btn_boost_rest_y - 0.006 if boosting else _btn_boost_rest_y
            _ufo_btn_boost.position.y = lerpf(_ufo_btn_boost.position.y, ty, delta * 25.0)
        if _ufo_btn_left:
            var ty := _btn_left_rest_y - 0.006 if TouchInput.is_steering_left else _btn_left_rest_y
            _ufo_btn_left.position.y = lerpf(_ufo_btn_left.position.y, ty, delta * 25.0)
        if _ufo_btn_right:
            var ty := _btn_right_rest_y - 0.006 if TouchInput.is_steering_right else _btn_right_rest_y
            _ufo_btn_right.position.y = lerpf(_ufo_btn_right.position.y, ty, delta * 25.0)
    elif _is_special:
        # ── Special: gauge faces change emission color like UFO ────────────
        if _mat_spc_hp:
            var hp_col: Color
            if hp_pct > 0.5:
                hp_col = Color(0.2, 1.0, 0.3).lerp(Color(1.0, 0.85, 0.0), 1.0 - (hp_pct - 0.5) * 2.0)
            else:
                hp_col = Color(1.0, 0.85, 0.0).lerp(Color(1.0, 0.08, 0.05), 1.0 - hp_pct * 2.0)
            _mat_spc_hp.emission = _mat_spc_hp.emission.lerp(hp_col, delta * 4.0)
            var hp_intensity := lerpf(1.0, 6.0, hp_pct)
            _mat_spc_hp.emission_energy_multiplier = lerpf(
                _mat_spc_hp.emission_energy_multiplier, hp_intensity, delta * 4.0)

        if _mat_spc_energy:
            var eng_col := Color(0.05, 0.15, 0.2).lerp(Color(0.0, 0.9, 1.0), eng_pct)
            _mat_spc_energy.emission = _mat_spc_energy.emission.lerp(eng_col, delta * 4.0)
            var eng_intensity := lerpf(0.2, 6.0, eng_pct)
            _mat_spc_energy.emission_energy_multiplier = lerpf(
                _mat_spc_energy.emission_energy_multiplier, eng_intensity, delta * 4.0)

        # ── Special: mission progress bar ─────────────────────────────────
        if _spc_progress:
            var target_sx := maxf(0.01, progress)
            _spc_progress.scale.x = lerpf(_spc_progress.scale.x, target_sx, delta * 3.0)
            _spc_progress.position.x = _fill_rest_x - _fill_half_width * (1.0 - _spc_progress.scale.x)

        # ── Special: engine nozzle glow (white — pulses brighter when boosting) ──
        var nozzle_energy := 16.0 if boosting else 8.0
        if _mat_spc_nozzle_l:
            _mat_spc_nozzle_l.emission_energy_multiplier = lerpf(
                _mat_spc_nozzle_l.emission_energy_multiplier, nozzle_energy, delta * 8.0)
        if _mat_spc_nozzle_r:
            _mat_spc_nozzle_r.emission_energy_multiplier = lerpf(
                _mat_spc_nozzle_r.emission_energy_multiplier, nozzle_energy, delta * 8.0)

        # ── Special: shield screen ─────────────────────────────────────────
        if _mat_spc_shield:
            var target_emit := Color(0.20, 0.90, 0.50) if _shield_active else Color(0.50, 0.10, 0.10)
            var target_energy := 3.0 if _shield_active else 0.4
            _mat_spc_shield.emission = _mat_spc_shield.emission.lerp(target_emit, delta * 5.0)
            _mat_spc_shield.emission_energy_multiplier = lerpf(
                _mat_spc_shield.emission_energy_multiplier, target_energy, delta * 5.0)

        # ── Special: button press animations ──────────────────────────────
        if _spc_btn_boost:
            var ty := _btn_boost_rest_y - 0.006 if boosting else _btn_boost_rest_y
            _spc_btn_boost.position.y = lerpf(_spc_btn_boost.position.y, ty, delta * 25.0)
        if _spc_btn_left:
            var ty := _btn_left_rest_y - 0.006 if TouchInput.is_steering_left else _btn_left_rest_y
            _spc_btn_left.position.y = lerpf(_spc_btn_left.position.y, ty, delta * 25.0)
        if _spc_btn_right:
            var ty := _btn_right_rest_y - 0.006 if TouchInput.is_steering_right else _btn_right_rest_y
            _spc_btn_right.position.y = lerpf(_spc_btn_right.position.y, ty, delta * 25.0)
    else:
        # ── Rocket: gauge needles (rotate Z) ─────────────────────────────
        if _needle_hp:
            var target := lerpf(NEEDLE_MIN_ANGLE, NEEDLE_MAX_ANGLE, hp_pct)
            _needle_hp.rotation.z = lerpf(_needle_hp.rotation.z, target, delta * 6.0)
        if _needle_energy:
            var target := lerpf(NEEDLE_MIN_ANGLE, NEEDLE_MAX_ANGLE, eng_pct)
            _needle_energy.rotation.z = lerpf(_needle_energy.rotation.z, target, delta * 6.0)

        # ── Rocket: mission progress fill ─────────────────────────────────
        if _progress_fill:
            var target_sx := maxf(0.01, progress)
            _progress_fill.scale.x = lerpf(_progress_fill.scale.x, target_sx, delta * 3.0)
            _progress_fill.position.x = _fill_rest_x - _fill_half_width * (1.0 - _progress_fill.scale.x)

        # ── Rocket: thruster glow ─────────────────────────────────────────
        var thruster_energy := 4.0 if boosting else 1.5
        if _mat_thruster_l:
            _mat_thruster_l.emission_energy_multiplier = lerpf(
                _mat_thruster_l.emission_energy_multiplier, thruster_energy, delta * 8.0)
        if _mat_thruster_r:
            _mat_thruster_r.emission_energy_multiplier = lerpf(
                _mat_thruster_r.emission_energy_multiplier, thruster_energy, delta * 8.0)

        # ── Rocket: shield screen ─────────────────────────────────────────
        if _mat_shield:
            var target_emit := Color(0.20, 0.90, 0.50) if _shield_active else Color(0.50, 0.10, 0.10)
            var target_energy := 3.0 if _shield_active else 0.4
            _mat_shield.emission = _mat_shield.emission.lerp(target_emit, delta * 5.0)
            _mat_shield.emission_energy_multiplier = lerpf(
                _mat_shield.emission_energy_multiplier, target_energy, delta * 5.0)

        # ── Rocket: button press animations ──────────────────────────────
        if _btn_boost:
            var ty := _btn_boost_rest_y - 0.006 if boosting else _btn_boost_rest_y
            _btn_boost.position.y = lerpf(_btn_boost.position.y, ty, delta * 25.0)
        if _btn_left:
            var ty := _btn_left_rest_y - 0.006 if TouchInput.is_steering_left else _btn_left_rest_y
            _btn_left.position.y = lerpf(_btn_left.position.y, ty, delta * 25.0)
        if _btn_right:
            var ty := _btn_right_rest_y - 0.006 if TouchInput.is_steering_right else _btn_right_rest_y
            _btn_right.position.y = lerpf(_btn_right.position.y, ty, delta * 25.0)

# ────────────────────────────────────────────────────────────────
# PROCESS
# ────────────────────────────────────────────────────────────────

func _process(delta: float) -> void:
    if not GameManager.is_game_running:
        return
    _handle_steering(delta)
    _move_ship(delta)
    _update_meteors(delta)
    _tick_spawn(delta)
    _update_ship_cockpit(delta)
    _update_zone(delta)
    _update_route(delta)
    _tick_bg_comets(delta)
    _update_deco_field(delta)
    _update_dust_haze(delta)

# ────────────────────────────────────────────────────────────────
# ดาวหางฉากหลัง (ตกแต่งเท่านั้น ไม่ชน) — หัวเรืองแสง + หางไฟ particle
# ตำแหน่งอิงกล้อง (ลอยอยู่ไกล ๆ บนท้องฟ้า) เคลื่อนเฉียงผ่านจอ
# ────────────────────────────────────────────────────────────────
const COMET_INTERVAL_MIN := 9.0
const COMET_INTERVAL_MAX := 16.0
const COMET_LIFE         := 7.0
const COMET_COLORS: Array[Color] = [
    Color(0.55, 0.85, 1.00), Color(1.00, 0.70, 0.35), Color(0.75, 0.55, 1.00)]

var _comet_timer: float = 4.0
var _bg_comets: Array[Dictionary] = []   # {node, rel, vel, age}

func _tick_bg_comets(delta: float) -> void:
    _comet_timer -= delta
    if _comet_timer <= 0.0:
        _comet_timer = randf_range(COMET_INTERVAL_MIN, COMET_INTERVAL_MAX)
        _spawn_bg_comet()
    for i in range(_bg_comets.size() - 1, -1, -1):
        var c: Dictionary = _bg_comets[i]
        c["age"] = float(c["age"]) + delta
        c["rel"] = (c["rel"] as Vector3) + (c["vel"] as Vector3) * delta
        var node := c["node"] as Node3D
        if float(c["age"]) > COMET_LIFE or not is_instance_valid(node):
            if is_instance_valid(node):
                node.visible = false          # คืนเข้า pool (ไม่ลบ) — สร้าง particle ใหม่ทำให้เครื่องสเปกต่ำสะดุด
                _bg_comet_pool.append(node)
            _bg_comets.remove_at(i)
            continue
        node.position = camera.position + (c["rel"] as Vector3)

var _soft_dot: GradientTexture2D = null

# ────────────────────────────────────────────────────────────────
# สนามหินประกอบฉาก (แบบ storyboard หน้า 1) — หินหลายขนาดลอยหมุนอยู่นอกเลนบิน
# มองเห็นผ่านหน้าต่างหลักและหน้าต่างข้าง ไม่มีการชน; ก้อนที่ผ่านหลังยานแล้วย้ายไปข้างหน้าใหม่
# ────────────────────────────────────────────────────────────────
const DECO_COUNT := 18
const DECO_NEAR  := 16.0     # ระยะด้านข้างขั้นต่ำจากกลางเลน (เลนกว้าง ±8)
const DECO_FAR   := 55.0
const DECO_DEPTH := 170.0
var _deco_root: Node3D = null
var _deco_rocks: Array[Node3D] = []

func _setup_deco_field() -> void:
    _deco_root = Node3D.new()
    _deco_root.name = "DecoAsteroids"
    add_child(_deco_root)
    for i in DECO_COUNT:
        var r := randf_range(0.6, 1.6)
        if randf() < 0.2:
            r = randf_range(2.2, 3.6)          # ก้อนใหญ่บางก้อน
        var rock := AsteroidFactory.make(r, _rock_material())
        _deco_root.add_child(rock)
        _deco_rocks.append(rock)
        _place_deco(rock, camera.position.z - randf_range(10.0, DECO_DEPTH))

func _place_deco(rock: Node3D, z: float) -> void:
    var side := -1.0 if randf() < 0.5 else 1.0
    rock.position = Vector3(side * randf_range(DECO_NEAR, DECO_FAR), randf_range(-7.0, 13.0), z)

func _update_deco_field(delta: float) -> void:
    if _deco_root == null:
        return
    var cz := camera.position.z
    for rock in _deco_rocks:
        var mi := rock.get_child(0) as Node3D
        mi.rotation += (rock.get_meta("spin") as Vector3) * delta * 0.6
        if rock.position.z > cz + 12.0:
            _place_deco(rock, cz - DECO_DEPTH - randf_range(0.0, 30.0))

# จุดกลมขอบนุ่ม (ไล่โปร่งจากกลางออกขอบ) สำหรับ particle หางดาวหาง
func _soft_dot_tex() -> GradientTexture2D:
    if _soft_dot == null:
        var g := Gradient.new()
        g.set_color(0, Color(1, 1, 1, 1))
        g.set_color(1, Color(1, 1, 1, 0))
        _soft_dot = GradientTexture2D.new()
        _soft_dot.gradient = g
        _soft_dot.fill = GradientTexture2D.FILL_RADIAL
        _soft_dot.fill_from = Vector2(0.5, 0.5)
        _soft_dot.fill_to = Vector2(1.0, 0.5)
        _soft_dot.width = 64
        _soft_dot.height = 64
    return _soft_dot

var _bg_comet_pool: Array[Node3D] = []

# ดาวหางฉากหลังใช้ pool ที่สร้างไว้ครั้งเดียว — สลับสี/ทิศทางทุกครั้งที่นำกลับมาใช้
func _setup_bg_comet_pool() -> void:
    for i in 3:
        var c := _make_bg_comet(COMET_COLORS[i % COMET_COLORS.size()], Vector3(-18.0, -3.0, 0.0))
        c.visible = false
        _bg_comet_pool.append(c)

func _spawn_bg_comet() -> void:
    if _bg_comet_pool.is_empty():
        return
    var head: Node3D = _bg_comet_pool.pop_back()
    var side := -1.0 if randf() < 0.5 else 1.0
    var rel := Vector3(side * randf_range(50.0, 70.0), randf_range(22.0, 38.0), randf_range(-150.0, -120.0))
    var vel := Vector3(-side * randf_range(16.0, 22.0), randf_range(-5.0, -2.0), 0.0)
    var tail := head.get_meta("tail") as CPUParticles3D
    tail.direction = -vel.normalized()
    head.position = camera.position + rel
    head.visible = true
    tail.restart()
    _bg_comets.append({"node": head, "rel": rel, "vel": vel, "age": 0.0})

func _make_bg_comet(col: Color, vel: Vector3) -> Node3D:

    var head := MeshInstance3D.new()
    var sph := SphereMesh.new()
    sph.radius = 1.6
    sph.height = 3.2
    sph.radial_segments = 12
    sph.rings = 6
    head.mesh = sph
    var hm := StandardMaterial3D.new()
    hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    hm.albedo_color = col.lightened(0.6)
    hm.emission_enabled = true
    hm.emission = col
    hm.emission_energy_multiplier = 3.0
    head.material_override = hm

    var tail := CPUParticles3D.new()
    tail.amount = 160
    tail.lifetime = 2.0
    tail.local_coords = true
    tail.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
    tail.emission_sphere_radius = 1.0
    tail.direction = -vel.normalized()
    tail.spread = 6.0
    tail.gravity = Vector3.ZERO
    tail.initial_velocity_min = 14.0
    tail.initial_velocity_max = 20.0
    tail.scale_amount_min = 0.6
    tail.scale_amount_max = 1.2
    var curve := Curve.new()
    curve.add_point(Vector2(0.0, 1.0))
    curve.add_point(Vector2(1.0, 0.0))
    tail.scale_amount_curve = curve
    var grad := Gradient.new()
    grad.set_color(0, Color(col.lightened(0.2), 0.9))
    grad.set_color(1, Color(col, 0.0))
    tail.color_ramp = grad
    var quad := QuadMesh.new()
    quad.size = Vector2(2.6, 2.6)
    var pm := StandardMaterial3D.new()
    pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    pm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
    pm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
    pm.vertex_color_use_as_albedo = true
    pm.albedo_texture = _soft_dot_tex()
    quad.material = pm
    tail.mesh = quad
    head.add_child(tail)

    head.set_meta("tail", tail)
    add_child(head)
    return head

# ความเร็วยานปัจจุบัน (รวม BOOST) — ใช้คำนวณเวลาที่วัตถุจะมาถึง
func current_speed() -> float:
    var boosting := TouchInput.is_boosting and GameManager.can_boost()
    return _fly_speed() * (BOOST_MULT if boosting else 1.0)

func _move_ship(delta: float) -> void:
    var boosting := TouchInput.is_boosting and GameManager.can_boost()
    var spd: float = _fly_speed() * (BOOST_MULT if boosting else 1.0)
    camera.position.z -= spd * delta
    if boosting:
        GameManager.use_energy(BOOST_DRAIN * delta)
    elif GameManager.current_energy < 100.0:
        GameManager.restore_energy(ENERGY_REGEN * delta)

# ความเร็วบินปกติ: ตามความยากของดาว + เร่งขึ้นเล็กน้อยตามความคืบหน้า (สูงสุด +30%)
func _fly_speed() -> float:
    return lerpf(FLY_SPEED_EASY, FLY_SPEED_HARD, _diff_frac()) \
            * (1.0 + GameManager.journey_progress * 0.3)

func _handle_steering(delta: float) -> void:
    var dir: int = (-1 if TouchInput.is_steering_left  else 0) \
                 + ( 1 if TouchInput.is_steering_right else 0)
    if dir != 0:
        var new_x := camera.position.x + dir * STEER_SPEED * delta
        camera.position.x = clampf(new_x, -STEER_RANGE, STEER_RANGE)
    # ยานเอียงตามการเลี้ยว (ภาพห้องนักบินเอียงตามใน cockpit_fx.gd)
    camera.rotation.z = lerpf(camera.rotation.z, -dir * 0.10 + _zone_roll_extra, delta * 5.0)
    TouchInput.steer_x_norm = camera.position.x / STEER_RANGE

# ────────────────────────────────────────────────────────────────
# SPAWN
# ────────────────────────────────────────────────────────────────

# Difficulty 1→5 linearly interpolates between base and hard values
func _diff_frac() -> float:
    var diff: int = GameManager.selected_planet.get("difficulty", 1)
    return clampf((diff - 1) / 4.0 + GameSettings.difficulty_offset(), 0.0, 1.0)

func _mid_interval_min() -> float:
    return lerpf(MID_INTERVAL_BASE_MIN, MID_INTERVAL_HARD_MIN, _diff_frac())

func _mid_interval_max() -> float:
    return lerpf(MID_INTERVAL_BASE_MAX, MID_INTERVAL_HARD_MAX, _diff_frac())

func _mid_count_max() -> int:
    var diff: int = GameManager.selected_planet.get("difficulty", 1)
    return mini(diff, 3)   # 1 at diff-1, 2 at diff-2, 3 at diff-3+

func _tick_spawn(delta: float) -> void:
    # ── Distance-based: spawn แถวใหม่เมื่อขอบมองเห็นเลยแถวถัดไป ──
    while _next_row_z > camera.position.z - SPAWN_AHEAD:
        _spawn_row(_next_row_z)
        _next_row_z -= _row_gap()
    # ── อุกกาบาต/ดาวหางพุ่งเข้าหา ตามเวลา (ยิ่งดาวยาก ยิ่งถี่) ──
    _mover_timer -= delta
    if _mover_timer <= 0.0:
        var d := _row_diff()
        var is_comet := randf() < lerpf(COMET_CHANCE_EASY, COMET_CHANCE_HARD, d)
        var vz := (COMET_SPEED_MIN + COMET_SPEED_MAX) * 0.5 if is_comet else (METEOR_SPEED_MIN + METEOR_SPEED_MAX) * 0.5
        if not _mover_window_clear(vz):
            _mover_timer = 0.1   # จะชนพร้อมแถวหิน → รอแล้วลองใหม่ (ไม่ให้ขวางช่องทางรอด)
            return
        _mover_timer = lerpf(MOVER_INTERVAL_EASY, MOVER_INTERVAL_HARD, d) * randf_range(0.8, 1.2)
        if is_comet:
            _spawn_comet_obstacle()
        else:
            _spawn_meteor_obstacle()

# ความยาก 0..1 = difficulty ของดาว + ความคืบหน้าของภารกิจ
# อุกกาบาต/ดาวหางที่ปล่อยตอนนี้จะมาถึงยานเมื่อไร — ต้องห่างจากเวลาที่แถวหิน/ของอื่นผ่านยาน
# อย่างน้อย clear วินาที (สูงสุด MOVER_CLEAR_SEC; ดาวยากที่แถวถี่ = ~40% ของช่วงห่างแถว
# → มาถึงตรงกลางระหว่างสองแถวพอดี) ผู้เล่นจึงหลบได้ทีละอย่างเสมอ
const MOVER_CLEAR_SEC := 1.6
func _mover_window_clear(mover_vz: float) -> bool:
    var spd := maxf(0.1, _fly_speed())
    var t_arrive := SPAWN_AHEAD / (spd + mover_vz)
    var row_dt := lerpf(ROW_GAP_EASY, ROW_GAP_HARD, _row_diff()) / spd
    var clear := minf(MOVER_CLEAR_SEC, row_dt * 0.4)
    var cz := camera.position.z
    for m in _active_meteors:
        if not is_instance_valid(m) or m.get_meta("hit", false):
            continue
        var rel := cz - m.position.z          # ระยะข้างหน้ายาน
        if rel < -2.0:
            continue
        var t_pass: float
        if m.has_meta("vel"):
            t_pass = rel / (spd + (m.get_meta("vel") as Vector3).z)
        else:
            t_pass = rel / spd
        if absf(t_pass - t_arrive) < clear:
            return false
    # แถวถัดไปที่ยังไม่ได้สร้าง
    if absf((cz - _next_row_z) / spd - t_arrive) < clear:
        return false
    return true

func _row_diff() -> float:
    return clampf(_diff_frac() * 0.75 + GameManager.journey_progress * 0.25, 0.0, 1.0)

func _row_gap() -> float:
    return lerpf(ROW_GAP_EASY, ROW_GAP_HARD, _row_diff()) * randf_range(0.9, 1.15)

# ── สร้าง 1 แถว: เลือกทางรอดใหม่ → วาง bar ในพื้นที่ที่เหลือ ──────
func _spawn_row(z: float) -> void:
    var d         := _row_diff()
    var lane_w    := LANE_HALF * 2.0
    var safe_half := lerpf(SAFE_HALF_EASY, SAFE_HALF_HARD, d)

    # 1) ทางรอดใหม่ต้องอยู่ในระยะที่เลี้ยวไปทันจากทางรอดแถวก่อน
    var spd       := _fly_speed()
    var gap_z     := lerpf(ROW_GAP_EASY, ROW_GAP_HARD, d) * 0.9
    var max_shift := STEER_SPEED * (gap_z / spd) * STEER_SAFETY
    var lo := maxf(-LANE_HALF + safe_half, _path_x - max_shift)
    var hi := minf( LANE_HALF - safe_half, _path_x + max_shift)
    _path_x = randf_range(lo, hi)

    # 2) พื้นที่ว่างซ้าย/ขวาของทางรอด
    var free_l := Vector2(-LANE_HALF, _path_x - safe_half)   # (from, to)
    var free_r := Vector2(_path_x + safe_half, LANE_HALF)

    # 3) เลือก pattern
    var is_double := randf() < lerpf(DOUBLE_CHANCE_EASY, DOUBLE_CHANCE_HARD, d)
    if is_double:
        var w := lane_w * BAR_W_SHORT * randf_range(0.9, 1.3)
        _place_bar_in(free_l, w, z)
        _place_bar_in(free_r, w, z)
    else:
        var w := lane_w * randf_range(lerpf(BAR_W_MIN_EASY, BAR_W_MIN_HARD, d),
                                      lerpf(BAR_W_MAX_EASY, BAR_W_MAX_HARD, d))
        # เลือกฝั่งที่กว้างพอ (สุ่มถ้าพอทั้งคู่)
        var len_l := free_l.y - free_l.x
        var len_r := free_r.y - free_r.x
        var use_left := randf() < 0.5
        if len_l < w * 0.6: use_left = false
        if len_r < w * 0.6: use_left = true
        _place_bar_in(free_l if use_left else free_r, w, z)

    # 3.5) ฝุ่นดาวบนทางรอด (ไม่เสีย HP — ทางรอดยังผ่านได้ แค่มองไม่ค่อยเห็นชั่วคราว)
    if randf() < lerpf(DUST_CHANCE_EASY, DUST_CHANCE_HARD, d):
        _spawn_dust_cloud(Vector3(_path_x, BAR_Y, z - gap_z * 0.25), safe_half * 2.0 + 1.5)

    # 4) item วางบนทางรอด กึ่งกลางระหว่างแถวนี้กับแถวถัดไป → รางวัลคนที่เดินทางถูก
    #    ถ้าถึงรอบกล่องคำถาม → วางกล่องคำถามแทน item สุ่ม
    var item_pos := Vector3(_path_x, BAR_Y, z - gap_z * 0.5)
    if _quiz_due(item_pos.z):
        _spawn_quiz_at(item_pos)
    elif randf() < ITEM_CHANCE:
        _spawn_item_at(item_pos)

# วาง bar ความกว้าง w ลงในช่วง free (x from→to) แบบสุ่มตำแหน่ง
func _place_bar_in(free: Vector2, w: float, z: float) -> void:
    var room := free.y - free.x
    if room < BAR_STEP:            # ช่องแคบเกินจะใส่ก้อนได้
        return
    w = minf(w, room)
    var x0 := randf_range(free.x, free.y - w)
    if randf() < lerpf(DEBRIS_CHANCE_EASY, DEBRIS_CHANCE_HARD, _row_diff()):
        _spawn_debris_bar(x0 + w * 0.5, w, z)
    else:
        _spawn_bar(x0 + w * 0.5, w, z)

# ── Bar = parent node + อุกกาบาต Medium หลายก้อนเรียงแนวนอน ─────
func _spawn_bar(center_x: float, width: float, z: float) -> void:
    var bar := Node3D.new()
    bar.position = Vector3(center_x, BAR_Y, z)
    var n := maxi(1, int(ceil(width / BAR_STEP)))
    var step := width / n
    for i in n:
        var rock := _make_meteor(false)
        if rock == null:
            continue
        rock.scale    = Vector3.ONE * randf_range(0.85, 1.05)
        rock.position = Vector3(-width * 0.5 + step * (i + 0.5) + randf_range(-0.12, 0.12),
                                randf_range(-0.25, 0.25),
                                randf_range(-0.30, 0.30))
        bar.add_child(rock)
    bar.set_meta("type",   "threat")
    bar.set_meta("kind",   "asteroid")
    bar.set_meta("spin_children", true)
    bar.set_meta("hit",    false)
    bar.set_meta("zone",   "middle")
    bar.set_meta("half_w", width * 0.5)
    meteor_root.add_child(bar)
    _active_meteors.append(bar)

# ────────────────────────────────────────────────────────────────
# เศษยาน (Space Debris) — ชิ้นโลหะรูปทรงไม่แน่นอน หมุนช้า ๆ เรียงเป็น bar
# สร้างจาก mesh พื้นฐาน (ไม่ต้องมีโมเดล) : แผ่นเกราะ, ท่อ, กล่องอุปกรณ์, สายไฟ
# ────────────────────────────────────────────────────────────────
var _debris_mats: Array[StandardMaterial3D] = []

func _debris_material(i: int) -> StandardMaterial3D:
    if _debris_mats.is_empty():
        var defs := [
            [Color(0.62, 0.68, 0.76), 0.85, 0.40],   # โลหะเทาอมฟ้า
            [Color(0.55, 0.57, 0.62), 0.60, 0.45],   # แผ่นเกราะเทาอ่อน
            [Color(0.72, 0.38, 0.18), 0.30, 0.80],   # สนิม
            [Color(0.85, 0.22, 0.15), 0.10, 0.60],   # สายไฟแดง
            [Color(0.12, 0.13, 0.16), 0.20, 0.70],   # สายไฟดำ
        ]
        for dd in defs:
            var m := StandardMaterial3D.new()
            m.albedo_color = dd[0]
            m.metallic     = dd[1]
            m.roughness    = dd[2]
            m.rim_enabled  = true
            m.rim          = 0.5
            _debris_mats.append(m)
    return _debris_mats[i]

func _make_debris_piece() -> Node3D:
    var piece := Node3D.new()
    # แผ่นเกราะหลัก 2–3 แผ่น บิดเบี้ยว
    for i in randi_range(2, 3):
        var plate := MeshInstance3D.new()
        var bm := BoxMesh.new()
        bm.size = Vector3(randf_range(0.6, 1.1), randf_range(0.08, 0.14), randf_range(0.5, 0.9))
        plate.mesh = bm
        plate.material_override = _debris_material(1 if randf() < 0.5 else 0)
        plate.position = Vector3(randf_range(-0.2, 0.2), randf_range(-0.25, 0.25), randf_range(-0.2, 0.2))
        plate.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
        piece.add_child(plate)
    # คราบสนิม
    var rust := MeshInstance3D.new()
    var rb := BoxMesh.new()
    rb.size = Vector3(0.35, 0.16, 0.30)
    rust.mesh = rb
    rust.material_override = _debris_material(2)
    rust.position = Vector3(randf_range(-0.2, 0.2), 0.1, randf_range(-0.2, 0.2))
    rust.rotation = Vector3(randf() * TAU, randf() * TAU, 0.0)
    piece.add_child(rust)
    # ท่อ/เครื่องยนต์
    var pipe := MeshInstance3D.new()
    var cm := CylinderMesh.new()
    cm.top_radius = 0.16
    cm.bottom_radius = 0.18
    cm.height = randf_range(0.6, 0.9)
    cm.radial_segments = 10
    pipe.mesh = cm
    pipe.material_override = _debris_material(0)
    pipe.rotation = Vector3(randf() * TAU, 0.0, randf() * TAU)
    piece.add_child(pipe)
    # สายไฟห้อย
    for i in 2:
        var wire := MeshInstance3D.new()
        var wm := CylinderMesh.new()
        wm.top_radius = 0.025
        wm.bottom_radius = 0.025
        wm.height = randf_range(0.5, 0.8)
        wm.radial_segments = 6
        wire.mesh = wm
        wire.material_override = _debris_material(3 + i)
        wire.position = Vector3(randf_range(-0.25, 0.25), -0.2, randf_range(-0.25, 0.25))
        wire.rotation = Vector3(randf_range(-0.8, 0.8), 0.0, randf_range(-0.8, 0.8))
        piece.add_child(wire)
    piece.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
    piece.set_meta("spin", Vector3(randf_range(-1.2, 1.2), randf_range(-1.2, 1.2), randf_range(-1.2, 1.2)))
    return piece

func _spawn_debris_bar(center_x: float, width: float, z: float) -> void:
    var bar := Node3D.new()
    bar.position = Vector3(center_x, BAR_Y, z)
    var n := maxi(1, int(ceil(width / BAR_STEP)))
    var step := width / n
    for i in n:
        var piece := _make_debris_piece()
        piece.scale    = Vector3.ONE * randf_range(1.0, 1.3)
        piece.position = Vector3(-width * 0.5 + step * (i + 0.5) + randf_range(-0.12, 0.12),
                                 randf_range(-0.3, 0.3), randf_range(-0.3, 0.3))
        bar.add_child(piece)
    bar.set_meta("type",   "threat")
    bar.set_meta("kind",   "debris")
    bar.set_meta("hit",    false)
    bar.set_meta("zone",   "middle")
    bar.set_meta("half_w", width * 0.5)
    bar.set_meta("spin_children", true)
    meteor_root.add_child(bar)
    _active_meteors.append(bar)

# ────────────────────────────────────────────────────────────────
# อุกกาบาต (Meteor) — ก้อนลุกเป็นไฟ พุ่งตรงเข้าหาตำแหน่งยานเร็วมาก
# ดาวหาง (Comet)   — หัวน้ำแข็ง หางยาวสีฟ้า พุ่งเฉียงข้ามเลน
# ────────────────────────────────────────────────────────────────
var _comet_ice_mat:   StandardMaterial3D = null

func _make_trail(col_start: Color, col_end: Color, amount: int, life: float, size: float, additive: bool = true) -> CPUParticles3D:
    var tr := CPUParticles3D.new()
    tr.amount = amount
    tr.lifetime = life
    tr.local_coords = false   # อนุภาคค้างในโลก → เกิดเป็นหางตามทางที่วิ่งผ่าน
    tr.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
    tr.emission_sphere_radius = 0.45
    tr.gravity = Vector3.ZERO
    tr.spread = 180.0
    tr.initial_velocity_min = 0.2
    tr.initial_velocity_max = 0.8
    tr.scale_amount_min = size * 0.7
    tr.scale_amount_max = size * 1.2
    var curve := Curve.new()
    curve.add_point(Vector2(0.0, 1.0))
    curve.add_point(Vector2(1.0, 0.1))
    tr.scale_amount_curve = curve
    var grad := Gradient.new()
    grad.set_color(0, col_start)
    grad.set_color(1, col_end)
    tr.color_ramp = grad
    var quad := QuadMesh.new()
    quad.size = Vector2(1.0, 1.0)
    var pm := StandardMaterial3D.new()
    pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    # add = เรืองแสง (ไฟ) แต่ซ้อนกันมากจะกลายเป็นขาว → หางน้ำแข็ง/ฝุ่นใช้ mix ให้คงสี
    pm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
    pm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
    pm.vertex_color_use_as_albedo = true
    pm.albedo_texture = _soft_dot_tex()
    quad.material = pm
    tr.mesh = quad
    return tr

func _build_meteor_obstacle() -> Node3D:
    # หินร้อนลุกไฟ: พื้นผิวหินจริง เรืองแสงส้มตามร่อง + แสงส้มส่องรอบตัว + หางไฟ
    var rock := AsteroidFactory.make(0.8, AsteroidFactory.material(Color(0.45, 0.36, 0.33), 1.6))
    var root := Node3D.new()
    root.set_meta("spin_children", true)
    root.add_child(rock)
    # (ไม่ใส่ OmniLight — ไฟต่อวัตถุทำให้เครื่องสเปกต่ำกระตุก; ใช้ emission ของหินแทน)
    root.add_child(_make_trail(Color(1.0, 0.55, 0.15, 0.40), Color(0.60, 0.12, 0.02, 0.0), 60, 0.7, 1.1))
    root.add_child(_make_trail(Color(0.35, 0.30, 0.30, 0.35), Color(0.20, 0.18, 0.18, 0.0), 30, 1.4, 1.4, false))  # ควันหลังไฟ
    return root

func _spawn_meteor_obstacle() -> void:
    var root := _take("meteor")
    if root == null:
        root = _build_meteor_obstacle()
    # เล็งตำแหน่งยานตอนเกิด → ต้องเลี้ยวหลบ (เลี้ยวพ้นได้ทันใน ~0.3 วิ มีเวลาเห็นราว 2 วิ)
    var x := clampf(camera.position.x + randf_range(-0.6, 0.6), -LANE_HALF, LANE_HALF)
    root.position = Vector3(x, BAR_Y, camera.position.z - SPAWN_AHEAD)
    _add_mover(root, "meteor", Vector3(0.0, 0.0, randf_range(METEOR_SPEED_MIN, METEOR_SPEED_MAX)))

func _build_comet_obstacle() -> Node3D:
    if _comet_ice_mat == null:
        # โคม่า: แผ่นแสงฟ้านุ่ม ๆ หันหากล้องเสมอ
        _comet_ice_mat = StandardMaterial3D.new()
        _comet_ice_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        _comet_ice_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        _comet_ice_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
        _comet_ice_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
        _comet_ice_mat.albedo_color = Color(0.45, 0.75, 1.0, 0.55)
        _comet_ice_mat.albedo_texture = _soft_dot_tex()
    # นิวเคลียสหินน้ำแข็ง (พื้นผิวจริง) + โคม่าเรืองแสงรอบหัว
    var head := AsteroidFactory.make(0.6, AsteroidFactory.material(Color(0.80, 0.90, 1.00), 0.8, 0.1, 0.5, Color(0.35, 0.70, 1.0)))
    var root := Node3D.new()
    root.set_meta("spin_children", true)
    root.add_child(head)
    var coma := MeshInstance3D.new()
    var cq := QuadMesh.new()
    cq.size = Vector2(3.2, 3.2)
    coma.mesh = cq
    coma.material_override = _comet_ice_mat
    root.add_child(coma)
    root.add_child(_make_trail(Color(0.60, 0.88, 1.0, 0.30), Color(0.20, 0.45, 1.0, 0.0), 420, 1.6, 0.75, false))
    return root

func _spawn_comet_obstacle() -> void:
    var root := _take("comet")
    if root == null:
        root = _build_comet_obstacle()
    # เกิดฝั่งหนึ่งของเลน แล้วเฉียงข้ามไปอีกฝั่ง
    var side := -1.0 if randf() < 0.5 else 1.0
    root.position = Vector3(side * randf_range(LANE_HALF * 0.4, LANE_HALF), BAR_Y,
                            camera.position.z - SPAWN_AHEAD)
    _add_mover(root, "comet", Vector3(-side * randf_range(COMET_DRIFT_MIN, COMET_DRIFT_MAX), 0.0,
                                      randf_range(COMET_SPEED_MIN, COMET_SPEED_MAX)))

# ── Pool ของวัตถุที่มี particle (อุกกาบาตไฟ/ดาวหาง/ฝุ่นดาว) ─────────────
# การสร้าง CPUParticles3D ใหม่ระหว่างเล่นทำให้ renderer Compatibility (เว็บ/iGPU) ค้าง 70–150ms
# จึงเก็บวัตถุที่ใช้แล้วไว้ใช้ซ้ำ (ซ่อน → นำกลับมาแสดงที่ตำแหน่งใหม่ + restart particle)
var _pool: Dictionary = {}

func _release(m: Node3D) -> void:
    if m.has_meta("pool_kind"):
        m.visible = false
        m.position = Vector3(0.0, -500.0, 0.0)
        if m.has_meta("prev_rel"):
            m.remove_meta("prev_rel")
        var k: String = m.get_meta("pool_kind")
        if not _pool.has(k):
            _pool[k] = []
        _pool[k].append(m)
    else:
        m.queue_free()

func _take(kind: String) -> Node3D:
    var arr: Array = _pool.get(kind, [])
    while not arr.is_empty():
        var n = arr.pop_back()
        if is_instance_valid(n):
            n.visible = true
            n.set_meta("hit", false)
            return n
    return null

func _restart_particles(n: Node) -> void:
    for c in n.find_children("*", "CPUParticles3D", true, false):
        (c as CPUParticles3D).restart()

func _add_mover(root: Node3D, kind: String, vel: Vector3) -> void:
    root.set_meta("type",  "threat")
    root.set_meta("kind",  kind)
    root.set_meta("hit",   false)
    root.set_meta("zone",  "middle")
    root.set_meta("vel",   vel)
    root.set_meta("hit_r", MOVER_HIT_R)
    root.set_meta("pool_kind", kind)
    if root.get_parent() == null:
        meteor_root.add_child(root)
    else:
        _restart_particles(root)
    _active_meteors.append(root)

# ────────────────────────────────────────────────────────────────
# ฝุ่นดาว (Stardust Cloud) — เมฆม่วงระยิบ บินผ่านแล้วมองไม่ค่อยเห็นชั่วคราว (ไม่เสีย HP)
# ────────────────────────────────────────────────────────────────
var _dust_haze: float = 0.0       # 0..1 ความทึบของม่านฝุ่นบนจอ
var _dust_hold: float = 0.0
var _haze_rect: ColorRect = null
var _haze_label: Label = null

func _spawn_dust_cloud(pos: Vector3, width: float) -> void:
    var reuse := _take("dust")
    if reuse:
        reuse.position = pos
        for pc in reuse.find_children("*", "CPUParticles3D", true, false):
            (pc as CPUParticles3D).emission_box_extents = Vector3(width * 0.5, 0.8, 1.2)
            (pc as CPUParticles3D).restart()
        reuse.set_meta("half_w", width * 0.5)
        _active_meteors.append(reuse)
        return
    var cloud := Node3D.new()
    cloud.position = pos
    var puffs := CPUParticles3D.new()
    puffs.amount = 26
    puffs.lifetime = 4.0
    puffs.preprocess = 4.0
    puffs.local_coords = true
    puffs.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
    puffs.emission_box_extents = Vector3(width * 0.5, 0.8, 1.2)
    puffs.gravity = Vector3.ZERO
    puffs.initial_velocity_min = 0.05
    puffs.initial_velocity_max = 0.25
    puffs.scale_amount_min = 2.0
    puffs.scale_amount_max = 3.4
    var g := Gradient.new()
    g.set_color(0, Color(0.40, 0.18, 0.70, 0.0))
    g.add_point(0.3, Color(0.38, 0.16, 0.66, 0.30))
    g.add_point(0.7, Color(0.52, 0.22, 0.75, 0.26))
    g.set_color(g.get_point_count() - 1, Color(0.30, 0.12, 0.60, 0.0))
    puffs.color_ramp = g
    var quad := QuadMesh.new()
    var pm := StandardMaterial3D.new()
    pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    pm.blend_mode = BaseMaterial3D.BLEND_MODE_MIX   # คงสีม่วง (add ซ้อนกันจะกลายเป็นขาว)
    pm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
    pm.vertex_color_use_as_albedo = true
    pm.albedo_texture = _soft_dot_tex()
    quad.material = pm
    puffs.mesh = quad
    cloud.add_child(puffs)
    # ประกายดาวเล็ก ๆ ในเมฆ
    var sparkle := _make_trail(Color(0.95, 0.85, 1.0, 0.8), Color(0.8, 0.6, 1.0, 0.0), 14, 1.5, 0.18)
    sparkle.local_coords = true
    sparkle.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
    sparkle.emission_box_extents = Vector3(width * 0.5, 0.8, 1.2)
    sparkle.preprocess = 1.5
    cloud.add_child(sparkle)
    cloud.set_meta("type",   "dust")
    cloud.set_meta("kind",   "dust")
    cloud.set_meta("hit",    false)
    cloud.set_meta("zone",   "middle")
    cloud.set_meta("half_w", width * 0.5)
    cloud.set_meta("pool_kind", "dust")
    meteor_root.add_child(cloud)
    _active_meteors.append(cloud)

# ── อุ่น shader ระหว่างนับถอยหลัง ─────────────────────────────────
# เครื่องสเปกต่ำ (iGPU) คอมไพล์ shader ตอนวัตถุชนิดใหม่โผล่บนจอครั้งแรก → เกมสะดุดกลางเล่น
# จึงสร้างอุปสรรค/ไอเทมทุกชนิดไว้ไกล ๆ ข้างหน้าให้ถูกวาดตั้งแต่ตอนนับถอยหลัง แล้วลบทิ้ง
func _warm_up_shaders() -> void:
    var before := _active_meteors.size()
    var z := camera.position.z - 120.0
    _spawn_bar(-3.0, 1.4, z)
    _spawn_debris_bar(3.0, 1.4, z)
    _spawn_dust_cloud(Vector3(0.0, BAR_Y, z), 2.0)
    _spawn_dust_cloud(Vector3(1.5, BAR_Y, z), 2.0)
    _spawn_meteor_obstacle()
    _spawn_comet_obstacle()
    for t in ["shield", "energy", "score", "quiz"]:
        var mid: String = _model_for(t)
        if not mid.is_empty() and _powerup_packed.has(mid):
            _spawn_powerup_node(t, mid, Vector3(randf_range(-4.0, 4.0), BAR_Y, z))
    var warm: Array = _active_meteors.slice(before)
    _active_meteors.resize(before)   # ไม่ให้ชน/ไม่แสดงชื่อ
    for n in warm:
        (n as Node3D).position.z = z
    _haze_rect.color.a = 0.0
    # สร้างสำรองไว้ในคลังเพิ่ม (อุกกาบาต/ดาวหาง/ฝุ่น อาจอยู่บนจอพร้อมกันได้หลายลูก)
    for i in 2:
        var mt := _build_meteor_obstacle()
        mt.set_meta("pool_kind", "meteor")
        mt.position = Vector3(-6.0 + i * 2.0, BAR_Y, z)
        meteor_root.add_child(mt)
        warm.append(mt)
        var ct := _build_comet_obstacle()
        ct.set_meta("pool_kind", "comet")
        ct.position = Vector3(6.0 - i * 2.0, BAR_Y, z)
        meteor_root.add_child(ct)
        warm.append(ct)
    await get_tree().create_timer(1.2).timeout
    for n in warm:
        if is_instance_valid(n):
            _release(n)   # ชนิดที่มี pool → เก็บไว้ใช้ซ้ำ, อื่น ๆ → ลบ

func _setup_dust_haze() -> void:
    var layer := CanvasLayer.new()
    layer.layer = 7    # เหนือภาพ 3D แต่ใต้รูปห้องนักบิน (layer 8) — บังเฉพาะวิวนอกหน้าต่าง
    add_child(layer)
    _haze_rect = ColorRect.new()
    _haze_rect.color = Color(0.42, 0.24, 0.70, 0.0)
    _haze_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
    _haze_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
    layer.add_child(_haze_rect)
    _haze_label = Label.new()
    _haze_label.text = "กลุ่มฝุ่นดาว! มองไม่ค่อยเห็นชั่วคราว"
    _haze_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _haze_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
    _haze_label.offset_left = -500.0
    _haze_label.offset_right = 500.0
    _haze_label.offset_top = 150.0
    _haze_label.add_theme_font_size_override("font_size", 40)
    _haze_label.add_theme_color_override("font_color", Color(1.0, 0.92, 1.0))
    _haze_label.add_theme_color_override("font_outline_color", Color(0.25, 0.08, 0.45))
    _haze_label.add_theme_constant_override("outline_size", 10)
    _haze_label.modulate.a = 0.0
    _haze_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    layer.add_child(_haze_label)

func _enter_dust() -> void:
    _dust_haze = 1.0
    _dust_hold = DUST_HAZE_HOLD
    SoundManager.play_sfx("shield_on")

func _update_dust_haze(delta: float) -> void:
    if _haze_rect == null:
        return
    if _dust_hold > 0.0:
        _dust_hold -= delta
    elif _dust_haze > 0.0:
        _dust_haze = maxf(0.0, _dust_haze - delta / DUST_HAZE_FADE)
    _haze_rect.color.a = _dust_haze * 0.60
    _haze_label.modulate.a = clampf(_dust_haze * 1.5, 0.0, 1.0)

# overlay ใช้ซ่อนกรอบเตือนภัยตอนอยู่ในฝุ่น (ฝุ่นบังการมองเห็นจริง ๆ)
func is_vision_blocked() -> bool:
    return _dust_haze > 0.3

# item บนทางรอด (ไม่มี threat และไม่มี quiz — quiz ออกตามรอบใน _quiz_due)
func _spawn_item_at(pos: Vector3) -> void:
    var t := "threat"
    while t == "threat" or t == "quiz":
        t = _pick_type()
    var model_id: String = _model_for(t)
    if model_id.is_empty() or not _powerup_packed.has(model_id):
        return
    _spawn_powerup_node(t, model_id, pos)

# ── กล่องคำถามตามรอบ ─────────────────────────────────────────────
# แบ่งเวลาด่านเป็นช่องเท่าๆ กันตามจำนวนคำถามของดาว แล้วให้กล่องคำถาม
# มาถึงตัวยานตรงกลางของแต่ละช่อง เช่น ดวงจันทร์ 60 วิ / 10 ข้อ → ทุก 6 วิ
func _setup_quiz_schedule() -> void:
    var total: float = maxf(1.0, float(GameManager.selected_planet.get("time_limit", 60.0)))
    _quiz_slots    = mini(QuizManager.stage_question_count(), int(total / QUIZ_MIN_INTERVAL))
    _quiz_spawned  = 0
    _quiz_interval = total / _quiz_slots if _quiz_slots > 0 else 0.0

func _mission_elapsed() -> float:
    var total: float = float(GameManager.selected_planet.get("time_limit", 60.0))
    return maxf(0.0, total - GameManager.time_remaining)

# กล่องที่วางที่ตำแหน่ง z จะมาถึงยานตอนไหน → ถึงรอบกล่องถัดไปหรือยัง
func _quiz_due(item_z: float) -> bool:
    if _quiz_spawned >= _quiz_slots or not QuizManager.has_question_left():
        return false   # ครบรอบแล้ว หรือคำถามหมด (ดาว + ทั่วไป) → ไม่สร้างกล่องคำถามอีก
    var arrive_at: float = _mission_elapsed() + (camera.position.z - item_z) / maxf(0.1, _fly_speed())
    return arrive_at >= (_quiz_spawned + 0.5) * _quiz_interval

func _spawn_quiz_at(pos: Vector3) -> void:
    _quiz_spawned += 1   # นับรอบแม้ผู้เล่นจะบินพลาดกล่อง → รอบถัดไปตรงเวลาเสมอ
    var model_id: String = _model_for("quiz")
    if model_id.is_empty() or not _powerup_packed.has(model_id):
        return
    _spawn_powerup_node("quiz", model_id, pos)

# ── Middle zone: spawns threats + items within [ZONE_MID_MIN, ZONE_MID_MAX] ──
func _spawn_middle() -> void:
    var obs_type := _pick_type()
    var spawn_pos := Vector3(
        randf_range(-SPREAD_X, SPREAD_X),
        randf_range(ZONE_MID_MIN, ZONE_MID_MAX),   # always middle zone
        camera.position.z - SPAWN_AHEAD
    )

    # Items → powerup GLB (middle zone only)
    if obs_type != "threat":
        var model_id: String = _model_for(obs_type)
        if not model_id.is_empty() and _powerup_packed.has(model_id):
            _spawn_powerup_node(obs_type, model_id, spawn_pos)
            return
        obs_type = "threat"   # fallback to threat if GLB missing

    _spawn_meteor_at(spawn_pos, "middle", true)   # medium+large, collision active

# ── Decorative zones: large/medium threats only, no collision ────────
func _spawn_deco() -> void:
    # Randomly pick top or bottom zone
    var in_top: bool = randf() > 0.5
    var y: float
    if in_top:
        y = randf_range(ZONE_MID_MAX + 0.1, SPREAD_Y_MAX)
    else:
        y = randf_range(SPREAD_Y_MIN, ZONE_MID_MIN - 0.1)
    var spawn_pos := Vector3(
        randf_range(-SPREAD_X, SPREAD_X),
        y,
        camera.position.z - SPAWN_AHEAD
    )
    _spawn_meteor_at(spawn_pos, "top" if in_top else "bottom", false)

# ── Core meteor instantiation ──────────────────────────────────────
func _spawn_meteor_at(spawn_pos: Vector3, zone: String, allow_small: bool) -> void:
    var root := _make_meteor(true, allow_small)
    if root == null:
        return
    var picked_large := root.get_meta("large", false) as bool
    root.scale    = Vector3.ONE * (randf_range(1.5, 2.2) if picked_large else randf_range(0.8, 1.4))
    root.position = spawn_pos
    root.set_meta("type", "threat")
    root.set_meta("hit",  false)
    root.set_meta("zone", zone)
    meteor_root.add_child(root)
    _active_meteors.append(root)

# สร้างอุกกาบาต 1 ก้อน (ยังไม่ add เข้า scene) — allow_large=false → Medium เท่านั้น
func _make_meteor(allow_large: bool, allow_small: bool = false) -> Node3D:
    var r := randf_range(0.48, 0.75)                     # ขนาดเท่าก้อน Medium เดิม
    var roll := randf()
    if allow_large and roll < 0.25:
        r = randf_range(1.2, 1.8)
    elif allow_small and roll > 0.8:
        r = randf_range(0.22, 0.32)
    var root := AsteroidFactory.make(r, _rock_material())
    root.set_meta("large", r >= 1.2)
    return root

# วัสดุหินตามโซนของเส้นทาง (ย้อมสี/เรืองแสงอ่อน ๆ ตามธีมโซน)
const ROCK_VARIANT: Dictionary = {
    "standard": [Color(1.00, 0.97, 0.94), 0.0, 0.05, 0.92],
    "crystal":  [Color(0.86, 0.78, 1.00), 0.6, 0.25, 0.55],
    "ice":      [Color(0.82, 0.92, 1.00), 0.3, 0.10, 0.45],
    "volcanic": [Color(0.70, 0.55, 0.50), 1.4, 0.05, 0.95],
    "metallic": [Color(0.92, 0.94, 1.00), 0.0, 0.65, 0.40],
    "plasma":   [Color(0.80, 0.62, 0.95), 0.9, 0.20, 0.60],
}

func _rock_material() -> Material:
    var v: String = _get_current_variant()
    var d: Array = ROCK_VARIANT.get(v, ROCK_VARIANT["standard"])
    var vd: Dictionary = VARIANT_MAT.get(v, VARIANT_MAT["standard"])
    return AsteroidFactory.material(d[0], d[1], d[2], d[3], vd["ec"] as Color)

# ── สร้าง powerup node จาก GLB จริง ─────────────────────────────────
func _spawn_powerup_node(obs_type: String, model_id: String, spawn_pos: Vector3) -> void:
    var packed: PackedScene = _powerup_packed[model_id]
    var node: Node3D = packed.instantiate() as Node3D

    var is_capsule := model_id.ends_with("_capsule")
    var sc: float
    if is_capsule:
        # ปรับให้สูง CAPSULE_HEIGHT ไม่ว่าโมเดลใน Blender จะขนาดเท่าไร
        var box := _local_aabb(node)
        sc = CAPSULE_HEIGHT / box.size.y if box.size.y > 0.001 else 1.0
        node.rotation = Vector3.ZERO     # หันสัญลักษณ์บนแคปซูลเข้าหาผู้เล่น
        spawn_pos -= box.get_center() * sc   # ให้จุดกึ่งกลางแคปซูลอยู่ที่ตำแหน่ง spawn
    else:
        sc = POWERUP_SCALE_3D.get(model_id, 1.2)
    # ── หันหน้าเข้าหาผู้เล่น: ตั้งโมเดลแบน (เช่นเหรียญ) ให้ด้านหน้าชี้ +Z ──
    node.set_meta("align", _face_align(node))
    node.rotation = node.get_meta("align")
    node.scale    = Vector3.ONE * sc
    node.position = spawn_pos

    node.set_meta("type", obs_type)
    node.set_meta("hit",  false)
    node.set_meta("is_powerup", true)
    # Zone assignment for 3-zone system
    var _pzone := "middle"
    if spawn_pos.y < ZONE_MID_MIN:
        _pzone = "bottom"
    elif spawn_pos.y > ZONE_MID_MAX:
        _pzone = "top"
    node.set_meta("zone", _pzone)

    # ทาสี emissive glow ทุก MeshInstance3D ใน hierarchy
    var glow: Color
    if is_capsule:
        glow = CAPSULE_LIGHT_COLOR.get(model_id, Color.WHITE)   # ใช้วัสดุเดิมจาก Blender
    else:
        glow = POWERUP_GLOW_COLOR.get(model_id, Color.WHITE)
        _apply_powerup_glow(node, glow)

    # วงแหวนทอง 3D ปิดไว้ — ใช้วงทอง 2D ขนาดคงที่จาก cockpit_overlay แทน
    # _add_gold_ring(node, sc)

    # หยุด AnimationPlayer ทุกตัวใน GLB — ป้องกัน auto-play ที่ทำให้ดูเหมือนเคลื่อนที่
    for anim_node in node.find_children("*", "AnimationPlayer", true, false):
        (anim_node as AnimationPlayer).stop()

    # ไม่ใส่ OmniLight ต่อไอเทมแล้ว: renderer แบบ Compatibility (เว็บ/เครื่องสเปกต่ำ) ต้องคอมไพล์
    # shader ของหินทุกก้อนใหม่ทุกครั้งที่จำนวนไฟที่ส่องถึงเปลี่ยน → เกมค้าง ~130ms ทุกครั้งที่ไอเทมโผล่
    # ไอเทมเรืองแสงด้วย emission อยู่แล้ว

    meteor_root.add_child(node)
    _active_meteors.append(node)

# มุมเอียงสูงสุดของ item เมื่อหันตามผู้เล่น (ไม่เกิน 30°)
const ITEM_MAX_YAW := 0.5236   # 30° (เรเดียน)

# หาแกนที่บางที่สุดของโมเดล → หมุนให้ "หน้า" ของโมเดลแบนชี้มาทาง +Z (หาผู้เล่น)
# เหรียญ/ดาวที่วางนอน (บางแกน Y) → ตั้งขึ้น, โมเดลที่บางแกน X → หมุน 90° รอบแกนตั้ง
func _face_align(node: Node3D) -> Vector3:
    var sz := _local_aabb(node).size
    var thinnest := minf(sz.x, minf(sz.y, sz.z))
    var others := (sz.x + sz.y + sz.z - thinnest) * 0.5
    if thinnest > others * 0.6:
        return Vector3.ZERO                       # ไม่แบน (กล่อง/ถัง/แคปซูล) — หันตรงอยู่แล้ว
    if is_equal_approx(thinnest, sz.y):
        return Vector3(PI * 0.5, 0.0, 0.0)        # นอนราบ → ตั้งขึ้น หน้าเข้าหาผู้เล่น
    if is_equal_approx(thinnest, sz.x):
        return Vector3(0.0, -PI * 0.5, 0.0)       # หน้าอยู่แกน X → หมุนมาแกน Z
    return Vector3.ZERO                           # หน้าอยู่แกน Z อยู่แล้ว

# เลือกโมเดลของ item: capsule ใหม่ถ้ามี, ไม่งั้นใช้โมเดลเดิม
func _model_for(obs_type: String) -> String:
    var cap: String = TYPE_TO_CAPSULE_MODEL.get(obs_type, "")
    if not cap.is_empty() and _powerup_packed.has(cap):
        return cap
    return TYPE_TO_POWERUP_MODEL.get(obs_type, "")

# AABB รวมของทุก mesh ใน node (พิกัด local ของ node)
func _local_aabb(root: Node3D) -> AABB:
    var box := AABB()
    var first := true
    for mi in root.find_children("*", "MeshInstance3D", true, false):
        var m := mi as MeshInstance3D
        if m.mesh == null:
            continue
        var xf := Transform3D.IDENTITY
        var n: Node = m
        while n != root and n is Node3D:
            xf = (n as Node3D).transform * xf
            n = n.get_parent()
        var b: AABB = xf * m.mesh.get_aabb()
        box = b if first else box.merge(b)
        first = false
    return box

# ── วงแหวนทอง (Torus) รอบ item → แยกแยะจากอุกกาบาตได้ง่าย ──────────
func _add_gold_ring(node: Node3D, item_scale: float) -> void:
    var ring := MeshInstance3D.new()
    var torus := TorusMesh.new()
    torus.inner_radius = 1.2 / item_scale   # ขนาดสัมพันธ์กับ item
    torus.outer_radius = 1.5 / item_scale
    torus.rings        = 24
    torus.ring_segments = 12
    ring.mesh = torus
    ring.rotation.x = deg_to_rad(90.0)   # วางแนวนอน รอบ item

    var mat := StandardMaterial3D.new()
    mat.albedo_color               = Color(1.00, 0.85, 0.20)  # สีทอง
    mat.emission_enabled           = true
    mat.emission                   = Color(1.00, 0.80, 0.10)  # เรืองแสงทอง
    mat.emission_energy_multiplier = 4.0
    mat.roughness                  = 0.15
    mat.metallic                   = 0.90
    ring.material_override = mat

    node.add_child(ring)

# ── ทา emissive glow แบบ recursive ลงทุก MeshInstance3D ──────────────
func _apply_powerup_glow(n: Node3D, glow: Color) -> void:
    for child in n.get_children():
        if child is MeshInstance3D:
            var mat := StandardMaterial3D.new()
            mat.albedo_color               = glow.lerp(Color.WHITE, 0.35)  # สีตามชนิด item → เห็นรูปทรงชัด
            mat.emission_enabled           = true
            mat.emission                   = glow
            mat.emission_energy_multiplier = ITEM_EMISSION   # เรืองแสงอ่อน ๆ พอให้เด่น ไม่กลบรูปทรง
            mat.roughness                  = 0.35
            mat.metallic                   = 0.30
            (child as MeshInstance3D).material_override = mat
        if child is Node3D and not (child is MeshInstance3D):
            _apply_powerup_glow(child as Node3D, glow)

func _pick_type() -> String:
    var r := randf()
    var cumulative := 0.0
    for t in TYPE_WEIGHTS:
        cumulative += TYPE_WEIGHTS[t]
        if r < cumulative:
            return t
    return "threat"

# ────────────────────────────────────────────────────────────────
# METEOR UPDATE
# ────────────────────────────────────────────────────────────────

func _update_meteors(delta: float) -> void:
    var cam_x := camera.position.x
    var cam_y := camera.position.y
    var cam_z := camera.position.z
    var to_remove: Array[Node3D] = []

    for m in _active_meteors:
        if not is_instance_valid(m):
            to_remove.append(m)
            continue

        # item หันหน้าตามผู้เล่น (หมุนรอบแกนตั้ง) แต่เอียงได้ไม่เกิน ±ITEM_MAX_YAW
        if m.has_meta("align"):
            var al: Vector3 = m.get_meta("align")
            var yaw := clampf(atan2(cam_x - m.position.x, cam_z - m.position.z),
                              -ITEM_MAX_YAW, ITEM_MAX_YAW)
            m.rotation = Vector3(al.x, al.y + yaw, al.z)

        # อุกกาบาต/ดาวหางเคลื่อนที่เข้าหา, เศษยานหมุนช้า ๆ (อุปสรรคอื่นอยู่นิ่งในโลก)
        if m.has_meta("vel"):
            m.position += (m.get_meta("vel") as Vector3) * delta
        if m.has_meta("spin_children"):
            for piece in m.get_children():
                var sp: Vector3 = (piece as Node3D).get_meta("spin", Vector3.ZERO)
                (piece as Node3D).rotation += sp * delta

        if m.position.z > cam_z + KILL_BEHIND:
            if m.get_meta("type") == "threat" and not m.get_meta("hit"):
                GameManager.add_score(5)
            _release(m)
            to_remove.append(m)
            continue

        # Only check collision for middle-zone objects
        var m_zone: String = m.get_meta("zone", "middle")

        # ── Bar / item: hitbox แนวนอน (ยานเลื่อนแค่แกน X) + กันทะลุตอน fps ต่ำ ──
        if m.has_meta("half_w") or m.has_meta("is_powerup"):
            if not m.get_meta("hit") and m_zone == "middle":
                var mz: float = m.position.z
                if mz >= cam_z - BAR_DEPTH and mz <= _prev_cam_z + BAR_DEPTH:
                    var reach: float = ITEM_PICKUP_R
                    if m.has_meta("half_w"):
                        reach = float(m.get_meta("half_w")) + SHIP_HALF_W
                    if absf(m.position.x - cam_x) < reach:
                        m.set_meta("hit", true)
                        _on_hit(m)
                        if m.get_meta("type") != "dust":   # เมฆฝุ่นไม่หายไป บินทะลุผ่าน
                            _release(m)
                            to_remove.append(m)
            continue

        # ── อุกกาบาต/ดาวหางพุ่งเข้าหา: เช็กว่า "ผ่านระนาบยาน" ในเฟรมนี้ (กันทะลุเพราะเร็ว) ──
        if m.has_meta("hit_r"):
            var rel: float = m.position.z - cam_z
            var prev_rel: float = m.get_meta("prev_rel", rel)
            m.set_meta("prev_rel", rel)
            if not m.get_meta("hit") and prev_rel <= 0.5 and rel >= -0.5:
                if absf(m.position.x - cam_x) < float(m.get_meta("hit_r")) + SHIP_HALF_W * 0.5:
                    m.set_meta("hit", true)
                    _on_hit(m)
                    _release(m)
                    to_remove.append(m)
            continue

        if not m.get_meta("hit") and m_zone == "middle":
            var sc_f: float  = m.scale.x
            var dz: float    = abs(m.position.z - cam_z)
            if dz < HIT_DEPTH * sc_f:
                var dx: float      = m.position.x - cam_x
                var dy: float      = m.position.y - cam_y
                var dist_xy: float = sqrt(dx * dx + dy * dy)
                if dist_xy < HIT_RADIUS_BASE * sc_f:
                    m.set_meta("hit", true)
                    _on_hit(m)
                    m.queue_free()
                    to_remove.append(m)

    for m in to_remove:
        _active_meteors.erase(m)
    _prev_cam_z = cam_z

# ────────────────────────────────────────────────────────────────
# COLLISION RESPONSE
# ────────────────────────────────────────────────────────────────

func _on_hit(meteor: Node3D) -> void:
    var t: String = meteor.get_meta("type")
    if t != "dust":
        SoundManager.play_sfx("btn_click")
    match t:
        "threat":
            if _shield_active:
                _use_shield()
            else:
                GameManager.take_damage(OBSTACLE_DAMAGE.get(meteor.get_meta("kind", "meteor"), 20.0))
                SoundManager.play_sfx("hit")
                _shake_camera()
        "quiz":
            if not quiz_active and QuizManager.has_question_left():
                quiz_active = true   # gameplay.resume_from_quiz() คืนเป็น false หลังปิดคำถาม
                quiz_triggered.emit()
        "dust":
            _enter_dust()
        "shield":
            _activate_shield()
        "energy":
            if GameManager.current_energy < 100.0:
                GameManager.restore_energy(25.0)
            else:
                GameManager.add_score(10)
            SoundManager.play_sfx("powerup")
        "score":
            GameManager.add_score(50)
            SoundManager.play_sfx("powerup")

# ────────────────────────────────────────────────────────────────
# SHIELD
# ────────────────────────────────────────────────────────────────

func _activate_shield() -> void:
    _shield_active = true
    shield_changed.emit(true)
    SoundManager.play_sfx("shield_on")

func _use_shield() -> void:
    _shield_active = false
    shield_changed.emit(false)
    SoundManager.play_sfx("hit")

# ────────────────────────────────────────────────────────────────
# CAMERA SHAKE
# ────────────────────────────────────────────────────────────────

func _shake_camera() -> void:
    var tween := create_tween()
    for i in 5:
        tween.tween_property(camera, "rotation:z", randf_range(-0.18, 0.18), 0.05)
    tween.tween_property(camera, "rotation:z", 0.0, 0.12)

# ────────────────────────────────────────────────────────────────
# CAMERA  — มุมมอง FPS (จากภายในห้องนักบิน) อย่างเดียว
# ────────────────────────────────────────────────────────────────

func _apply_camera_mode() -> void:
    camera.fov        = 80.0
    camera.rotation.x = deg_to_rad(FPS_PITCH_DEG)
    if _ship_node:
        # ซ่อน 3D ship → cockpit_overlay.gd วาดกรอบ cockpit แทน
        _ship_node.visible  = false
        _ship_node.position = SHIP_OFFSET
        _ship_node.scale    = Vector3.ONE * SHIP_SCALE

# ── ซ่อน node ที่มีคำ keyword ในชื่อ (case-insensitive via two passes) ──
func _hide_nodes_by_keyword(root: Node3D, keyword: String) -> void:
    for n in root.find_children("*" + keyword + "*", "", true, false):
        if n is Node3D:
            (n as Node3D).visible = false

# ────────────────────────────────────────────────────────────────
# KEYBOARD INPUT MAPPING
# ────────────────────────────────────────────────────────────────

# ลงทะเบียน keyboard key เข้า InputMap action (Arrow ← → + Space)
# เรียก _ready() ครั้งเดียวก็พอ เพราะ HUD ปุ่มสัมผัสยังทำงานอยู่ใน action เดิม
func _register_keyboard_inputs() -> void:
    _map_key("steer_left",  GameSettings.key_steer_left)
    _map_key("steer_right", GameSettings.key_steer_right)
    _map_key("boost",       GameSettings.key_boost)

func _map_key(action: String, keycode: int) -> void:
    if not InputMap.has_action(action):
        InputMap.add_action(action)
    if not _action_has_key(action, keycode):
        var ev := InputEventKey.new()
        ev.keycode = keycode as Key
        InputMap.action_add_event(action, ev)

func _action_has_key(action: String, keycode: int) -> bool:
    if not InputMap.has_action(action):
        return false
    for ev: InputEvent in InputMap.action_get_events(action):
        if ev is InputEventKey:
            if int((ev as InputEventKey).keycode) == keycode:
                return true
    return false

# ────────────────────────────────────────────────────────────────
# NEBULA SKY SETUP
# ────────────────────────────────────────────────────────────────

func _setup_nebula_sky() -> void:
    # หา WorldEnvironment ที่มีอยู่แล้ว — ใน gameplay.tscn อยู่ใต้ World3D (โหนดนี้) ไม่ใช่ใต้ parent
    # (เดิมหาแค่ใน parent → สร้างตัวที่สองซ้อน และ Godot ใช้ตัวในฉากที่เป็นท้องฟ้า procedural
    #  ทำให้รูปเนบิวลาไม่เคยแสดง เห็นเป็นพื้นดำ/เส้นขอบฟ้า)
    var existing_we: WorldEnvironment = null
    for holder in [self, get_parent()]:
        if holder == null or existing_we:
            continue
        for child in (holder as Node).get_children():
            if child is WorldEnvironment:
                existing_we = child as WorldEnvironment
                break

    var we: WorldEnvironment
    if existing_we:
        we = existing_we
    else:
        we = WorldEnvironment.new()
        we.name = "WorldEnvironment"
        get_parent().add_child.call_deferred(we)

    var nebula_tex: Texture2D = load("res://assets/ui/space_nebula.png")
    if nebula_tex == null:
        push_warning("cockpit_3d: space_nebula.png not found — sky unchanged")
        return

    var panorama := PanoramaSkyMaterial.new()
    panorama.panorama = nebula_tex

    var sky := Sky.new()
    sky.sky_material = panorama

    var env := Environment.new()
    env.background_mode        = Environment.BG_SKY
    env.sky                    = sky
    env.ambient_light_source   = Environment.AMBIENT_SOURCE_COLOR   # zone system animates this
    env.ambient_light_color    = Color(0.10, 0.12, 0.30)
    env.ambient_light_energy   = 0.22
    env.tonemap_mode           = Environment.TONE_MAPPER_FILMIC
    env.glow_enabled           = true
    env.glow_intensity         = 0.45
    env.glow_bloom             = 0.10
    # Fog defaults — zone system will enable/tune per zone
    env.fog_enabled            = false
    env.fog_density            = 0.0
    env.fog_light_color        = Color(0.02, 0.02, 0.08)

    we.environment = env
    _we  = we
    _env = env

# ────────────────────────────────────────────────────────────────
# ZONE SYSTEM  (6 map zones driven by GameManager.journey_progress)
# ────────────────────────────────────────────────────────────────
# Each zone has its own atmosphere, asteroid variant, camera pitch/roll effect,
# and an optional background planet.  Transitions are smooth-lerped every frame.

const ZONE_DATA: Array[Dictionary] = [
    {   # Zone 0 · Asteroid Belt (start)
        "start": 0.00, "end": 0.17,
        "fog": 0.000, "fog_col": Color(0.02, 0.02, 0.08),
        "amb": Color(0.10, 0.12, 0.30), "amb_e": 0.22,
        "variant": "standard", "pitch": 0.00, "roll_spd": 0.00,
        "planet": {},
    },
    {   # Zone 1 · Nebula Tunnel
        "start": 0.17, "end": 0.34,
        "fog": 0.0015, "fog_col": Color(0.12, 0.03, 0.26),
        "amb": Color(0.28, 0.06, 0.52), "amb_e": 0.30,
        "variant": "crystal", "pitch": 0.00, "roll_spd": 0.008,
        "planet": { "col": Color(0.25, 0.08, 0.55), "r": 16.0, "pos": Vector3(28.0, 7.0, -90.0), "glow": true },
    },
    {   # Zone 2 · Planet Descent
        "start": 0.34, "end": 0.51,
        "fog": 0.0012, "fog_col": Color(0.04, 0.14, 0.32),
        "amb": Color(0.06, 0.20, 0.42), "amb_e": 0.28,
        "variant": "ice", "pitch": 0.00, "roll_spd": 0.00,
        "planet": { "col": Color(0.12, 0.45, 0.22), "r": 28.0, "pos": Vector3(-22.0, -6.0, -110.0), "glow": false },
    },
    {   # Zone 3 · Solar Storm
        "start": 0.51, "end": 0.68,
        "fog": 0.0012, "fog_col": Color(0.24, 0.07, 0.01),
        "amb": Color(0.60, 0.16, 0.02), "amb_e": 0.38,
        "variant": "volcanic", "pitch": 0.00, "roll_spd": 0.00,
        "planet": { "col": Color(1.00, 0.55, 0.05), "r": 45.0, "pos": Vector3(18.0, -22.0, -130.0), "glow": true },
    },
    {   # Zone 4 · Space Station
        "start": 0.68, "end": 0.85,
        "fog": 0.0008, "fog_col": Color(0.02, 0.12, 0.24),
        "amb": Color(0.05, 0.26, 0.44), "amb_e": 0.32,
        "variant": "metallic", "pitch": 0.00, "roll_spd": 0.00,
        "planet": { "col": Color(0.38, 0.48, 0.62), "r": 20.0, "pos": Vector3(-30.0, 9.0, -85.0), "glow": false },
    },
    {   # Zone 5 · Wormhole Sprint (final)
        "start": 0.85, "end": 1.01,
        "fog": 0.0020, "fog_col": Color(0.14, 0.01, 0.30),
        "amb": Color(0.32, 0.02, 0.65), "amb_e": 0.42,
        "variant": "plasma", "pitch": 0.00, "roll_spd": 0.06,
        "planet": {},
    },
]

# ── Asteroid visual variant recipes ──────────────────────────────
const VARIANT_MAT: Dictionary = {
    "standard": { "col": Color(0.38, 0.35, 0.30), "emit": false, "ec": Color.WHITE,             "ee": 0.0, "rough": 0.92, "metal": 0.04 },
    "crystal":  { "col": Color(0.28, 0.14, 0.55), "emit": true,  "ec": Color(0.55, 0.20, 1.00), "ee": 2.8, "rough": 0.18, "metal": 0.50 },
    "ice":      { "col": Color(0.70, 0.84, 1.00), "emit": true,  "ec": Color(0.40, 0.65, 1.00), "ee": 1.6, "rough": 0.16, "metal": 0.06 },
    "volcanic": { "col": Color(0.22, 0.07, 0.05), "emit": true,  "ec": Color(1.00, 0.28, 0.00), "ee": 4.0, "rough": 0.88, "metal": 0.05 },
    "metallic": { "col": Color(0.50, 0.55, 0.60), "emit": false, "ec": Color.WHITE,             "ee": 0.0, "rough": 0.28, "metal": 0.90 },
    "plasma":   { "col": Color(0.18, 0.07, 0.32), "emit": true,  "ec": Color(0.80, 0.08, 1.00), "ee": 5.5, "rough": 0.10, "metal": 0.38 },
}

func _get_zone_idx() -> int:
    var p := clampf(GameManager.journey_progress, 0.0, 1.0)
    for i in ZONE_DATA.size():
        if p >= (ZONE_DATA[i]["start"] as float) and p < (ZONE_DATA[i]["end"] as float):
            return i
    return ZONE_DATA.size() - 1

func _get_current_variant() -> String:
    return ZONE_DATA[_zone_idx].get("variant", "standard") as String

func _update_zone(delta: float) -> void:
    var new_idx := _get_zone_idx()
    if new_idx != _zone_idx:
        _zone_idx      = new_idx
        _zone_roll_acc = 0.0
        _on_zone_entered(new_idx)

    var z: Dictionary = ZONE_DATA[_zone_idx]

    # ── Environment: fog & ambient ────────────────────────────────
    if _env != null:
        var tfog := z["fog"] as float
        # หมอกเบาบางเฉพาะวัตถุไกล ๆ — ไม่ทาสีท้องฟ้า (fog_sky_affect = 0) ไม่งั้นเนบิวลาหายเป็นสีพื้นเรียบ
        # เปิดหมอกตลอด (ปรับแค่ความหนา) — การเปิด/ปิดหมอกทำให้ renderer Compatibility คอมไพล์ shader ใหม่ทั้งฉาก
        _env.fog_sky_affect = 0.0
        _env.fog_enabled = true
        _env.fog_density     = lerpf(_env.fog_density, tfog, delta * 1.2)
        _env.fog_light_color = _env.fog_light_color.lerp(z["fog_col"] as Color, delta * 1.2)
        _env.ambient_light_color  = _env.ambient_light_color.lerp(z["amb"] as Color, delta * 0.7)
        _env.ambient_light_energy = lerpf(_env.ambient_light_energy, (z["amb_e"] as float) * 0.6, delta * 0.7)

    # ── Camera: pitch offset ──────────────────────────────────────
    _zone_pitch = lerpf(_zone_pitch, z["pitch"] as float, delta * 1.5)
    var base_cam_x := deg_to_rad(FPS_PITCH_DEG)
    camera.rotation.x = lerpf(camera.rotation.x, base_cam_x + _zone_pitch, delta * 2.0)

    # ── Camera: wormhole sway roll ────────────────────────────────
    var rspd := z["roll_spd"] as float
    if rspd > 0.0:
        _zone_roll_acc  += delta * 0.9
        _zone_roll_extra = sin(_zone_roll_acc) * rspd * 3.5
    else:
        _zone_roll_extra = lerpf(_zone_roll_extra, 0.0, delta * 2.5)

func _on_zone_entered(_idx: int) -> void:
    pass   # ดาวฉากหลังใช้ระบบ "เส้นทางภารกิจ" แทน (ดู _update_route)

# ────────────────────────────────────────────────────────────────
# BACKGROUND STARFIELD
# ────────────────────────────────────────────────────────────────

func _setup_starfield() -> void:
    # ดาวพื้นหลังหนาแน่นหลายสี (ขาว/ฟ้า/เหลือง/ชมพู) + ประกายดาวเรืองแสงดวงใหญ่ (แบบ storyboard)
    _star_root      = Node3D.new()
    _star_root.name = "Starfield"
    var palette: Array[Color] = [Color(1, 1, 1), Color(0.75, 0.85, 1.0), Color(1.0, 0.92, 0.70),
        Color(1.0, 0.75, 0.90), Color(0.80, 0.95, 1.0)]

    var star_mat := StandardMaterial3D.new()
    star_mat.shading_mode               = BaseMaterial3D.SHADING_MODE_UNSHADED
    star_mat.vertex_color_use_as_albedo = true
    star_mat.cull_mode                  = BaseMaterial3D.CULL_DISABLED
    var star_mesh := SphereMesh.new()
    star_mesh.radius          = 0.07
    star_mesh.height          = 0.14
    star_mesh.radial_segments = 4
    star_mesh.rings           = 2
    var mm := MultiMesh.new()
    mm.transform_format = MultiMesh.TRANSFORM_3D
    mm.use_colors       = true
    mm.mesh             = star_mesh
    mm.instance_count   = 1100
    for i in mm.instance_count:
        var xform := Transform3D.IDENTITY
        xform.origin = _random_sky_point()
        xform        = xform.scaled_local(Vector3.ONE * randf_range(0.25, 1.1))
        mm.set_instance_transform(i, xform)
        mm.set_instance_color(i, palette[randi() % palette.size()])
    var mmi := MultiMeshInstance3D.new()
    mmi.multimesh = mm
    mmi.material_override = star_mat
    _star_root.add_child(mmi)

    # ประกายดาว: จุดแสงนุ่มขนาดใหญ่ (additive) กระจายทั่วท้องฟ้า
    var glow_mat := StandardMaterial3D.new()
    glow_mat.shading_mode               = BaseMaterial3D.SHADING_MODE_UNSHADED
    glow_mat.transparency               = BaseMaterial3D.TRANSPARENCY_ALPHA
    glow_mat.blend_mode                 = BaseMaterial3D.BLEND_MODE_ADD
    glow_mat.billboard_mode             = BaseMaterial3D.BILLBOARD_ENABLED
    glow_mat.vertex_color_use_as_albedo = true
    glow_mat.albedo_texture             = _sparkle_tex()
    var quad := QuadMesh.new()
    quad.size = Vector2(1.5, 1.5)
    var gm := MultiMesh.new()
    gm.transform_format = MultiMesh.TRANSFORM_3D
    gm.use_colors       = true
    gm.mesh             = quad
    gm.instance_count   = 55
    for i in gm.instance_count:
        var xf := Transform3D.IDENTITY
        xf.origin = _random_sky_point()
        xf = xf.scaled_local(Vector3.ONE * randf_range(0.5, 1.6))
        gm.set_instance_transform(i, xf)
        var c: Color = palette[randi() % palette.size()]
        gm.set_instance_color(i, Color(c.r, c.g, c.b, randf_range(0.6, 1.0)))
    var gmi := MultiMeshInstance3D.new()
    gmi.multimesh = gm
    gmi.material_override = glow_mat
    _star_root.add_child(gmi)

    camera.add_child(_star_root)   # child of camera → always surrounds player

# ประกายดาว 4 แฉก (✦) — แกนกลางสว่าง + แสงแฉกแนวตั้ง/แนวนอนจางออก
var _sparkle: ImageTexture = null
func _sparkle_tex() -> ImageTexture:
    if _sparkle == null:
        var n := 64
        var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
        var c := (n - 1) * 0.5
        for y in n:
            for x in n:
                var dx := absf(x - c) / c
                var dy := absf(y - c) / c
                var core := clampf(1.0 - sqrt(dx * dx + dy * dy) * 2.2, 0.0, 1.0)
                var ray := maxf(clampf(1.0 - dx, 0.0, 1.0) * clampf(1.0 - dy * 9.0, 0.0, 1.0),
                                clampf(1.0 - dy, 0.0, 1.0) * clampf(1.0 - dx * 9.0, 0.0, 1.0))
                var a := clampf(core * core + ray * ray * 0.9, 0.0, 1.0)
                img.set_pixel(x, y, Color(1, 1, 1, a))
        _sparkle = ImageTexture.create_from_image(img)
    return _sparkle

func _random_sky_point() -> Vector3:
    var phi   := randf() * TAU
    var theta := acos(randf_range(-0.5, 1.0))   # ส่วนใหญ่อยู่ด้านหน้า
    var r     := randf_range(55.0, 100.0)
    var pos   := Vector3(r * sin(theta) * cos(phi), r * sin(theta) * sin(phi) * 0.55,
                         -r * abs(cos(theta)) - 8.0)
    if randf() < 0.2:
        pos.z = -pos.z + 25.0
    return pos

# ────────────────────────────────────────────────────────────────
# BACKGROUND PLANETS
# ────────────────────────────────────────────────────────────────

func _setup_bg_planets() -> void:
    pass   # planets are spawned/swapped in _refresh_bg_planet on zone change

func _refresh_bg_planet(zone_idx: int) -> void:
    if _bg_planet != null and is_instance_valid(_bg_planet):
        _bg_planet.queue_free()
        _bg_planet = null

    if zone_idx < 0 or zone_idx >= ZONE_DATA.size():
        return
    var pdata: Dictionary = ZONE_DATA[zone_idx].get("planet", {}) as Dictionary
    if pdata.is_empty():
        return

    var r_val: float = pdata["r"] as float
    var sphere := SphereMesh.new()
    sphere.radius          = r_val
    sphere.height          = r_val * 2.0
    sphere.radial_segments = 32
    sphere.rings           = 16

    var col: Color = pdata["col"] as Color
    var mat := StandardMaterial3D.new()
    mat.albedo_color = col
    mat.roughness    = 0.72
    mat.metallic     = 0.04
    if pdata.get("glow", false) as bool:
        mat.emission_enabled           = true
        mat.emission                   = col * 0.6
        mat.emission_energy_multiplier = 1.8

    _bg_planet                   = MeshInstance3D.new()
    _bg_planet.name              = "BgPlanet"
    _bg_planet.mesh              = sphere
    _bg_planet.material_override = mat
    _bg_planet.position          = pdata["pos"] as Vector3

    camera.add_child(_bg_planet)


# ==============================================================
#  ROUTE PLANETS — ดาวที่ผ่านระหว่างทาง ตามเส้นทางจากฐานปฏิบัติการ (โลก) ถึงดาวปลายทาง
#  ตัวอย่าง: ภารกิจดาวเสาร์ → ดวงจันทร์ → ดาวอังคาร → ดาวพฤหัสบดี → (ลงจอด) ดาวเสาร์
#  ใช้โมเดลดาวชุดเดียวกับหน้าเลือกดาว (assets/models/planets/*.glb)
# ==============================================================
const ORBIT_ORDER: Array[String] = ["mercury", "venus", "earth", "mars", "jupiter",
                                    "saturn", "uranus", "neptune", "pluto"]
# รัศมีที่แสดงในฉาก (หน่วยโลก) — ดาวยักษ์ใหญ่กว่า
const ROUTE_PLANET_R: Dictionary = {
    "moon": 8.0, "mercury": 8.0, "venus": 12.0, "earth": 12.0, "mars": 10.0,
    "jupiter": 26.0, "saturn": 21.0, "uranus": 17.0, "neptune": 17.0, "pluto": 7.0,
}
const ROUTE_PASS_X   := 42.0     # ระยะด้านข้างของดาวที่บินผ่าน (สลับซ้าย/ขวา)
const ROUTE_PASS_Y   := 8.0
const ROUTE_Z_FAR    := -185.0   # เริ่มไกล (กล้อง far = 200)
const ROUTE_Z_NEAR   := 30.0     # ผ่านไปด้านหลัง
const TARGET_POS_X   := 16.0
const TARGET_POS_Y   := 18.0
const ROUTE_LIFT     := 0.40     # ≈ tan(18°+) — สัดส่วนยกสูงตามระยะ (พิกัดกล้อง)
const ROUTE_SCREEN_X := 0.50     # ตำแหน่งแนวนอนบนจอ (NDC 0=กลาง, 1=ขอบ) — สลับซ้าย/ขวา
const ROUTE_SCREEN_Y := 0.44     # ตำแหน่งแนวตั้ง (ช่องมองเหนือแผงหน้าปัด)
const ROUTE_DIST     := 120.0    # ระยะจากกล้อง (คงที่ — ขนาดบนจอคุมด้วย scale)
const ROUTE_PASS_START := 0.80   # ช่วงท้ายของแต่ละดาว = ขับผ่าน
const ROUTE_VP_PX    := 512      # ความละเอียดภาพดาวระหว่างทาง

var _route: Array[String] = []
var _route_idx: int = -1
var _route_node: Node3D = null
var _route_vp: SubViewport = null
var _route_spin: Node3D = null

func _build_route() -> void:
    _route.clear()
    var target: String = GameManager.selected_planet.get("id", "")
    if target.is_empty():
        return
    if target != "moon":
        _route.append("moon")   # ออกจากโลกผ่านดวงจันทร์ก่อนเสมอ
        var ei := ORBIT_ORDER.find("earth")
        var ti := ORBIT_ORDER.find(target)
        if ti >= 0 and ti != ei:
            var step := 1 if ti > ei else -1
            var i := ei + step
            while i != ti:
                _route.append(ORBIT_ORDER[i])
                i += step
    _route.append(target)
    print("[Route] ", " → ".join(_route))

func _update_route(delta: float) -> void:
    if _route.is_empty():
        return
    var n := _route.size()
    var seg := clampf(GameManager.journey_progress, 0.0, 0.9999) * float(n)
    var idx := mini(int(seg), n - 1)
    var t := seg - float(idx)
    if idx != _route_idx:
        _route_idx = idx
        _spawn_route_planet(_route[idx])
    if _route_node == null or not is_instance_valid(_route_node):
        return
    var is_target := (idx == n - 1)
    # วางดาวตามตำแหน่งบนจอ (ซ้าย/ขวา) แล้วค่อย ๆ ขยายเมื่อยานเข้าใกล้
    var side := 1.0 if idx % 2 == 0 else -1.0
    var sx := ROUTE_SCREEN_X
    var r_max := clampf(float(ROUTE_PLANET_R.get(_route[idx], 12.0)) / 26.0 * 0.34, 0.20, 0.34)
    if _route[idx] == "saturn":
        r_max *= 1.7   # ภาพดาวเสาร์รวมวงแหวน
    var r_ndc: float
    if is_target:
        # ดาวปลายทาง: ใหญ่ขึ้นเรื่อย ๆ จนถึงลงจอด และค่อย ๆ เข้ามาใกล้กลางจอ
        var e := smoothstep(0.0, 1.0, t)
        r_ndc = lerpf(r_max * 0.12, r_max * 1.25, e)
        sx = lerpf(ROUTE_SCREEN_X, 0.42, e)
    elif t < ROUTE_PASS_START:
        # เข้าใกล้: ขยายจากจุดเล็ก ๆ จนเต็มขนาด
        var e := smoothstep(0.0, 1.0, t / ROUTE_PASS_START)
        r_ndc = lerpf(r_max * 0.12, r_max, e)
    else:
        # ขับผ่าน: ดาวขยายต่อและเลื่อนออกด้านข้างจอ
        var p := (t - ROUTE_PASS_START) / (1.0 - ROUTE_PASS_START)
        var e := p * p
        r_ndc = r_max * (1.0 + 0.8 * e)
        sx = ROUTE_SCREEN_X + (1.0 + r_ndc * 2.0) * e
    _place_route_planet(Vector2(side * sx, ROUTE_SCREEN_Y), r_ndc)
    if _route_spin != null and is_instance_valid(_route_spin):
        _route_spin.rotation.y += 0.12 * delta

func _spawn_route_planet(pid: String) -> void:
    if _route_node != null and is_instance_valid(_route_node):
        _route_node.queue_free()
    if _route_vp != null and is_instance_valid(_route_vp):
        _route_vp.queue_free()
    _route_node = null
    _route_vp = null
    _route_spin = null
    # เรนเดอร์ดาว (โมเดลเดียวกับหน้าเลือกดาว) ใน SubViewport ของตัวเอง แล้วแสดงเป็น billboard
    # → ดาวกลมเสมอแม้อยู่ขอบจอ (ไม่ยืดเป็นวงรีจากมุมกล้องกว้าง) และยังอยู่หลังแผงหน้าปัด
    var res := Planet3DView.make_planet_vp(self, pid, Vector2i(ROUTE_VP_PX, ROUTE_VP_PX),
            12.0 if pid == "saturn" else -1.0)   # มองวงแหวนเฉียง ๆ จากด้านข้าง
    if res.is_empty():
        return
    _route_vp = res["vp"]
    _route_spin = res["planet_node"]
    var spr := Sprite3D.new()
    spr.name = "RoutePlanet_" + pid
    spr.texture = _route_vp.get_texture()
    spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    spr.shaded = false
    spr.double_sided = true
    spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
    spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    spr.pixel_size = 0.001
    # รัศมีดาวในภาพ ≈ 0.805 ของครึ่งภาพ (CAM_DIST = รัศมี×3, fov 45°)
    spr.set_meta("glb_r", ROUTE_VP_PX * 0.5 * 0.805)
    camera.add_child(spr)
    _route_node = spr

# วางดาวที่ตำแหน่งจอ ndc (x: -1..1 ซ้าย→ขวา, y: -1..1 ล่าง→บน) ให้มีรัศมีบนจอ r_ndc (สัดส่วนครึ่งความสูงจอ)
func _place_route_planet(ndc: Vector2, r_ndc: float) -> void:
    var vs := get_viewport().get_visible_rect().size
    var aspect := vs.x / maxf(vs.y, 1.0)
    var tv := tan(deg_to_rad(camera.fov) * 0.5)
    var dir := Vector3(ndc.x * tv * aspect, ndc.y * tv, -1.0)
    _route_node.position = dir * ROUTE_DIST
    var world_r := r_ndc * tv * ROUTE_DIST
    var px_r: float = _route_node.get_meta("glb_r", 1.0)
    (_route_node as Sprite3D).pixel_size = world_r / px_r
