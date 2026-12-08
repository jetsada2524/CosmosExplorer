extends RefCounted
class_name ShipLayout
# ==============================================================
#  ship_layout.gd — ตำแหน่ง UI ของแต่ละยาน (fraction ของ 1920×1080)
#  ทุกค่าเป็น fraction 0.0–1.0 ของ viewport
#
#  steer_l / steer_r / boost / status → Rect2 (fraction)
#  hp_center / eng_center → Vector2 center, gauge_r → fraction of W
# ==============================================================

## Toggle this to show/hide debug borders on gameplay
const DEBUG_BORDERS: bool = false

## Debug border colors
const DBG_STEER_L := Color(0.0, 1.0, 0.0, 0.85)   # green
const DBG_STEER_R := Color(0.0, 0.7, 1.0, 0.85)   # cyan
const DBG_BOOST   := Color(1.0, 0.6, 0.0, 0.85)   # orange
const DBG_STATUS  := Color(1.0, 0.2, 0.8, 0.85)   # magenta
const DBG_HP      := Color(0.1, 0.9, 0.3, 0.60)   # green (gauge)
const DBG_ENG     := Color(0.1, 0.7, 1.0, 0.60)   # blue (gauge)

# ภาพห้องนักบินชุดใหม่ (12/2026) ทั้ง 3 ลำใช้ผังเดียวกัน ต่างแค่สีไฟตกแต่ง
# ค่าวัดจากภาพ 2752×1536 ที่แสดงแบบ KEEP_ASPECT_COVERED บนจอ 1920×1080
#   (สเกล 1080/1536, ตัดขอบซ้าย-ขวาข้างละ ~7.5 px) — ถ้าเปลี่ยนภาพต้องวัดใหม่
# steer_l / steer_r / boost = กรอบปุ่ม "สถานะปกติ" (btn_*_idle.png) ที่วางทับปุ่มเรืองแสงในภาพ
#   และใช้เป็นพื้นที่รับการแตะด้วย
const LAYOUTS: Dictionary = {
    # ── Ship 1: Explorer (ฟ้า) ──
    0: {
        "name":          "Explorer",
        "hp_center":     Vector2(0.3286, 0.7715),
        "eng_center":    Vector2(0.6725, 0.7708),
        "gauge_r":       0.058,
        "steer_l":       Rect2(0.0382, 0.7421, 0.1611, 0.2496),
        "steer_r":       Rect2(0.7979, 0.7393, 0.1599, 0.2521),
        "status":        Rect2(0.4443, 0.6224, 0.1113, 0.1641),
        "boost":         Rect2(0.4404, 0.8180, 0.1215, 0.1907),
        "dash_top":      0.585,
        "spawn_x_min":   0.42,
        "spawn_x_max":   0.58,
    },
    # ── Ship 2: Wing (ม่วง) ──
    1: {
        "name":          "Wing",
        "hp_center":     Vector2(0.3286, 0.7715),
        "eng_center":    Vector2(0.6725, 0.7708),
        "gauge_r":       0.058,
        "steer_l":       Rect2(0.0382, 0.7421, 0.1611, 0.2496),
        "steer_r":       Rect2(0.7979, 0.7393, 0.1599, 0.2521),
        "status":        Rect2(0.4443, 0.6224, 0.1113, 0.1641),
        "boost":         Rect2(0.4404, 0.8180, 0.1215, 0.1907),
        "dash_top":      0.585,
        "spawn_x_min":   0.42,
        "spawn_x_max":   0.58,
    },
    # ── Ship 3: Comet Pod (ส้ม) ──
    2: {
        "name":          "Comet Pod",
        "hp_center":     Vector2(0.3286, 0.7715),
        "eng_center":    Vector2(0.6725, 0.7708),
        "gauge_r":       0.058,
        "steer_l":       Rect2(0.0382, 0.7421, 0.1611, 0.2496),
        "steer_r":       Rect2(0.7979, 0.7393, 0.1599, 0.2521),
        "status":        Rect2(0.4443, 0.6224, 0.1113, 0.1641),
        "boost":         Rect2(0.4404, 0.8180, 0.1215, 0.1907),
        "dash_top":      0.585,
        "spawn_x_min":   0.42,
        "spawn_x_max":   0.58,
    },
}

