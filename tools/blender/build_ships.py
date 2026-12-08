# ==============================================================
#  build_ships.py — สร้างโมเดลยาน 3 ลำ (ตามไอคอนใน assets/ui/ship_*_icon.png) ด้วย Blender
#  ⚠ ตั้งแต่ 09/12/2026 เกมใช้โมเดลที่ทีมปั้นเองใน assets/models/ships/ (KittyCruiser/NightRaptor/EmberPod)
#    สคริปต์นี้เป็นต้นแบบเก่า — อย่าส่งออกไปที่ assets/models/ships จะทับโมเดลจริง
#  รัน:  Blender -b --python tools/blender/build_ships.py -- tools/blender/out [render]
#  ผลลัพธ์: ship1.glb (Explorer ฟ้า), ship2.glb (Wing ม่วง), ship3.glb (Comet Pod ส้ม)
#  แกน: Z ขึ้น, หัวยานไป +Y, ท้าย −Y (ตรงกับโมเดลเดิมที่ landing.gd ตั้งค่าไว้)
#  ชื่อชิ้นที่เกมอ้างถึง: "BoosterFlames" (ship1), "EngineFlames" (ship2)
# ==============================================================
import bpy, bmesh, math, sys, os
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT_DIR = argv[0] if argv else os.path.join(os.path.dirname(__file__), "out")
os.makedirs(OUT_DIR, exist_ok=True)
DO_RENDER = len(argv) > 1 and argv[1] == "render"

# สีทั้งหมดเป็นค่า linear (Blender/glTF) แปลงจาก hex sRGB ในเอกสาร COCKPIT_ART_PROMPTS.md
HULL   = (0.0194, 0.0242, 0.0513)   # #262B40 กราไฟต์อมกรมท่า
TRIM   = (0.0356, 0.0437, 0.0844)   # #353B52 เทาเหล็กเข้ม
ACCENT = {
    "ship1": (0.0497, 0.6584, 1.0),  # ฟ้า  #3FD4FF
    "ship2": (0.3278, 0.1070, 1.0),  # ม่วง #9B5CFF
    "ship3": (1.0, 0.2542, 0.0232),  # ส้ม  #FF8A2A
}


# ── helpers ────────────────────────────────────────────────────
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(name, color, metal=0.55, rough=0.35, emit=None, strength=4.0, alpha=1.0):
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1.0)
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rough
    if emit:
        b.inputs["Emission Color"].default_value = (*emit, 1.0)
        b.inputs["Emission Strength"].default_value = strength
    if alpha < 1.0:
        b.inputs["Alpha"].default_value = alpha
        if hasattr(m, "surface_render_method"):
            m.surface_render_method = "BLENDED"
        elif hasattr(m, "blend_method"):
            m.blend_method = "BLEND"
    return m


def finish(obj, material, name, smooth=True, parent=None, bevel=0.0):
    obj.name = name
    obj.data.name = name
    obj.data.materials.clear()
    obj.data.materials.append(material)
    if smooth and hasattr(obj.data, "polygons"):
        for p in obj.data.polygons:
            p.use_smooth = True
    if bevel > 0.0:
        mod = obj.modifiers.new("bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 3
    if parent:
        obj.parent = parent
    return obj


def sphere(loc, scale, m, name, seg=48, rings=24, **kw):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=rings, location=loc)
    o = bpy.context.object
    o.scale = scale
    return finish(o, m, name, **kw)


def cyl(loc, r, depth, m, name, rot=(0, 0, 0), r2=None, verts=32, **kw):
    if r2 is None:
        bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=depth, location=loc, rotation=rot)
    else:
        bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r, radius2=r2, depth=depth, location=loc, rotation=rot)
    return finish(bpy.context.object, m, name, **kw)


def box(loc, size, m, name, rot=(0, 0, 0), **kw):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    o = bpy.context.object
    o.scale = size
    return finish(o, m, name, smooth=False, **kw)


def ring(loc, major, minor, m, name, rot=(0, 0, 0), scale=(1, 1, 1), **kw):
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, major_segments=96,
                                     minor_segments=10, location=loc, rotation=rot)
    o = bpy.context.object
    o.scale = scale
    return finish(o, m, name, **kw)


def poly_prism(points, z0, z1, m, name, **kw):
    """ปริซึมจากรูปหลายเหลี่ยมบนระนาบ XY (ใช้ทำปีก/ครีบ)"""
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bot = [bm.verts.new((x, y, z0)) for x, y in points]
    top = [bm.verts.new((x, y, z1)) for x, y in points]
    bm.faces.new(bot[::-1])
    bm.faces.new(top)
    n = len(points)
    for i in range(n):
        bm.faces.new((bot[i], bot[(i + 1) % n], top[(i + 1) % n], top[i]))
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    return finish(o, m, name, smooth=False, **kw)


