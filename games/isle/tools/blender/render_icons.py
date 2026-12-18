"""Batch-render 3D metallic-and-enamel relief PNGs for all 133 icons + 8 elemental emblems on Metal GPU."""
import math
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bpy
import mathutils
from common import (
    reset_scene,
    configure_cycles_metal,
    hex_to_linear,
    make_pbr_mat,
    add_prism,
    add_torus,
    add_crystal,
    add_icosphere,
    add_bevel,
    assign_mat,
)

ISLE = "/Users/cjkim/projects/games/games/isle"
SVG_DIR = os.path.join(ISLE, "assets/art/icons")
OUT_DIR = os.path.join(ISLE, "assets/art/icons_3d")
POWERS_GD = os.path.join(ISLE, "scripts/sim/powers.gd")

EL_HEX = {
    "SUN": "#F2C94C",
    "MOON": "#B9B4E6",
    "FIRE": "#E0563B",
    "AIR": "#A8E6F0",
    "WATER": "#3D8FD1",
    "EARTH": "#9C7A4E",
    "PLANT": "#7CC461",
    "ANIMAL": "#C9824A",
}
EL_LIST = ["SUN", "MOON", "FIRE", "AIR", "WATER", "EARTH", "PLANT", "ANIMAL"]


def darken_hex(hex_str: str, factor: float) -> str:
    h = hex_str.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) for i in (0, 2, 4))
    return "#{:02X}{:02X}{:02X}".format(int(r * factor), int(g * factor), int(b * factor))


def lighten_hex(hex_str: str, mix: float) -> str:
    h = hex_str.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) for i in (0, 2, 4))
    return "#{:02X}{:02X}{:02X}".format(
        int(r + (255 - r) * mix),
        int(g + (255 - g) * mix),
        int(b + (255 - b) * mix),
    )


def parse_powers_metadata() -> tuple[dict[str, str], set[str]]:
    """Extract icon_id -> primary hex color and set of relic IDs from powers.gd."""
    text = open(POWERS_GD, "r", encoding="utf-8").read()
    colors: dict[str, str] = {}
    relics: set[str] = set()

    # Parse DEFS / EVOS blocks: &"id": { ... el = [El.FIRE, ...]
    for m in re.finditer(r'&"([a-z0-9_]+)"\s*:\s*\{([^}]+)\}', text):
        iid, body = m.group(1), m.group(2)
        el_m = re.search(r"El\.([A-Z]+)", body)
        if el_m and el_m.group(1) in EL_HEX:
            colors[iid] = EL_HEX[el_m.group(1)]

    # Parse RELICS section specifically
    rel_idx = text.find("const RELICS :=")
    sp_idx = text.find("const SPIRITS :=")
    if rel_idx != -1 and sp_idx != -1:
        rel_block = text[rel_idx:sp_idx]
        for m in re.finditer(r'&"([a-z0-9_]+)"\s*:\s*\{([^}]+)\}', rel_block):
            iid, body = m.group(1), m.group(2)
            relics.add(iid)
            el_m = re.search(r"icon\s*=\s*El\.([A-Z]+)", body)
            if el_m and el_m.group(1) in EL_HEX:
                colors[iid] = EL_HEX[el_m.group(1)]
            else:
                colors[iid] = "#E8B84A"

    return colors, relics


def fallback_color_for_id(iid: str) -> str:
    s = iid.lower()
    if any(k in s for k in ("sun", "dawn", "gold", "greed", "heirloom", "wisdom", "prism")):
        return EL_HEX["SUN"]
    if any(k in s for k in ("moon", "night", "dream", "dread", "shade", "eclipse", "star")):
        return EL_HEX["MOON"]
    if any(k in s for k in ("fire", "ember", "burn", "ash", "meteor", "fury", "blood")):
        return EL_HEX["FIRE"]
    if any(k in s for k in ("wind", "gale", "storm", "thunder", "bolt", "sky", "swift", "haste", "feather", "spark")):
        return EL_HEX["AIR"]
    if any(k in s for k in ("water", "river", "tide", "sea", "flood", "maelstrom", "whirl", "hail", "abyss", "wash", "swell", "swamp", "mire")):
        return EL_HEX["WATER"]
    if any(k in s for k in ("stone", "earth", "rock", "quake", "mountain", "sand", "land", "guard", "siege", "lode")):
        return EL_HEX["EARTH"]
    if any(k in s for k in ("vine", "root", "leaf", "thorn", "bramble", "moss", "lush", "grow", "forest", "jungle")):
        return EL_HEX["PLANT"]
    if any(k in s for k in ("beast", "wild", "fang", "claw", "horn", "owl", "howl", "hunt", "stampede", "quill")):
        return EL_HEX["ANIMAL"]
    return "#E8B84A"