static func get_layout(avatar_idx: int) -> Dictionary:
    return LAYOUTS.get(clampi(avatar_idx, 0, 2), LAYOUTS[0])

# ==============================================================
#  Debug draw helpers — call from any Control._draw()
#  Pass viewport size (W, H) and the layout dict
# ==============================================================

## Draw all debug borders for the given layout
static func draw_debug(canvas: Control, W: float, H: float, layout: Dictionary) -> void:
    if not DEBUG_BORDERS:
        return
    if layout.is_empty():
        return

    var font := ThemeDB.fallback_font

    # ── Steer L / R (rect) ────────────────────────────────────
    for pair in [[layout.steer_l, DBG_STEER_L, "STEER_L"], [layout.steer_r, DBG_STEER_R, "STEER_R"]]:
        var fr := pair[0] as Rect2
        var rr := Rect2(W * fr.position.x, H * fr.position.y, W * fr.size.x, H * fr.size.y)
        canvas.draw_rect(rr, pair[1], false, 2.5)
        canvas.draw_string(font, rr.position + Vector2(4, -6), pair[2],
            HORIZONTAL_ALIGNMENT_LEFT, 80, 11, pair[1])

    # ── Boost (rect) ──────────────────────────────────────────
    var boost_r := layout.boost as Rect2
    var b_rect := Rect2(W * boost_r.position.x, H * boost_r.position.y,
                        W * boost_r.size.x, H * boost_r.size.y)
    canvas.draw_rect(b_rect, DBG_BOOST, false, 2.5)
    # cross lines
    canvas.draw_line(b_rect.position, b_rect.end, Color(DBG_BOOST, 0.35), 1.0)
    canvas.draw_line(Vector2(b_rect.end.x, b_rect.position.y),
                     Vector2(b_rect.position.x, b_rect.end.y), Color(DBG_BOOST, 0.35), 1.0)
    canvas.draw_string(font, b_rect.position + Vector2(4, -6), "BOOST",
        HORIZONTAL_ALIGNMENT_LEFT, 80, 11, DBG_BOOST)

    # ── Status (rect) ─────────────────────────────────────────
    var status_r := layout.status as Rect2
    var s_rect := Rect2(W * status_r.position.x, H * status_r.position.y,
                        W * status_r.size.x, H * status_r.size.y)
    canvas.draw_rect(s_rect, DBG_STATUS, false, 2.5)
    canvas.draw_line(s_rect.position, s_rect.end, Color(DBG_STATUS, 0.35), 1.0)
    canvas.draw_line(Vector2(s_rect.end.x, s_rect.position.y),
                     Vector2(s_rect.position.x, s_rect.end.y), Color(DBG_STATUS, 0.35), 1.0)
    canvas.draw_string(font, s_rect.position + Vector2(4, -6), "STATUS",
        HORIZONTAL_ALIGNMENT_LEFT, 80, 11, DBG_STATUS)

    # ── HP gauge center ───────────────────────────────────────
    var hp_c := Vector2(W * float(layout.hp_center.x), H * float(layout.hp_center.y))
    var hp_r := W * float(layout.gauge_r)
    canvas.draw_arc(hp_c, hp_r + 6.0, 0.0, TAU, 32, DBG_HP, 1.5)
    canvas.draw_string(font, hp_c + Vector2(-20, -hp_r - 14), "HP",
        HORIZONTAL_ALIGNMENT_CENTER, 40, 10, DBG_HP)

    # ── Energy gauge center ───────────────────────────────────
    var eng_c := Vector2(W * float(layout.eng_center.x), H * float(layout.eng_center.y))
    var eng_r := W * float(layout.gauge_r)
    canvas.draw_arc(eng_c, eng_r + 6.0, 0.0, TAU, 32, DBG_ENG, 1.5)
    canvas.draw_string(font, eng_c + Vector2(-20, -eng_r - 14), "ENG",
        HORIZONTAL_ALIGNMENT_CENTER, 40, 10, DBG_ENG)

    # ── Info text (top-left) ──────────────────────────────────
    var info := "DEBUG  ship=%s" % layout.name
    canvas.draw_string(font, Vector2(10, 20), info,
        HORIZONTAL_ALIGNMENT_LEFT, 500, 12, Color(1, 1, 0, 0.8))
