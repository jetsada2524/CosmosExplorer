# Prompt สร้างภาพยานอวกาศ + ห้องนักบิน (T-06 / T-07 / T-10 / T-11)

**แหล่งอ้างอิง**
- Storyboard: `storyboard/CosmosExplorer_Storyboard.docx` — Scene 03 หน้าจอเล่นหลัก (ภาพ `storyboard/ai_cockpit_gameplay.png`)
- ข้อเสนอกรรมการ: `docs/defect_and_requirement_mismatch.docx` — หมวด 1 (ข้อ 1.1–1.5) และข้อ 4.1
- โทน UI ในเกม: `quiz_frame.png`, `result_frame.png`, `mission_fail_frame.png`, `result_table_frame.png`

**แนวสี (ตกลงแล้ว):** สีหลักของยานและห้องนักบิน **ทุกลำเป็นโทนมืด** (กราไฟต์อมกรมท่า)
แต่ละลำต่างกันที่ **สีตกแต่ง** เท่านั้น — ยาน 1 **ฟ้า**, ยาน 2 **ม่วง**, ยาน 3 **ส้ม**

> prompt เขียนเป็นภาษาอังกฤษ เพราะเครื่องมือสร้างภาพ (Midjourney / DALL·E / Gemini / Firefly) เข้าใจได้แม่นกว่า
> ทุก prompt = **[Style anchor] + [prompt เฉพาะชิ้น] + [Accent ของลำนั้น]** — style anchor ไม่ระบุสีตกแต่ง
> เพื่อไม่ให้ทุกลำออกมาสีเดียวกัน สีตกแต่งใส่ใน prompt ของแต่ละลำเท่านั้น
> แนบภาพอ้างอิง 2 แบบถ้าเครื่องมือรองรับ:
> - **องค์ประกอบ/มุมมอง:** `storyboard/ai_cockpit_gameplay.png` (Midjourney `--cref`/image prompt, Gemini/ChatGPT แนบรูป)
> - **วัสดุ/เส้นนีออน:** `quiz_frame.png` + `result_frame.png` (Midjourney `--sref`)
> แล้วพิมพ์กำกับว่า "use the layout of the cockpit reference, the materials of the UI frame references, and the dark colors described"

---

## A. ตรวจเทียบกับ Storyboard + ข้อเสนอกรรมการ (หมวด 1)

