# Handoff — งานแก้ไขตามข้อเสนอลูกค้า (30/11/2026)

ไฟล์นี้สรุปงานที่ทำต่อจาก Claude chat ให้ Claude Code ทำต่อได้

## เอกสารที่เกี่ยวข้อง
- `docs/defect_and_requirement_mismatch.docx` — ข้อเสนอ/คำถามจากลูกค้า (เกมขับยานอวกาศหลบอุกกาบาต)
- `docs/defect_task_tracking.xlsx` — Task List 24 งาน (T-01..T-24) + Q&A 10 ข้อ + Summary
- `storyboard/ai_cockpit_gameplay.png`, `storyboard/ai_planet_select.png` — แบบที่ลูกค้าใช้เทียบ

## สถานะ
- ตรวจ feasibility แล้ว ทุกข้อแก้ได้ ยังไม่ได้แก้โค้ดใด ๆ สำหรับรายการนี้
- รอลูกค้าตัดสินใจ: T-06 (ภาพห้องนักบินใหม่ 3 ลำ — ต้องอนุมัติแบบ), T-12 (HP/Energy: แบบ A ตามเอกสาร = Energy เกจเดียว + Shields หรือ B = คง 2 เกจ แต่ Energy หมดแค่ Boost ไม่ได้)
- ข้อเสนอหลัก: ส่งมอบเป็น Windows .exe (preset "Windows Desktop" มีแล้ว) แก้ offline / leaderboard / kiosk / โหลดช้า / เสียงสะดุด

