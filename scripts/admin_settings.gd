extends CanvasLayer
# ==============================================================
#  admin_settings.gd  —  attach กับ CanvasLayer "AdminSettings"
#  หน้าตั้งค่าระบบสำหรับ superadmin เปิดจากหน้า วิธีเล่น
#  สร้าง UI ทั้งหมดด้วยโค้ด (ตามแนวทางเดียวกับ leaderboard.gd/how_to_play.gd)
# ==============================================================

func _ready() -> void:
    layer = 20
    process_mode = Node.PROCESS_MODE_ALWAYS
    _build_ui()

func _build_ui() -> void:
    var bg := ColorRect.new()
    bg.color = Color(0, 0, 0, 0.75)
    bg.set_anchors_preset(Control.PRESET_FULL_RECT)
    add_child(bg)

    var card := PanelContainer.new()
    card.anchor_left   = 0.5
    card.anchor_top    = 0.5
    card.anchor_right  = 0.5
    card.anchor_bottom = 0.5
    card.offset_left   = -440.0
    card.offset_top    = -440.0
    card.offset_right  = 440.0
    card.offset_bottom = 440.0
    card.add_theme_stylebox_override("panel",
        UITheme.make_panel_style(UITheme.C_BG_CARD, UITheme.C_BORDER_GOLD, UITheme.PANEL_RADIUS, 3, 28))
    add_child(card)

    var vbox := VBoxContainer.new()
    vbox.add_theme_constant_override("separation", 14)
    card.add_child(vbox)

    var title := Label.new()
    title.text = "⚙️ ตั้งค่าระบบ (Admin)"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", UITheme.FONT_HEADING)
    title.add_theme_color_override("font_color", UITheme.C_ACCENT_GOLD)
    vbox.add_child(title)

    var scroll := ScrollContainer.new()
    scroll.custom_minimum_size = Vector2(0, 580)
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    vbox.add_child(scroll)

    var content := VBoxContainer.new()
    content.add_theme_constant_override("separation", 10)
    content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(content)

    # ── 6.6 ค่าหน้างาน (นิทรรศการ) ──────────────────────────────
    _add_section_header(content, "🎪 ค่าหน้างาน")

    var diff_opt := _add_option_row(content, "ระดับความยาก (ทุกดาว)",
        GameSettings.DIFFICULTY_NAMES, GameSettings.difficulty)
    diff_opt.item_selected.connect(GameSettings.set_difficulty)

    var idle_spin := _add_spin_row(content, "ไม่มีการแตะกี่วินาที → กลับหน้าแรก",
        GameSettings.idle_timeout, 30.0, 600.0, 10.0)
    idle_spin.value_changed.connect(GameSettings.set_idle_timeout)

    var quiz_spin := _add_spin_row(content, "เวลาตอบคำถาม (วินาที)",
        GameSettings.quiz_time, 5.0, 120.0, 5.0)
    quiz_spin.value_changed.connect(GameSettings.set_quiz_time)

    var bgm_spin := _add_spin_row(content, "ระดับเสียงเพลง (%)",
        GameSettings.bgm_volume * 100.0, 0.0, 100.0, 5.0)
    bgm_spin.value_changed.connect(func(v: float): GameSettings.set_bgm_volume(v / 100.0))

    var sfx_spin := _add_spin_row(content, "ระดับเสียงเอฟเฟกต์ (%)",
        GameSettings.sfx_volume * 100.0, 0.0, 100.0, 5.0)
    sfx_spin.value_changed.connect(func(v: float): GameSettings.set_sfx_volume(v / 100.0))

    # ── สำรอง/ย้ายข้อมูลตารางคะแนน ──────────────────────────────
    _add_section_header(content, "🏆 ข้อมูลตารางคะแนน")
    var lb_row := HBoxContainer.new()
    lb_row.add_theme_constant_override("separation", 12)
    content.add_child(lb_row)
    var export_btn := _add_small_btn(lb_row, "⬇ Export", _on_export_pressed)
    var import_btn := _add_small_btn(lb_row, "⬆ Import", _on_import_pressed)
    import_btn.disabled = OS.has_feature("web")
    export_btn.tooltip_text = "บันทึกตารางคะแนนเป็นไฟล์ .json"
    _status_lbl = Label.new()
    _status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _status_lbl.add_theme_font_size_override("font_size", UITheme.FONT_TINY)
    _status_lbl.add_theme_color_override("font_color", UITheme.C_TEXT_LIGHT)
    _status_lbl.text = "สำรองอัตโนมัติรายวันที่: " + ProjectSettings.globalize_path(LeaderboardManager.BACKUP_DIR)
    content.add_child(_status_lbl)

    # ── รายชื่อในตารางอันดับ — ลบรายชื่อไม่เหมาะสมได้ทันที ──────────
    _add_section_header(content, "📋 ตารางอันดับ (กด ✕ เพื่อลบรายชื่อ)")
    _lb_list = VBoxContainer.new()
    _lb_list.add_theme_constant_override("separation", 6)
    content.add_child(_lb_list)
    _refresh_lb_list()

    # ── 6.1 เวลาในการเล่นแต่ละดวงดาว ───────────────────────────
    _add_section_header(content, "🪐 เวลาในการเล่นแต่ละดวงดาว (วินาที)")
    for p in PlanetData.planets:
        var pid: String = p.get("id", "")
        if pid == "earth":
            continue
        var default_t: float = float(p.get("time_limit", 300))
        var current_t: float = GameSettings.get_planet_time(pid, default_t)
        var spin := _add_spin_row(content, p.get("name_th", pid), current_t, 10.0, 3600.0, 5.0)
        spin.value_changed.connect(func(v: float): GameSettings.set_planet_time(pid, v, default_t))

    # ── 6.2 / 6.3 / 6.4 ค่าทั่วไป ───────────────────────────────
    _add_section_header(content, "⏱ ค่าทั่วไปที่ตั้งค่าได้")

    var drop_spin := _add_spin_row(content, "เวลา drop ไอเทม (วินาที)",
        GameSettings.powerup_drop_interval, 2.0, 60.0, 0.5)
    drop_spin.value_changed.connect(GameSettings.set_powerup_drop_interval)

    var coin_spin := _add_spin_row(content, "Bonus coin เมื่อพลัง/energy เต็ม",
        float(GameSettings.overflow_coin_bonus), 0.0, 2000.0, 10.0)
    coin_spin.value_changed.connect(func(v: float): GameSettings.set_overflow_coin_bonus(int(v)))

    var fall_spin := _add_spin_row(content, "ความเร็วอุกกาบาตตกตอน boost (x เท่า)",
        GameSettings.boost_fall_mult, 1.0, 4.0, 0.1)
    fall_spin.value_changed.connect(GameSettings.set_boost_fall_mult)

    var speed_spin := _add_spin_row(content, "ความเร็วยานตอน boost (x เท่า)",
        GameSettings.boost_speed_mult, 1.0, 4.0, 0.1)
    speed_spin.value_changed.connect(GameSettings.set_boost_speed_mult)

    var drain_spin := _add_spin_row(content, "พลังบูสต์ลด %/วินาที ตอน boost",
        GameSettings.energy_drain_boost, 0.0, 50.0, 1.0)
    drain_spin.value_changed.connect(GameSettings.set_energy_drain_boost)

    var regen_spin := _add_spin_row(content, "พลังบูสต์ฟื้น %/วินาที ตอนไม่ boost",
        GameSettings.energy_idle_regen, 0.0, 20.0, 0.5)
    regen_spin.value_changed.connect(GameSettings.set_energy_idle_regen)

    # ── Keyboard Mapping (แสดงผลเท่านั้น) ───────────────────────
    _add_section_header(content, "⌨️ Keyboard Mapping")
    _add_key_row(content, "เลี้ยวซ้าย",  "← Arrow Left")
    _add_key_row(content, "เลี้ยวขวา",   "→ Arrow Right")
    _add_key_row(content, "บูสต์",       "Space Bar")

    var btn_row := HBoxContainer.new()
    btn_row.add_theme_constant_override("separation", 16)
    vbox.add_child(btn_row)

    var reset_btn := Button.new()
    reset_btn.text = "↺ รีเซ็ตค่าเริ่มต้น"
    reset_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    reset_btn.custom_minimum_size = Vector2(0, 64)
    UITheme.style_button(reset_btn, Color(0.45, 0.30, 0.08), UITheme.C_TEXT_WHITE, UITheme.BTN_RADIUS)
    reset_btn.pressed.connect(_on_reset_pressed)
    btn_row.add_child(reset_btn)

    if OS.has_feature("pc"):
        var quit_btn := Button.new()
        quit_btn.text = "⏻ ปิดโปรแกรม"
        quit_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        quit_btn.custom_minimum_size = Vector2(0, 64)
        UITheme.style_button(quit_btn, UITheme.C_ACCENT_CORAL, UITheme.C_TEXT_WHITE, UITheme.BTN_RADIUS)
        quit_btn.pressed.connect(_on_quit_pressed)
        btn_row.add_child(quit_btn)

    var close_btn := Button.new()
    close_btn.text = "✅ ปิด"
    close_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    close_btn.custom_minimum_size = Vector2(0, 64)
    UITheme.style_button(close_btn, UITheme.C_ACCENT_GREEN, UITheme.C_TEXT_WHITE, UITheme.BTN_RADIUS)
    close_btn.pressed.connect(_on_close_pressed)
    btn_row.add_child(close_btn)

