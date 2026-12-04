"""Builds a family member's cutout rig (character pipeline, 2026-11-20).

  python3 tools/art/rig_build.py grandma
  python3 tools/art/rig_build.py ghost     (sources in art/concepts/characters/ghost/prod/, 2026-11-21)
  python3 tools/art/rig_build.py spider    (sources in art/concepts/props/spider/, 2026-12-04)

Reads art/concepts/characters/family/<id>/rig_src.json: per view (front, side, back), each part's
source image, how to cut it (a polygon in canvas px, or a whole connected piece: all / left /
right), its pivot in canvas px, parent and draw order. Cuts every part (tools/sprite_cutout.gd
for the background, tools/art/cut_part.gd for the part), scales it by "scale", and writes
assets/art/characters/<id>/rig.json for the game (CharacterRig): parts with their texture,
origin and pivot in the scaled canvas, the foot point, the art's px per metre, and the clips.
Painted-pose frames (2026-12-01): a part with "frames": ["frames/read_00.png", ...] gets every frame
cut like "src" and written as <view>_<part>_fNN.png; rig.json then has the part's "texture"/"origin"
(frame 0) plus "frames": [{"texture", "origin"}, ...]. Clip "fps"/"frames" pass through untouched.
Optional spec keys (ghost, 2026-11-21): "bg_min" — how light the flat background is at least (the
ghost is painted on mid-grey: 0.6); "look" — visual settings passed through to rig.json untouched
(opacity, tint, glow, hover).
Prop rigs (the spider, 2026-12-04): a part without "src" has no image (a pivot that moves its
children); "points" {name: [part, x, y]} (canvas px) are written scaled to rig.json "points"."""
import json, os, re, subprocess, sys
ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../.."))
GODOT = os.environ.get("GODOT", "/home/ther0/Games/godot")
TMP = os.environ.get("TMPDIR", "/tmp")


def run(args):
    r = subprocess.run([GODOT, "--headless", "--path", ROOT, "-s"] + args, capture_output=True, text=True)
    return r.stdout + r.stderr


def cut_canvas(canvases, spec, src_dir, cid, src):
    """The cutout canvas (white background cleared) of source image `src`, cached in `canvases`."""
    if src not in canvases:
        path = f"{src_dir}/{src}"
        if not os.path.isfile(path):
            raise SystemExit(f"rig_build: missing source image {path}")
        canvas = f"{TMP}/{cid}_{src.replace('.png', '').replace('/', '_')}_canvas.png"
        # "white_parts": keep enclosed near-white areas (white trainers) instead of clearing them as holes
        islands = "0" if spec.get("white_parts", False) else "1"
        out = run(["res://tools/sprite_cutout.gd", "--", path, canvas, "0", "1", str(spec.get("bg_min", 0.86)), "0,0,1024,1024", islands])
        if "wrote" not in out:
            raise RuntimeError(out)
        canvases[src] = canvas
    return canvases[src]


def cut(canvas, png, k, mode):
    """Cuts one part out of `canvas` into `png`; returns (origin x, origin y, width, height)."""
    out = run(["res://tools/art/cut_part.gd", "--", canvas, png, str(k), "4"] + mode)
    m = re.search(r"origin ([-0-9.]+) ([-0-9.]+) size (\d+) (\d+)", out)
    if not m:
        raise RuntimeError(out)
    return float(m[1]), float(m[2]), int(m[3]), int(m[4])


