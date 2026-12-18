"""Build 8 original mystical 3D Island Spirit characters (.glb) with idle & walk animations.

Replaces the generic low-poly animal assets with bespoke stylized fantasy spirits
inspired by Spirit Island / Kena / Ori: sculpted spirit masks with sleek glowing eyes,
layered elemental mantles, iconic wings/antlers/halos, and clean glTF NLA animations
('idle' and 'walk') that Godot's AnimationPlayer plays directly.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bpy
import bmesh
from mathutils import Vector
from common import (
    reset_scene,
    make_pbr_mat,
    add_prism,
    add_crystal,
    add_torus,
    add_icosphere,
    assign_mat,
    export_glb,
)

OUT = "/Users/cjkim/projects/games/games/isle/assets/models/spirits"


def _smooth(obj: bpy.types.Object) -> None:
    if obj.type != "MESH":
        return
    for p in obj.data.polygons:
        p.use_smooth = True


def _add_lathe(name: str, profile: list[tuple[float, float]], segs: int, mat,
               loc=(0, 0, 0), rot=(0, 0, 0), smooth=True) -> bpy.types.Object:
    """Revolve a (radius, z) profile around Z axis to build sleek cloaks, masks, bells."""
    bm = bmesh.new()
    rings = []
    for r, z in profile:
        ring = []
        for i in range(segs):
            a = i * math.tau / segs
            ring.append(bm.verts.new((math.cos(a) * r, math.sin(a) * r, z)))
        rings.append(ring)
    for k in range(len(rings) - 1):
        r0, r1 = rings[k], rings[k + 1]
        for i in range(segs):
            ni = (i + 1) % segs
            bm.faces.new((r0[i], r0[ni], r1[ni], r1[i]))
    # Cap top and bottom
    if profile[0][0] > 0.005:
        bm.faces.new(list(reversed(rings[0])))
    if profile[-1][0] > 0.005:
        bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(obj)
    obj.location = loc
    obj.rotation_euler = rot
    assign_mat(obj, mat)
    if smooth:
        _smooth(obj)
    return obj


def _add_blade(name: str, length: float, width: float, thick: float, curve: float, mat,
               loc=(0, 0, 0), rot=(0, 0, 0)) -> bpy.types.Object:
    """Create a sleek tapered 3D feather/wing/fin blade extending along +X,
    with its broad face standing upright (in XZ) so it reads boldly from front & top-down!"""
    bm = bmesh.new()
    segs = 6
    rings = []
    for i in range(segs + 1):
        t = i / float(segs)
        x = length * t
        y = math.sin(t * math.pi) * curve
        w = width * math.sin(max(0.06, t) * math.pi) * (1.0 - 0.20 * t)
        h = thick * (1.0 - 0.65 * t)
        rings.append([
            bm.verts.new((x, y, w)),
            bm.verts.new((x, y + h, 0.0)),
            bm.verts.new((x, y, -w)),
            bm.verts.new((x, y - h, 0.0)),
        ])
    for i in range(segs):
        a, b = rings[i], rings[i + 1]
        for k in range(4):
            nk = (k + 1) % 4
            bm.faces.new((a[k], b[k], b[nk], a[nk]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(obj)
    obj.location = loc
    obj.rotation_euler = rot
    assign_mat(obj, mat)
    _smooth(obj)
    return obj


def _add_spirit_head(parent: bpy.types.Object, head_z: float,
                     mask_mat, eye_mat, dark_mat, accent_mat,
                     head_scale=(0.46, 0.42, 0.48), eye_slant=0.22,
                     eye_sx=0.11, eye_sz=0.055, brow_gem=True) -> bpy.types.Object:
    """Build a sculpted mystical spirit head with carved mask & sleek glowing eyes.
    Facing Blender -Y (which exports to Godot +Z forward, matching RunView's atan2(x, z)!).
    """
    head = bpy.data.objects.new("Head", None)
    bpy.context.collection.objects.link(head)
    head.location = (0, 0, head_z)
    head.parent = parent

    # Smooth sculpted mask/head orb
    orb = add_icosphere("MaskBase", 1.0, 3, mask_mat, loc=(0, 0, 0), scale=head_scale)
    _smooth(orb)
    orb.parent = head

    # Subtle dark recessed visor plate on front (-Y) so glowing eyes pop cleanly
    visor = add_icosphere("Visor", 1.0, 2, dark_mat,
                          loc=(0, -head_scale[1] * 0.52, -0.02),
                          scale=(head_scale[0] * 0.72, head_scale[1] * 0.54, head_scale[2] * 0.52))
    _smooth(visor)
    visor.parent = head

    # Sleek glowing almond/crescent spirit eyes (left & right on -Y face)
    for side in (-1, 1):
        ex = side * head_scale[0] * 0.38
        ey = -head_scale[1] * 0.96
        ez = 0.01
        eye = add_icosphere(f"Eye_{side}", 1.0, 2, eye_mat,
                            loc=(ex, ey, ez),
                            scale=(eye_sx, 0.04, eye_sz))
        eye.rotation_euler = (0.0, side * eye_slant, -side * 0.28)
        _smooth(eye)
        eye.parent = head

    # Optional forehead rune crystal
    if brow_gem:
        gem = add_crystal("BrowGem", 0.065, 0.17, 4, accent_mat,
                          loc=(0, -head_scale[1] * 0.96, head_scale[2] * 0.38),
                          rot=(0.25, 0, 0))
        gem.parent = head

    return head


def _animate_and_export(root: bpy.types.Object, head: bpy.types.Object,
                        wings: list[bpy.types.Object], halo: bpy.types.Object | None,
                        filename: str, hover_base: float = 0.0) -> None:
    """Create clean looping 'idle' and 'walk' NLA actions and export .glb."""
    scene = bpy.context.scene
    scene.render.fps = 24

    def _build_action(act_name: str, is_walk: bool) -> None:
        # Clear previous animation data to author clean action
        frames = [1, 13, 25, 37, 49]
        for obj in [root, head] + wings + ([halo] if halo else []):
            if obj.animation_data is None:
                obj.animation_data_create()
            act = bpy.data.actions.new(name=f"{act_name}_{obj.name}")
            obj.animation_data.action = act

        for idx, f in enumerate(frames):
            phase = idx * math.pi * 0.5
            # Root hover + forward lean when walking
            root.location.z = hover_base + (0.14 if is_walk else 0.09) * math.sin(phase)
            root.rotation_euler.x = (-0.22 if is_walk else 0.0) + (0.04 * math.sin(phase))
            root.rotation_euler.y = (0.07 if is_walk else 0.03) * math.cos(phase)
            root.keyframe_insert(data_path="location", index=2, frame=f)
            root.keyframe_insert(data_path="rotation_euler", frame=f)

            # Gentle head tilt
            head.rotation_euler.x = (0.14 if is_walk else 0.03) + 0.04 * math.sin(phase + 0.6)
            head.rotation_euler.z = 0.06 * math.cos(phase)
            head.keyframe_insert(data_path="rotation_euler", frame=f)

            # Wing / fin / appendage gentle beat
            for w_idx, w in enumerate(wings):
                side = -1.0 if w_idx % 2 == 0 else 1.0
                base_ry = w.get("base_ry", 0.0)
                base_rz = w.get("base_rz", 0.0)
                amp = 0.22 if is_walk else 0.10
                w.rotation_euler.y = base_ry + side * amp * math.sin(phase)
                w.rotation_euler.z = base_rz + side * (amp * 0.6) * math.cos(phase)
                w.keyframe_insert(data_path="rotation_euler", frame=f)

            # Halo slow spin / bob
            if halo is not None:
                halo.rotation_euler.z = (idx / 4.0) * math.tau * (0.5 if not is_walk else 1.0)
                halo.keyframe_insert(data_path="rotation_euler", index=2, frame=f)

        # Push each object's action into an NLA track named identically ('idle' / 'walk')
        for obj in [root, head] + wings + ([halo] if halo else []):
            act = obj.animation_data.action
            track = obj.animation_data.nla_tracks.new()
            track.name = act_name
            strip = track.strips.new(act_name, 1, act)
            strip.action_frame_start = 1
            strip.action_frame_end = 49
            obj.animation_data.action = None

    # Store resting wing rotations
    for w in wings:
        w["base_ry"] = w.rotation_euler.y
        w["base_rz"] = w.rotation_euler.z

    _build_action("idle", is_walk=False)
    _build_action("walk", is_walk=True)

    # Select all objects and export with NLA animations
    bpy.ops.object.select_all(action="SELECT")
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=os.path.join(OUT, filename),
        export_format="GLB",
        use_selection=True,
        export_apply=False,
        export_materials="EXPORT",
        export_yup=True,
        export_animations=True,
        export_animation_mode="NLA_TRACKS",
        export_nla_strips_merged_animation_name="",
    )
    print(f"Exported spirit character: {filename}")


# ── 1. BOLT (벼락걸음 — Storm Thunderbird Spirit) ──

def build_bolt() -> None:
    reset_scene()
    root = bpy.data.objects.new("SpiritRoot", None); bpy.context.collection.objects.link(root)
    cloak_m = make_pbr_mat("BoltCloak", "#1A2C4A", roughness=0.45, coat=0.2)
    trim_m = make_pbr_mat("BoltTrim", "#E8C652", roughness=0.28, metallic=0.75)
    mask_m = make_pbr_mat("BoltMask", "#EDF4FA", roughness=0.35, coat=0.3)
    dark_m = make_pbr_mat("BoltDark", "#0F1828", roughness=0.5)
    eye_m = make_pbr_mat("BoltEye", "#72F5FF", roughness=0.1, emission_hex="#72F5FF", emission_strength=4.0)
    spark_m = make_pbr_mat("BoltSpark", "#B0FAFF", roughness=0.1, emission_hex="#72F5FF", emission_strength=3.0)

    # Tapered storm cloak
    body = _add_lathe("Body", [(0.06, 0.25), (0.34, 0.65), (0.52, 1.15), (0.38, 1.48), (0.18, 1.56)], 14, cloak_m)
    body.parent = root
    collar = add_torus("Collar", 0.36, 0.06, 18, 8, trim_m, loc=(0, 0, 1.46))
    collar.parent = root
    core = add_crystal("ChestCore", 0.14, 0.42, 4, spark_m, loc=(0, -0.44, 1.12))
    core.parent = root

    head = _add_spirit_head(root, 1.84, mask_m, eye_m, dark_m, trim_m,
                            head_scale=(0.42, 0.40, 0.46), eye_slant=0.32, eye_sx=0.13, eye_sz=0.05)
    # Sharp golden beak-crest on mask
    beak = add_prism("Beak", 0.12, 0.01, 0.36, 4, trim_m, loc=(0, -0.46, -0.08), rot=(math.pi * 0.62, 0, 0))
    beak.parent = head

    # Twin sweeping 3D storm-feather wings
    wings = []
    for side in (-1, 1):
        wp = bpy.data.objects.new(f"Wing_{side}", None); bpy.context.collection.objects.link(wp)
        wp.location = (side * 0.36, 0.12, 1.38)
        wp.parent = root
        for k in range(4):
            b = _add_blade(f"Feather_{side}_{k}", 0.95 - k*0.14, 0.16 - k*0.018, 0.045, 0.14,
                           spark_m if k % 2 == 0 else cloak_m,
                           loc=(0, 0, 0.08 - k*0.14),
                           rot=(0.15, -0.25 + k*0.24, 0 if side > 0 else math.pi))
            b.parent = wp
        wings.append(wp)

    # Orbiting lightning chevron halo
    halo = bpy.data.objects.new("Halo", None); bpy.context.collection.objects.link(halo)
    halo.location = (0, 0, 2.38); halo.parent = root
    add_torus("HaloRing", 0.42, 0.035, 24, 6, trim_m).parent = halo
    for k in range(6):
        a = k * math.tau / 6.0
        c = add_crystal(f"BoltSpike_{k}", 0.07, 0.24, 4, spark_m, loc=(math.cos(a)*0.44, math.sin(a)*0.44, 0.08))
        c.parent = halo

    _animate_and_export(root, head, wings, halo, "char_bolt.glb")


# ── 2. RIVER (햇살 강 — Sunlit Water Koi-Nymph Spirit) ──

def build_river() -> None:
    reset_scene()
    root = bpy.data.objects.new("SpiritRoot", None); bpy.context.collection.objects.link(root)
    water_m = make_pbr_mat("RiverBody", "#2FA8DF", roughness=0.22, coat=0.6)
    foam_m = make_pbr_mat("RiverFoam", "#C9F4FF", roughness=0.18, emission_hex="#9AEBFF", emission_strength=1.4)
    gold_m = make_pbr_mat("RiverGold", "#F5CE52", roughness=0.25, metallic=0.8)
    mask_m = make_pbr_mat("RiverMask", "#F2F8FC", roughness=0.28, coat=0.4)
    dark_m = make_pbr_mat("RiverDark", "#12344D", roughness=0.4)
    eye_m = make_pbr_mat("RiverEye", "#FFE47A", roughness=0.1, emission_hex="#FFE47A", emission_strength=3.6)

    # Flowing water-drop cloak
    body = _add_lathe("Body", [(0.08, 0.22), (0.28, 0.55), (0.50, 1.05), (0.40, 1.42), (0.20, 1.54)], 16, water_m)
    body.parent = root
    # Sweeping koi-tail fin at back
    tail = _add_blade("KoiTail", 0.85, 0.28, 0.05, 0.22, foam_m, loc=(0, 0.15, 0.42), rot=(0.4, 0.2, math.pi * 0.5))
    tail.parent = root
    # Sun medallion on chest
    add_torus("SunMedallion", 0.16, 0.035, 18, 6, gold_m, loc=(0, -0.45, 1.15), rot=(math.pi * 0.5, 0, 0)).parent = root

    head = _add_spirit_head(root, 1.82, mask_m, eye_m, dark_m, gold_m,
                            head_scale=(0.44, 0.42, 0.44), eye_slant=-0.06, eye_sx=0.11, eye_sz=0.075)
    # Flowing water ear-fins
    for side in (-1, 1):
        ear = _add_blade(f"EarFin_{side}", 0.42, 0.14, 0.035, 0.12, foam_m,
                         loc=(side * 0.36, 0.02, 0.08), rot=(0.2, -0.3, 0 if side > 0 else math.pi))
        ear.parent = head

    # Twin sweeping water-ribbon sleeves
    wings = []
    for side in (-1, 1):
        wp = bpy.data.objects.new(f"Fin_{side}", None); bpy.context.collection.objects.link(wp)
        wp.location = (side * 0.38, 0.0, 1.32); wp.parent = root
        b1 = _add_blade(f"Ribbon1_{side}", 0.88, 0.20, 0.04, 0.24, foam_m, rot=(0.25, 0.35, 0 if side > 0 else math.pi))
        b2 = _add_blade(f"Ribbon2_{side}", 0.65, 0.14, 0.035, 0.18, water_m, loc=(0, 0.08, -0.18), rot=(0.1, 0.55, 0 if side > 0 else math.pi))
        b1.parent = wp; b2.parent = wp
        wings.append(wp)

    # Golden sunlit wave halo
    halo = bpy.data.objects.new("Halo", None); bpy.context.collection.objects.link(halo)
    halo.location = (0, 0.14, 1.98); halo.parent = root
    add_torus("SunRing", 0.56, 0.04, 28, 8, gold_m, rot=(math.pi * 0.5, 0, 0)).parent = halo
    for k in range(5):
        a = -0.7 + k * 0.35
        d = add_icosphere(f"Drop_{k}", 0.075, 2, foam_m, loc=(math.sin(a)*0.66, 0, math.cos(a)*0.66))
        d.parent = halo

    _animate_and_export(root, head, wings, halo, "char_river.glb")


# ── 3. EARTH (버티는 대지 — Ancient Mossy Stone Guardian Spirit) ──

def build_earth() -> None:
    reset_scene()
    root = bpy.data.objects.new("SpiritRoot", None); bpy.context.collection.objects.link(root)
    stone_m = make_pbr_mat("EarthStone", "#5A5248", roughness=0.82)
    moss_m = make_pbr_mat("EarthMoss", "#549648", roughness=0.72)
    gold_m = make_pbr_mat("EarthGold", "#F0B942", roughness=0.25, emission_hex="#F0B942", emission_strength=2.6)
    mask_m = make_pbr_mat("EarthMask", "#C8BA9E", roughness=0.65)
    dark_m = make_pbr_mat("EarthDark", "#241E18", roughness=0.7)
    eye_m = make_pbr_mat("EarthEye", "#FFD25A", roughness=0.1, emission_hex="#FFD25A", emission_strength=3.8)

    # Broad sculpted monolith torso
    body = _add_lathe("Body", [(0.24, 0.25), (0.48, 0.60), (0.64, 1.15), (0.58, 1.52), (0.32, 1.62)], 8, stone_m, smooth=False)
    body.parent = root
    # Mossy shoulder mantle
    moss_cap = add_icosphere("MossMantle", 1.0, 2, moss_m, loc=(0, 0.04, 1.48), scale=(0.68, 0.48, 0.22))
    moss_cap.parent = root
    # Glowing runic heart crystal in chest
    core = add_crystal("RuneCore", 0.18, 0.46, 6, gold_m, loc=(0, -0.58, 1.14))
    core.parent = root

    head = _add_spirit_head(root, 1.92, mask_m, eye_m, dark_m, moss_m,
                            head_scale=(0.46, 0.42, 0.44), eye_slant=0.12, eye_sx=0.12, eye_sz=0.06)
    # Stone mountain crown on head
    for k in range(5):
        a = -0.9 + k * 0.45
        h = 0.34 if k == 2 else 0.22
        pk = add_prism(f"Peak_{k}", 0.10, 0.02, h, 5, stone_m,
                       loc=(math.sin(a)*0.32, math.cos(a)*0.12, 0.42), rot=(0, a*0.3, 0))
        pk.parent = head

    # Twin floating stone-gauntlet monolith arms
    wings = []
    for side in (-1, 1):
        wp = bpy.data.objects.new(f"Arm_{side}", None); bpy.context.collection.objects.link(wp)
        wp.location = (side * 0.72, -0.05, 1.24); wp.parent = root
        boulder = add_icosphere(f"Fist_{side}", 0.26, 1, stone_m, loc=(side * 0.12, -0.06, -0.18), scale=(1.0, 1.1, 1.35))
        moss = add_icosphere(f"ShoulderMoss_{side}", 0.22, 1, moss_m, loc=(side * 0.04, 0, 0.14), scale=(1.2, 1.0, 0.7))
        boulder.parent = wp; moss.parent = wp
        wings.append(wp)

    # Orbiting runic stone shards
    halo = bpy.data.objects.new("Halo", None); bpy.context.collection.objects.link(halo)
    halo.location = (0, 0, 1.10); halo.parent = root
    for k in range(3):
        a = k * math.tau / 3.0
        sh = add_crystal(f"Shard_{k}", 0.11, 0.34, 5, gold_m, loc=(math.cos(a)*0.96, math.sin(a)*0.96, 0.0))
        sh.parent = halo

    _animate_and_export(root, head, wings, halo, "char_earth.glb")


# ── 4. SHADE (일렁이는 그림자 — Crescent-Moon Phantom Spirit) ──

def build_shade() -> None:
    reset_scene()
    root = bpy.data.objects.new("SpiritRoot", None); bpy.context.collection.objects.link(root)
    cloak_m = make_pbr_mat("ShadeCloak", "#1B152C", roughness=0.55)
    violet_m = make_pbr_mat("ShadeViolet", "#8E5CE6", roughness=0.25, emission_hex="#9A68F0", emission_strength=2.2)
    ember_m = make_pbr_mat("ShadeEmber", "#FF9A42", roughness=0.15, emission_hex="#FF8C32", emission_strength=3.6)
    mask_m = make_pbr_mat("ShadeMask", "#D6D0E8", roughness=0.35, coat=0.3)
    dark_m = make_pbr_mat("ShadeDark", "#0C0818", roughness=0.5)

    # Tall shadowy phantom cloak
    body = _add_lathe("Body", [(0.05, 0.22), (0.42, 0.55), (0.46, 1.15), (0.34, 1.52), (0.18, 1.62)], 12, cloak_m)
    body.parent = root
    # Flickering ember core inside mantle
    add_crystal("EmberCore", 0.15, 0.44, 5, ember_m, loc=(0, -0.40, 1.15)).parent = root

    head = _add_spirit_head(root, 1.92, mask_m, ember_m, dark_m, violet_m,
                            head_scale=(0.40, 0.38, 0.46), eye_slant=0.38, eye_sx=0.13, eye_sz=0.048)
    # Sleek kitsune/phantom ears
    for side in (-1, 1):
        ear = add_prism(f"Ear_{side}", 0.12, 0.015, 0.46, 4, cloak_m,
                        loc=(side * 0.26, 0.04, 0.44), rot=(-0.15, side * 0.22, 0))
        ear.parent = head

    # Twin sweeping shadow-flame mantle ribbons
    wings = []
    for side in (-1, 1):
        wp = bpy.data.objects.new(f"Shroud_{side}", None); bpy.context.collection.objects.link(wp)
        wp.location = (side * 0.32, 0.10, 1.38); wp.parent = root
        b1 = _add_blade(f"Wisp1_{side}", 0.85, 0.18, 0.04, 0.20, cloak_m, rot=(0.2, 0.45, 0 if side > 0 else math.pi))
        b2 = _add_blade(f"Wisp2_{side}", 0.62, 0.12, 0.03, 0.16, violet_m, loc=(0, 0.08, -0.14), rot=(0.1, 0.62, 0 if side > 0 else math.pi))
        b1.parent = wp; b2.parent = wp
        wings.append(wp)

    # Orbiting crescent moon & flickering ember wisps
    halo = bpy.data.objects.new("Halo", None); bpy.context.collection.objects.link(halo)
    halo.location = (0, 0, 2.46); halo.parent = root
    for k in range(4):
        a = k * math.tau / 4.0
        w = add_crystal(f"Flame_{k}", 0.08, 0.28, 4, ember_m if k % 2 == 0 else violet_m,
                        loc=(math.cos(a)*0.52, math.sin(a)*0.52, 0.0))
        w.parent = halo

    _animate_and_export(root, head, wings, halo, "char_shade.glb")


# ── 5. GREEN (푸른 숲의 뻗어남 — Antlered Forest Dryad Spirit) ──

def build_green() -> None:
    reset_scene()
    root = bpy.data.objects.new("SpiritRoot", None); bpy.context.collection.objects.link(root)
    bark_m = make_pbr_mat("GreenBark", "#5C3D28", roughness=0.78)
    leaf_m = make_pbr_mat("GreenLeaf", "#49A84C", roughness=0.45)
    glow_m = make_pbr_mat("GreenGlow", "#A2F072", roughness=0.2, emission_hex="#8CE65A", emission_strength=2.8)
    blossom_m = make_pbr_mat("GreenBlossom", "#FFF2B2", roughness=0.25, emission_hex="#FFE896", emission_strength=1.8)
    mask_m = make_pbr_mat("GreenMask", "#EFE6D0", roughness=0.42)
    dark_m = make_pbr_mat("GreenDark", "#1F2E1A", roughness=0.55)

    # Layered leaf-petal cloak
    body = _add_lathe("Body", [(0.10, 0.22), (0.48, 0.56), (0.42, 1.10), (0.36, 1.46), (0.18, 1.56)], 12, leaf_m)
    body.parent = root
    # Bark bodice & blossom collar
    add_torus("VineCollar", 0.36, 0.06, 16, 6, bark_m, loc=(0, 0, 1.46)).parent = root
    for k in range(5):
        a = -1.0 + k * 0.5
        add_icosphere(f"Bloom_{k}", 0.08, 1, blossom_m, loc=(math.sin(a)*0.38, -math.cos(a)*0.38, 1.44)).parent = root

    head = _add_spirit_head(root, 1.84, mask_m, glow_m, dark_m, blossom_m,
                            head_scale=(0.43, 0.40, 0.45), eye_slant=-0.05, eye_sx=0.11, eye_sz=0.07)

    # Grand branching 3D stag antlers on head!
    for side in (-1, 1):
        main_a = add_prism(f"AntlerMain_{side}", 0.055, 0.025, 0.72, 6, bark_m,
                           loc=(side * 0.28, 0.02, 0.54), rot=(0.15, side * 0.48, 0))
        tine1 = add_prism(f"Tine1_{side}", 0.038, 0.015, 0.38, 5, bark_m,
                          loc=(side * 0.48, -0.04, 0.74), rot=(-0.25, side * 0.15, 0))
        lf = add_crystal(f"AntlerLeaf_{side}", 0.10, 0.24, 4, glow_m,
                         loc=(side * 0.52, -0.06, 0.88), rot=(0.2, side * 0.3, 0))
        main_a.parent = head; tine1.parent = head; lf.parent = head

    # Twin leafy vine-mantle wings
    wings = []
    for side in (-1, 1):
        wp = bpy.data.objects.new(f"LeafWing_{side}", None); bpy.context.collection.objects.link(wp)
        wp.location = (side * 0.34, 0.08, 1.32); wp.parent = root
        for k in range(3):
            b = _add_blade(f"Leaf_{side}_{k}", 0.72 - k*0.12, 0.22 - k*0.03, 0.04, 0.14,
                           glow_m if k == 0 else leaf_m, loc=(0, 0, 0.04 - k*0.14),
                           rot=(0.15, 0.2 + k*0.25, 0 if side > 0 else math.pi))
            b.parent = wp
        wings.append(wp)

    # Floating glowing pollen motes
    halo = bpy.data.objects.new("Halo", None); bpy.context.collection.objects.link(halo)
    halo.location = (0, 0, 2.18); halo.parent = root
    for k in range(6):
        a = k * math.tau / 6.0
        add_icosphere(f"Pollen_{k}", 0.055, 1, blossom_m, loc=(math.cos(a)*0.68, math.sin(a)*0.68, 0.08 * math.sin(k*2))).parent = halo

    _animate_and_export(root, head, wings, halo, "char_green.glb")


# ── 6. THUNDER (천둥을 부르는 자 — Sun-Drum Warrior Spirit) ──

def build_thunder() -> None:
    reset_scene()
    root = bpy.data.objects.new("SpiritRoot", None); bpy.context.collection.objects.link(root)
    crimson_m = make_pbr_mat("ThunderRed", "#B83424", roughness=0.42)
    gold_m = make_pbr_mat("ThunderGold", "#F5C846", roughness=0.25, metallic=0.8)
    solar_m = make_pbr_mat("ThunderSolar", "#FFE570", roughness=0.1, emission_hex="#FFD84D", emission_strength=3.6)
    mask_m = make_pbr_mat("ThunderMask", "#F5EFE0", roughness=0.35, coat=0.25)
    dark_m = make_pbr_mat("ThunderDark", "#2A120E", roughness=0.5)

    # Armored crimson-and-gold spirit torso
    body = _add_lathe("Body", [(0.12, 0.22), (0.38, 0.58), (0.52, 1.15), (0.44, 1.48), (0.20, 1.58)], 10, crimson_m)
    body.parent = root
    add_torus("GoldBelt", 0.44, 0.055, 16, 6, gold_m, loc=(0, 0, 0.92)).parent = root
    add_torus("GoldCollar", 0.38, 0.06, 16, 6, gold_m, loc=(0, 0, 1.46)).parent = root

    head = _add_spirit_head(root, 1.86, mask_m, solar_m, dark_m, gold_m,
                            head_scale=(0.43, 0.40, 0.46), eye_slant=0.26, eye_sx=0.12, eye_sz=0.055)
    # Feather war-crest on top of mask
    for k in range(3):
        a = -0.35 + k * 0.35
        f = add_crystal(f"Plume_{k}", 0.08, 0.38 if k == 1 else 0.28, 4, crimson_m if k != 1 else gold_m,
                        loc=(math.sin(a)*0.22, 0.02, 0.54), rot=(-0.2, a, 0))
        f.parent = head

    # Twin flared solar pauldrons / war-banner fins
    wings = []
    for side in (-1, 1):
        wp = bpy.data.objects.new(f"Pauldron_{side}", None); bpy.context.collection.objects.link(wp)
        wp.location = (side * 0.44, 0.02, 1.40); wp.parent = root
        b1 = _add_blade(f"Guard_{side}", 0.72, 0.22, 0.06, 0.12, gold_m, rot=(0.1, 0.25, 0 if side > 0 else math.pi))
        b2 = _add_blade(f"Sash_{side}", 0.80, 0.16, 0.035, 0.18, crimson_m, loc=(0, 0.06, -0.18), rot=(0.2, 0.55, 0 if side > 0 else math.pi))
        b1.parent = wp; b2.parent = wp
        wings.append(wp)

    # Radiant sun-drum halo behind back (10 glowing spikes!)
    halo = bpy.data.objects.new("Halo", None); bpy.context.collection.objects.link(halo)
    halo.location = (0, 0.28, 1.82); halo.parent = root
    add_torus("DrumRing", 0.62, 0.045, 28, 8, gold_m, rot=(math.pi * 0.5, 0, 0)).parent = halo
    for k in range(10):
        a = k * math.tau / 10.0
        sp = add_prism(f"Ray_{k}", 0.06, 0.01, 0.28 if k % 2 == 0 else 0.18, 4,
                       solar_m if k % 2 == 0 else crimson_m,
                       loc=(math.cos(a)*0.74, 0, math.sin(a)*0.74),
                       rot=(0, -a + math.pi*0.5, 0))
        sp.parent = halo

    _animate_and_export(root, head, wings, halo, "char_thunder.glb")


# ── 7. OCEAN (배고픈 바다 — Abyssal Bioluminescent Manta-Jellyfish Spirit) ──

def build_ocean() -> None:
    reset_scene()
    root = bpy.data.objects.new("SpiritRoot", None); bpy.context.collection.objects.link(root)
    deep_m = make_pbr_mat("OceanDeep", "#0F4D5A", roughness=0.25, coat=0.7)
    aqua_m = make_pbr_mat("OceanAqua", "#48F0DC", roughness=0.12, emission_hex="#3CE8D4", emission_strength=3.2)
    coral_m = make_pbr_mat("OceanCoral", "#F28B82", roughness=0.35)
    mask_m = make_pbr_mat("OceanMask", "#DDF5F2", roughness=0.22, coat=0.6)
    dark_m = make_pbr_mat("OceanDark", "#08242C", roughness=0.4)

    # Flowing jellyfish-bell mantle
    body = _add_lathe("Body", [(0.48, 0.32), (0.56, 0.68), (0.52, 1.15), (0.38, 1.48), (0.20, 1.56)], 16, deep_m)
    body.parent = root
    add_torus("BioRim", 0.50, 0.045, 24, 6, aqua_m, loc=(0, 0, 0.36)).parent = root

    head = _add_spirit_head(root, 1.84, mask_m, aqua_m, dark_m, coral_m,
                            head_scale=(0.45, 0.42, 0.43), eye_slant=-0.04, eye_sx=0.12, eye_sz=0.075)
    # Coral gill-crests (3 sleek glowing fins per side, paying homage to sea-spirit)
    for side in (-1, 1):
        for k in range(3):
            g = _add_blade(f"Gill_{side}_{k}", 0.44 - k*0.05, 0.09, 0.03, 0.08,
                           coral_m if k != 1 else aqua_m,
                           loc=(side * 0.36, 0.0, 0.14 - k*0.14),
                           rot=(0.0, -0.35 + k*0.32, 0 if side > 0 else math.pi))
            g.parent = head

    # Twin sweeping manta-ray abyssal fins
    wings = []
    for side in (-1, 1):
        wp = bpy.data.objects.new(f"MantaFin_{side}", None); bpy.context.collection.objects.link(wp)
        wp.location = (side * 0.40, 0.04, 1.24); wp.parent = root
        b = _add_blade(f"Manta_{side}", 0.96, 0.32, 0.05, 0.22, deep_m, rot=(0.2, 0.18, 0 if side > 0 else math.pi))
        trim = _add_blade(f"BioEdge_{side}", 0.88, 0.08, 0.035, 0.20, aqua_m, loc=(0, -0.14, 0.02), rot=(0.2, 0.18, 0 if side > 0 else math.pi))
        b.parent = wp; trim.parent = wp
        wings.append(wp)

    # Floating bioluminescent sea-pearl crown
    halo = bpy.data.objects.new("Halo", None); bpy.context.collection.objects.link(halo)
    halo.location = (0, 0, 2.38); halo.parent = root
    add_torus("PearlRing", 0.44, 0.03, 24, 6, aqua_m).parent = halo
    for k in range(6):
        a = k * math.tau / 6.0
        add_icosphere(f"Pearl_{k}", 0.075, 2, aqua_m if k % 2 == 0 else mask_m, loc=(math.cos(a)*0.44, math.sin(a)*0.44, 0.05)).parent = halo

    _animate_and_export(root, head, wings, halo, "char_ocean.glb")


# ── 8. DREAM (꿈과 악몽을 부르는 자 — Starlight Moth-Owl Spirit) ──

def build_dream() -> None:
    reset_scene()
    root = bpy.data.objects.new("SpiritRoot", None); bpy.context.collection.objects.link(root)
    plum_m = make_pbr_mat("DreamPlum", "#3C1E52", roughness=0.42, coat=0.25)
    rose_m = make_pbr_mat("DreamRose", "#F082C8", roughness=0.22, emission_hex="#F082C8", emission_strength=2.2)
    star_m = make_pbr_mat("DreamStar", "#FFE8FA", roughness=0.1, emission_hex="#FFD4F6", emission_strength=3.6)
    mask_m = make_pbr_mat("DreamMask", "#F4ECF8", roughness=0.3, coat=0.35)
    dark_m = make_pbr_mat("DreamDark", "#1D0E2B", roughness=0.45)

    # Flowing starry twilight cloak
    body = _add_lathe("Body", [(0.08, 0.22), (0.44, 0.58), (0.46, 1.15), (0.36, 1.48), (0.18, 1.56)], 14, plum_m)
    body.parent = root
    add_crystal("DreamCore", 0.14, 0.36, 6, star_m, loc=(0, -0.44, 1.16)).parent = root

    head = _add_spirit_head(root, 1.84, mask_m, star_m, dark_m, rose_m,
                            head_scale=(0.44, 0.40, 0.44), eye_slant=0.06, eye_sx=0.13, eye_sz=0.075)
    # Feathered moth antennae curving gracefully
    for side in (-1, 1):
        ant = _add_blade(f"Antenna_{side}", 0.52, 0.10, 0.03, 0.14, rose_m,
                         loc=(side * 0.18, -0.05, 0.40), rot=(0.15, -0.75, 0 if side > 0 else math.pi))
        ant.parent = head

    # Wide layered 3D starlight moth wings
    wings = []
    for side in (-1, 1):
        wp = bpy.data.objects.new(f"MothWing_{side}", None); bpy.context.collection.objects.link(wp)
        wp.location = (side * 0.34, 0.14, 1.38); wp.parent = root
        top_w = _add_blade(f"TopWing_{side}", 1.05, 0.36, 0.04, 0.20, plum_m, loc=(0, 0, 0.14), rot=(0.15, -0.22, 0 if side > 0 else math.pi))
        bot_w = _add_blade(f"BotWing_{side}", 0.78, 0.26, 0.035, 0.14, rose_m, loc=(0, 0.02, -0.22), rot=(0.1, 0.38, 0 if side > 0 else math.pi))
        dot = add_icosphere(f"StarSpot_{side}", 0.09, 2, star_m, loc=(side * 0.58, 0.08, 0.22))
        top_w.parent = wp; bot_w.parent = wp; dot.parent = wp
        wings.append(wp)

    # Twin intersecting dream-rings halo
    halo = bpy.data.objects.new("Halo", None); bpy.context.collection.objects.link(halo)
    halo.location = (0, 0, 2.42); halo.parent = root
    add_torus("Ring1", 0.48, 0.03, 28, 6, rose_m, rot=(0.25, 0, 0)).parent = halo
    add_torus("Ring2", 0.34, 0.025, 24, 6, star_m, rot=(-0.35, 0.3, 0)).parent = halo

    _animate_and_export(root, head, wings, halo, "char_dream.glb")


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    build_bolt()
    build_river()
    build_earth()
    build_shade()
    build_green()
    build_thunder()
    build_ocean()
    build_dream()
    print("Built all 8 original mystical spirit characters!")


if __name__ == "__main__":
    main()