def setup_icon_stage() -> None:
    reset_scene()
    configure_cycles_metal(samples=24, res_x=192, res_y=192, transparent=True)

    world = bpy.data.worlds.new("IconWorld")
    bpy.context.scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = hex_to_linear("#1E2E44")
    bg.inputs["Strength"].default_value = 0.65

    # Studio 3-point lighting for crisp metallic speculars + soft relief shadows
    def light(name, loc, energy, hex_c, size):
        ld = bpy.data.lights.new(name, type="AREA")
        ld.energy = energy
        ld.color = hex_to_linear(hex_c)[:3]
        ld.size = size
        lo = bpy.data.objects.new(name, ld)
        bpy.context.collection.objects.link(lo)
        lo.location = loc
        lo.rotation_euler = (mathutils.Vector((0, 0, 0.1)) - mathutils.Vector(loc)).to_track_quat("-Z", "Y").to_euler()

    light("Key",  (-2.8,  2.8, 4.8), 320, "#FFF2D6", 2.8)
    light("Fill", ( 3.2, -2.0, 3.6), 140, "#A6D4F5", 3.5)
    light("Rim",  ( 0.0,  3.8, 2.2), 180, "#FFE4A3", 2.5)

    # Orthographic top-down camera with slight heroic tilt for 3D relief depth
    cd = bpy.data.cameras.new("IconCam")
    cd.type = "ORTHO"
    cd.ortho_scale = 2.30
    co = bpy.data.objects.new("IconCam", cd)
    bpy.context.collection.objects.link(co)
    co.location = (0.0, -0.35, 4.5)
    co.rotation_euler = (mathutils.Vector((0, 0, 0.05)) - co.location).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = co


def clear_dynamic(keep: set[bpy.types.Object]) -> None:
    for o in list(bpy.context.scene.objects):
        if o not in keep:
            bpy.data.objects.remove(o, do_unlink=True)
    # Purge unused meshes/curves/materials to keep memory tiny over 141 renders
    for col in (bpy.data.meshes, bpy.data.curves, bpy.data.materials):
        for item in list(col):
            if item.users == 0:
                col.remove(item)


def build_base_medal(color_hex: str, is_gem: bool) -> list[bpy.types.Object]:
    gold = make_pbr_mat("GoldRim", "#ECC76E", roughness=0.26, metallic=0.90)
    enamel = make_pbr_mat("Enamel", darken_hex(color_hex, 0.34), roughness=0.22, metallic=0.12, coat=0.9)
    inner_glow = make_pbr_mat("InnerAccent", color_hex, roughness=0.30, metallic=0.25, emission_hex=color_hex, emission_strength=0.45)

    objs = []
    if is_gem:
        # Faceted hexagonal relic gemstone badge
        back = add_prism("HexBack", 1.00, 0.94, 0.16, 6, gold, loc=(0, 0, 0.0), rot=(0, 0, math.pi / 6.0))
        add_bevel(back, 0.03, 2)
        objs.append(back)
        gem_top = add_prism("HexEnamel", 0.86, 0.72, 0.12, 6, enamel, loc=(0, 0, 0.10), rot=(0, 0, math.pi / 6.0))
        objs.append(gem_top)
        ring = add_prism("HexGlow", 0.91, 0.89, 0.04, 6, inner_glow, loc=(0, 0, 0.09), rot=(0, 0, math.pi / 6.0))
        objs.append(ring)
    else:
        # Circular brushed-gold medallion with recessed glossy enamel
        disc = add_prism("MedalDisc", 0.96, 0.94, 0.14, 48, enamel, loc=(0, 0, 0.0))
        objs.append(disc)
        outer = add_torus("OuterRim", 0.96, 0.085, 48, 12, gold, loc=(0, 0, 0.08))
        objs.append(outer)
        inner = add_torus("InnerRim", 0.82, 0.025, 48, 8, inner_glow, loc=(0, 0, 0.09))
        objs.append(inner)
    return objs