| ข้อ | ความต้องการ | prompt เดิม | prompt ฉบับนี้ |
|---|---|---|---|
| 1.1 กรอบหน้าต่าง | กรอบหน้าต่างเต็มจอ มีเสาซ้าย-ขวา ขอบบนโค้งมน เหมือนนั่งในยานจริง | ✔ มีกรอบ แต่เสาบางชิดขอบจอ ไม่มีหน้าต่างข้าง | ✔ เสาเฉียงแบบ storyboard + หน้าต่างข้างนอกเสา + ขอบบนโค้งมีช่องนาฬิกากลางบน |
| 1.1 โทน | Sci-Fi ล้ำยุค สีมืดขอบนีออน เข้ากับ UI อื่น — **ไม่ใช่ของเล่นเด็กเล็ก/พาสเทล** | ✘ style anchor ใช้ "Pixar-like **toy** aesthetic", "cute", "toy proportions" ขัดกับคำติโดยตรง | ✔ ตัดคำว่า toy/cute ออก ใช้ "polished stylized sci-fi" + negative prompt กัน toy/pastel |
| 1.1 โลโก้ | เอา STAR KIDS / สีพาสเทลขาว-ฟ้า-ชมพูออก | ✔ | ✔ |
| 1.2 สัดส่วนจอ | คอนโซลเดิมเกือบ 50% → ลดลง ให้เห็นอวกาศกว้าง | ✔ ≤ 28% | ✔ ≤ 30% (เผื่อแถบปุ่ม LEFT/BOOST/RIGHT ตาม storyboard) — storyboard เองสูง ~40% จึงต่ำกว่าทั้งของเดิมและ storyboard |
| 1.3 กราฟิก 3D | เนบิวลา, อุกกาบาต/ดาวหางมีพื้นผิว แสง เอฟเฟกต์ไฟ | — (ไม่อยู่ในภาพห้องนักบิน) | ทำในเกมแล้ว (T-08 + อุปสรรค 5 ชนิด) — ภาพห้องนักบินต้อง **ไม่ใส่อวกาศ** (ใช้สีสำหรับตัด) |
| 1.4 วงกลมบนอุกกาบาต | ปิด หรือทำเป็น UI Sci-Fi ที่ดูมืออาชีพ | — | ทำในเกมแล้ว (กรอบล็อกเป้า T-09) — ภาพต้องไม่มีวงกลม/เรดาร์ซ้อนกลางจอ |
| 1.5 ปุ่มเลี้ยว | ลูกศรชี้ซ้าย-ขวา **หรือข้อความ LEFT / RIGHT ชัดเจนตามเอกสาร** | △ ลูกศรตรงในปุ่มกลมที่มุมจอ — ไม่ตรงผัง storyboard | ✔ แถบปุ่มล่างแบบ storyboard: **LEFT \| BOOST \| RIGHT** มีลูกศรตรง ส่วนตัวอักษร LEFT/RIGHT/BOOST เกมวาดทับให้คมชัด |
| 4.1 ยาน 3 ลำ | สีคอนโซลเปลี่ยนตามยานที่เลือก | ✔ | ✔ ผังเดียวกัน ต่างสีตกแต่ง ฟ้า/ม่วง/ส้ม |

**จุดที่ตั้งใจให้ต่างจาก storyboard (อธิบายลูกค้าได้)**
- **สี:** storyboard เป็นโทนม่วงอ่อน-พีชเรืองแสง แต่กรรมการขอให้เข้ากับ UI อื่นที่เป็น "Sci-Fi สีมืดขอบนีออน" และทีมเลือกโทนมืด + สีตกแต่งตามยาน
- **เกจ:** storyboard มีแถบ ENERGY + SHIELDS มุมซ้ายล่าง แต่ลูกค้าเลือกระบบแบบ B (T-12) จึงเป็นจอ **HP** + จอ **BOOST** บนคอนโซล + ช่องสถานะโล่
- **ตัวอักษร/ตัวเลข** (นาฬิกา, SCORE, LEFT/RIGHT/BOOST, HP%) ไม่วาดลงภาพ — เกมวาดทับเอง เพราะ AI สร้างตัวอักษรเพี้ยน และต้องเปลี่ยนค่าระหว่างเล่น

---

## 0. ชุดสี

### สีหลัก (ใช้ร่วมกันทุกลำ)
| ส่วน | สี | ใช้กับ |
|---|---|---|
| ตัวถัง/แผงหลัก | กราไฟต์อมกรมท่า `#1A1E2E`–`#262B40` | ตัวยาน, แผงคอนโซล, เสา/ขอบหน้าต่าง |
| แผงรอง | เทาเหล็กเข้ม `#353B52` | ขอบยกนูน, ฝาครอบ, น็อต |
| พื้นจอ | เกือบดำอมน้ำเงิน `#0B0E1C` | จอ HP/BOOST/โล่ (เข้มกว่าแผง ให้ตัวเลขในเกมอ่านชัด) |
| ไฮไลต์ขอบ | ขาวอมฟ้าจาง | rim light บาง ๆ ตามขอบ — กันไม่ให้ห้องนักบินมืดกลืนกับอวกาศ |