def join(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    o = bpy.context.object
    o.name = name
    return o


def export(name):
    for o in bpy.context.scene.objects:
        o.select_set(True)
    path = os.path.join(OUT_DIR, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True,
                              use_selection=False)
    print("EXPORTED", path)
    if DO_RENDER:
        render_preview(os.path.join(OUT_DIR, name + "_preview.png"))


def render_preview(path):
    scn = bpy.context.scene
    scn.render.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in \
        [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items] else "BLENDER_EEVEE_NEXT"
    scn.render.resolution_x, scn.render.resolution_y = 800, 600
    scn.render.film_transparent = False
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.57, 0.62, 1)
    scn.world = world
    bpy.ops.object.camera_add(location=(7.5, 6.0, 3.6))
    cam = bpy.context.object
    cam.rotation_euler = (Vector((0, 0, 0.6)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    scn.camera = cam
    bpy.ops.object.light_add(type="SUN", location=(4, 4, 8))
    bpy.context.object.data.energy = 3.5
    bpy.context.object.rotation_euler = (math.radians(40), 0, math.radians(35))
    scn.render.filepath = path
    bpy.ops.render.render(write_still=True)


# ── Ship 1: Explorer — ตัวถังกลมมน โดมแก้ว ครีบหาง ปีกข้าง ไอพ่นคู่ (ฟ้า) ──
def build_ship1():
    reset()
    acc = ACCENT["ship1"]
    hull = mat("Hull", HULL, metal=0.25, rough=0.50)
    trim = mat("Trim", TRIM, metal=0.35, rough=0.45)
    neon = mat("Neon", acc, metal=0.0, rough=0.3, emit=acc, strength=1.0)
    glass = mat("Glass", (0.75, 0.88, 1.0), metal=0.0, rough=0.05, alpha=0.35)
    white = mat("Suit", (0.85, 0.86, 0.9), metal=0.0, rough=0.5)
    flame = mat("Flame", acc, metal=0.0, rough=0.5, emit=acc, strength=2.5)

    sphere((0, 0.15, 0.30), (1.45, 1.95, 1.25), hull, "Body")
    # เส้นนีออนรอบตัวถัง (แนวนอน + แนวตั้ง) ตามไอคอน
    ring((0, 0.15, 0.20), 1.0, 0.035, neon, "NeonBelt", scale=(1.47, 1.97, 1.0))
    # วงตั้งรอบหน้าตัดลำตัว (แกน Y): หมุนรอบ X 90° → scale = (รัศมี X, รัศมี Z) ของวงรีที่ตำแหน่งนั้น
    ring((0, 0.75, 0.30), 1.0, 0.035, neon, "NeonFront", rot=(math.radians(90), 0, 0), scale=(1.40, 1.21, 1.0))
    ring((0, -0.55, 0.30), 1.0, 0.035, neon, "NeonRear", rot=(math.radians(90), 0, 0), scale=(1.36, 1.17, 1.0))
    # หน้ากากช่องลมหน้า (grille) + ไฟจุด
    sphere((0, 1.95, 0.05), (0.62, 0.22, 0.48), trim, "Grille")
    ring((0, 2.02, 0.05), 0.55, 0.04, neon, "GrilleRim", rot=(math.radians(90), 0, 0), scale=(1.0, 1.0, 0.82))
    for i in range(4):
        box((0, 2.13, -0.22 + i * 0.16), (0.8, 0.04, 0.05), hull, "GrilleBar%d" % i)
    # ขอบห้องนักบิน + โดมแก้ว + นักบิน (แมว)
    ring((0, 0.35, 1.30), 0.78, 0.10, trim, "DomeRing")
    ring((0, 0.35, 1.36), 0.80, 0.03, neon, "DomeNeon")
    sphere((0, 0.35, 1.32), (0.78, 0.78, 0.72), glass, "Dome")
    sphere((0, 0.40, 1.42), (0.26, 0.26, 0.26), white, "PilotHelmet")
    sphere((0, 0.40, 1.15), (0.30, 0.25, 0.22), white, "PilotBody")
    # ครีบหาง (ตั้ง) + ปีกข้าง
    # ครีบหางตั้ง: วาดบนระนาบ XY (x = −ความสูง) แล้วหมุนรอบแกน Y 90° ให้ตั้งขึ้น
    tail = poly_prism([(0.0, -0.7), (-1.05, -1.55), (-1.05, -2.10), (0.0, -1.95)], -0.09, 0.09, trim, "TailFin")
    tail.rotation_euler = (0, math.radians(90), 0)
    tail.location = (0, 0, 0.80)
    tneon = box((0, -1.62, 1.55), (0.20, 0.50, 0.03), neon, "TailFinNeon")
    tneon.rotation_euler = (math.radians(-40), 0, 0)
    for side in (-1, 1):
        w = poly_prism([(side * 1.2, -0.4), (side * 2.25, -1.05), (side * 2.25, -1.55), (side * 1.2, -1.35)],
                       -0.30, -0.16, trim, "Wing%s" % ("L" if side < 0 else "R"))
        box((side * 1.95, -1.25, -0.14), (0.55, 0.06, 0.03), neon, "WingNeon%s" % ("L" if side < 0 else "R"))
    # ไอพ่นคู่ท้าย + เปลวไฟ
    flames = []
    for side in (-1, 1):
        x = side * 0.45
        cyl((x, -1.95, -0.25), 0.34, 0.9, trim, "Booster%s" % ("L" if side < 0 else "R"),
            rot=(math.radians(90), 0, 0))
        ring((x, -2.40, -0.25), 0.30, 0.04, neon, "BoosterRim%s" % ("L" if side < 0 else "R"),
             rot=(math.radians(90), 0, 0))
        flames.append(cyl((x, -2.72, -0.25), 0.26, 0.65, flame, "Flame%s" % side,
                          rot=(math.radians(-90), 0, 0), r2=0.02))
    join(flames, "BoosterFlames")
    # แผ่นไอพ่นใต้ท้อง (ใช้ตอนลงจอด)
    cyl((0, -0.1, -0.88), 0.55, 0.18, trim, "BellyJet")
    ring((0, -0.1, -0.97), 0.45, 0.035, neon, "BellyJetNeon")
    # เสาอากาศ
    cyl((0.95, -0.75, 1.25), 0.03, 1.0, trim, "Antenna", rot=(math.radians(-35), math.radians(20), 0))
    sphere((1.13, -1.05, 1.70), (0.09, 0.09, 0.09), neon, "AntennaTip")
    export("ship1")


# ── Ship 2: Wing — เจ็ทลำตัวเพรียว ปีกสามเหลี่ยม ครีบคู่ เครื่องยนต์คู่ (ม่วง) ──
def build_ship2():
    reset()
    acc = ACCENT["ship2"]
    hull = mat("Hull", HULL, metal=0.25, rough=0.50)
    trim = mat("Trim", TRIM, metal=0.35, rough=0.45)
    neon = mat("Neon", acc, metal=0.0, rough=0.3, emit=acc, strength=1.0)
    glass = mat("Glass", (0.55, 0.62, 0.85), metal=0.0, rough=0.05, alpha=0.45)
    white = mat("Suit", (0.75, 0.78, 0.85), metal=0.0, rough=0.5)
    flame = mat("Flame", acc, metal=0.0, rough=0.5, emit=acc, strength=2.5)

    sphere((0, 0.0, 0.25), (0.62, 2.45, 0.42), hull, "Fuselage")
    cyl((0, 2.15, 0.20), 0.30, 0.9, hull, "Nose", rot=(math.radians(-90), 0, 0), r2=0.02)
    sphere((0, 0.75, 0.58), (0.36, 0.95, 0.32), glass, "Canopy")
    sphere((0, 0.70, 0.62), (0.15, 0.15, 0.15), white, "PilotHelmet")
    # ปีกสามเหลี่ยม + เส้นนีออนบนปีก
    for side in (-1, 1):
        s = "L" if side < 0 else "R"
        poly_prism([(side * 0.45, 0.9), (side * 2.3, -1.6), (side * 2.3, -2.05), (side * 0.45, -1.7)],
                   0.06, 0.16, trim, "Wing" + s)
        box((side * 1.45, -0.75, 0.17), (0.05, 1.6, 0.02), neon, "WingNeon" + s,
            rot=(0, 0, side * math.radians(36)))
        box((side * 2.27, -1.82, 0.17), (0.05, 0.40, 0.02), neon, "WingTip" + s)
        # ครีบหางคู่ เอียงออก
        fin = poly_prism([(0, -1.4), (0, -2.35), (0.95, -2.55), (0.95, -2.1)], -0.05, 0.05, trim, "Fin" + s)
        fin.rotation_euler = (0, side * math.radians(-90 + 22), 0)
        fin.location = (side * 0.40, 0, 0.45)
        # ช่องรับอากาศข้างลำตัว
        box((side * 0.58, 0.35, 0.18), (0.22, 0.55, 0.20), trim, "Intake" + s)
    box((0, -0.2, 0.62), (0.04, 1.8, 0.02), neon, "SpineNeon")
    # เครื่องยนต์คู่ + เปลวไฟ
    flames = []
    for side in (-1, 1):
        s = "L" if side < 0 else "R"
        x = side * 0.40
        cyl((x, -2.45, 0.20), 0.26, 0.8, trim, "Engine" + s, rot=(math.radians(90), 0, 0))
        ring((x, -2.86, 0.20), 0.22, 0.035, neon, "EngineRim" + s, rot=(math.radians(90), 0, 0))
        flames.append(cyl((x, -3.15, 0.20), 0.20, 0.55, flame, "Flame" + s,
                          rot=(math.radians(-90), 0, 0), r2=0.02))
    join(flames, "EngineFlames")
    # เครื่องยนต์ยกตัวใต้ปีก (ไอพ่นตอนลงจอด)
    for side in (-1, 1):
        cyl((side * 0.64, -1.15, -0.02), 0.22, 0.14, trim, "LiftJet" + ("L" if side < 0 else "R"))
    export("ship2")


# ── Ship 3: Comet Pod — ทรงไข่ หน้าต่างหน้าใหญ่ หน้าต่างข้าง ขา 4 ขา เสาอากาศ 2 (ส้ม) ──
def build_ship3():
    reset()
    acc = ACCENT["ship3"]
    hull = mat("Hull", HULL, metal=0.25, rough=0.50)
    trim = mat("Trim", TRIM, metal=0.35, rough=0.45)
    neon = mat("Neon", acc, metal=0.0, rough=0.3, emit=acc, strength=1.0)
    porth = mat("Porthole", (1.0, 0.25, 0.03), metal=0.0, rough=0.15, emit=(1.0, 0.22, 0.02), strength=0.8)
    flame = mat("Flame", acc, metal=0.0, rough=0.5, emit=acc, strength=2.5)

    cz = 1.25
    sphere((0, 0, cz), (1.0, 1.05, 0.92), hull, "Body")
    # เส้นนีออนรอบลำตัว + วงรอบหน้าต่างหน้า
    ring((0, 0, cz - 0.25), 1.0, 0.03, neon, "NeonBelt", scale=(1.0, 1.05, 1.0))
    ring((0, 0, cz + 0.35), 1.0, 0.03, neon, "NeonTop", scale=(0.86, 0.90, 1.0))
    ring((0, 0.55, cz), 1.0, 0.03, neon, "NeonFace", rot=(math.radians(90), 0, 0), scale=(0.88, 0.80, 1.0))
    # หน้าต่างหน้า (ใหญ่) + ขอบ
    ring((0, 0.98, cz + 0.05), 0.40, 0.07, trim, "FrontPortRim", rot=(math.radians(90), 0, 0))
    sphere((0, 0.98, cz + 0.05), (0.38, 0.14, 0.38), porth, "FrontPort")
    # หน้าต่างข้าง 3 บาน ต่อข้าง
    for side in (-1, 1):
        for i, y in enumerate((0.35, -0.15, -0.6)):
            x = side * math.sqrt(max(0.0, 1.0 - (y / 1.05) ** 2)) * 0.98
            rot = (0, side * math.radians(90), 0)
            ring((x, y, cz + 0.08), 0.15, 0.035, trim, "SidePortRim%d%d" % (side, i), rot=rot)
            sphere((x, y, cz + 0.08), (0.06, 0.13, 0.13), porth, "SidePort%d%d" % (side, i))
    # เสาอากาศ 2 ต้น
    for side in (-1, 1):
        cyl((side * 0.35, -0.35, cz + 1.15), 0.025, 0.75, trim, "Antenna%d" % side,
            rot=(math.radians(-15), side * math.radians(12), 0))
        sphere((side * 0.43, -0.45, cz + 1.52), (0.07, 0.07, 0.11), neon, "AntennaTip%d" % side)
    # ขาลงจอด 4 ขา + แผ่นรองพื้น (พื้นอยู่ที่ z = 0)
    for i in range(4):
        a = math.radians(45 + 90 * i)
        x, y = math.cos(a), math.sin(a)
        top = Vector((x * 0.55, y * 0.55, 0.55))
        foot = Vector((x * 0.95, y * 0.95, 0.12))
        mid = (top + foot) / 2
        d = foot - top
        leg = cyl(tuple(mid), 0.09, d.length, trim, "Leg%d" % i)
        leg.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
        ring(tuple(top + d * 0.65), 0.10, 0.025, neon, "LegNeon%d" % i)
        cyl((foot.x, foot.y, 0.05), 0.22, 0.10, trim, "Foot%d" % i)
    # เครื่องยนต์หลักใต้ฐาน
    cyl((0, 0, 0.30), 0.32, 0.25, trim, "MainEngine", r2=0.22)
    ring((0, 0, 0.18), 0.24, 0.03, neon, "MainEngineNeon")
    export("ship3")


build_ship1()
build_ship2()
build_ship3()
