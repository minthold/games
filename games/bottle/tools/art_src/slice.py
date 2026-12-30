"""시트(흰 또는 투명 바탕 4x3)를 잘라 투명 PNG로 만든다. python3 tools/art_src/slice.py"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage

HERE = os.path.dirname(__file__)
OUT = os.path.join(HERE, "../../assets/art")
SHEETS = {
    "chars": ["witch", "shroom", "bat", "toad", "shaman", "spore", "beetle", "boar", "mender", "toadking", "elder", "mother"],
    "items": ["fire", "frost", "bolt", "goo", "poison", "thorn", "heart", "essence", "relic", "tag", "cork", "sack"],
    "props": ["f_round", "f_vial", "f_jug", "f_twin", "f_long", "f_gourd", "f_skull", "f_crystal", "merchant", "fountain", "door", "herb"],
}
SIZE = {"chars": 256, "items": 192, "props": 256}

for sheet, names in SHEETS.items():
    src = Image.open(os.path.join(HERE, sheet + ".png")).convert("RGBA")
    flat = Image.new("RGBA", src.size, (255, 255, 255, 255))
    flat.alpha_composite(src)
    im = np.asarray(flat.convert("RGB")).astype(np.int32)
    h, w, _ = im.shape
    white = im.min(axis=2) > 232
    # 가장자리와 이어진 흰 곳만 바탕이다 (눈 흰자는 남는다).
    lab, _ = ndimage.label(white)
    edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    bg = np.isin(lab, list(edge))
    sa = np.asarray(src)[:, :, 3]
    if sa.min() < 128:
        # 바탕이 이미 투명한 시트는 그 투명도를 그대로 쓴다.
        bg = sa < 128
        alpha = sa.astype(np.float32) / 255.0
    else:
        alpha = ndimage.gaussian_filter((~bg).astype(np.float32), 0.8)
    fg = ndimage.binary_opening(~bg, iterations=2)
    objs, n = ndimage.label(ndimage.binary_dilation(fg, iterations=4))
    cells = np.zeros(n + 1, dtype=np.int32) - 1
    for k, c in enumerate(ndimage.center_of_mass(fg, objs, range(1, n + 1)), 1):
        cells[k] = int(c[0] * 3 / h) * 4 + int(c[1] * 4 / w)
    owner = cells[objs]
    for i, name in enumerate(names):
        mask = (owner == i) & (objs > 0)
        ys, xs = np.where(mask & fg)
        y0, y1, x0, x1 = ys.min() - 3, ys.max() + 4, xs.min() - 3, xs.max() + 4
        a = (alpha * mask)[y0:y1, x0:x1]
        rgba = np.dstack([im[y0:y1, x0:x1], np.clip(a * 255, 0, 255)]).astype(np.uint8)
        out = Image.fromarray(rgba, "RGBA")
        s = SIZE[sheet] / max(out.size)
        out = out.resize((round(out.width * s), round(out.height * s)), Image.LANCZOS)
        out.save(os.path.join(OUT, name + ".png"))
for name in ["bg_swamp", "bg_grave", "bg_castle"]:
    im = Image.open(os.path.join(HERE, name + ".png")).convert("RGB")
    im = im.crop((0, 128, 1536, 896)).resize((1600, 800), Image.LANCZOS)
    im.save(os.path.join(OUT, name + ".jpg"), quality=85)