def main(cid):
    src_dir = f"{ROOT}/art/concepts/characters/family/{cid}"
    if not os.path.isdir(src_dir):   # not a family member (the ghost)
        src_dir = f"{ROOT}/art/concepts/characters/{cid}/prod"
    if not os.path.isdir(src_dir):   # a prop rig (the attic spider, 2026-12-04)
        src_dir = f"{ROOT}/art/concepts/props/{cid}"
    spec = json.load(open(f"{src_dir}/rig_src.json"))
    k = float(spec["scale"])
    out_dir = f"{ROOT}/assets/art/characters/{cid}"
    os.makedirs(out_dir, exist_ok=True)
    canvases = {}
    rig = {"_source": f"Built by tools/art/rig_build.py from {os.path.relpath(src_dir, ROOT)}/rig_src.json — do not edit by hand.",
           "id": cid, "height_m": spec["height_m"], "stride_m": spec.get("stride_m", 1.1), "px_per_m": spec["px_per_m"] * k, "views": {}, "clips": spec.get("clips", {}),
           "states": spec.get("states", {})}
    if "look" in spec:
        rig["look"] = spec["look"]
    if "points" in spec:   # named points on parts, {name: [part, x, y]} in canvas px (the spider, 2026-12-04)
        rig["points"] = {n: {"part": v[0], "at": [round(v[1] * k, 2), round(v[2] * k, 2)]} for n, v in spec["points"].items()}
    for view, vdef in spec["views"].items():
        parts = {}
        for name, p in vdef["parts"].items():
            if "src" not in p:   # a part without an image: only a pivot to move its children (the spider's "hang")
                parts[name] = {"texture": "", "origin": [0, 0], "pivot": [round(p["pivot"][0] * k, 2), round(p["pivot"][1] * k, 2)],
                               "parent": p.get("parent", ""), "z": p.get("z", 0)}
                continue
            src = p["src"]
            mode = ["poly", ";".join(f"{x},{y}" for x, y in p["poly"])] if "poly" in p else ["comp", p.get("comp", "all")]
            png = f"{out_dir}/{view}_{name}.png"
            ox, oy, w, h = cut(cut_canvas(canvases, spec, src_dir, cid, src), png, k, mode)
            frame_pngs = []   # painted-pose frames (2026-12-01): every frame cut like "src"
            frames = []
            for i, fsrc in enumerate(p.get("frames", [])):
                fpng = f"{out_dir}/{view}_{name}_f{i:02d}.png"
                fx, fy, fw, fh = cut(cut_canvas(canvases, spec, src_dir, cid, fsrc), fpng, k, mode)
                frame_pngs.append(fpng)
                frames.append({"texture": f"res://assets/art/characters/{cid}/{view}_{name}_f{i:02d}.png", "origin": [round(fx, 2), round(fy, 2)]})
            if "wash" in vdef:   # a view generated greyer than the canonical front (the ghost, 2026-11-21)
                w = vdef["wash"]
                for target in [png] + frame_pngs:
                    run(["res://tools/art/wash.gd", "--", target, target, ",".join(str(v) for v in w[:3]), str(w[3])])
            if "grey_to" in p:   # a colour that drifted in a generated pose (e.g. grey tights)
                for target in [png] + frame_pngs:
                    run(["res://tools/art/grey_to.gd", "--", target, target, ",".join(str(v) for v in p["grey_to"])])
            pivot = p.get("pivot")
            if pivot is None:   # "top": the middle of the part's top, a little down (a shoulder, a hip)
                pivot = [ox / k + w / k / 2, oy / k + h / k * float(p.get("pivot_down", 0.06))]
            parts[name] = {"texture": f"res://assets/art/characters/{cid}/{view}_{name}.png", "origin": [round(ox, 2), round(oy, 2)],
                           "pivot": [round(pivot[0] * k, 2), round(pivot[1] * k, 2)], "parent": p.get("parent", ""), "z": p.get("z", 0)}
            if frames:
                parts[name]["frames"] = frames
            print(view, name, "origin", ox, oy, "size", w, h, flush=True)
        rig["views"][view] = {"foot": [vdef["foot"][0] * k, vdef["foot"][1] * k], "parts": parts,
                              "px_per_m": float(vdef.get("px_per_m", spec["px_per_m"])) * k,
                              "faces_left": bool(vdef.get("faces_left", False))}
    open(f"{out_dir}/rig.json", "w").write(json.dumps(rig, indent="\t", ensure_ascii=False) + "\n")
    print("wrote", f"{out_dir}/rig.json")


if __name__ == "__main__":
    main(sys.argv[1])