### สีตกแต่งประจำลำ (เส้นนีออน, ขอบจอ, ขอบปุ่ม, ไฟ LED, เปลวไอพ่น)
| ยาน | สีตกแต่ง | Hex | สีพื้นสำหรับตัด (chroma key) |
|---|---|---|---|
| ยาน 1 Explorer | ฟ้า | `#3FD4FF` | **ชมพูม่วงล้วน `#FF00FF`** |
| ยาน 2 Wing | ม่วง | `#9B5CFF` | **เขียวล้วน `#00FF00`** |
| ยาน 3 Comet Pod | ส้ม | `#FF8A2A` | **เขียวล้วน `#00FF00`** |

> **ทำไมสีพื้นสำหรับตัดไม่เหมือนกัน:** ถ้ายานฟ้าใช้พื้นเขียว แสงเรืองสีฟ้า-เขียวที่ขอบจะถูกตัดหายไปด้วยตอนลบพื้น
> จึงให้ยานฟ้าใช้พื้นชมพูม่วง ส่วนยานม่วง/ส้มใช้พื้นเขียวได้ตามปกติ

### สิ่งที่คงไว้จาก UI ปัจจุบัน (ทำให้ "คุมโทน")
มุมโค้งมน ขอบมนนุ่ม (soft bevel), เส้นนีออนบางวิ่งตามขอบด้านใน, ไฟ LED จุดเล็ก, ช่องระบายอากาศ, น็อตกลม,
แท็บยกนูนกลางขอบบน — งานภาพแบบเกม Sci-Fi สไตไลซ์ที่ประณีต (ไม่ใช่ของเล่น/พาสเทล) สะอาด อ่านง่าย

---

## 1. Style anchor (ใส่หน้าทุก prompt)
```
Polished stylized 3D sci-fi game art for a space exhibition game, sleek futuristic spacecraft design,
rounded panels with soft-beveled edges and precise panel lines, dark graphite-navy main body
(#1A1E2E to #262B40) with darker steel trim (#353B52), near-black blue screen surfaces (#0B0E1C),
thin glowing neon accent lines running along the inner edges, small LED indicator lights,
vents and recessed screws, subtle cool-white rim light outlining every edge so the dark shapes
stay readable against a dark space background, satin metal and matte composite materials,
cinematic lighting, clean readable shapes, high detail, same shape language as a set of rounded
neon sci-fi game UI frames, no text, no letters, no logos, no watermark
```

## 2. Negative prompt (ใช้กับเครื่องมือที่รองรับ เช่น SD / Firefly / Leonardo)
```
text, letters, numbers, logo, brand name, STAR KIDS, MINI-SF, watermark, signature,
toy, toy-like, plastic toy, kids playset, cartoonish proportions, pastel colors, candy colors,
white hull, cream colors, bright light-colored body, rainbow colors, mixed accent colors,
realistic photo, gritty, rust, dirt, horror, cluttered, low resolution, blurry, deformed,
curved undo/redo arrows, radar circles on the window, people, hands, extra buttons on screens
```
> Midjourney ใช้ `--no text, logo, letters, watermark, toy, pastel, white hull, curved arrows`

---

## 3. ยานอวกาศภายนอก 3 ลำ (ไอคอนหน้าเลือกยาน / แถบระยะทาง / Leaderboard)
ไฟล์ปลายทาง: `assets/ui/ship_one_explorer_icon.png`, `ship_two_wing_icon.png`, `ship_three_comet_icon.png`
— PNG พื้นโปร่งใส ยานหันขวา มุมมองเฉียง 3/4 ขนาดอย่างน้อย 1024 px (ย่อในเกมเหลือ ~300 px)
คงรูปทรงเดิมของแต่ละลำ (เด็กจำยานได้ — ทรงกลมมน / ทรงเครื่องบิน / ทรงไข่) แต่ตัวถังเป็นโทนมืด สีตกแต่งตามลำ
ดูเป็นยาน Sci-Fi ที่น่ารักเป็นมิตร แต่ไม่ใช่ของเล่น และเอาตัวหนังสือออกทั้งหมด
ถ้าเครื่องมือทำพื้นโปร่งใสไม่ได้ ให้ใช้สีพื้นสำหรับตัดตามตารางข้อ 0 แล้วลบพื้นทีหลัง

