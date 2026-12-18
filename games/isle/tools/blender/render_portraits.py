"""Pre-render 8 spirit portraits and the title screen hero diorama using Cycles Metal GPU."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bpy
import mathutils
from common import (
    reset_scene,
    configure_cycles_metal,
    hex_to_linear,
    make_pbr_mat,
    make_stone_mat,
    add_prism,
    add_torus,
    add_crystal,
    add_icosphere,
)

MODELS = "/Users/cjkim/projects/games/games/isle/assets/models"
OUT = "/Users/cjkim/projects/games/games/isle/assets/art/portraits"

# (id, animal_glb, crest_glb, primary, secondary, scale, crest_z_offset)
SPIRITS = [
    ("bolt",    "animals/StellersSeaEagle.glb", "custom/spirit_bolt.glb",    "#5FD3E0", "#F2C94C", 0.92, -0.55),
    ("river",   "animals/SeaOtter.glb",         "custom/spirit_river.glb",   "#3D7FE0", "#F2C94C", 0.92, -0.45),
    ("earth",   "animals/SunBear.glb",          "custom/spirit_earth.glb",   "#D9A85B", "#7CC461", 0.94, -0.45),
    ("shade",   "animals/BlackWolf.glb",        "custom/spirit_shade.glb",   "#9C86E8", "#E0563B", 0.90, -0.55),
    ("green",   "animals/Boar.glb",             "custom/spirit_green.glb",   "#5DBB4A", "#F2C94C", 0.96, -0.35),
    ("thunder", "animals/SacredIbis.glb",       "custom/spirit_thunder.glb", "#E8C547", "#E0563B", 0.92, -0.40),
    ("ocean",   "animals/Axolotl.glb",          "custom/spirit_ocean.glb",   "#2BB3A3", "#9C86E8", 0.92, -0.55),
    ("dream",   "animals/Owl.glb",              "custom/spirit_dream.glb",   "#E07BB8", "#B9B4E6", 0.94, -0.35),
]


def _set_idle_pose(added_objs: list[bpy.types.Object]) -> None:
    """Switch imported Gobkit armatures to the 'idle' action (glTF import may default to 'dead')."""
    idle_act = None
    for act in bpy.data.actions:
        if act.name.lower() == "idle" or act.name.lower().startswith("idle"):
            idle_act = act
            break
    for o in added_objs:
        if o.type == "ARMATURE":
            if o.animation_data:
                if idle_act is not None:
                    o.animation_data.action = idle_act
                    # Clear NLA tracks that might override active action
                    for tr in list(o.animation_data.nla_tracks):
                        o.animation_data.nla_tracks.remove(tr)
                else:
                    # Fallback: rest pose if no idle action (e.g. Boar)
                    o.animation_data_clear()
    bpy.context.scene.frame_set(1)
    bpy.context.view_layer.update()


def import_spirit_bundle(
    animal_rel: str,
    crest_rel: str,
    accent_hex: str,
    loc=(0, 0, 0),
    rot_z: float = 0.0,
    scale: float = 1.0,
    crest_z_offset: float = -0.45,
) -> bpy.types.Object:
    parent = bpy.data.objects.new(f"Spirit_{os.path.basename(animal_rel)}", None)
    bpy.context.collection.objects.link(parent)
    parent.location = loc
    parent.rotation_euler = (0, 0, rot_z)
    parent.scale = (scale, scale, scale)

    before_acts = set(bpy.data.actions)
    before = set(bpy.context.scene.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(MODELS, animal_rel))
    added = [o for o in bpy.context.scene.objects if o not in before]
    new_acts = [a for a in bpy.data.actions if a not in before_acts]

    idle_act = next((a for a in new_acts if a.name.lower().startswith("idle")), None)
    for o in added:
        if o.type == "MESH" and "icosphere" in o.name.lower():
            bpy.data.objects.remove(o, do_unlink=True)
            continue
        if o.type == "ARMATURE" and o.animation_data and idle_act is not None:
            for tr in list(o.animation_data.nla_tracks):
                o.animation_data.nla_tracks.remove(tr)
            o.animation_data.action = idle_act
            if idle_act.slots:
                o.animation_data.action_slot = idle_act.slots[0]
        if o.parent is None:
            o.parent = parent
        if o.type == "MESH":
            for slot in o.material_slots:
                if slot.material and slot.material.use_nodes:
                    bsdf = slot.material.node_tree.nodes.get("Principled BSDF")
                    if bsdf:
                        bsdf.inputs["Roughness"].default_value = 0.62
                        if "Sheen Weight" in bsdf.inputs:
                            bsdf.inputs["Sheen Weight"].default_value = 0.35
                            bsdf.inputs["Sheen Tint"].default_value = hex_to_linear(accent_hex)

    before2 = set(bpy.context.scene.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(MODELS, crest_rel))
    for o in bpy.context.scene.objects:
        if o not in before2 and o.parent is None:
            o.parent = parent
            o.location.z += crest_z_offset

    bpy.context.scene.frame_set(1)
    bpy.context.view_layer.update()
    return parent


def setup_world(bg_hex: str = "#162436", strength: float = 0.55) -> None:
    world = bpy.data.worlds.new("World")
    bpy.context.scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = hex_to_linear(bg_hex)
    bg.inputs["Strength"].default_value = strength


def add_area_light(name: str, loc, target, energy: float, color_hex: str, size: float = 4.0) -> bpy.types.Object:
    ldata = bpy.data.lights.new(name=name, type="AREA")
    ldata.energy = energy
    ldata.color = hex_to_linear(color_hex)[:3]
    ldata.size = size
    lobj = bpy.data.objects.new(name=name, object_data=ldata)
    bpy.context.collection.objects.link(lobj)
    lobj.location = loc
    direction = mathutils.Vector(target) - mathutils.Vector(loc)
    lobj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    return lobj


def add_camera(loc, target, lens: float = 50.0) -> bpy.types.Object:
    cdata = bpy.data.cameras.new("Camera")
    cdata.lens = lens
    cobj = bpy.data.objects.new("Camera", cdata)
    bpy.context.collection.objects.link(cobj)
    cobj.location = loc
    direction = mathutils.Vector(target) - mathutils.Vector(loc)
    cobj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = cobj
    return cobj


def render_single_portrait(sid: str, animal_rel: str, crest_rel: str, primary: str, secondary: str, sc: float, cz: float) -> None:
    reset_scene()
    configure_cycles_metal(samples=64, res_x=640, res_y=640, transparent=True)
    setup_world("#1E324B", strength=0.52)

    # Spirit + elemental crest facing camera at 3/4 heroic angle
    import_spirit_bundle(animal_rel, crest_rel, primary, loc=(0, 0, 0.25), rot_z=0.36, scale=sc, crest_z_offset=cz)

    # Sculpted island stone pedestal + glowing elemental ring + floating shards
    rock = make_stone_mat("PedestalRock", "#524F48", roughness=0.88)
    moss = make_pbr_mat("PedestalMoss", "#457848", roughness=0.92)
    glow = make_pbr_mat("RingGlow", primary, roughness=0.2, emission_hex=primary, emission_strength=3.0)
    glow2 = make_pbr_mat("OrbGlow", secondary, roughness=0.18, emission_hex=secondary, emission_strength=2.2)

    add_prism("BaseRock", 2.75, 2.30, 0.62, 9, rock, loc=(0, 0, -0.05))
    add_prism("SubRock", 2.05, 2.65, 0.55, 7, rock, loc=(0, 0, -0.58), rot=(0, 0, 0.3))
    add_torus("PedestalRing", 2.38, 0.08, 36, 10, glow, loc=(0, 0, 0.27))

    for i in range(5):
        a = i * 2.0 * math.pi / 5.0 + 0.4
        add_icosphere(f"Moss_{i}", 0.40, 1, moss, loc=(math.cos(a) * 2.05, math.sin(a) * 2.05, 0.24), scale=(1.2, 0.9, 0.45))

    for i in range(6):
        a = i * math.pi / 3.0 + 0.25
        r = 2.60 + (i % 2) * 0.35
        z = 1.0 + (i % 3) * 1.1
        add_crystal(f"Shard_{i}", 0.13 if i % 2 == 0 else 0.09, 0.42 if i % 2 == 0 else 0.28, 5,
                    glow if i % 2 == 0 else glow2, loc=(math.cos(a) * r, math.sin(a) * r, z))

    # 3-point hero lighting
    add_area_light("KeySun",    (5.5, -7.5, 7.5), (0, 0, 2.2), energy=1100, color_hex="#FFE8C2", size=5.0)
    add_area_light("RimEl",     (-5.0, 5.5, 5.5), (0, 0, 2.5), energy=1300, color_hex=primary, size=4.5)
    add_area_light("FillSea",   (-6.5, -5.0, 3.2), (0, 0, 2.0), energy=360, color_hex="#82C6EE", size=5.5)
    add_area_light("UnderGlow", (0.0, -2.0, 0.7), (0, 0, 2.3), energy=220, color_hex=primary, size=2.8)

    add_camera(loc=(0.0, -13.2, 4.3), target=(0.0, 0.0, 2.15), lens=48.0)

    out_path = os.path.join(OUT, f"spirit_{sid}.png")
    bpy.context.scene.render.filepath = out_path
    bpy.ops.render.render(write_still=True)
    print("Rendered portrait:", out_path)


def render_title_diorama() -> None:
    reset_scene()
    configure_cycles_metal(samples=72, res_x=1280, res_y=820, transparent=True)
    setup_world("#1C304A", strength=0.55)

    # Sculpted two-tier miniature island cliff
    rock = make_stone_mat("CliffRock", "#545049", roughness=0.88)
    grass = make_pbr_mat("CliffGrass", "#4D8546", roughness=0.90)
    sand = make_pbr_mat("CliffSand", "#C4AC7E", roughness=0.88)
    glow = make_pbr_mat("TotemRing", "#5FD3E0", roughness=0.2, emission_hex="#5FD3E0", emission_strength=3.0)

    add_prism("LowerIsle", 10.6, 9.6, 1.4, 12, rock, loc=(0, 0.5, -0.7))
    add_prism("SandRim", 9.65, 9.3, 0.25, 12, sand, loc=(0, 0.5, 0.05))
    add_prism("UpperTier", 7.4, 6.6, 1.4, 10, rock, loc=(0, 2.2, 0.75))
    add_prism("GrassTop", 6.65, 6.4, 0.22, 10, grass, loc=(0, 2.2, 1.50))
    add_torus("SacredRing", 4.5, 0.09, 48, 8, glow, loc=(0, 2.2, 1.65))

    # Central glowing spirit totem at the summit
    before_t = set(bpy.context.scene.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(MODELS, "custom/totem.glb"))
    for o in bpy.context.scene.objects:
        if o not in before_t:
            o.location = (0, 3.0, 1.6)
            o.scale = (2.1, 2.1, 2.1)
    before_g = set(bpy.context.scene.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(MODELS, "custom/totem_gem.glb"))
    for o in bpy.context.scene.objects:
        if o not in before_g:
            o.location = (0, 3.0, 6.5)
            o.scale = (2.3, 2.3, 2.3)

    # Front arc (lower tier, z=0.18) & back arc (upper tier, z=1.60)
    placements = [
        # Front 4: bolt, river, earth, shade
        (SPIRITS[0], (-5.2, -2.1, 0.18),  0.42, 0.84),
        (SPIRITS[1], (-1.8, -2.9, 0.18),  0.15, 0.84),
        (SPIRITS[2], ( 1.8, -2.9, 0.18), -0.15, 0.86),
        (SPIRITS[3], ( 5.2, -2.1, 0.18), -0.42, 0.84),
        # Back 4: green, thunder, ocean, dream
        (SPIRITS[4], (-4.5,  1.5, 1.60),  0.34, 0.80),
        (SPIRITS[5], (-1.7,  2.1, 1.60),  0.12, 0.80),
        (SPIRITS[6], ( 1.7,  2.1, 1.60), -0.12, 0.82),
        (SPIRITS[7], ( 4.5,  1.5, 1.60), -0.34, 0.80),
    ]
    for sp, pos, rz, sc in placements:
        sid, anim_rel, crest_rel, col1, col2, _, cz = sp
        import_spirit_bundle(anim_rel, crest_rel, col1, loc=pos, rot_z=rz, scale=sc, crest_z_offset=cz)

    # Hero golden-hour lighting
    add_area_light("SunKey",   (12.0, -15.0, 16.0), (0, 0.5, 3.0), energy=7500, color_hex="#FFE2AD", size=10.0)
    add_area_light("CyanRim",  (-12.0, 12.0, 12.0), (0, 0.5, 3.2), energy=4500, color_hex="#5FD3E0", size=8.0)
    add_area_light("WarmRim",  ( 10.0, 10.0, 10.0), (0, 0.5, 3.0), energy=2800, color_hex="#F2B85A", size=7.0)
    add_area_light("SeaFill",  (-10.0, -12.0, 5.5), (0, 0.0, 2.5), energy=1500, color_hex="#68B5E0", size=9.0)

    add_camera(loc=(0.0, -24.5, 9.6), target=(0.0, 0.6, 2.9), lens=44.0)

    out_path = os.path.join(OUT, "title_spirits.png")
    bpy.context.scene.render.filepath = out_path
    bpy.ops.render.render(write_still=True)
    print("Rendered title diorama:", out_path)


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    for sp in SPIRITS:
        render_single_portrait(*sp)
    render_title_diorama()


if __name__ == "__main__":
    main()
