"""Redesign the oversized uniform Googly-donut eyes on all 8 spirit animal GLBs.

Surgically patches each GLB's POSITION, TEXCOORD_0, and embedded PNG texture:
- Preserves 100% of original armatures, skinning weights, and idle/walk/attack animations.
- Scale-independent: works identically whether mesh space is 0.01 (armature scale 100) or 1.0.
- Doubles texture width (512x512 -> 1024x512): left half keeps the exact AO-unified body palette
  (non-eye UVs scaled u *= 0.5), right half holds a bespoke 512x512 stylized eye texture
  (dark lash border, soft shaded sclera, vibrant elemental gradient iris, deep pupil, twin catchlights).
- Shrinks and reshapes each spirit's eye geometry uniquely along its true head-up / right axes.
"""
import json
import math
import os
import struct
import bpy

ANIMALS = "/Users/cjkim/projects/games/games/isle/assets/models/animals"

SPECS = {
    "StellersSeaEagle.glb": {
        "sx": 0.56, "sy": 0.40, "slant": -16.0,
        "iris_top": "#F5D042", "iris_bot": "#52D1E6", "sclera": "#DCE6EC",
        "pupil_r": 0.40, "lash": "#141822", "eyelid": 0.30,
    },
    "SeaOtter.glb": {
        "sx": 0.44, "sy": 0.46, "slant": 3.0,
        "iris_top": "#2E1C14", "iris_bot": "#68A8DC", "sclera": "#D8D6CE",
        "pupil_r": 0.46, "lash": "#16100C", "eyelid": 0.08,
    },
    "SunBear.glb": {
        "sx": 0.46, "sy": 0.42, "slant": -8.0,
        "iris_top": "#A8641E", "iris_bot": "#F2C94C", "sclera": "#D8D0C0",
        "pupil_r": 0.44, "lash": "#1A120C", "eyelid": 0.20,
    },
    "BlackWolf.glb": {
        "sx": 0.58, "sy": 0.38, "slant": -18.0,
        "iris_top": "#9868D8", "iris_bot": "#F5B056", "sclera": "#C6C8D6",
        "pupil_r": 0.38, "lash": "#100C1C", "eyelid": 0.32,
    },
    "Boar.glb": {
        "sx": 0.48, "sy": 0.40, "slant": -14.0,
        "iris_top": "#3C8E34", "iris_bot": "#C0DF60", "sclera": "#D4D8CA",
        "pupil_r": 0.42, "lash": "#16140E", "eyelid": 0.24,
    },
    "SacredIbis.glb": {
        "sx": 0.52, "sy": 0.40, "slant": -12.0,
        "iris_top": "#DC5828", "iris_bot": "#F7D459", "sclera": "#DDD8CA",
        "pupil_r": 0.40, "lash": "#1A120C", "eyelid": 0.24,
    },
    "Axolotl.glb": {
        "sx": 0.43, "sy": 0.44, "slant": 3.0,
        "iris_top": "#12323A", "iris_bot": "#4CD9C8", "sclera": "#264E56",
        "pupil_r": 0.48, "lash": "#0C1C22", "eyelid": 0.06,
    },
    "Owl.glb": {
        "sx": 0.55, "sy": 0.46, "slant": -6.0,
        "iris_top": "#C05AA2", "iris_bot": "#F7C6E6", "sclera": "#DCD2E2",
        "pupil_r": 0.44, "lash": "#1E1224", "eyelid": 0.22,
    },
}


def hex_rgb(h: str) -> tuple[float, float, float]:
    h = h.lstrip("#")
    return (int(h[0:2], 16) / 255.0, int(h[2:4], 16) / 255.0, int(h[4:6], 16) / 255.0)


def lerp3(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t)


