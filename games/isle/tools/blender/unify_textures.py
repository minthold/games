"""Unify palette/contrast across CC0 packs and bake Cycles AO onto the 8 Gobkit spirit animal models."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bpy
from common import reset_scene, configure_cycles_metal

MODELS_ROOT = "/Users/cjkim/projects/games/games/isle/assets/models"


def grade_pixel(r: float, g: float, b: float, preserve_teal: bool = False) -> tuple[float, float, float]:
    """Warm painterly island grade: gentle S-curve contrast, subtle warm sun tint, balanced saturation."""
    # If preserving invader.gdshader teal cloth detection, skip strong hue shift on teal pixels
    if preserve_teal and (min(g, b) - r) > 0.05:
        # Keep teal clearly detectable, only mild contrast lift
        def s_mild(c: float) -> float:
            c = max(0.0, min(1.0, c))
            return c * 0.92 + (c * c * (3.0 - 2.0 * c)) * 0.08
        return s_mild(r), s_mild(g), s_mild(b)

    # Gentle S-curve contrast
    def scurve(c: float) -> float:
        c = max(0.0, min(1.0, c))
        return c * 0.78 + (c * c * (3.0 - 2.0 * c)) * 0.22

    r, g, b = scurve(r), scurve(g), scurve(b)

    # Slight saturation boost (+10%) around perceptual luminance
    lum = 0.299 * r + 0.587 * g + 0.114 * b
    sat = 1.10
    r = lum + (r - lum) * sat
    g = lum + (g - lum) * sat
    b = lum + (b - lum) * sat

    # Warm sunlight highlight lift & cool-warm balanced shadows
    r = r * 1.035 + 0.008
    g = g * 1.012 + 0.005
    b = b * 0.965 + 0.004

    return (
        max(0.0, min(1.0, r)),
        max(0.0, min(1.0, g)),
        max(0.0, min(1.0, b)),
    )


def grade_png_file(filepath: str, preserve_teal: bool = False) -> None:
    img = bpy.data.images.load(filepath, check_existing=False)
    px = list(img.pixels[:])
    n = len(px)
    for i in range(0, n, 4):
        a = px[i + 3]
        if a <= 0.001:
            continue
        r, g, b = grade_pixel(px[i], px[i + 1], px[i + 2], preserve_teal=preserve_teal)
        px[i], px[i + 1], px[i + 2] = r, g, b
    img.pixels[:] = px
    img.filepath_raw = filepath
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


def bake_ao_and_grade_animal(glb_path: str, png_path: str | None) -> None:
    reset_scene()
    configure_cycles_metal(samples=24, res_x=512, res_y=512, transparent=False)
    bpy.ops.import_scene.gltf(filepath=glb_path)

    # Remove Gobkit bone helper Icosphere from AO influence (hide from render)
    mesh_obj = None
    for o in bpy.context.scene.objects:
        if o.type == "MESH":
            if "icosphere" in o.name.lower():
                o.hide_render = True
                o.hide_viewport = True
            else:
                mesh_obj = o

    if mesh_obj is None or not bpy.data.images:
        print("Skipping (no mesh/image):", glb_path)
        return

    src_img = None
    for im in bpy.data.images:
        if im.size[0] > 0:
            src_img = im
            break
    if src_img is None:
        return

    w, h = src_img.size[0], src_img.size[1]
    ao_img = bpy.data.images.new("BakedAO", width=w, height=h, alpha=False)

    # Add temporary Image Texture node for Cycles AO bake target
    mat = mesh_obj.data.materials[0]
    nt = mat.node_tree
    bake_node = nt.nodes.new("ShaderNodeTexImage")
    bake_node.image = ao_img
    nt.nodes.active = bake_node

    bpy.ops.object.select_all(action="DESELECT")
    mesh_obj.select_set(True)
    bpy.context.view_layer.objects.active = mesh_obj
    bpy.context.scene.cycles.bake_type = "AO"
    bpy.context.scene.render.bake.margin = 4
    bpy.ops.object.bake(type="AO")

    # Composite AO + warm-island color grade onto src_img
    src_px = list(src_img.pixels[:])
    ao_px = list(ao_img.pixels[:])
    for i in range(0, len(src_px), 4):
        ao = ao_px[i]
        # Soft cavity darkening (0.68..1.0) with warm-violet shadow tint
        shade = 0.68 + 0.32 * ao
        r, g, b = grade_pixel(src_px[i] * shade, src_px[i + 1] * (shade * 0.99 + 0.01 * ao), src_px[i + 2] * (shade * 0.96 + 0.04))
        src_px[i], src_px[i + 1], src_px[i + 2] = r, g, b
    src_img.pixels[:] = src_px
    src_img.pack()

    # Save sidecar PNG if present
    if png_path and os.path.exists(png_path):
        src_img.filepath_raw = png_path
        src_img.file_format = "PNG"
        src_img.save()

    # Remove temporary bake node & AO image before re-exporting GLB
    nt.nodes.remove(bake_node)
    bpy.data.images.remove(ao_img)

    # Export updated GLB preserving rig + all animations
    bpy.ops.export_scene.gltf(
        filepath=glb_path,
        export_format="GLB",
        export_yup=True,
        export_animations=True,
        export_skins=True,
        export_materials="EXPORT",
    )
    print(f"Baked AO + graded: {os.path.basename(glb_path)}")


def main() -> None:
    # 1. Bake AO + grade 8 Gobkit animal GLBs + sidecar PNGs
    animals_dir = os.path.join(MODELS_ROOT, "animals")
    animal_pairs = [
        ("Axolotl.glb", "Axolotl_Texture.png"),
        ("BlackWolf.glb", "BlackWolf_Texture.png"),
        ("Boar.glb", "Boar_0.png"),
        ("Owl.glb", "Owl_0.png"),
        ("SacredIbis.glb", "SacredIbis_Texture.png"),
        ("SeaOtter.glb", "SeaOtter_0.png"),
        ("StellersSeaEagle.glb", "StellersSeaEagle_Texture.png"),
        ("SunBear.glb", "SunBear_Texture.png"),
    ]
    for glb, png in animal_pairs:
        bake_ao_and_grade_animal(os.path.join(animals_dir, glb), os.path.join(animals_dir, png))

    # 2. Unify palette on Kenney colormaps & Quaternius nature textures
    reset_scene()
    targets = [
        ("castle/Textures/colormap.png", False),
        ("hex/Textures/colormap.png", False),
        ("mini/Textures/colormap.png", True),   # preserve teal cloth for invader.gdshader
        ("pirate/Textures/colormap.png", False),
        ("survival/Textures/colormap.png", False),
        ("town/Textures/colormap.png", False),
    ]
    nature_dir = os.path.join(MODELS_ROOT, "nature")
    for fn in sorted(os.listdir(nature_dir)):
        if fn.endswith(".png"):
            targets.append((f"nature/{fn}", False))

    for rel, keep_teal in targets:
        fp = os.path.join(MODELS_ROOT, rel)
        if os.path.exists(fp):
            grade_png_file(fp, preserve_teal=keep_teal)
            print(f"Graded texture: {rel}")

    print("All textures unified and animal AO baked.")


if __name__ == "__main__":
    main()