### 3.1 ยาน 1 — Explorer (ตกแต่งฟ้า)
```
[Style anchor], a single friendly rounded explorer spaceship, side 3/4 view facing right, isolated
on a plain flat solid #FF00FF magenta background, compact bubble-shaped dark graphite-navy hull,
large clear glass dome cockpit on top with a small astronaut cat pilot, short swept-back fins,
twin rear thrusters with sky-blue flames,
accent color sky blue (#3FD4FF) only: glowing sky-blue neon trim lines along the hull and fins,
sky-blue LED lights, one antenna with a glowing sky-blue tip,
centered, full body, studio lighting, game asset icon
```
`--ar 4:3 --v 6` (Midjourney)

### 3.2 ยาน 2 — Wing (ตกแต่งม่วง)
```
[Style anchor], a single sleek jet-fighter style spaceship, side 3/4 view facing right, isolated
on a plain flat solid #00FF00 green background, dark graphite-navy hull, long swept wings,
glass canopy with a small kid astronaut pilot,
accent color violet purple (#9B5CFF) only: glowing purple neon edges on the wings, purple trim
lines along the hull, purple engine exhaust glow, small purple LED lights on the wingtips,
no markings, centered, full body, game asset icon
```

### 3.3 ยาน 3 — Comet Pod (ตกแต่งส้ม)
```
[Style anchor], a single round egg-shaped space pod, 3/4 view facing right, isolated on a
plain flat solid #00FF00 green background, dark graphite-navy hull, several round portholes and
one big front porthole, four short sturdy landing legs, two antennas,
accent color warm orange (#FF8A2A) only: glowing orange neon stripes around the hull, warm
orange-lit porthole glass, orange glowing antenna tips, small orange LED lights,
centered, full body, game asset icon
```

---

## 4. ห้องนักบิน 3 ลำ (ภาพหลักหน้าเล่นเกม) — สำคัญที่สุด
ไฟล์ปลายทาง: `assets/ui/ship_one_explorer_inside.png`, `ship_two_wing_inside.png`, `ship_three_comet_inside.png`
องค์ประกอบยึดตาม storyboard Scene 03 (`ai_cockpit_gameplay.png`) — สีและวัสดุยึดตามข้อ 0–1

### ข้อกำหนดทางเทคนิค (ต้องตรงทุกภาพ)
- ขนาด **1920×1080 (16:9)** ขึ้นไป มุมมองบุคคลที่หนึ่ง นั่งหน้าคอนโซล มองตรงไปข้างหน้า สมมาตรซ้าย-ขวา
- **ช่องกระจกทุกบานต้องโปร่งใส** (หน้าต่างหลัก + หน้าต่างข้าง — เกมวาดอวกาศ 3D ด้านหลัง)
  ถ้าเครื่องมือทำพื้นโปร่งใสไม่ได้ ให้เติมด้วย **สีพื้นสำหรับตัดของลำนั้น** (ตารางข้อ 0) แล้วตัดเป็นโปร่งใส (Photoshop: Select > Color Range)
- **กรอบหน้าต่างแบบ storyboard (ข้อ 1.1):**
  - ขอบบนโค้งมน หนาไม่เกิน ~9% ของความสูง มี **ช่องยื่นลงตรงกลางบน** (x 40–60%, ลึกถึง y ~12%) สำหรับนาฬิกาจับเวลาที่เกมวาดทับ
  - **เสาเฉียง 2 ข้าง** ขอบในอยู่ราว x 12% (บน) → 17% (ล่าง) และ x 88% → 83% ฝั่งขวา, กว้างเสาละ ~5%
  - ด้านนอกเสามี **หน้าต่างข้าง** (กระจกโค้ง) ถึงขอบจอ — ให้ความรู้สึกห้องนักบินโอบรอบตัว
  - แถบบนสุด (y 0–7%) มีแถบระยะทาง/คะแนนของเกมทับ — บริเวณนั้นต้องเรียบ ไม่มีรายละเอียดสำคัญ
