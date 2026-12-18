"""Generate custom low-poly stylized 3D .glb assets for Wrath of the Isle."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bpy
import bmesh
import mathutils
from common import (
    reset_scene,
    make_pbr_mat,
    make_stone_mat,
    add_bevel,
    apply_modifiers_and_join,
    export_glb,
    add_prism,
    add_box,
    add_crystal,
    add_torus,
    add_icosphere,
    add_mesh_from_bmesh,
)

OUT_DIR = "/Users/cjkim/projects/games/games/isle/assets/models/custom"


def build_totem() -> None:
    reset_scene()
    basalt = make_stone_mat("Basalt", "#57544D", roughness=0.86)
    stone = make_stone_mat("CarvedStone", "#7D786E", roughness=0.82)
    moss = make_pbr_mat("Moss", "#4B7A43", roughness=0.92)
    rune = make_pbr_mat("RuneGlow", "#5FD3E0", roughness=0.3, emission_hex="#5FD3E0", emission_strength=2.2)
    gold = make_pbr_mat("AntiqueGold", "#D4A84B", roughness=0.35, metallic=0.82)

    parts = []
    # Stepped octagonal pedestal
    p1 = add_prism("Base1", 0.62, 0.54, 0.22, 8, basalt, loc=(0, 0, 0.11))
    add_bevel(p1, 0.025, 2)
    parts.append(p1)
    p2 = add_prism("Base2", 0.48, 0.40, 0.20, 8, stone, loc=(0, 0, 0.30))
    add_bevel(p2, 0.02, 2)
    parts.append(p2)

    # Moss patches around base
    for i in range(4):
        a = i * math.pi * 0.5 + 0.3
        parts.append(add_icosphere(f"Moss_{i}", 0.14, 1, moss, loc=(math.cos(a) * 0.44, math.sin(a) * 0.44, 0.18), scale=(1.2, 0.9, 0.55)))

    # Tapered carved shaft
    shaft = add_prism("Shaft", 0.33, 0.23, 1.18, 8, stone, loc=(0, 0, 0.96))
    add_bevel(shaft, 0.02, 1)
    parts.append(shaft)

    # Carved collar rings + glowing rune bands
    for z_pos, r_col in [(0.62, 0.33), (1.15, 0.28)]:
        parts.append(add_torus(f"Collar_{z_pos}", r_col, 0.032, 16, 8, basalt, loc=(0, 0, z_pos)))
    parts.append(add_torus("RuneRing", 0.295, 0.024, 20, 8, rune, loc=(0, 0, 0.88)))

    # Four vertical rune inlays on cardinal faces
    for i in range(4):
        a = i * math.pi * 0.5
        parts.append(add_box(f"RuneBar_{i}", (0.04, 0.05, 0.44), rune, loc=(math.cos(a) * 0.28, math.sin(a) * 0.28, 0.90), rot=(0, 0, a)))

    # Flared carved crown capital + 4 corner prongs cradling the floating crystal
    cap = add_prism("Capital", 0.24, 0.42, 0.30, 8, basalt, loc=(0, 0, 1.68))
    add_bevel(cap, 0.025, 2)
    parts.append(cap)
    parts.append(add_torus("CrownGold", 0.36, 0.026, 20, 8, gold, loc=(0, 0, 1.82)))
    for i in range(4):
        a = i * math.pi * 0.5 + math.pi * 0.25
        prong = add_prism(f"Prong_{i}", 0.08, 0.03, 0.34, 5, stone, loc=(math.cos(a) * 0.34, math.sin(a) * 0.34, 1.94), rot=(math.sin(a) * 0.22, -math.cos(a) * 0.22, a))
        parts.append(prong)

    apply_modifiers_and_join(parts, "Totem")
    export_glb(os.path.join(OUT_DIR, "totem.glb"))


def build_totem_gem() -> None:
    reset_scene()
    gem = make_pbr_mat("SpiritGem", "#7EF2FF", roughness=0.12, metallic=0.1, emission_hex="#5FD3E0", emission_strength=2.8, coat=0.8)
    gold = make_pbr_mat("GemGold", "#F2C94C", roughness=0.28, metallic=0.88)

    parts = [
        add_crystal("CoreCrystal", 0.24, 0.62, 6, gem, loc=(0, 0, 0)),
        add_torus("GemHalo", 0.34, 0.022, 24, 8, gold, loc=(0, 0, 0), rot=(0.45, 0.3, 0)),
    ]
    apply_modifiers_and_join(parts, "TotemGem")
    export_glb(os.path.join(OUT_DIR, "totem_gem.glb"))


def build_chest(curse: bool = False) -> None:
    reset_scene()
    if curse:
        body_mat = make_stone_mat("Obsidian", "#2E1C42", roughness=0.45)
        band_mat = make_pbr_mat("DarkIron", "#4A3E5C", roughness=0.4, metallic=0.82)
        gem_mat = make_pbr_mat("CurseGem", "#C97BFF", roughness=0.15, emission_hex="#B05CFF", emission_strength=3.0)
        fname = "chest_curse.glb"
    else:
        body_mat = make_pbr_mat("OakWood", "#7A4820", roughness=0.72)
        band_mat = make_pbr_mat("ForgedGold", "#E8B948", roughness=0.3, metallic=0.86)
        gem_mat = make_pbr_mat("AmberGem", "#FFE27A", roughness=0.12, emission_hex="#F2C94C", emission_strength=2.4)
        fname = "chest_gold.glb"

    parts = []
    # Main tapered chest body
    body = add_box("Body", (1.06, 0.70, 0.56), body_mat, loc=(0, 0, 0.28))
    add_bevel(body, 0.03, 2)
    parts.append(body)

    # Curved barrel-vault lid (half cylinder along X)
    lid = add_prism("Lid", 0.36, 0.36, 1.08, 12, body_mat, loc=(0, 0, 0.58), rot=(0, math.pi * 0.5, 0))
    lid.scale = (0.72, 1.0, 1.0)
    parts.append(lid)

    # Metal straps across body & lid
    for sx in (-0.42, 0.0, 0.42):
        strap = add_box(f"StrapB_{sx}", (0.09, 0.75, 0.60), band_mat, loc=(sx, 0, 0.30))
        add_bevel(strap, 0.015, 1)
        parts.append(strap)
        ring = add_prism(f"StrapL_{sx}", 0.39, 0.39, 0.09, 12, band_mat, loc=(sx, 0, 0.58), rot=(0, math.pi * 0.5, 0))
        ring.scale = (0.74, 1.0, 1.0)
        parts.append(ring)

    # Horizontal rim band
    rim = add_box("RimBand", (1.12, 0.76, 0.08), band_mat, loc=(0, 0, 0.56))
    add_bevel(rim, 0.015, 1)
    parts.append(rim)

    # Front clasp + glowing jewel
    clasp = add_box("Clasp", (0.22, 0.10, 0.26), band_mat, loc=(0, -0.38, 0.50))
    add_bevel(clasp, 0.02, 1)
    parts.append(clasp)
    parts.append(add_crystal("KeyGem", 0.08, 0.18, 6, gem_mat, loc=(0, -0.44, 0.50), rot=(math.pi * 0.5, 0, 0)))

    if curse:
        # Jagged obsidian spikes on corners
        for sx in (-0.46, 0.46):
            for sy in (-0.28, 0.28):
                parts.append(add_crystal(f"Spike_{sx}_{sy}", 0.08, 0.42, 5, gem_mat, loc=(sx, sy, 0.86), rot=(sy * 0.8, -sx * 0.4, 0)))

    apply_modifiers_and_join(parts, "Chest")
    export_glb(os.path.join(OUT_DIR, fname))


def build_altar() -> None:
    reset_scene()
    basalt = make_stone_mat("AltarBase", "#6E6A60", roughness=0.86)
    stone = make_stone_mat("MenhirStone", "#9C968A", roughness=0.82)
    gold = make_pbr_mat("AltarGold", "#E5BA54", roughness=0.32, metallic=0.85)
    glow = make_pbr_mat("SunCore", "#FFF0A6", roughness=0.15, emission_hex="#F2C94C", emission_strength=2.8)

    parts = []
    # Two-tier octagonal dais
    d1 = add_prism("Dais1", 1.72, 1.56, 0.20, 8, basalt, loc=(0, 0, 0.10))
    add_bevel(d1, 0.03, 2)
    parts.append(d1)
    d2 = add_prism("Dais2", 1.24, 1.10, 0.18, 8, stone, loc=(0, 0, 0.28))
    add_bevel(d2, 0.025, 2)
    parts.append(d2)

    # Central offering basin + hovering sun crystal
    basin = add_prism("Basin", 0.45, 0.62, 0.44, 8, basalt, loc=(0, 0, 0.56))
    add_bevel(basin, 0.025, 2)
    parts.append(basin)
    parts.append(add_torus("BasinRim", 0.56, 0.04, 20, 8, gold, loc=(0, 0, 0.78)))
    parts.append(add_crystal("SunCrystal", 0.26, 0.58, 8, glow, loc=(0, 0, 1.22)))

    # 4 leaning rune menhirs around the dais
    for k in range(4):
        a = k * math.pi * 0.5 + 0.4
        h = 1.65 + 0.28 * (k % 2)
        cx, cy = math.cos(a) * 1.32, math.sin(a) * 1.32
        menhir = add_prism(f"Menhir_{k}", 0.26, 0.16, h, 5, stone, loc=(cx, cy, h * 0.5 + 0.08), rot=(math.sin(a) * 0.1, -math.cos(a) * 0.1, a))
        add_bevel(menhir, 0.02, 1)
        parts.append(menhir)
        parts.append(add_torus(f"MenhirBand_{k}", 0.21, 0.022, 12, 6, glow, loc=(cx * 0.98, cy * 0.98, h * 0.62), rot=(math.sin(a) * 0.1, -math.cos(a) * 0.1, a)))

    apply_modifiers_and_join(parts, "Altar")
    export_glb(os.path.join(OUT_DIR, "altar.glb"))


def build_boss_crest() -> None:
    """Crown + horned helm + spiked pauldrons + war banner sized for Kenney mini character-knight (height ~0.78m)."""
    reset_scene()
    gold = make_pbr_mat("BossGold", "#F2C230", roughness=0.28, metallic=0.88)
    iron = make_pbr_mat("BossIron", "#3B3740", roughness=0.38, metallic=0.85)
    crimson = make_pbr_mat("BossCrimson", "#B82534", roughness=0.55)
    glow = make_pbr_mat("BossGlow", "#FF8A3D", roughness=0.2, emission_hex="#FF6A2B", emission_strength=2.2)

    parts = []
    # Crown ring on top of knight's head (z ~ 0.72)
    parts.append(add_torus("CrownBand", 0.18, 0.025, 20, 8, gold, loc=(0, 0, 0.73)))
    for i in range(6):
        a = i * math.pi / 3.0
        parts.append(add_crystal(f"CrownSpike_{i}", 0.032, 0.15 if i % 2 == 0 else 0.10, 4, gold, loc=(math.cos(a) * 0.18, math.sin(a) * 0.18, 0.80)))

    # Sweeping horns on helm
    for side in (-1, 1):
        parts.append(add_prism(f"HornA_{side}", 0.045, 0.025, 0.22, 6, iron, loc=(side * 0.20, 0.0, 0.74), rot=(0, side * 0.95, 0)))
        parts.append(add_prism(f"HornB_{side}", 0.026, 0.008, 0.20, 6, gold, loc=(side * 0.32, 0.0, 0.86), rot=(0, side * 0.35, 0)))

    # Spiked pauldrons on shoulders (z ~ 0.45, x ~ ±0.24)
    for side in (-1, 1):
        parts.append(add_icosphere(f"Pauldron_{side}", 0.11, 1, iron, loc=(side * 0.24, 0.0, 0.46), scale=(1.2, 1.0, 0.85)))
        parts.append(add_crystal(f"ShoulderSpike_{side}", 0.035, 0.16, 4, gold, loc=(side * 0.31, 0.0, 0.54), rot=(0, side * 0.6, 0)))

    # Back war banner pole + crimson standard (behind character, y ~ +0.18 in Blender)
    parts.append(add_prism("Pole", 0.018, 0.014, 0.95, 6, iron, loc=(0.0, 0.18, 0.72)))
    parts.append(add_prism("Crossbar", 0.016, 0.016, 0.44, 6, gold, loc=(0.0, 0.18, 1.12), rot=(0, math.pi * 0.5, 0)))
    banner = add_box("Banner", (0.38, 0.025, 0.46), crimson, loc=(0.0, 0.19, 0.88))
    parts.append(banner)
    parts.append(add_crystal("Finial", 0.055, 0.16, 4, glow, loc=(0.0, 0.18, 1.24)))

    apply_modifiers_and_join(parts, "BossCrest")
    export_glb(os.path.join(OUT_DIR, "boss_crest.glb"))


def build_spirit_crests() -> None:
    """Build 8 distinct elemental crowns/halos/crests in Gobkit animal local space (z ~ 3.6..4.9)."""
    # 1. bolt (StellersSeaEagle) — jagged cyan-gold lightning crown & orbiting storm shards
    reset_scene()
    cyan = make_pbr_mat("BoltCyan", "#70EFFF", roughness=0.18, emission_hex="#5FD3E0", emission_strength=2.8)
    gold = make_pbr_mat("BoltGold", "#F5D260", roughness=0.28, metallic=0.85)
    parts = [add_torus("Halo", 1.15, 0.07, 24, 8, gold, loc=(0, 0.3, 4.15), rot=(0.25, 0, 0))]
    for i in range(6):
        a = i * math.pi / 3.0
        parts.append(add_crystal(f"BoltShard_{i}", 0.16, 0.85 if i % 2 == 0 else 0.55, 4, cyan,
                                 loc=(math.cos(a) * 1.2, 0.3 + math.sin(a) * 1.0, 4.35 + (0.2 if i % 2 == 0 else 0.0)),
                                 rot=(math.sin(a) * 0.45, -math.cos(a) * 0.45, a)))
    apply_modifiers_and_join(parts, "SpiritBoltCrest")
    export_glb(os.path.join(OUT_DIR, "spirit_bolt.glb"))

    # 2. river (SeaOtter) — golden sun-halo + sculpted water-drop crown
    reset_scene()
    water = make_pbr_mat("RiverWater", "#4CA6FF", roughness=0.12, emission_hex="#3D7FE0", emission_strength=2.4, coat=0.9)
    sun = make_pbr_mat("RiverSun", "#F7D35C", roughness=0.25, metallic=0.82, emission_hex="#F2C94C", emission_strength=1.2)
    parts = [
        add_torus("SunRing", 1.15, 0.09, 28, 10, sun, loc=(0, -0.35, 3.85), rot=(math.pi * 0.42, 0, 0)),
        add_torus("WaveRing", 1.48, 0.055, 28, 8, water, loc=(0, -0.35, 3.85), rot=(math.pi * 0.42, 0, 0)),
    ]
    for i in range(8):
        a = i * math.pi * 0.25
        parts.append(add_crystal(f"Drop_{i}", 0.14, 0.45, 6, water if i % 2 else sun,
                                 loc=(math.cos(a) * 1.32, -0.35, 3.85 + math.sin(a) * 1.32),
                                 rot=(0, -a + math.pi * 0.5, 0)))
    apply_modifiers_and_join(parts, "SpiritRiverCrest")
    export_glb(os.path.join(OUT_DIR, "spirit_river.glb"))

    # 3. earth (SunBear) — basalt mountain-peak crown & glowing amber rune stones
    reset_scene()
    rock = make_stone_mat("EarthRock", "#6E6354", roughness=0.88)
    moss = make_pbr_mat("EarthMoss", "#5C8E46", roughness=0.9)
    amber = make_pbr_mat("EarthAmber", "#F0B64D", roughness=0.2, emission_hex="#D9A85B", emission_strength=2.5)
    parts = []
    for i in range(5):
        a = (i - 2) * 0.55
        h = 1.05 - abs(i - 2) * 0.22
        parts.append(add_prism(f"Peak_{i}", 0.28, 0.05, h, 5, rock, loc=(math.sin(a) * 1.25, -0.1 + math.cos(a) * 0.4, 4.15 + h * 0.2), rot=(0.15, math.sin(a) * 0.3, a)))
    parts.append(add_torus("StoneCrown", 1.15, 0.11, 8, 6, rock, loc=(0, 0.0, 3.92)))
    for i in range(4):
        a = i * math.pi * 0.5 + 0.4
        parts.append(add_crystal(f"AmberRune_{i}", 0.16, 0.46, 6, amber, loc=(math.cos(a) * 1.55, math.sin(a) * 1.2, 3.55)))
    parts.append(add_icosphere("MossTop", 0.32, 1, moss, loc=(0.55, 0.1, 4.08), scale=(1.2, 0.8, 0.5)))
    apply_modifiers_and_join(parts, "SpiritEarthCrest")
    export_glb(os.path.join(OUT_DIR, "spirit_earth.glb"))

    # 4. shade (BlackWolf) — obsidian crescent-moon antlers & floating violet wisps
    reset_scene()
    obs = make_pbr_mat("ShadeObs", "#2C2240", roughness=0.35, metallic=0.35)
    violet = make_pbr_mat("ShadeGlow", "#B39BFF", roughness=0.18, emission_hex="#9C86E8", emission_strength=3.0)
    parts = []
    # Crescent moon behind/above head
    for i in range(11):
        t = (i - 5) / 5.0
        ang = t * 1.25
        r = 1.25
        thick = 0.14 * (1.0 - 0.65 * abs(t))
        parts.append(add_icosphere(f"Moon_{i}", thick, 1, violet, loc=(math.sin(ang) * r, -0.25, 4.65 - math.cos(ang) * r * 0.75)))
    # Twin shadow antlers
    for side in (-1, 1):
        parts.append(add_prism(f"AntlerA_{side}", 0.12, 0.06, 1.05, 6, obs, loc=(side * 0.85, 0.25, 4.25), rot=(-0.2, side * 0.55, 0)))
        parts.append(add_prism(f"AntlerB_{side}", 0.07, 0.02, 0.75, 5, obs, loc=(side * 1.32, 0.18, 4.82), rot=(-0.15, side * 0.15, 0)))
        parts.append(add_crystal(f"Wisp_{side}", 0.14, 0.48, 5, violet, loc=(side * 1.65, 0.0, 3.75)))
    apply_modifiers_and_join(parts, "SpiritShadeCrest")
    export_glb(os.path.join(OUT_DIR, "spirit_shade.glb"))

    # 5. green (Boar) — blooming vine antlers & emerald leaf-crown
    reset_scene()
    bark = make_pbr_mat("VineBark", "#5E4126", roughness=0.85)
    leaf = make_pbr_mat("BrightLeaf", "#66CC52", roughness=0.6, emission_hex="#5DBB4A", emission_strength=0.7)
    blossom = make_pbr_mat("Blossom", "#FFE37A", roughness=0.35, emission_hex="#F2C94C", emission_strength=2.0)
    parts = [add_torus("VineWreath", 1.05, 0.10, 20, 8, bark, loc=(0, 0.15, 3.65), rot=(0.15, 0, 0))]
    for side in (-1, 1):
        parts.append(add_prism(f"BranchA_{side}", 0.11, 0.05, 1.0, 6, bark, loc=(side * 0.88, 0.15, 4.05), rot=(0.0, side * 0.65, 0)))
        parts.append(add_prism(f"BranchB_{side}", 0.07, 0.025, 0.65, 5, bark, loc=(side * 1.35, 0.15, 4.55), rot=(0.1, side * 0.2, 0)))
    for i in range(8):
        a = i * math.pi * 0.25
        parts.append(add_icosphere(f"Leaf_{i}", 0.24, 1, leaf, loc=(math.cos(a) * 1.15, 0.15 + math.sin(a) * 0.9, 3.82 + (i % 2) * 0.22), scale=(1.35, 0.8, 0.55)))
    for i in range(3):
        a = (i - 1) * 0.75
        parts.append(add_crystal(f"Bud_{i}", 0.15, 0.36, 6, blossom, loc=(math.sin(a) * 0.95, 0.45, 4.12 + (0.2 if i == 1 else 0))))
    apply_modifiers_and_join(parts, "SpiritGreenCrest")
    export_glb(os.path.join(OUT_DIR, "spirit_green.glb"))

    # 6. thunder (SacredIbis) — feathered golden sun-totem headdress & war-drum halo
    reset_scene()
    gold = make_pbr_mat("ThundGold", "#F2C94C", roughness=0.25, metallic=0.86, emission_hex="#E8C547", emission_strength=0.9)
    scarlet = make_pbr_mat("ThundRed", "#D94B38", roughness=0.55)
    ivory = make_pbr_mat("ThundIvory", "#F5EDD6", roughness=0.5)
    parts = [add_torus("DrumHalo", 1.25, 0.07, 24, 8, gold, loc=(0, -0.30, 4.05), rot=(math.pi * 0.46, 0, 0))]
    for i in range(9):
        t = (i - 4) / 4.0
        a = t * 1.15
        mat = gold if i % 3 == 0 else (scarlet if i % 3 == 1 else ivory)
        f_len = 0.95 - abs(t) * 0.32
        parts.append(add_prism(f"Feather_{i}", 0.12, 0.02, f_len, 4, mat,
                               loc=(math.sin(a) * 1.42, -0.30, 4.05 + math.cos(a) * 1.42),
                               rot=(0, a, 0)))
    apply_modifiers_and_join(parts, "SpiritThunderCrest")
    export_glb(os.path.join(OUT_DIR, "spirit_thunder.glb"))

    # 7. ocean (Axolotl) — branching teal coral crown & luminous abyssal pearl halo
    reset_scene()
    coral = make_pbr_mat("SeaCoral", "#249E92", roughness=0.55, emission_hex="#2BB3A3", emission_strength=0.9)
    pearl = make_pbr_mat("AbyssPearl", "#C2FFF4", roughness=0.1, metallic=0.2, emission_hex="#6EF5E0", emission_strength=2.6, coat=1.0)
    deep = make_pbr_mat("DeepTeal", "#164A54", roughness=0.45)
    parts = [add_torus("CoralBase", 1.12, 0.08, 20, 8, deep, loc=(0, 0.1, 4.45))]
    for i in range(7):
        a = (i - 3) * 0.48
        h = 0.95 - abs(i - 3) * 0.14
        parts.append(add_prism(f"Coral_{i}", 0.13, 0.04, h, 6, coral,
                               loc=(math.sin(a) * 1.18, 0.1 + math.cos(a) * 0.35, 4.75 + h * 0.25),
                               rot=(0.15, math.sin(a) * 0.4, 0)))
    for i in range(5):
        a = (i - 2) * 0.65
        parts.append(add_icosphere(f"Pearl_{i}", 0.20 if i == 2 else 0.13, 2, pearl,
                                   loc=(math.sin(a) * 1.55, 0.0, 4.55 + (0.45 if i == 2 else 0.1))))
    apply_modifiers_and_join(parts, "SpiritOceanCrest")
    export_glb(os.path.join(OUT_DIR, "spirit_ocean.glb"))

    # 8. dream (Owl) — starry dreamcatcher ring with crescent & pink-lavender star gems
    reset_scene()
    rose = make_pbr_mat("DreamRose", "#F090CC", roughness=0.18, emission_hex="#E07BB8", emission_strength=2.6)
    silver = make_pbr_mat("DreamSilver", "#E2DCFA", roughness=0.22, metallic=0.88)
    parts = [
        add_torus("OuterDream", 1.32, 0.055, 32, 8, silver, loc=(0, -0.25, 4.05), rot=(math.pi * 0.46, 0, 0)),
        add_torus("InnerDream", 0.88, 0.035, 24, 8, rose, loc=(0, -0.25, 4.05), rot=(math.pi * 0.46, 0, 0)),
    ]
    for i in range(8):
        a = i * math.pi * 0.25
        parts.append(add_crystal(f"Star_{i}", 0.14 if i % 2 == 0 else 0.09, 0.38 if i % 2 == 0 else 0.24, 4,
                                 rose if i % 2 == 0 else silver,
                                 loc=(math.cos(a) * 1.32, -0.25, 4.05 + math.sin(a) * 1.32)))
    apply_modifiers_and_join(parts, "SpiritDreamCrest")
    export_glb(os.path.join(OUT_DIR, "spirit_dream.glb"))


def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    build_totem()
    build_totem_gem()
    build_chest(curse=False)
    build_chest(curse=True)
    build_altar()
    build_boss_crest()
    build_spirit_crests()
    print("Built all 14 custom GLB models in", OUT_DIR)


if __name__ == "__main__":
    main()
