class_name AsteroidFactory
extends RefCounted
# ==============================================================
#  asteroid_factory.gd — สร้างอุกกาบาตแบบ procedural ให้ดูสมจริง (ข้อเสนอกรรมการ 1.3)
#  • รูปทรง: ทรงกลมบิดด้วย noise หลายชั้น + หลุมอุกกาบาต (ขอบนูน ก้นลึก) + บีบให้ไม่กลม
#  • พื้นผิว: shader หินแบบ triplanar (ไม่ต้องมี UV) — ลายหินหลายระดับ + normal map + หลุมเข้มกว่า
#    + แสงขอบ (rim) ให้แยกจากอวกาศมืด; ย้อมสีตามโซน และทำ "หินร้อนลุกไฟ" ได้ด้วย emission
#  เดิมใช้ meteorites.glb ซึ่ง texture เป็นสีน้ำตาลเรียบ → ดูเป็นก้อนดินน้ำมัน
#  สร้าง mesh ครั้งเดียวต่อเกม (static cache) แล้วสุ่มใช้ซ้ำ
# ==============================================================

const VARIANTS := 10
const ROCK_SHADER := """
shader_type spatial;
render_mode cull_back;
uniform sampler2D rock_noise : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 base_col : source_color = vec3(0.47, 0.45, 0.41);
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 emit_col : source_color = vec3(1.0, 0.35, 0.05);
uniform float emit_strength = 0.0;
uniform float metal = 0.05;
uniform float rough = 0.92;
varying vec3 lp;
varying vec3 ln;
vec4 tri(sampler2D t, vec3 p, vec3 n) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= (w.x + w.y + w.z);
	return texture(t, p.yz) * w.x + texture(t, p.xz) * w.y + texture(t, p.xy) * w.z;
}
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	float big = tri(rock_noise, lp * 0.55, ln).r;
	float fine = tri(rock_noise, lp * 1.4, ln).r;
	float v = big * 0.65 + fine * 0.35;
	vec3 col = base_col * tint * (0.45 + 0.95 * v);
	col *= COLOR.rgb;                       // หลุม = เข้ม, ขอบหลุม = สว่าง (vertex color)
	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = metal;
	NORMAL_MAP = tri(rock_normal, lp * 0.7, ln).rgb;
	NORMAL_MAP_DEPTH = 0.8;
	RIM = 0.35;
	RIM_TINT = 0.6;
	// หินร้อน: เรืองแสงตามร่องหิน (ส่วนที่เข้ม) ไม่ใช่ทั้งก้อน
	EMISSION = emit_col * emit_strength * pow(smoothstep(0.5, 0.1, v), 1.5) * COLOR.r;
}
"""

static var _meshes: Array[ArrayMesh] = []
static var _shader: Shader = null
static var _noise_tex: NoiseTexture2D = null
static var _normal_tex: NoiseTexture2D = null
static var _mat_cache: Dictionary = {}


static func _ensure() -> void:
	if not _meshes.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261209
	for i in VARIANTS:
		_meshes.append(_build_mesh(rng))
	_shader = Shader.new()
	_shader.code = ROCK_SHADER
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_CELLULAR
	n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	n.frequency = 0.02
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = 4
	_noise_tex = NoiseTexture2D.new()
	_noise_tex.noise = n
	_noise_tex.seamless = true
	_noise_tex.width = 256
	_noise_tex.height = 256
	var nn := FastNoiseLite.new()
	nn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	nn.frequency = 0.025
	nn.fractal_octaves = 3
	_normal_tex = NoiseTexture2D.new()
	_normal_tex.noise = nn
	_normal_tex.seamless = true
	_normal_tex.as_normal_map = true
	_normal_tex.bump_strength = 3.0
	_normal_tex.width = 256
	_normal_tex.height = 256


# ── รูปทรงหิน 1 แบบ ───────────────────────────────────────────────
static func _build_mesh(rng: RandomNumberGenerator) -> ArrayMesh:
	var sph := SphereMesh.new()
	sph.radius = 1.0
	sph.height = 2.0
	sph.radial_segments = 40
	sph.rings = 20
	var arr := sph.get_mesh_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]

	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.9
	noise.fractal_octaves = 4
	noise.fractal_gain = 0.45

	# หลุมอุกกาบาต: ทิศทาง, รัศมี (มุม), ความลึก
	var craters: Array = []
	for c in rng.randi_range(4, 8):
		var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
		craters.append([d, rng.randf_range(0.18, 0.45), rng.randf_range(0.06, 0.14)])
	var squash := Vector3(rng.randf_range(0.85, 1.15), rng.randf_range(0.65, 0.9), rng.randf_range(0.75, 1.0))

	var shade := PackedColorArray()
	shade.resize(verts.size())
	for i in verts.size():
		var dir := verts[i].normalized()
		var r := 1.0 + 0.28 * noise.get_noise_3dv(dir * 1.2) + 0.06 * noise.get_noise_3dv(dir * 5.0)
		var s := 1.0
		for cr in craters:
			var ang := dir.angle_to(cr[0])
			var rad: float = cr[1]
			if ang < rad * 1.35:
				var t := ang / rad
				if t < 1.0:
					r -= float(cr[2]) * (1.0 - t * t)          # ก้นหลุม
					s = minf(s, 0.55 + 0.45 * t)                # ก้นหลุมเข้ม
				else:
					var rim := 1.0 - absf(t - 1.12) / 0.23      # ขอบหลุมนูน
					r += float(cr[2]) * 0.45 * maxf(rim, 0.0)
					s = maxf(s, 1.0 + 0.18 * maxf(rim, 0.0))
		verts[i] = dir * r * squash
		shade[i] = Color(s, s, s)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in idx.size():
		var vi := idx[k]
		st.set_color(shade[vi])
		st.add_vertex(verts[vi])
	st.index()           # รวม vertex ซ้ำที่ตะเข็บ → ผิวต่อเนื่อง ไม่มีรอยต่อ
	st.generate_normals()
	return st.commit()


# ── วัสดุ (cache ตามสี/การเรืองแสง) ───────────────────────────────
static func material(tint: Color = Color.WHITE, emit: float = 0.0, metal: float = 0.05,
		rough: float = 0.92, emit_col: Color = Color(1.0, 0.35, 0.05)) -> ShaderMaterial:
	_ensure()
	var key := "%s|%.2f|%.2f|%.2f|%s" % [tint.to_html(), emit, metal, rough, emit_col.to_html()]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("rock_noise", _noise_tex)
	m.set_shader_parameter("rock_normal", _normal_tex)
	m.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	m.set_shader_parameter("emit_strength", emit)
	m.set_shader_parameter("emit_col", Vector3(emit_col.r, emit_col.g, emit_col.b))
	m.set_shader_parameter("metal", metal)
	m.set_shader_parameter("rough", rough)
	_mat_cache[key] = m
	return m


# ── อุกกาบาต 1 ก้อน: Node3D ที่มี MeshInstance3D ลูก (หมุนสุ่ม, ขนาดตาม radius) ──
static func make(radius: float, mat: Material) -> Node3D:
	_ensure()
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = _meshes[randi() % _meshes.size()]
	mi.material_override = mat
	mi.scale = Vector3.ONE * radius
	mi.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
	root.add_child(mi)
	root.set_meta("spin", Vector3(randf_range(-0.6, 0.6), randf_range(-0.6, 0.6), randf_range(-0.3, 0.3)))
	return root