- **คอนโซลล่างสูงไม่เกิน ~30% ของความสูงจอ** (ขอบบนคอนโซล/ขอบล่างหน้าต่างหลักที่ประมาณ y = 70%) — ข้อ 1.2
- **ขอบกรอบหน้าต่างด้านในมีเส้นนีออนสีตกแต่ง** — อวกาศในเกมเป็นสีมืด ถ้ากรอบมืดล้วนจะกลืนกัน
- **ไม่มีตัวหนังสือ/ตัวเลข/โลโก้บนภาพ** — นาฬิกา, คะแนน, HP%, BOOST%, คำว่า LEFT / BOOST / RIGHT เกมวาดทับเอง
- ปุ่มตกแต่งบนคอนโซล (ไฟกลม, สวิตช์) ใส่ได้ แต่ใช้ **สีตกแต่งของลำนั้นสีเดียว** (storyboard ใช้หลายสี — ไม่ต้องตาม)
- จอ/ปุ่มต้องอยู่ตำแหน่งตามตาราง (เกมวาดตัวเลขและรับการแตะตรงตำแหน่งเหล่านี้):

| องค์ประกอบ | ตำแหน่งกึ่งกลาง (x, y เป็น % ของจอ) | ขนาดโดยประมาณ | หน้าตา |
|---|---|---|---|
| ช่องนาฬิกา (ขอบบน) | (50%, 6%) | กว้าง ~20% | ช่องยื่นลงจากขอบบน พื้นจอมืดว่าง |
| จอ HP | (36%, 79%) | วงกลม/สี่เหลี่ยมมน ⌀ ~9% ของความกว้าง | จอมืดว่าง ขอบนีออนสีตกแต่ง |
| ช่องสถานะโล่ | (50%, 78%) | กว้าง ~14% สูง ~7% | แผงจอมืดว่าง (ตำแหน่งเดียวกับจอเรดาร์กลางใน storyboard) |
| จอ BOOST (พลังบูสต์) | (64%, 79%) | เท่าจอ HP | จอมืดว่าง ขอบนีออนสีตกแต่ง |
| แผ่นปุ่ม LEFT | (33%, 93%) | กว้าง ~16% สูง ~11% | แผ่นปุ่มกดทรงคางหมูแบบ storyboard มี **ลูกศรตรงชี้ซ้าย ◀** เรืองแสง |
| แผ่นปุ่ม BOOST | (50%, 92%) | กว้าง ~14% สูง ~13% (ยกสูงกว่า) | แผ่นปุ่มกลาง มีไอคอนจรวดเรียบ ๆ เรืองแสง |
| แผ่นปุ่ม RIGHT | (67%, 93%) | กว้าง ~16% สูง ~11% | แผ่นปุ่มทรงคางหมู มี **ลูกศรตรงชี้ขวา ▶** เรืองแสง |

> ผัง LEFT | BOOST | RIGHT ตรงกับ storyboard (แบ่ง 3 โซน: ซ้าย = เลี้ยวซ้าย, กลาง = Boost, ขวา = เลี้ยวขวา)
> และตรงกับข้อ 1.5 ที่ขอ "ข้อความ LEFT / RIGHT ชัดเจนตามในเอกสาร" — เกมจะวาดคำว่า LEFT / BOOST / RIGHT บนแผ่นปุ่ม
> ถ้าภาพที่ได้คลาดเคลื่อนเล็กน้อย โปรแกรมเมอร์ปรับค่าใน `scripts/ship_layout.gd` ให้ตรงได้ (ใช้ % ของจอเหมือนกัน)