## จุดในโค้ดที่พบ (อ้างอิงตาม Task ID)
- T-01 โหลดช้า: web .pck 154 MB — `export_presets.cfg` ใช้ export_filter="all_resources" ทำให้ `storyboard/` ติดไปด้วย; รูป `assets/ui/ship_*_inside.png` 2752×1536
- T-02 เสียง: `variant/thread_support=false`; `scripts/sound_manager.gd` BGM ใช้ PLAYBACK_TYPE_STREAM บนเว็บ
- T-03/T-05 ตัวอักษร: `scripts/ui_theme.gd` FONT_SMALL/TINY = 22/20; `scripts/hud.gd` ใช้ 11–16 px
- T-08 กราฟิก: `assets/ui/space_nebula.png` มืด (ค่าเฉลี่ย ~6/255); `scripts/cockpit_3d.gd` `_make_meteor()` ทับ material ของ GLB ด้วย StandardMaterial3D สีเรียบ
- T-09 วงกลมบนอุกกาบาต: `scripts/cockpit_overlay.gd` `_draw_radar_rings()`
- T-10 ปุ่มลูกศรโค้ง: ฝังในรูป `ship_*_inside.png`
- T-12 HP/Energy: `scripts/game_manager.gd` `use_energy()` เรียก `_trigger_game_over()` เมื่อ energy = 0; `scripts/game_over.gd` แสดงเหตุผล
- T-13 ข้อความ Armstrong: `scripts/game_over.gd` ENCOURAGE_MESSAGES
- T-14 ยาน 3 ลำ: `scripts/gameplay.gd` SHIP_INSIDE_TEXTURES, `scripts/hud.gd` SHIP_ICONS (เลือกตาม avatar อยู่แล้ว — ต้องทดสอบซ้ำ); `scripts/ship_layout.gd` ตำแหน่ง gauge/ปุ่มต่อยาน
- T-17 idle: มีแค่ `scripts/attract.gd` IDLE_TIMEOUT = 180 วิ
- T-18 คีย์บอร์ดบนจอ: `scripts/vskbt.gd` (TH/EN/Shift) ใช้ใน `scripts/login.gd`
- T-19 leaderboard: `scripts/leaderboard_manager.gd` (user://leaderboard.json), ลบได้แค่ทั้งหมดใน `scripts/leaderboard.gd`
- T-22 Admin: `scripts/admin_settings.gd`, `scripts/game_settings.gd` (ล็อกอินชื่อ superadmin ใน `scripts/login.gd`)
- T-24 ชื่อเกม: `scenes/attract.tscn` ข้อความ "นักบินอวกาศตัวน้อย"

## งานก่อนหน้า (commit แล้ว)
- ระบบคำถาม: `data/quiz_questions.json` ดาวละ 10 ข้อ ความยากตามระดับดาว + general 10 ข้อ (ง่าย)
- `scripts/quiz_manager.gd`: สุ่มแบบสำรับที่บันทึกใน user://quiz_progress.json (คนถัดไปหยิบต่อ), รูปแบบดาว 3 : general 1, ไม่ซ้ำในด่าน, สลับตำแหน่งคำตอบ
- `scripts/cockpit_3d.gd`: กล่องคำถามออกตามรอบ = เวลาด่าน ÷ จำนวนคำถาม, QUIZ_MIN_INTERVAL = 10 วิ
- `.github/workflows/deploy-web.yml`: cache-bust index.pck ด้วย GITHUB_SHA

## ความคืบหน้า Claude Code (30/11/2026) — ยังไม่ commit
- T-01: `export_presets.cfg` ทุก preset ใส่ exclude_filter (storyboard/_source/_to_delete/docs/build/*.bak*), เพิ่ม `build/.gdignore`, รูป `ship_*_inside.png` จำกัด 1920px ตอน import → Web .pck 162 → 107 MB (ทดสอบ export จริง). ที่เหลือ: BGM ~17 MB, texture ซ้ำ s3tc+etc2
- T-03/T-05: `UITheme.FONT_SMALL/TINY` 28/24, ป้ายดาว/ไอเทม/gauge ใหญ่ขึ้น, หน้า how_to_play ย่อข้อความเหลือการ์ดละ 2 บรรทัด 30 px
- T-04/T-18: `login.gd` เปิดคีย์บอร์ดทันที, `vskbt.gd` ปุ่มลบกว้างขึ้น + ปุ่ม "ล้าง" (แทน @)
- T-08: **บั๊กจริง** `cockpit_3d.gd _setup_nebula_sky()` หา WorldEnvironment แค่ใน parent แต่ในฉากอยู่ใต้ World3D → เนบิวลาไม่เคยแสดง (ใช้ท้องฟ้า procedural); แก้แล้ว + สร้าง `space_nebula.png` ใหม่ (procedural ม่วง/ฟ้า, ต่อขอบซ้าย-ขวา) + อุกกาบาตใช้ texture เดิมจาก GLB + tint/rim (`_meteor_material`, cache ต่อโซน). ยังไม่ได้ทำหางดาวหาง
- T-09: `cockpit_overlay.gd` เลิกวาดวงกลมทุกก้อน → มุมกรอบล็อกเป้าแดงเฉพาะก้อนที่ขวางทาง (`_draw_lock_brackets`)
- T-13: เปลี่ยนข้อความ Armstrong เป็นเกร็ดความรู้ 2 ข้อ
- T-14: ทดสอบแล้ว ยาน 3 ลำแสดงคอนโซล/ไอคอนถูกต้องบน build ปัจจุบัน
- T-16: `leaderboard_manager.gd` สำรองรายวัน `user://backups/` (30 วัน), `remove_entry`, `export_json/import_json`; ปุ่ม Export/Import ในหน้า Admin
- T-17: autoload ใหม่ `scripts/idle_watcher.gd` (IdleWatcher) — ฟัง `root.window_input`, เตือน 10 วิ แล้วกลับ Attract
- T-19: `scripts/name_filter.gd` + `data/banned_words.json` (override ได้ด้วยไฟล์ข้าง .exe / user://), ปุ่ม ✕ ลบรายชื่อทีละคน (Admin)
- T-22: `game_settings.gd` เพิ่ม idle_timeout, bgm/sfx_volume, difficulty (ง่าย/ปกติ/ยาก = ±0.25 ใน `cockpit_3d._diff_frac`) + UI ในหน้า Admin
- T-24: ชื่อรองหน้าแรก, ชื่อหน้าต่าง/แท็บ (`GameManager._ready`, ไม่แตะ config/name เพราะ user:// อิงชื่อนี้), product_name ของ .exe
- ทดสอบ: รันเกมจริง (สำเนาใน scratchpad, user dir แยก) จับภาพทุกหน้า + idle reset, และ test logic headless (filter/backup/import/remove/difficulty) ผ่านทั้งหมด
- งานที่ยังไม่เริ่ม: T-02, T-06/T-07/T-10/T-11 (กราฟิก), T-12 (รอลูกค้า), T-15, T-20, T-21, T-23, คู่มือ Staff

## ความคืบหน้ารอบ 2 (06/12/2026) — ยังไม่ commit
- ชื่อเกมเปลี่ยนเป็น **"เกมขับยานอวกาศหลบอุกกาบาต"** (หน้าแรก, ชื่อหน้าต่าง/แท็บ, product name .exe)
- T-01: เพิ่ม exclude `assets/sprites/planets/surface_*` (ไม่ถูกใช้), texture อุกกาบาตจำกัด 512px → Web/Windows .pck 83 MB (จาก 162). **ค้าง:** re-encode BGM (~400 kbps → ~112 kbps ประหยัด ~12 MB) ต้องใช้ `oggenc` (`brew install vorbis-tools`) — ffmpeg ในเครื่องไม่มี libvorbis
- T-02: `project.godot` `audio/driver/output_latency.web=100`
- T-08: ดาวหางตกแต่งฉากหลัง (`cockpit_3d.gd _tick_bg_comets/_spawn_bg_comet`) หัวเรืองแสง + หาง CPUParticles3D ทุก 9–16 วิ
- T-09: ป้ายไอเทมลดเป็น 20 px (24 px ชนกันเมื่อไอเทมอยู่ใกล้)
- T-11: ลดความเข้มเส้นวงโคจร (`orbit_paths.gd`) — การ์ด Sci-Fi ยังรอแบบกราฟิก
- T-15/T-21/T-23: `GameManager` ปิด auto_accept_quit ใน build ที่ export (Alt+F4 ปิดไม่ได้) + ปุ่ม "⏻ ปิดโปรแกรม" ในหน้า Admin (exit code 0); โฟลเดอร์ `kiosk/` (`start_game.bat` เปิดใหม่เมื่อ exit code ≠ 0, `setup_kiosk.ps1`, `remove_kiosk.ps1`); `docs/INSTALL_KIOSK.md`; ชุดส่งมอบ `build/delivery_20261206/` (exe+pck+สคริปต์+คู่มือ+banned_words.json) — **ยังไม่ได้ทดสอบบนเครื่อง Windows จริง**
- T-20: autoload `scripts/soak_test.gd` ทำงานเมื่อรัน `-- --soak [--soak-interval=600] [--soak-planet=moon]` เล่นเองวนรอบ บันทึก user://soak_log.csv; ไม่บันทึก leaderboard (`LeaderboardManager.save_enabled`) และปิด IdleWatcher. ทดสอบ 5 นาที: 6 รอบ หน่วยความจำคงที่ ~106 MB / VRAM ~372 MB
- T-22: `docs/STAFF_MANUAL.md`; แก้บั๊กล็อกอิน superadmin ครั้งที่ 2 ไปหน้าเลือกดาว (เข้าหน้าตั้งค่าไม่ได้) → ไปหน้าวิธีเล่นทุกครั้ง
- สคริปต์ทดสอบใน scratchpad: `mkproj.sh <shot.gd>` สร้างสำเนาโปรเจกต์ (user dir แยก "CosmosShotTest") แล้วรันพร้อม autoload ถ่ายภาพ
- งานที่เหลือ: กราฟิก T-06/T-07/T-10 + การ์ด T-11 (รออนุมัติแบบ), T-12 (รอลูกค้าเลือก A/B), BGM (T-01), ทดสอบบน Windows/kiosk จริง + soak 12 ชม. (T-15/T-20/T-21), ทดสอบเว็บบนมือถือ (T-02)

## 06/12/2026 (เพิ่ม)
- ลูกค้าต้องการห้องนักบินคุมโทนเดียวกับ UI (กรอบผลเกม/หน้าคำถาม) → prompt สร้างภาพยาน 3 ลำ + ห้องนักบิน 3 ลำ + การ์ดดาว อยู่ที่ `docs/COCKPIT_ART_PROMPTS.md` (มีตำแหน่ง gauge/ปุ่มที่ต้องการ และเช็กลิสต์)
- `docs/defect_task_tracking.xlsx` อัปเดตสถานะครบ 24 งาน + แผ่นใหม่ "งานที่เหลือ" (12 รายการ พร้อมรอใคร/ผู้ทำ/man-day)

- ทดสอบด้วย Godot 4.7 headless บนสำเนาโปรเจกต์ (ไม่ใช่ในโฟลเดอร์จริง) เพื่อไม่ให้ .godot cache เปลี่ยน