def paint_eye_atlas(orig_png_path: str, out_png_path: str, spec: dict) -> None:
    img = bpy.data.images.load(orig_png_path, check_existing=False)
    ow, oh = img.size[0], img.size[1]
    src = list(img.pixels)
    bpy.data.images.remove(img)

    nw, nh = ow * 2, oh
    out = [0.0] * (nw * nh * 4)

    for y in range(oh):
        src_row = y * ow * 4
        dst_row = y * nw * 4
        out[dst_row:dst_row + ow * 4] = src[src_row:src_row + ow * 4]

    iris_top = hex_rgb(spec["iris_top"])
    iris_bot = hex_rgb(spec["iris_bot"])
    sclera = hex_rgb(spec["sclera"])
    lash = hex_rgb(spec["lash"])
    pupil_r = spec["pupil_r"]
    eyelid = spec["eyelid"]

    for py in range(oh):
        ny = (py / float(oh - 1)) * 2.0 - 1.0  # -1 (bottom) .. +1 (top)
        for px in range(ow):
            nx = (px / float(ow - 1)) * 2.0 - 1.0
            r = math.hypot(nx, ny)

            lid_shadow = max(0.0, min(1.0, (ny - (0.35 - eyelid)) * 1.4))
            col = lerp3(sclera, lash, lid_shadow * 0.35)

            if r > 0.84:
                t = min(1.0, (r - 0.84) / 0.12)
                col = lerp3(col, lash, t)

            if r < 0.84:
                vt = max(0.0, min(1.0, (0.6 - ny) / 1.25))
                icol = lerp3(iris_top, iris_bot, vt)
                rim = max(0.0, (r - 0.62) / 0.22)
                icol = lerp3(icol, lash, rim * 0.70)
                edge = min(1.0, (0.84 - r) / 0.04)
                col = lerp3(col, icol, edge)

            if r < pupil_r:
                edge = min(1.0, (pupil_r - r) / 0.04)
                col = lerp3(col, (0.04, 0.04, 0.07), edge)

            lid_y = (1.0 - eyelid * 1.45) - 0.16 * nx * nx
            if ny > lid_y:
                t = min(1.0, (ny - lid_y) / 0.07)
                col = lerp3(col, lash, t)

            d1 = math.hypot((nx + 0.26) * 1.1, (ny - 0.26) * 1.1)
            d2 = math.hypot((nx - 0.24) * 1.3, (ny + 0.24) * 1.3)
            if d1 < 0.20:
                t = min(1.0, (0.20 - d1) / 0.045)
                col = lerp3(col, (1.0, 1.0, 1.0), t * 0.98)
            elif d2 < 0.10:
                t = min(1.0, (0.10 - d2) / 0.03)
                col = lerp3(col, (0.96, 0.98, 1.0), t * 0.88)

            idx = (py * nw + (ow + px)) * 4
            out[idx] = col[0]
            out[idx + 1] = col[1]
            out[idx + 2] = col[2]
            out[idx + 3] = 1.0

    new_img = bpy.data.images.new("EyeAtlas", width=nw, height=nh, alpha=True)
    new_img.pixels = out
    new_img.filepath_raw = out_png_path
    new_img.file_format = "PNG"
    new_img.save()
    bpy.data.images.remove(new_img)


def read_accessor(gltf: dict, bin_buf: bytearray, acc_idx: int):
    acc = gltf["accessors"][acc_idx]
    bv = gltf["bufferViews"][acc["bufferView"]]
    offset = bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
    count = acc["count"]
    ctype = acc["componentType"]
    atype = acc["type"]
    fmt_char = {5120: "b", 5121: "B", 5122: "h", 5123: "H", 5125: "I", 5126: "f"}[ctype]
    ncomp = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[atype]
    stride = bv.get("byteStride", struct.calcsize(fmt_char) * ncomp)
    out = []
    for i in range(count):
        pos = offset + i * stride
        vals = struct.unpack_from("<" + fmt_char * ncomp, bin_buf, pos)
        out.append(vals if ncomp > 1 else vals[0])
    return out, offset, stride, fmt_char, ncomp


def write_accessor(bin_buf: bytearray, offset: int, stride: int, fmt_char: str, ncomp: int, data: list):
    fmt = "<" + fmt_char * ncomp
    for i, item in enumerate(data):
        pos = offset + i * stride
        if ncomp == 1:
            struct.pack_into(fmt, bin_buf, pos, item)
        else:
            struct.pack_into(fmt, bin_buf, pos, *item)