### 4.0 ส่วนกลางของ prompt ห้องนักบิน (ใส่ต่อจาก Style anchor ทุกลำ)
แทน `<KEY>` ด้วยสีพื้นสำหรับตัดของลำนั้น (ยาน 1 = `#FF00FF magenta`, ยาน 2–3 = `#00FF00 green`)
```
first-person view from the pilot seat inside a futuristic sci-fi spaceship cockpit, symmetrical,
looking straight forward through a huge panoramic main windshield with a rounded curved top
frame, a small screen housing hanging down from the center of the top frame, two angled window
pillars on the left and right, and curved side windows beyond the pillars reaching the screen
edges, ALL window glass areas are filled with flat solid pure <KEY> (chroma key, no stars,
no planets, no reflections, no HUD), a thin glowing accent-color neon line along the inner edge
of every window frame,
a compact dark dashboard console along the bottom occupying only the bottom 30 percent of the
image: on its upper row two round empty near-black display screens with glowing accent-color rims
at left-center and right-center and a small empty near-black status screen between them,
a few small glowing accent-color indicator lights on the sides,
along the very bottom a control strip of three wide touch pads like a game controller:
a trapezoid pad on the left with a simple straight arrow pointing left, a slightly raised pad in
the center with a simple rocket icon, a trapezoid pad on the right with a simple straight arrow
pointing right,
screens and pads have no text, no numbers, no logos, 16:9, 1920x1080
```

### 4.1 ห้องนักบินยาน 1 — Explorer (ตกแต่งฟ้า)
```
[Style anchor], [4.0 with <KEY> = #FF00FF magenta], dark graphite-navy panels,
accent color sky blue (#3FD4FF) only: sky-blue neon window-frame lines, sky-blue glowing rims
around the screens and pads, sky-blue arrows and rocket icon, small sky-blue indicator lights,
smooth rounded explorer-ship styling
```

### 4.2 ห้องนักบินยาน 2 — Wing (ตกแต่งม่วง)
```
[Style anchor], [4.0 with <KEY> = #00FF00 green], dark graphite-navy panels,
accent color violet purple (#9B5CFF) only: purple neon window-frame lines, purple glowing rims
around the screens and pads, purple arrows and rocket icon, small purple indicator lights,
sleek angular jet-fighter styling with sharper pillar shapes
```

### 4.3 ห้องนักบินยาน 3 — Comet Pod (ตกแต่งส้ม)
```
[Style anchor], [4.0 with <KEY> = #00FF00 green], dark graphite-navy panels,
accent color warm orange (#FF8A2A) only: orange neon window-frame lines, orange glowing rims
around the screens and pads, orange arrows and rocket icon, small orange indicator lights,
round porthole-shaped side windows, sturdy heavy-duty pod styling
```

---

## 5. กรอบการ์ดดาว หน้าเลือกดาว (T-11)
ไฟล์ปลายทาง: `assets/ui/planet_card_frame.png` (ใช้ภาพเดียว ย่อ/ยืดแบบ 9-slice ได้ทุกดาว)
การ์ดใช้ร่วมกันทุกดาว ไม่ผูกกับยานลำใด จึงใช้สีม่วงของ UI เดิม (`quiz_frame.png`) เป็นสีตกแต่ง
```
[Style anchor], a single empty sci-fi info card frame for a game menu, front view, portrait
rectangle 3:4, thick rounded dark graphite-navy frame with a glowing violet (#9B5CFF) neon inner
rim, near-black translucent inner panel, small raised tab at the top center for a title, tiny LED
dots in the corners, the inside is completely empty, isolated on a plain flat solid #00FF00 green
background, no text, no icons, flat orthographic view, game UI asset
```
> ขอให้มุมและขอบเป็นแบบซ้ำได้ (ไม่มีลวดลายกลางด้าน) เพื่อยืดเป็น 9-slice ได้

---

