"""Build 20 distinct low-poly 3D VFX meshes (.glb) for isle's skills.

All meshes are exported with clean outward normals and unit-scale proportions
so Godot's custom Fresnel / UV-scroll additive VFX shaders can tint and animate
them at 60fps on both desktop and WebGL (GL Compatibility).
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bpy
import bmesh
from common import (
    reset_scene,
    make_pbr_mat,
    add_prism,
    add_crystal,
    add_torus,
    add_icosphere,
    apply_modifiers_and_join,
    export_glb,
    assign_mat,
)

OUT = "/Users/cjkim/projects/games/games/isle/assets/models/vfx"


def _white_mat() -> bpy.types.Material:
    return make_pbr_mat("VfxWhite", "#FFFFFF", roughness=0.25, metallic=0.0, emission_hex="#FFFFFF", emission_strength=1.0)


def _export(objs: list[bpy.types.Object], name: str) -> None:
    joined = apply_modifiers_and_join(objs, name)
    bpy.ops.object.select_all(action="DESELECT")
    joined.select_set(True)
    bpy.context.view_layer.objects.active = joined
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    export_glb(os.path.join(OUT, f"{name}.glb"))


def _add_ribbon_arc(name: str, r_in: float, r_out: float, arc_rad: float, segs: int,
                    z_rise: float = 0.0, z_off: float = 0.0, mat=None) -> bpy.types.Object:
    """Create a tapered sweeping 3D crescent/slash ribbon lying in XY plane."""
    bm = bmesh.new()
    verts_in = []
    verts_out = []
    for i in range(segs + 1):
        t = i / float(segs)
        a = -arc_rad * 0.5 + arc_rad * t
        # Taper thickness at both ends like a sharp blade/wind ribbon
        taper = math.sin(t * math.pi)
        ri = r_in + (r_out - r_in) * (1.0 - taper) * 0.5
        ro = r_out - (r_out - r_in) * (1.0 - taper) * 0.15
        z = z_off + z_rise * t
        verts_in.append(bm.verts.new((math.cos(a) * ri, math.sin(a) * ri, z)))
        verts_out.append(bm.verts.new((math.cos(a) * ro, math.sin(a) * ro, z + 0.06 * taper)))
    for i in range(segs):
        bm.faces.new((verts_in[i], verts_out[i], verts_out[i + 1], verts_in[i + 1]))
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(obj)
    if mat:
        assign_mat(obj, mat)
    return obj


# ── 1. 8 ELEMENTAL PROJECTILES (pointing along +Z in Godot = -Y or +Y in Blender; glTF maps Blender -Y -> Godot +Z) ──

def build_projectiles() -> None:
    # Note: In glTF export (+Y up), Blender +Y becomes Godot -Z (forward in Godot looking_at!).
    # So authoring forward along Blender +Y makes `basis = Basis.looking_at(dir)` point the tip forward!

    # SUN: Radiant spearhead + 4 light fins
    reset_scene(); m = _white_mat(); objs = []
    objs.append(add_prism("Tip", 0.24, 0.01, 1.35, 6, m, loc=(0, 0.35, 0), rot=(-math.pi * 0.5, 0, 0)))
    objs.append(add_prism("Tail", 0.22, 0.02, 0.85, 6, m, loc=(0, -0.55, 0), rot=(math.pi * 0.5, 0, 0)))
    for k in range(4):
        a = k * math.pi * 0.5
        objs.append(add_crystal(f"Fin_{k}", 0.14, 0.55, 4, m, loc=(math.cos(a)*0.22, -0.15, math.sin(a)*0.22), rot=(0, a, math.pi*0.18)))
    _export(objs, "vfx_proj_sun")

    # MOON: Wide sweeping 3D crescent blade (horizontal slash!)
    reset_scene(); m = _white_mat(); objs = []
    objs.append(_add_ribbon_arc("Crescent1", 0.45, 1.15, math.pi * 0.95, 18, 0.0, 0.0, m))
    objs.append(_add_ribbon_arc("Crescent2", 0.62, 1.02, math.pi * 0.72, 14, 0.0, 0.10, m))
    for o in objs:
        o.rotation_euler = (0, 0, math.pi * 0.5)
    _export(objs, "vfx_proj_moon")

    # FIRE: Blazing faceted comet core + flame wake cone
    reset_scene(); m = _white_mat(); objs = []
    objs.append(add_icosphere("Core", 0.42, 2, m, loc=(0, 0.25, 0), scale=(1.0, 1.35, 0.9)))
    objs.append(add_prism("Wake", 0.38, 0.02, 1.45, 8, m, loc=(0, -0.60, 0), rot=(math.pi * 0.5, 0, 0)))
    for k in range(3):
        a = k * math.tau / 3.0
        objs.append(add_crystal(f"Tongue_{k}", 0.16, 0.70, 4, m, loc=(math.cos(a)*0.26, -0.18, math.sin(a)*0.26), rot=(math.pi*0.5, 0, a)))
    _export(objs, "vfx_proj_fire")

    # AIR: Wind-blade arrow + twin spiral ribbons
    reset_scene(); m = _white_mat(); objs = []
    objs.append(add_prism("Arrow", 0.18, 0.01, 1.50, 4, m, loc=(0, 0.20, 0), rot=(-math.pi * 0.5, 0, 0)))
    for s in (-1, 1):
        r = _add_ribbon_arc(f"Gust_{s}", 0.28, 0.52, math.pi * 1.1, 14, 0.6, -0.3, m)
        r.rotation_euler = (math.pi * 0.5, 0, 0 if s > 0 else math.pi)
        objs.append(r)
    _export(objs, "vfx_proj_air")

    # WATER: Curled 3D ocean wave crest!
    reset_scene(); m = _white_mat(); objs = []
    r1 = _add_ribbon_arc("WaveMain", 0.40, 1.15, math.pi * 0.85, 16, 0.0, 0.0, m)
    r1.rotation_euler = (0.35, 0, math.pi * 0.5)
    objs.append(r1)
    r2 = _add_ribbon_arc("WaveFoam", 0.78, 1.22, math.pi * 0.75, 14, 0.0, 0.22, m)
    r2.rotation_euler = (0.55, 0, math.pi * 0.5)
    objs.append(r2)
    objs.append(add_icosphere("DropL", 0.16, 1, m, loc=(-0.75, -0.1, 0.18)))
    objs.append(add_icosphere("DropR", 0.16, 1, m, loc=( 0.75, -0.1, 0.18)))
    _export(objs, "vfx_proj_water")

    # EARTH: Jagged spinning 3D boulder shard
    reset_scene(); m = _white_mat(); objs = []
    objs.append(add_icosphere("Rock", 0.48, 1, m, loc=(0, 0, 0), scale=(1.15, 1.25, 0.85)))
    for k in range(4):
        a = k * math.pi * 0.5 + 0.4
        objs.append(add_crystal(f"Shard_{k}", 0.18, 0.55, 4, m, loc=(math.cos(a)*0.34, math.sin(a)*0.34, 0.05), rot=(0.5, a, 0.3)))
    _export(objs, "vfx_proj_earth")

    # PLANT: Twisted thorn dart + leaf fins
    reset_scene(); m = _white_mat(); objs = []
    objs.append(add_prism("Thorn", 0.20, 0.01, 1.35, 5, m, loc=(0, 0.25, 0), rot=(-math.pi * 0.5, 0, 0)))
    for k in range(3):
        a = k * math.tau / 3.0
        objs.append(add_crystal(f"Leaf_{k}", 0.22, 0.65, 4, m, loc=(math.cos(a)*0.22, -0.15, math.sin(a)*0.22), rot=(math.pi*0.35, a, 0)))
    _export(objs, "vfx_proj_plant")

    # ANIMAL: Twin curved 3D claw slash arcs
    reset_scene(); m = _white_mat(); objs = []
    for offset, z_h in [(-0.22, 0.0), (0.0, 0.14), (0.22, 0.0)]:
        c = _add_ribbon_arc(f"Claw_{offset}", 0.48, 0.85, math.pi * 0.70, 12, 0.0, z_h, m)
        c.location.x = offset
        c.rotation_euler = (0.18, 0, math.pi * 0.5)
        objs.append(c)
    _export(objs, "vfx_proj_animal")


# ── 2. 4 DISTINCT STRIKE SPECTACLES ──

def build_strikes() -> None:
    # BOLT: Tall jagged 3D zigzag lightning pillar + ground branches
    reset_scene(); m = _white_mat(); objs = []
    pts = [(0, 0, 0.0), (0.35, -0.18, 2.2), (-0.42, 0.25, 4.6), (0.38, 0.15, 7.2), (-0.25, -0.20, 10.0), (0, 0, 13.0)]
    for i in range(len(pts) - 1):
        p0, p1 = pts[i], pts[i + 1]
        dx, dy, dz = p1[0]-p0[0], p1[1]-p0[1], p1[2]-p0[2]
        length = math.sqrt(dx*dx + dy*dy + dz*dz)
        mx, my, mz = (p0[0]+p1[0])*0.5, (p0[1]+p1[1])*0.5, (p0[2]+p1[2])*0.5
        seg = add_prism(f"Seg_{i}", 0.24 - i*0.02, 0.18 - i*0.015, length + 0.25, 5, m, loc=(mx, my, mz))
        # Tilt segment along vector
        seg.rotation_euler = (-math.atan2(dy, dz), math.atan2(dx, dz), 0)
        objs.append(seg)
    for k in range(5):
        a = k * math.tau / 5.0
        objs.append(add_prism(f"Arc_{k}", 0.12, 0.02, 1.45, 4, m, loc=(math.cos(a)*0.65, math.sin(a)*0.65, 0.22), rot=(math.pi*0.42, 0, a + math.pi*0.5)))
    _export(objs, "vfx_strike_bolt")

    # METEOR / STONE FIST: Giant faceted boulder + blazing entry cone + impact shards
    reset_scene(); m = _white_mat(); objs = []
    objs.append(add_icosphere("Boulder", 0.95, 1, m, loc=(0, 0, 0.85), scale=(1.1, 1.0, 0.95)))
    objs.append(add_prism("TrailCone", 0.92, 0.08, 3.8, 8, m, loc=(0, 0, 2.9)))
    for k in range(6):
        a = k * math.tau / 6.0
        objs.append(add_crystal(f"Chunk_{k}", 0.22, 0.65, 4, m, loc=(math.cos(a)*1.15, math.sin(a)*1.15, 0.35), rot=(0.55, 0, a)))
    _export(objs, "vfx_strike_meteor")

    # GEYSER / WASH AWAY: Spiraling 3D water column erupting upward + splash crown
    reset_scene(); m = _white_mat(); objs = []
    objs.append(add_prism("Core", 0.65, 0.42, 5.2, 12, m, loc=(0, 0, 2.6)))
    for k in range(4):
        z = 0.7 + k * 1.1
        r = _add_ribbon_arc(f"Spiral_{k}", 0.55 + k*0.08, 0.98 + k*0.10, math.pi * 1.45, 16, 0.75, z, m)
        r.rotation_euler = (0, 0, k * 1.4)
        objs.append(r)
    objs.append(add_torus("Crown", 1.05, 0.22, 18, 8, m, loc=(0, 0, 0.35)))
    _export(objs, "vfx_strike_geyser")

    # SPEAR / SUN FLARE: Tall golden radiant light lance plunging down + halo
    reset_scene(); m = _white_mat(); objs = []
    objs.append(add_prism("LanceTip", 0.48, 0.02, 2.0, 6, m, loc=(0, 0, 1.0), rot=(math.pi, 0, 0)))
    objs.append(add_prism("LanceShaft", 0.26, 0.44, 7.5, 6, m, loc=(0, 0, 5.6)))
    objs.append(add_torus("Halo", 1.25, 0.12, 24, 8, m, loc=(0, 0, 1.6)))
    _export(objs, "vfx_strike_spear")


# ── 3. 4 DISTINCT PERSISTENT 3D ZONES (unit radius = 1.0, scaled by zone.r in Godot!) ──

def build_zones() -> None:
    # THORNS: Ring of jagged 3D bramble spikes & curved vines
    reset_scene(); m = _white_mat(); objs = []
    objs.append(add_torus("BaseRing", 0.96, 0.05, 24, 6, m, loc=(0, 0, 0.05)))
    for k in range(12):
        a = k * math.tau / 12.0
        r = 0.88 if k % 2 == 0 else 0.55
        h = 0.72 if k % 2 == 0 else 0.52
        objs.append(add_prism(f"Thorn_{k}", 0.11, 0.01, h, 4, m,
                              loc=(math.cos(a)*r, math.sin(a)*r, h*0.42),
                              rot=(math.sin(a)*0.32, -math.cos(a)*0.32, a)))
    _export(objs, "vfx_zone_thorns")

    # WHIRLPOOL: Multi-ring 3D spiraling water vortex
    reset_scene(); m = _white_mat(); objs = []
    for k in range(3):
        rad = 0.35 + k * 0.28
        arc = _add_ribbon_arc(f"Swirl_{k}", rad, rad + 0.16, math.pi * 1.4, 18, 0.18, 0.06 + k * 0.08, m)
        arc.rotation_euler = (0, 0, k * 2.1)
        objs.append(arc)
    objs.append(add_torus("RimFoam", 0.98, 0.06, 28, 6, m, loc=(0, 0, 0.08)))
    _export(objs, "vfx_zone_whirlpool")

    # SHADOW VEIL: Eerie rising dark-flame pillars + crescent shards
    reset_scene(); m = _white_mat(); objs = []
    objs.append(add_torus("DarkRing", 0.95, 0.06, 24, 6, m, loc=(0, 0, 0.06)))
    for k in range(8):
        a = k * math.tau / 8.0
        objs.append(add_crystal(f"Wisp_{k}", 0.14, 0.95 if k % 2 == 0 else 0.65, 5, m,
                                loc=(math.cos(a)*0.82, math.sin(a)*0.82, 0.45),
                                rot=(0.15, 0.15, a)))
    _export(objs, "vfx_zone_shadow")

    # LAVA / FIRE ZONE: Molten outer ring + rising jagged flame tongues
    reset_scene(); m = _white_mat(); objs = []
    objs.append(add_torus("MagmaRing", 0.96, 0.09, 20, 6, m, loc=(0, 0, 0.07)))
    for k in range(10):
        a = k * math.tau / 10.0
        r = 0.78 if k % 2 == 0 else 0.40
        objs.append(add_prism(f"Flame_{k}", 0.16, 0.02, 0.85 if k % 2 == 0 else 0.55, 5, m,
                              loc=(math.cos(a)*r, math.sin(a)*r, 0.38)))
    _export(objs, "vfx_zone_lava")


# ── 4. 4 VOLUMETRIC BURSTS / PULSES / AURAS (unit radius = 1.0) ──

def build_bursts_and_auras() -> None:
    # DOME: Hemisphere shockwave dome (upper half of UV sphere)
    reset_scene(); m = _white_mat()
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=12, radius=1.0, location=(0, 0, 0))
    dome = bpy.context.active_object
    bm = bmesh.new()
    bm.from_mesh(dome.data)
    to_del = [v for v in bm.verts if v.co.z < -0.02]
    bmesh.ops.delete(bm, geom=to_del, context="VERTS")
    bm.to_mesh(dome.data)
    bm.free()
    assign_mat(dome, m)
    _export([dome], "vfx_dome")

    # SLASH RING: Multi-blade sweeping 3D cyclone/slash wave (for Gale / Bursts)
    reset_scene(); m = _white_mat(); objs = []
    for k in range(3):
        a = k * math.tau / 3.0
        r = _add_ribbon_arc(f"Blade_{k}", 0.55, 1.05, math.pi * 0.55, 12, 0.18, 0.15 + k * 0.08, m)
        r.rotation_euler = (0.12, 0, a)
        objs.append(r)
    _export(objs, "vfx_slash_ring")

    # ROOTS / STONE WALL: Ring of erupting jagged spires (for Mountain Wall / Root Hold / Earth Slam)
    reset_scene(); m = _white_mat(); objs = []
    for k in range(10):
        a = k * math.tau / 10.0
        objs.append(add_prism(f"Spire_{k}", 0.18, 0.03, 0.95 if k % 2 == 0 else 0.68, 5, m,
                              loc=(math.cos(a)*0.92, math.sin(a)*0.92, 0.42),
                              rot=(-math.sin(a)*0.22, math.cos(a)*0.22, a)))
    _export(objs, "vfx_roots")

    # AURA ORBIT: 6 orbiting 3D elemental shards + thin energy ring (for Quake / Deep Tremor / Auras)
    reset_scene(); m = _white_mat(); objs = []
    objs.append(add_torus("OrbitRing", 0.98, 0.035, 32, 6, m, loc=(0, 0, 0.35)))
    for k in range(6):
        a = k * math.tau / 6.0
        objs.append(add_crystal(f"Orb_{k}", 0.11, 0.36, 4, m,
                                loc=(math.cos(a)*0.98, math.sin(a)*0.98, 0.42),
                                rot=(0.3, 0, a)))
    _export(objs, "vfx_aura_orbit")


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    build_projectiles()
    build_strikes()
    build_zones()
    build_bursts_and_auras()
    print(f"Built 20 3D VFX meshes in {OUT}")


if __name__ == "__main__":
    main()