var _status_lbl: Label = null
var _lb_list: VBoxContainer = null

# แสดงรายชื่อทั้งหมดในตารางอันดับ (สูงสุด 20) พร้อมปุ่มลบทีละรายการ
func _refresh_lb_list() -> void:
    for c in _lb_list.get_children():
        c.queue_free()
    if LeaderboardManager.entries.is_empty():
        var empty := Label.new()
        empty.text = "ยังไม่มีคะแนนในตาราง"
        empty.add_theme_font_size_override("font_size", UITheme.FONT_SMALL)
        empty.add_theme_color_override("font_color", UITheme.C_TEXT_LIGHT)
        _lb_list.add_child(empty)
        return
    for i in LeaderboardManager.entries.size():
        var e: Dictionary = LeaderboardManager.entries[i]
        var row := HBoxContainer.new()
        row.add_theme_constant_override("separation", 12)
        var rank := Label.new()
        rank.text = "#%d" % (i + 1)
        rank.custom_minimum_size = Vector2(60, 0)
        var name_lbl := Label.new()
        name_lbl.text = "%s  ·  %s" % [e.get("name", "?"), e.get("planet", "?")]
        name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        name_lbl.clip_text = true
        name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
        var score := Label.new()
        score.text = str(int(e.get("score", 0)))
        score.custom_minimum_size = Vector2(110, 0)
        score.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
        for l: Label in [rank, name_lbl, score]:
            l.add_theme_font_size_override("font_size", UITheme.FONT_SMALL)
            l.add_theme_color_override("font_color", UITheme.C_TEXT_LIGHT)
            row.add_child(l)
        var del := Button.new()
        del.text = "✕"
        del.custom_minimum_size = Vector2(56, 48)
        UITheme.style_button(del, UITheme.C_ACCENT_CORAL, UITheme.C_TEXT_WHITE, UITheme.BTN_RADIUS)
        del.pressed.connect(_confirm_remove_entry.bind(e))
        row.add_child(del)
        _lb_list.add_child(row)

