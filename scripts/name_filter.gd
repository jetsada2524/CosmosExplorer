class_name NameFilter
extends RefCounted
# ==============================================================
#  name_filter.gd  —  กรองคำไม่เหมาะสมในชื่อผู้เล่น (Profanity Filter)
#  รายการคำโหลดจาก (ลำดับแรกที่พบ):
#    1) banned_words.json ข้างไฟล์ .exe  — เจ้าหน้าที่แก้ได้หน้างาน ไม่ต้อง build ใหม่
#    2) user://banned_words.json
#    3) res://data/banned_words.json    — ค่าเริ่มต้นที่แพ็กมากับเกม
# ==============================================================

const FILE_NAME := "banned_words.json"

static var _words: PackedStringArray = []
static var _loaded: bool = false

static func is_allowed(name_text: String) -> bool:
	_ensure_loaded()
	var n := _normalize(name_text)
	for w in _words:
		if w != "" and n.contains(w):
			return false
	return true

# ตัวเล็ก + ตัดช่องว่าง/สัญลักษณ์/ตัวเลขที่ใช้แทนตัวอักษร (เช่น "f.u-c k", "sh1t")
static func _normalize(t: String) -> String:
	var s := t.to_lower()
	s = s.replace("0", "o").replace("1", "i").replace("3", "e").replace("4", "a") \
		.replace("5", "s").replace("7", "t").replace("@", "a").replace("$", "s")
	var out := ""
	for ch in s:
		var c := ch.unicode_at(0)
		var is_latin := c >= 0x61 and c <= 0x7A
		var is_thai  := c >= 0x0E01 and c <= 0x0E5B
		if is_latin or is_thai:
			out += ch
	return out

static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	var paths: Array[String] = []
	if not OS.has_feature("web") and not OS.has_feature("editor"):
		paths.append(OS.get_executable_path().get_base_dir().path_join(FILE_NAME))
	paths.append("user://" + FILE_NAME)
	paths.append("res://data/" + FILE_NAME)
	for p in paths:
		if not FileAccess.file_exists(p):
			continue
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(p))
		if parsed is Dictionary and parsed.get("words") is Array:
			for w in parsed["words"]:
				var nw := _normalize(str(w))
				if nw != "":
					_words.append(nw)
			return
		push_warning("NameFilter: ไฟล์ %s รูปแบบไม่ถูกต้อง — ข้าม" % p)
