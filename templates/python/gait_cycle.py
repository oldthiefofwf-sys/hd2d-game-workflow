"""Cut a seamless walk/run cycle out of an AI "treadmill" video clip.

Input: a list of RGBA float frames (0..1), all the same size, from a clip that starts in the
idle pose and then walks or runs in place. Output: k frames forming one gait period
(left step + right step), rotated so the frame closest to idle is first.

The game then plays this loop by distance travelled: phase += distance / STRIDE[kind].

Requires: numpy, opencv-python.
"""
import numpy as np
import cv2

# Plausible period range in source frames at 24 fps, and frames to export per cycle.
LOCO = {"walk": {"period": (16, 34), "frames": 12},
        "run": {"period": (10, 24), "frames": 10}}
# Meters travelled per cycle. Tune per character size: sliding feet -> smaller, frantic legs -> bigger.
STRIDE = {"walk": 1.9, "run": 2.6}


def _feat(rgba):
    """Downsampled luminance x alpha; the lower half (legs) counts double."""
    small = cv2.resize(rgba.astype(np.float32), (96, 96), interpolation=cv2.INTER_AREA)
    lum = small[..., :3].mean(axis=2) * small[..., 3]
    feat = np.concatenate([lum, small[..., 3]], axis=1)
    w = np.ones((96, 1), np.float32)
    w[48:] = 2.0
    return feat * w


def extract_cycle(frames, kind, skip=8, fps=24, log=print):
    cfg = LOCO[kind]
    feats = np.array([_feat(f) for f in frames])
    n = len(frames)
    lo, hi = cfg["period"]
    best = None
    for P in range(lo, min(hi, n - skip - 4) + 1):
        d = [np.abs(feats[i] - feats[i + P]).mean() for i in range(skip, n - P)]
        score = float(np.mean(d))
        if best is None or score < best[0]:
            best = (score, P, d)
    if best is None:
        raise ValueError("clip too short for the expected period range")
    score, P, d = best
    start = skip + int(np.argmin(d))
    log(f"period {P} frames ({fps / P:.2f} cycles/s), seam diff {min(d):.4f}, mean {score:.4f}, start {start}")
    k = cfg["frames"]
    idx = [start + round(j * P / k) for j in range(k)]
    rest = feats[0]                                   # the clip starts in the idle pose
    r = int(np.argmin([np.abs(feats[i] - rest).mean() for i in idx]))
    idx = idx[r:] + idx[:r]
    return [frames[i] for i in idx], P


def sprite_meta(kind, frame_count):
    """Entry for the engine's sprite json."""
    return {"frames": frame_count, "loop": True, "stride": STRIDE[kind],
            "fps": 10}  # fallback only; in game the loop advances by distance travelled