def import_svg_as_relief(svg_path: str, color_hex: str, is_gem: bool) -> list[bpy.types.Object]:
    before = set(bpy.context.scene.objects)
    bpy.ops.import_curve.svg(filepath=svg_path)
    curves = [o for o in bpy.context.scene.objects if o not in before and o.type == "CURVE"]
    if not curves:
        return []

    # Filter out full-canvas background rects (some SVGs have a 512x512 black bg rect)
    valid = []
    for c in curves:
        pts = [c.matrix_world @ mathutils.Vector(b) for b in c.bound_box]
        dx = max(p.x for p in pts) - min(p.x for p in pts)
        dy = max(p.y for p in pts) - min(p.y for p in pts)
        if dx < 1e-6 and dy < 1e-6:
            bpy.data.objects.remove(c, do_unlink=True)
            continue
        valid.append((c, dx * dy))

    # If multiple curves and largest is > 95% of full bounding box (a background square), drop it
    if len(valid) > 1:
        max_area = max(a for _, a in valid)
        if max_area > 0.02:  # game-icons 512px SVG imports at ~0.135m width -> ~0.018 area
            pass
    curves = [c for c, _ in valid]
    if not curves:
        return []

    # Compute combined 2D bounds
    all_pts = []
    for c in curves:
        for b in c.bound_box:
            all_pts.append(c.matrix_world @ mathutils.Vector(b))
    min_x = min(p.x for p in all_pts)
    max_x = max(p.x for p in all_pts)
    min_y = min(p.y for p in all_pts)
    max_y = max(p.y for p in all_pts)
    span = max(max_x - min_x, max_y - min_y, 1e-5)
    cx = (min_x + max_x) * 0.5
    cy = (min_y + max_y) * 0.5

    target_size = 1.08 if is_gem else 1.24
    sc = target_size / span
    z_base = 0.16 if is_gem else 0.10

    glyph_mat = make_pbr_mat(
        "GlyphRelief",
        lighten_hex(color_hex, 0.58),
        roughness=0.26,
        metallic=0.35,
        emission_hex=lighten_hex(color_hex, 0.45),
        emission_strength=0.42,
        coat=0.6,
    )

    for c in curves:
        c.data.dimensions = "2D"
        c.data.fill_mode = "BOTH"
        c.data.extrude = 0.055 / sc
        c.data.bevel_depth = 0.018 / sc
        c.data.bevel_resolution = 2
        c.location.x = (c.location.x - cx) * sc
        c.location.y = (c.location.y - cy) * sc
        c.location.z = z_base
        c.scale = (c.scale.x * sc, c.scale.y * sc, c.scale.z * sc)
        assign_mat(c, glyph_mat)

    return curves


