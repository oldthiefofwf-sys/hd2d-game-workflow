"""Prompt builder for reference-to-video character animation (e.g. MiniMax H3).

The section structure (subject_definitions / summary / retention_analysis /
detailed_description) is adapted from h3-character-studio (MIT License).
"""

DIR_TEXT = {"S": "facing the camera", "W": "in strict profile facing screen left", "N": "back to the camera"}

TREADMILL = ("The character walks on a treadmill in place: body centerline and foot baseline stay at the same "
             "spot in the frame, no sliding left or right, no bouncing. Left foot stays under the left hip, right "
             "foot under the right hip, feet never cross. {cadence} Even rhythm, left and right steps symmetric.")
NO_FX = "No magic effects, particles, text or extra objects appear in the frame."


def build_prompt(summary, direction, motion, loop=False, extra_keep=""):
    """summary: one short sentence ("does a light jog"). motion: detailed body motion.
    loop=True for walk/run cycles: guide only the first frame and never stop."""
    framing = (f"Fixed full-body shot, {DIR_TEXT[direction]}. The whole body, including swinging hair or tail, "
               "stays in frame; character size and foot baseline stay stable. From the first to the last frame "
               "the background is uniform #00FF00 green, with no ground and no shadow.")
    keep = "keep the proportions, outline, face, hair, costume and colors of the reference" + extra_keep
    if loop:
        ref_line = "<Picture 1> is the first-frame reference of [Shot 1].\n\n"
        ref_keep = "<Picture 1> ([Shot 1] first frame): fully_preserved - the first frame uses the reference pose.\n\n"
        ending = "Keep the same cadence and amplitude until the very last frame; never stop.\n\n"
    else:
        ref_line = "<Picture 1> is the first- and last-frame reference of [Shot 1].\n\n"
        ref_keep = "<Picture 1> ([Shot 1] first and last frames): fully_preserved - same pose at both ends.\n\n"
        ending = "At the end, naturally return to the pose of <Picture 1>.\n\n"
    return (
        "subject_definitions:\n<Subject 1> is the chibi character in <Picture 1>. Style, proportions and facing follow "
        "<Picture 1>. <Picture 2> is a front/side/back turnaround of the same character, only for checking identity "
        "and costume; the turnaround layout never appears.\n"
        + ref_line +
        f"summary:\n[keyframe completion + reference generation] <Subject 1> {summary} in a fixed shot.\n\n"
        f"retention_analysis:\n<Subject 1> (appears in [Shot 1]): fully_preserved - {keep}.\n"
        + ref_keep +
        "detailed_description:\nClean anime style, stable color blocks and lines, only one character.\n\n"
        f"[Shot 1] {framing} <Subject 1> starts from the pose of <Picture 1>.\n\n{motion} {NO_FX}\n\n"
        + ending +
        "overall_soundscape:\nN/A\n\nnon_diegetic_music:\nN/A"
    )


def seed_for(name, direction):
    """Reproducible seed per job; change the name suffix to reroll."""
    return (sum(ord(c) * (i + 1) for i, c in enumerate(name + direction)) * 7919) % 2**31


if __name__ == "__main__":
    print(build_prompt("jogs lightly", "W",
                       TREADMILL.format(cadence="Three steps per second from the first second on."), loop=True))