## 6. ขั้นตอนทำงาน + เช็กลิสต์ก่อนส่งลูกค้า
1. สร้างภาพทีละลำ (ห้องนักบิน 2–4 ตัวเลือกต่อลำ) ใช้ style anchor + negative prompt เดียวกัน
2. ตัดพื้น/ช่องกระจกสีสำหรับตัดเป็นโปร่งใส, ลบตัวหนังสือที่หลุดมา (AI มักใส่ตัวหนังสือมั่ว)
3. ทำ mockup: วางภาพทับภาพหน้าจอเกม (มีอวกาศ/อุกกาบาต + นาฬิกา + ตัวเลข HP/BOOST + คำ LEFT/BOOST/RIGHT)
   วางคู่กับ `ai_cockpit_gameplay.png` ส่งลูกค้าอนุมัติ
4. ลูกค้าอนุมัติ → โปรแกรมเมอร์นำเข้า แทนไฟล์เดิมชื่อเดิม แล้วปรับ `scripts/ship_layout.gd`
   (hp_center, eng_center, gauge_r, status, boost, dash_top) — **ปุ่มเลี้ยวเปลี่ยนจากวงกลม (steer_l/steer_r + steer_radius)
   เป็นแผ่นสี่เหลี่ยม** ต้องแก้โค้ดรับการแตะ/วาดข้อความ LEFT-RIGHT เล็กน้อย (~0.5 วัน) แล้วทดสอบการแตะบนจอสัมผัส

**เช็กลิสต์ภาพ**
- [ ] ดูเป็นห้องนักบิน Sci-Fi ที่ประณีต **ไม่ดูเป็นของเล่นเด็กเล็ก/พาสเทล** (ข้อ 1.1)
- [ ] มีกรอบหน้าต่างครบ: ขอบบนโค้ง + ช่องนาฬิกากลางบน + เสาเฉียง 2 ข้าง + หน้าต่างข้าง (ข้อ 1.1, storyboard)
- [ ] คอนโซล ≤ 30% ของความสูง เห็นอวกาศกว้างกว่าของเดิมชัดเจน (ข้อ 1.2)
- [ ] แถบปุ่มล่าง LEFT | BOOST | RIGHT เป็นลูกศรตรง ไม่ใช่ลูกศรโค้งแบบ Undo/Redo (ข้อ 1.5, storyboard)
- [ ] ไม่มีวงกลม/เรดาร์ซ้อนบนช่องหน้าต่าง (ข้อ 1.4)
- [ ] ตัวยาน/แผงหลักเป็นโทนมืด (กราไฟต์อมกรมท่า) ทั้ง 3 ลำ — ไม่มีตัวถังสีขาว/ครีม
- [ ] แต่ละลำมีสีตกแต่งสีเดียว: ยาน 1 ฟ้า / ยาน 2 ม่วง / ยาน 3 ส้ม (ข้อ 4.1)
- [ ] รูปทรง/วัสดุ/เส้นนีออนเข้าชุดกับ `quiz_frame.png` และ `result_frame.png` เมื่อวางเทียบกัน
- [ ] วางบนฉากอวกาศในเกมแล้วยังเห็นขอบกรอบ/คอนโซลชัด (มี rim light + เส้นนีออน ไม่กลืนกับพื้นหลัง)
- [ ] หลังตัดพื้นแล้วเส้นนีออนขอบไม่แหว่ง (โดยเฉพาะยานฟ้า)
- [ ] ไม่มีตัวหนังสือ ตัวเลข โลโก้ (รวมถึง STAR KIDS / MINI-SF 101 / EXPLORE-A-POD)
- [ ] จอ HP/BOOST/โล่ ช่องนาฬิกา และแผ่นปุ่มว่าง อยู่ตำแหน่งตามตารางข้อ 4
- [ ] ความละเอียด ≥ 1920×1080 ไม่เบลอเมื่อแสดงเต็มจอ
