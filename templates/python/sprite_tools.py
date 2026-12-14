"""Turn raw AI images into consistent, game-ready pixel sprites.

Requires: numpy, opencv-python, pillow.

Typical use (prop sheet on magenta, 4x4 grid):

    from sprite_tools import *
    rgba = key_color(Image.open("props_sheet.png"), "magenta")
    rows = [[("chest", 0.75), ("lever", 0.95), ...], ...]   # (name, world height in m) per cell
    meta = {}
    for name, height, crop in cut_grid(rgba, rows):
        spr = pixelize([crop], target_h=round(height * PX_PER_M))[0]
        spr.save(f"out/{name}.png")
        normal_map(spr).save(f"out/{name}_n.png")
        meta[name] = {"h": height, "w": round(height * spr.width / spr.height, 3)}
    json.dump(meta, open("out/props.json", "w"), indent=1)
"""
import numpy as np
import cv2
from PIL import Image

PX_PER_M = 56            # art pixels per meter; pick once for the whole game
OUTLINE = (40, 24, 48, 255)


# ───────────── background removal ─────────────

def key_color(img, kind="magenta"):
    """Remove a solid key background ("magenta" or "green") and suppress color spill. Returns RGBA uint8."""
    a = np.array(img.convert("RGB")).astype(np.int32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    if kind == "magenta":
        bg = ((r > 150) & (b > 150) & (g < 110) & (np.abs(r - b) < 90)) | \
             ((r - g > 90) & (b - g > 90) & (np.abs(r - b) < 70))
    else:  # green
        bg = (g - np.maximum(r, b)) > 60
    alpha = np.where(bg, 0, 255).astype(np.uint8)
    edge = cv2.dilate(bg.astype(np.uint8), np.ones((3, 3), np.uint8)).astype(bool) & ~bg
    rgb = a.copy()
    if kind == "magenta":
        lim = g + 30
        spill = edge & (r > g) & (b > g)
        rgb[..., 0] = np.where(spill, np.minimum(r, lim), r)
        rgb[..., 2] = np.where(spill, np.minimum(b, lim), b)
    else:
        rgb[..., 1] = np.where(edge, np.minimum(g, np.maximum(r, b) + 5), g)
    return np.dstack([rgb.clip(0, 255).astype(np.uint8), alpha])


def remove_border_white(img, thresh=236):
    """For white-background sheets: only white connected to the image border is background,
    so white details inside the character (socks, eyes) survive. Returns RGBA uint8."""
    rgb = np.array(img.convert("RGB"))
    near_white = (rgb.min(axis=2) > thresh).astype(np.uint8)
    _, labels = cv2.connectedComponents(near_white, connectivity=4)
    border = np.unique(np.concatenate([labels[0], labels[-1], labels[:, 0], labels[:, -1]]))
    bg = np.isin(labels, [l for l in border if near_white[labels == l].any()])
    fg = cv2.morphologyEx((~bg).astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
    return np.dstack([rgb, fg * 255]).astype(np.uint8)


# ───────────── cutting sheets ─────────────

def cut_grid(rgba, rows, min_area=30):
    """Split a grid sheet into items. rows = [[(name, height), ...], ...] in reading order.
    Every connected blob is assigned to the grid cell containing its center, so stray
    fragments (sparkles, loose leaves) stay with their item. Yields (name, height, crop)."""
    mask = cv2.morphologyEx((rgba[..., 3] > 0).astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
    num, labels, stats, cents = cv2.connectedComponentsWithStats(mask, 8)
    h, w = mask.shape
    groups = {}
    for i in range(1, num):
        if stats[i, cv2.CC_STAT_AREA] <= min_area:
            continue
        cx, cy = cents[i]
        row = min(len(rows) - 1, int(cy / h * len(rows)))
        col = min(len(rows[row]) - 1, int(cx / w * len(rows[row])))
        groups.setdefault((row, col), []).append(i)
    for r, row in enumerate(rows):
        for c, (name, height) in enumerate(row):
            ids = groups.get((r, c))
            if not ids:
                raise RuntimeError(f"no blob found for {name} (row {r}, col {c})")
            m = np.isin(labels, ids)
            ys, xs = np.nonzero(m)
            y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
            crop = rgba[y0:y1, x0:x1].copy()
            crop[..., 3] = np.where(m[y0:y1, x0:x1], crop[..., 3], 0)
            yield name, height, crop


def cut_views(rgba, count=3):
    """Cut a turnaround sheet (front / side / back, left to right) into `count` views."""
    fg = (rgba[..., 3] > 0).astype(np.uint8)
    n, lab, stats, cent = cv2.connectedComponentsWithStats(cv2.dilate(fg, np.ones((5, 5), np.uint8)))
    order = sorted(range(1, n), key=lambda i: -stats[i, cv2.CC_STAT_AREA])
    anchors = sorted(order[:count], key=lambda i: cent[i][0])
    owner = {a: a for a in anchors}
    for i in order[count:]:
        owner[i] = min(anchors, key=lambda a: abs(cent[a][0] - cent[i][0]))
    views = []
    for a_id in anchors:
        region = np.isin(lab, [i for i, o in owner.items() if o == a_id]) & (fg > 0)
        ys, xs = np.nonzero(region)
        crop = rgba[ys.min():ys.max() + 1, xs.min():xs.max() + 1].copy()
        crop[..., 3] = np.where(region[ys.min():ys.max() + 1, xs.min():xs.max() + 1], crop[..., 3], 0)
        views.append(crop)
    return views


# ───────────── unify pixel style ─────────────

def pixelize(frames, target_h=None, scale=None, colors=64, outline=True):
    """Re-pixelize one or more RGBA frames (uint8 arrays or PIL images) to a common density.
    All frames share one palette, so animation colors don't flicker. Returns PIL RGBA images."""
    frames = [np.array(f) if not isinstance(f, np.ndarray) else f for f in frames]
    if scale is None:
        scale = target_h / max(f.shape[0] for f in frames)
    small = []
    for f in frames:
        img = Image.fromarray(f, "RGBA")
        img = img.resize((max(1, round(img.width * scale)), max(1, round(img.height * scale))), Image.BOX)
        a = np.array(img)
        a[..., 3] = np.where(a[..., 3] > 110, 255, 0)
        small.append(a)
    strip = Image.new("RGB", (sum(s.shape[1] for s in small), max(s.shape[0] for s in small)))
    x = 0
    for s in small:
        strip.paste(Image.fromarray(s[..., :3]), (x, 0))
        x += s.shape[1]
    pal = strip.quantize(colors=colors, method=Image.MEDIANCUT, dither=Image.NONE)
    out = []
    for s in small:
        q = np.array(Image.fromarray(s[..., :3]).quantize(palette=pal, dither=Image.NONE).convert("RGBA"))
        q[..., 3] = s[..., 3]
        if outline:
            solid = q[..., 3] > 0
            pad = np.pad(solid, 1)
            q = np.pad(q, ((1, 1), (1, 1), (0, 0)))
            ring = cv2.dilate(pad.astype(np.uint8), np.ones((3, 3), np.uint8)).astype(bool) & ~pad
            q[ring] = OUTLINE
        out.append(Image.fromarray(q, "RGBA"))
    return out


def normal_map(img, softness=6.0):
    """'Pillow' normals from the alpha distance field: flat sprites get a lit and a shaded side."""
    rgba = np.array(img)
    a = (rgba[..., 3] > 0).astype(np.uint8)
    dist = cv2.distanceTransform(a, cv2.DIST_L2, 3)
    hgt = cv2.GaussianBlur(np.sqrt(np.clip(dist / softness, 0, 1)), (5, 5), 1.2)
    dx = cv2.Sobel(hgt, cv2.CV_32F, 1, 0, ksize=3)
    dy = cv2.Sobel(hgt, cv2.CV_32F, 0, 1, ksize=3)
    n = np.dstack([-dx, dy, np.full_like(hgt, 0.5)])
    n /= np.linalg.norm(n, axis=2, keepdims=True) + 1e-6
    rgb = ((n * 0.5 + 0.5) * 255).astype(np.uint8)
    rgb[a == 0] = (128, 128, 255)
    return Image.fromarray(np.dstack([rgb, rgba[..., 3]]), "RGBA")


def contact_sheet(paths, out, cols=2, cell=(800, 450)):
    """Merge screenshots into one image for quick review."""
    ims = [Image.open(p).convert("RGB").resize(cell) for p in paths]
    rows = (len(ims) + cols - 1) // cols
    sheet = Image.new("RGB", (cell[0] * cols, cell[1] * rows))
    for i, im in enumerate(ims):
        sheet.paste(im, ((i % cols) * cell[0], (i // cols) * cell[1]))
    sheet.save(out)
