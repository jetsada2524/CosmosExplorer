# คู่มือติดตั้งตู้เกม (Windows Kiosk) — เกมขับยานอวกาศหลบอุกกาบาต

## สิ่งที่ส่งมอบ
| ไฟล์/โฟลเดอร์ | รายละเอียด |
|---|---|
| `CosmosExplorer.exe` + `CosmosExplorer.pck` | ตัวเกม (ต้องอยู่โฟลเดอร์เดียวกัน) ทำงาน offline 100% |
| `start_game.bat` | เปิดเกม และเปิดใหม่อัตโนมัติถ้าเกมหลุด |
| `setup_kiosk.ps1` | ตั้งค่าเครื่องเป็นตู้เกม (ข้อ 3) |
| `remove_kiosk.ps1` | ยกเลิกการตั้งค่าตู้เกม |
| `banned_words.json` | รายการคำต้องห้ามสำหรับชื่อผู้เล่น (แก้ได้หน้างาน) |
| `docs/STAFF_MANUAL.md` | คู่มือเจ้าหน้าที่ |
| ซอร์สโค้ด (Godot 4.7 project) | เปิดด้วย Godot 4.7 เพื่อแก้ไข/สร้างไฟล์เกมใหม่ |

## สเปกเครื่องที่แนะนำ
- Windows 10/11 64-bit, จอสัมผัส 1920×1080
- การ์ดจอรองรับ Vulkan หรือ DirectX 12 (การ์ดจอออนบอร์ด Intel/AMD รุ่นใหม่ใช้ได้), RAM 8 GB ขึ้นไป
- ไม่ต้องเชื่อมต่ออินเทอร์เน็ต

## 1. คัดลอกเกม
คัดลอกทุกไฟล์ในชุดส่งมอบไปที่ `C:\CosmosExplorer\` (หรือโฟลเดอร์ใดก็ได้ที่ไม่ใช่ Desktop)

## 2. ทดสอบ
ดับเบิลคลิก `start_game.bat` → เกมต้องเปิดเต็มจอ ทดลองเล่น 1 รอบ แล้วปิดด้วย
หน้า Admin → **⏻ ปิดโปรแกรม** (ดูคู่มือเจ้าหน้าที่ ข้อ 2)
- ถ้า Windows SmartScreen เตือน ให้กด **More info → Run anyway**
- ทดสอบแบบถอดสาย LAN/ปิด Wi-Fi เพื่อยืนยันว่าทำงาน offline ได้

## 3. ตั้งค่าเครื่องเป็นตู้เกม
คลิกขวา `setup_kiosk.ps1` → **Run with PowerShell** (ต้องเป็นบัญชี Administrator)
หรือเปิด PowerShell (Admin) แล้วรัน:
```
powershell -ExecutionPolicy Bypass -File C:\CosmosExplorer\setup_kiosk.ps1
```
สคริปต์จะ:
1. ให้เกมเปิดเองทุกครั้งที่ล็อกอิน Windows
2. ปิดการพักหน้าจอ/สลีป เมื่อเสียบไฟ
3. ปิดการปัดขอบจอ (edge swipe) บนจอสัมผัส
4. ปิดการแจ้งเตือนของ Windows ที่อาจเด้งทับเกม
5. ไม่ให้ Windows Update รีสตาร์ทเครื่องเองขณะเปิดใช้งาน

## 4. ล็อกอิน Windows อัตโนมัติ (แนะนำ)
เพื่อให้เปิดเครื่องแล้วเข้าเกมทันทีโดยไม่ต้องใส่รหัส:
1. สร้างบัญชีผู้ใช้ภายในเครื่องแยกสำหรับตู้เกม (Standard user) เช่น `kiosk`
2. กด Win+R พิมพ์ `netplwiz` → เลือกบัญชี `kiosk` → เอาเครื่องหมายออกจาก
   "Users must enter a user name and password" → ใส่รหัสผ่านยืนยัน
   (Windows 11: ถ้าไม่เห็นตัวเลือกนี้ ให้ปิด Settings → Accounts → Sign-in options →
   "For improved security, only allow Windows Hello sign-in" ก่อน)

## 5. ล็อกเครื่องให้แน่นขึ้น (ทางเลือก)
ตัวเกมเปิดเต็มจอ ไม่มีปุ่ม Back/การซูม/เมนูคลิกขวาแบบเบราว์เซอร์ และกด Alt+F4 ปิดไม่ได้อยู่แล้ว
แต่ปุ่มของระบบ (ปุ่ม Windows, Ctrl+Alt+Del) ตัวเกมกันเองไม่ได้ ถ้าต้องการล็อกเพิ่ม:
- **Windows 10/11 Enterprise/Education:** ใช้ *Shell Launcher* ตั้ง `C:\CosmosExplorer\start_game.bat`
  เป็น shell ของบัญชี `kiosk` (แทน Explorer) — ไม่มี Taskbar/Start Menu ให้กดออก
- **Windows Pro:** ใช้ Group Policy (`gpedit.msc`) ของบัญชี kiosk:
  User Configuration → Administrative Templates → Windows Components → File Explorer →
  "Turn off Windows Key hotkeys" = Enabled
- ตู้ที่ใช้จอสัมผัสอย่างเดียว (ไม่มีคีย์บอร์ด) โดยทั่วไปทำแค่ข้อ 3–4 ก็เพียงพอ

## 6. ทดสอบเปิดต่อเนื่อง (ก่อนส่งมอบ / หลังติดตั้ง)
เกมมีโหมดเล่นอัตโนมัติสำหรับตรวจหน่วยความจำรั่วและเฟรมเรตตก:
```
CosmosExplorer.exe -- --soak --soak-interval=600
```
- เกมจะเล่นเองวนรอบไปเรื่อย ๆ (สลับยาน 3 ลำ ตอบคำถามเอง) **ไม่บันทึกคะแนนลงตาราง**
- บันทึก FPS/หน่วยความจำทุก 600 วินาที ลงไฟล์ `%APPDATA%\Godot\app_userdata\Cosmos Explorer\soak_log.csv`
- เปิดทิ้งไว้ 12 ชั่วโมง แล้วตรวจว่าคอลัมน์ `static_mem_mb` และ `video_mem_mb` ไม่เพิ่มขึ้นเรื่อย ๆ และ `fps` ไม่ลดลง
- ตัวเลือกเพิ่ม: `--soak-planet=mars` (เลือกดาว, ค่าเริ่มต้น moon)

## 7. ตำแหน่งไฟล์ข้อมูล
`%APPDATA%\Godot\app_userdata\Cosmos Explorer\`
- `leaderboard.json` — ตารางคะแนน
- `backups\leaderboard_YYYY-MM-DD.json` — สำรองรายวัน (30 วัน)
- `game_settings.json` — ค่าที่ตั้งในหน้า Admin
- `quiz_progress.json` — ลำดับคำถามที่ใช้ไปแล้ว

`kiosk_log.txt` ในโฟลเดอร์เกม — บันทึกเวลาที่เกมหลุดแล้วถูกเปิดใหม่ (ใช้ตรวจสอบย้อนหลัง)

## 8. ยกเลิกโหมดตู้เกม
รัน `remove_kiosk.ps1` ด้วยสิทธิ์ Administrator แล้วรีสตาร์ทเครื่อง