def patch_animal_glb(glb_path: str, spec: dict) -> None:
    raw = open(glb_path, "rb").read()
    magic, version, length = struct.unpack_from("<III", raw, 0)
    json_len, json_type = struct.unpack_from("<II", raw, 12)
    gltf = json.loads(raw[20:20 + json_len].decode("utf-8"))
    bin_off = 20 + json_len
    bin_len, bin_type = struct.unpack_from("<II", raw, bin_off)
    bin_buf = bytearray(raw[bin_off + 8:bin_off + 8 + bin_len])

    img0 = gltf["images"][0]
    bv0 = gltf["bufferViews"][img0["bufferView"]]
    orig_png_bytes = bytes(bin_buf[bv0.get("byteOffset", 0):bv0.get("byteOffset", 0) + bv0["byteLength"]])
    tmp_in = "/tmp/_eye_in.png"
    tmp_out = "/tmp/_eye_out.png"
    open(tmp_in, "wb").write(orig_png_bytes)

    img = bpy.data.images.load(tmp_in, check_existing=False)
    ow, oh = img.size[0], img.size[1]
    px = list(img.pixels)
    bpy.data.images.remove(img)

    mesh_idx = 0
    for mi, m in enumerate(gltf["meshes"]):
        if "icosphere" not in m.get("name", "").lower():
            mesh_idx = mi
            break
    prim = gltf["meshes"][mesh_idx]["primitives"][0]
    pos_acc = prim["attributes"]["POSITION"]
    uv_acc = prim["attributes"]["TEXCOORD_0"]
    idx_acc = prim["indices"]

    positions, pos_off, pos_stride, pos_fmt, pos_nc = read_accessor(gltf, bin_buf, pos_acc)
    uvs, uv_off, uv_stride, uv_fmt, uv_nc = read_accessor(gltf, bin_buf, uv_acc)
    indices, _, _, _, _ = read_accessor(gltf, bin_buf, idx_acc)

    # Bounding box for scale-independent tolerances
    xs_all = [p[0] for p in positions]
    ys_all = [p[1] for p in positions]
    zs_all = [p[2] for p in positions]
    span = max(max(xs_all) - min(xs_all), max(ys_all) - min(ys_all), max(zs_all) - min(zs_all), 1e-6)

    adj = [set() for _ in range(len(positions))]
    for t in range(0, len(indices), 3):
        a, b, c = indices[t], indices[t + 1], indices[t + 2]
        adj[a].add(b); adj[a].add(c)
        adj[b].add(a); adj[b].add(c)
        adj[c].add(a); adj[c].add(b)

    def is_eye_colored(vi: int) -> str | None:
        u, v = uvs[vi]
        ix = max(0, min(ow - 1, int((u % 1.0) * ow)))
        iy = max(0, min(oh - 1, int((1.0 - (v % 1.0)) * oh)))
        k = (iy * ow + ix) * 4
        r, g, b = px[k], px[k + 1], px[k + 2]
        if r > 0.72 and g > 0.72 and b > 0.72:
            return "W"
        if r < 0.09 and g < 0.09 and b < 0.09:
            return "B"
        return None

    eye_cand = [i for i in range(len(positions)) if is_eye_colored(i) is not None]
    eye_cand_set = set(eye_cand)

    # Merge nearby eye-colored vertices within 1.5% of model span (never bridges across nose!)
    cell = span * 0.018
    grid: dict[tuple[int, int, int], list[int]] = {}
    for i in eye_cand:
        p = positions[i]
        gx, gy, gz = int(math.floor(p[0] / cell)), int(math.floor(p[1] / cell)), int(math.floor(p[2] / cell))
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                for dz in (-1, 0, 1):
                    for j in grid.get((gx + dx, gy + dy, gz + dz), ()):
                        q = positions[j]
                        if (p[0] * q[0] > 0) and ((p[0]-q[0])**2 + (p[1]-q[1])**2 + (p[2]-q[2])**2 <= cell * cell):
                            adj[i].add(j)
                            adj[j].add(i)
        grid.setdefault((gx, gy, gz), []).append(i)

    seen = set()
    comps = []
    for i in eye_cand:
        if i in seen:
            continue
        stack = [i]
        comp = []
        w_cnt = 0
        b_cnt = 0
        while stack:
            u = stack.pop()
            if u in seen:
                continue
            seen.add(u)
            comp.append(u)
            c = is_eye_colored(u)
            if c == "W":
                w_cnt += 1
            elif c == "B":
                b_cnt += 1
            for nb in adj[u]:
                if nb in eye_cand_set and nb not in seen:
                    stack.append(nb)
        cx = sum(positions[v][0] for v in comp) / len(comp)
        cy = sum(positions[v][1] for v in comp) / len(comp)
        cz = sum(positions[v][2] for v in comp) / len(comp)
        if w_cnt >= 10 and b_cnt >= 6 and abs(cx) > span * 0.04:
            comps.append((comp, cx, cy, cz, w_cnt, b_cnt))

    # Pick the symmetric front-most pair (highest Z, opposite X signs)
    comps.sort(key=lambda item: (-item[3], -len(item[0])))
    chosen = []
    for item in comps:
        if len(chosen) == 2:
            break
        if not chosen:
            chosen.append(item)
        elif item[1] * chosen[0][1] < 0:
            chosen.append(item)

    if len(chosen) != 2:
        print(f"WARNING: {os.path.basename(glb_path)} found {len(comps)} eye comps, chosen={len(chosen)}")
        return

    # Determine which local axis is "vertical up" for the eye (usually Y in glTF, or Z if rotated)
    # In Gobkit GLBs, head sits at Y-up (cy in upper half of Y) or Z-up — check which axis has larger eye spread
    eye_verts = set()
    new_positions = list(positions)
    new_uvs = [(u * 0.5, v) for (u, v) in uvs]

    sx = spec["sx"]
    sy = spec["sy"]
    slant_rad = math.radians(spec["slant"])

    for comp, cx, cy, cz, w_cnt, b_cnt in chosen:
        eye_verts.update(comp)
        side = 1.0 if cx > 0 else -1.0

        # Use ALL eye vertices (sclera ring + pupil disc together form a complete solid eye!)
        ecx = sum(positions[v][0] for v in comp) / len(comp)
        ecy = sum(positions[v][1] for v in comp) / len(comp)
        ecz = sum(positions[v][2] for v in comp) / len(comp)

        span_x = max(abs(positions[v][0] - ecx) for v in comp) or 1e-6
        span_y = max(abs(positions[v][1] - ecy) for v in comp) or 1e-6
        span_z = max(abs(positions[v][2] - ecz) for v in comp) or 1e-6
        y_is_up = span_y >= span_z
        up_sign = 1.0
        ang = -slant_rad * side
        ca, sa = math.cos(ang), math.sin(ang)

        for v in comp:
            px0, py0, pz0 = positions[v]
            dx = px0 - ecx
            dy = (py0 - ecy) if y_is_up else (pz0 - ecz)
            dz = (pz0 - ecz) if y_is_up else (py0 - ecy)
            ry = span_y if y_is_up else span_z

            nx = max(-1.0, min(1.0, dx / span_x))
            ny = max(-1.0, min(1.0, (dy / ry) * up_sign))

            sdx = dx * sx
            sdy = dy * sy
            rdx = sdx * ca - sdy * sa
            rdy = sdx * sa + sdy * ca
            sdz = dz * 0.55

            if y_is_up:
                new_positions[v] = (ecx + rdx, ecy + rdy, ecz + sdz)
            else:
                new_positions[v] = (ecx + rdx, ecy + sdz, ecz + rdy)

            # Map BOTH sclera ring and pupil disc seamlessly 1:1 onto our 512x512 custom eye painting
            u_new = 0.75 + (nx * side) * 0.22
            # glTF v=0 is TOP of PNG; ny=+1 is visual TOP of eye -> v = 0.50 - ny * 0.44
            v_new = 0.50 - ny * 0.44
            new_uvs[v] = (u_new, v_new)

    xs = [p[0] for p in new_positions]
    ys = [p[1] for p in new_positions]
    zs = [p[2] for p in new_positions]
    gltf["accessors"][pos_acc]["min"] = [min(xs), min(ys), min(zs)]
    gltf["accessors"][pos_acc]["max"] = [max(xs), max(ys), max(zs)]

    write_accessor(bin_buf, pos_off, pos_stride, pos_fmt, pos_nc, new_positions)
    write_accessor(bin_buf, uv_off, uv_stride, uv_fmt, uv_nc, new_uvs)

    paint_eye_atlas(tmp_in, tmp_out, spec)
    new_png_bytes = open(tmp_out, "rb").read()
    while len(bin_buf) % 4 != 0:
        bin_buf.append(0)
    new_img_off = len(bin_buf)
    bin_buf.extend(new_png_bytes)
    while len(bin_buf) % 4 != 0:
        bin_buf.append(0)

    gltf["bufferViews"][img0["bufferView"]]["byteOffset"] = new_img_off
    gltf["bufferViews"][img0["bufferView"]]["byteLength"] = len(new_png_bytes)
    gltf["buffers"][0]["byteLength"] = len(bin_buf)

    new_json = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    while len(new_json) % 4 != 0:
        new_json += b" "
    total_len = 12 + 8 + len(new_json) + 8 + len(bin_buf)

    with open(glb_path, "wb") as f:
        f.write(struct.pack("<III", magic, version, total_len))
        f.write(struct.pack("<II", len(new_json), json_type))
        f.write(new_json)
        f.write(struct.pack("<II", len(bin_buf), bin_type))
        f.write(bin_buf)

    print(f"Redesigned eyes: {os.path.basename(glb_path)} ({len(eye_verts)} eye verts, y_is_up={y_is_up})")


def main() -> None:
    for fn, spec in SPECS.items():
        patch_animal_glb(os.path.join(ANIMALS, fn), spec)


if __name__ == "__main__":
    main()