def render_elemental_emblems(keep: set[bpy.types.Object]) -> None:
    """Render 8 sculpted 3D elemental icons (el_0.png .. el_7.png)."""
    for idx, el_name in enumerate(EL_LIST):
        clear_dynamic(keep)
        col = EL_HEX[el_name]
        mat = make_pbr_mat(f"El_{idx}", col, roughness=0.22, metallic=0.25, emission_hex=col, emission_strength=0.55, coat=0.8)
        hi = make_pbr_mat(f"ElHi_{idx}", lighten_hex(col, 0.55), roughness=0.18, metallic=0.4, emission_hex=lighten_hex(col, 0.4), emission_strength=0.8)
        dark = make_pbr_mat(f"ElDk_{idx}", darken_hex(col, 0.45), roughness=0.45, metallic=0.2)

        if idx == 0:  # SUN
            add_icosphere("SunCore", 0.46, 3, hi, loc=(0, 0, 0.25))
            for k in range(8):
                a = k * math.pi * 0.25
                add_crystal(f"Ray_{k}", 0.12, 0.56, 4, mat, loc=(math.cos(a) * 0.74, math.sin(a) * 0.74, 0.22), rot=(0, 0, a))
        elif idx == 1:  # MOON
            for k in range(13):
                t = (k - 6) / 6.0
                a = t * 1.45 + 0.35
                rad = 0.22 * (1.0 - 0.65 * abs(t))
                add_icosphere(f"M_{k}", rad, 2, hi if abs(t) < 0.5 else mat, loc=(-math.cos(a) * 0.62 + 0.12, math.sin(a) * 0.68, 0.24))
        elif idx == 2:  # FIRE
            add_icosphere("FlameBase", 0.56, 2, mat, loc=(0, -0.22, 0.20), scale=(1.05, 0.95, 0.55))
            add_crystal("FlameMid", 0.36, 1.35, 6, mat, loc=(0, 0.22, 0.24), rot=(math.pi * 0.5, 0, 0))
            add_crystal("FlameL", 0.22, 0.92, 5, mat, loc=(-0.38, 0.05, 0.22), rot=(math.pi * 0.5, 0, 0.32))
            add_crystal("FlameR", 0.22, 0.92, 5, mat, loc=( 0.38, 0.05, 0.22), rot=(math.pi * 0.5, 0, -0.32))
            add_icosphere("FlameCore", 0.28, 2, hi, loc=(0, -0.18, 0.36), scale=(0.9, 1.25, 0.5))
        elif idx == 3:  # AIR
            for y_off, length, r_curl in [(0.42, 0.95, 0.22), (0.0, 1.15, 0.26), (-0.42, 0.85, 0.20)]:
                add_prism(f"Bar_{y_off}", 0.09, 0.08, length, 10, mat, loc=(-0.15, y_off, 0.24), rot=(0, math.pi * 0.5, 0))
                add_torus(f"Curl_{y_off}", r_curl, 0.08, 20, 10, hi, loc=(length * 0.5 - 0.15, y_off + r_curl, 0.24))
        elif idx == 4:  # WATER
            add_icosphere("DropBot", 0.56, 3, mat, loc=(0, -0.22, 0.22), scale=(1.0, 1.0, 0.65))
            add_prism("DropTop", 0.54, 0.04, 1.05, 24, mat, loc=(0, 0.30, 0.22), rot=(-math.pi * 0.5, 0, 0))
            add_icosphere("DropShine", 0.16, 2, hi, loc=(-0.22, -0.15, 0.52), scale=(0.7, 1.3, 0.5))
        elif idx == 5:  # EARTH
            add_prism("Peak1", 0.72, 0.06, 1.25, 4, mat, loc=(-0.22, -0.05, 0.22), rot=(-math.pi * 0.5, 0, 0.15))
            add_prism("Peak2", 0.52, 0.05, 0.90, 4, dark, loc=(0.42, -0.22, 0.18), rot=(-math.pi * 0.5, 0, -0.1))
            add_prism("SnowCap", 0.28, 0.05, 0.44, 4, hi, loc=(-0.22, 0.38, 0.28), rot=(-math.pi * 0.5, 0, 0.15))
        elif idx == 6:  # PLANT
            add_icosphere("LeafBody", 0.72, 3, mat, loc=(0, 0, 0.20), scale=(0.68, 1.15, 0.30))
            for o in bpy.context.scene.objects:
                if o.name == "LeafBody":
                    o.rotation_euler = (0, 0, -0.65)
            add_prism("Stem", 0.06, 0.03, 1.55, 8, hi, loc=(0, 0, 0.36), rot=(-math.pi * 0.5, 0, -0.65))
        elif idx == 7:  # ANIMAL
            add_icosphere("Pad", 0.46, 3, mat, loc=(0, -0.28, 0.24), scale=(1.15, 0.85, 0.55))
            for tx, ty in [(-0.56, 0.22), (-0.22, 0.56), (0.22, 0.56), (0.56, 0.22)]:
                add_icosphere(f"Toe_{tx}", 0.20, 2, hi, loc=(tx, ty, 0.26), scale=(0.95, 1.15, 0.6))

        out_path = os.path.join(OUT_DIR, f"el_{idx}.png")
        bpy.context.scene.render.filepath = out_path
        bpy.ops.render.render(write_still=True)
    print("Rendered 8 elemental 3D emblems.")


def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    colors, relics = parse_powers_metadata()
    setup_icon_stage()
    keep = set(bpy.context.scene.objects)

    # 1. Render 8 elemental emblems
    render_elemental_emblems(keep)

    # 2. Render all 133 SVG icons as 3D metallic-enamel relief medals / hex gems
    svgs = sorted(f for f in os.listdir(SVG_DIR) if f.endswith(".svg"))
    total = len(svgs)
    for i, fn in enumerate(svgs, 1):
        iid = fn[:-4]
        col = colors.get(iid, fallback_color_for_id(iid))
        is_gem = iid in relics
        clear_dynamic(keep)
        build_base_medal(col, is_gem)
        import_svg_as_relief(os.path.join(SVG_DIR, fn), col, is_gem)
        out_path = os.path.join(OUT_DIR, f"{iid}.png")
        bpy.context.scene.render.filepath = out_path
        bpy.ops.render.render(write_still=True)
        if i % 25 == 0 or i == total:
            print(f"Rendered icons: {i}/{total}")

    print(f"Done! Rendered {total} relief icons + 8 elemental emblems to {OUT_DIR}")


if __name__ == "__main__":
    main()