func _confirm_remove_entry(entry: Dictionary) -> void:
    SoundManager.play_sfx("btn_click")
    var dlg := ConfirmationDialog.new()
    dlg.title = "ยืนยันลบรายชื่อ"
    dlg.dialog_text = "ลบ \"%s\" (%d คะแนน) ออกจากตารางอันดับ?" % [entry.get("name", "?"), int(entry.get("score", 0))]
    dlg.ok_button_text = "ลบ"
    dlg.cancel_button_text = "ยกเลิก"
    dlg.process_mode = Node.PROCESS_MODE_ALWAYS
    UITheme.style_confirm_dialog(dlg)
    dlg.confirmed.connect(func():
        LeaderboardManager.remove_entry(entry)
        _status_lbl.text = "✅ ลบ \"%s\" แล้ว" % entry.get("name", "?")
        _refresh_lb_list())
    add_child(dlg)
    dlg.popup_centered()

func _add_option_row(parent: VBoxContainer, label_text: String,
        items: Array[String], selected: int) -> OptionButton:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 12)
    var lbl := Label.new()
    lbl.text = label_text
    lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    lbl.add_theme_font_size_override("font_size", UITheme.FONT_SMALL)
    lbl.add_theme_color_override("font_color", UITheme.C_TEXT_LIGHT)
    row.add_child(lbl)
    var opt := OptionButton.new()
    for it in items:
        opt.add_item(it)
    opt.selected = selected
    opt.custom_minimum_size = Vector2(150, 0)
    row.add_child(opt)
    parent.add_child(row)
    return opt

func _add_small_btn(parent: Control, text: String, cb: Callable) -> Button:
    var b := Button.new()
    b.text = text
    b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    b.custom_minimum_size = Vector2(0, 56)
    UITheme.style_button(b, UITheme.C_ACCENT_CYAN, UITheme.C_BG_DARK, UITheme.BTN_RADIUS)
    b.pressed.connect(cb)
    parent.add_child(b)
    return b

# ── Export / Import ตารางคะแนน ──────────────────────────────────
func _export_file_name() -> String:
    return "leaderboard_%s.json" % Time.get_datetime_string_from_system().replace(":", "-")

func _on_export_pressed() -> void:
    SoundManager.play_sfx("btn_click")
    var text := LeaderboardManager.export_json()
    if OS.has_feature("web"):
        JavaScriptBridge.download_buffer(text.to_utf8_buffer(), _export_file_name(), "application/json")
        _status_lbl.text = "✅ ดาวน์โหลดไฟล์ตารางคะแนนแล้ว"
        return
    var dlg := _file_dialog(FileDialog.FILE_MODE_SAVE_FILE)
    dlg.current_file = _export_file_name()
    dlg.file_selected.connect(func(path: String):
        var f := FileAccess.open(path, FileAccess.WRITE)
        if f == null:
            _status_lbl.text = "❌ บันทึกไม่สำเร็จ: " + path
            return
        f.store_string(text)
        _status_lbl.text = "✅ Export แล้ว: " + path)
    dlg.popup_centered_ratio(0.7)

func _on_import_pressed() -> void:
    SoundManager.play_sfx("btn_click")
    var dlg := _file_dialog(FileDialog.FILE_MODE_OPEN_FILE)
    dlg.file_selected.connect(func(path: String):
        if LeaderboardManager.import_json(FileAccess.get_file_as_string(path)):
            _status_lbl.text = "✅ Import แล้ว (%d รายการ)" % LeaderboardManager.entries.size()
            _refresh_lb_list()
        else:
            _status_lbl.text = "❌ ไฟล์ไม่ถูกต้อง — ข้อมูลเดิมไม่ถูกแก้ไข")
    dlg.popup_centered_ratio(0.7)

func _file_dialog(mode: FileDialog.FileMode) -> FileDialog:
    var dlg := FileDialog.new()
    dlg.file_mode = mode
    dlg.access = FileDialog.ACCESS_FILESYSTEM
    dlg.use_native_dialog = true
    dlg.filters = PackedStringArray(["*.json ; JSON"])
    dlg.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_DESKTOP)
    dlg.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(dlg)
    return dlg

func _add_section_header(parent: VBoxContainer, text: String) -> void:
    var lbl := Label.new()
    lbl.text = text
    lbl.add_theme_font_size_override("font_size", UITheme.FONT_BODY)
    lbl.add_theme_color_override("font_color", UITheme.C_TEXT_GOLD)
    parent.add_child(lbl)

func _add_spin_row(parent: VBoxContainer, label_text: String,
        value: float, min_v: float, max_v: float, step: float) -> SpinBox:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 12)

    var lbl := Label.new()
    lbl.text = label_text
    lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    lbl.add_theme_font_size_override("font_size", UITheme.FONT_SMALL)
    lbl.add_theme_color_override("font_color", UITheme.C_TEXT_LIGHT)
    row.add_child(lbl)

    var spin := SpinBox.new()
    spin.min_value = min_v
    spin.max_value = max_v
    spin.step      = step
    spin.value     = value
    spin.custom_minimum_size = Vector2(150, 0)
    row.add_child(spin)

    parent.add_child(row)
    return spin

func _add_key_row(parent: VBoxContainer, action_text: String, key_text: String) -> void:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 12)

    var lbl := Label.new()
    lbl.text = action_text
    lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    lbl.add_theme_font_size_override("font_size", UITheme.FONT_SMALL)
    lbl.add_theme_color_override("font_color", UITheme.C_TEXT_LIGHT)
    row.add_child(lbl)

    var key_lbl := Label.new()
    key_lbl.text = key_text
    key_lbl.add_theme_font_size_override("font_size", UITheme.FONT_SMALL)
    key_lbl.add_theme_color_override("font_color", UITheme.C_TEXT_GOLD)
    key_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    row.add_child(key_lbl)

    parent.add_child(row)

func _on_reset_pressed() -> void:
    SoundManager.play_sfx("btn_click")
    GameSettings.reset_to_defaults()
    queue_free()

func _on_quit_pressed() -> void:
    var dlg := ConfirmationDialog.new()
    dlg.title = "ปิดโปรแกรม"
    dlg.dialog_text = "ปิดเกมและออกสู่ Windows?"
    dlg.ok_button_text = "ปิดโปรแกรม"
    dlg.cancel_button_text = "ยกเลิก"
    UITheme.style_confirm_dialog(dlg)
    dlg.process_mode = Node.PROCESS_MODE_ALWAYS
    dlg.confirmed.connect(GameManager.quit_by_staff)
    add_child(dlg)
    dlg.popup_centered()

func _on_close_pressed() -> void:
    SoundManager.play_sfx("btn_click")
    queue_free()
