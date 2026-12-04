"""Writes art/concepts/props/spider/rig_src.json: the cut block, parts (pivots from the cut), clips."""
import json, math, sys
ROOT = "/home/ther0/Projects/my-ghost-game"
path = f"{ROOT}/art/concepts/props/spider/rig_src.json"
src = json.load(open(path))
piv = json.load(open(sys.argv[1]))
r = lambda v: round(v, 2)

parts = {"hang": {"pivot": [514, 176], "z": -1}}
parts["abdomen"] = {"src": "rig/abdomen.png", "comp": "all", "pivot": piv["abdomen"], "parent": "hang", "z": 0}
parts["ceph"] = {"src": "rig/ceph.png", "comp": "all", "pivot": piv["ceph"], "parent": "hang", "z": 4}
for s in "lr":
    for n in range(1, 5):
        parts[f"leg_{s}{n}"] = {"src": f"rig/leg_{s}{n}.png", "comp": "all", "pivot": piv[f"leg_{s}{n}"], "parent": "ceph", "z": 2}
        parts[f"leg_{s}{n}_lo"] = {"src": f"rig/leg_{s}{n}_lo.png", "comp": "all", "pivot": piv[f"leg_{s}{n}_lo"], "parent": f"leg_{s}{n}", "z": 1}
    parts[f"palp_{s}"] = {"src": f"rig/palp_{s}.png", "comp": "all", "pivot": piv[f"palp_{s}"], "parent": "ceph", "z": 3}
    parts[f"fang_{s}"] = {"src": f"rig/fang_{s}.png", "comp": "all", "pivot": piv[f"fang_{s}"], "parent": "ceph", "z": 5}

# Rotation sign (y down): + turns clockwise. "out" = away from the body: for the left legs 1-3
# (pointing left) "up/in" is +, for leg 4 (pointing down) "in" (toward the fangs) is -.
# Right side mirrors: rot -> -rot, dx -> -dx.
def side_sign(s): return 1.0 if s == "l" else -1.0
def leg_in(n): return -1.0 if n == 4 else 1.0   # + = draws the leg in/up on the left

def wave(length, amp, phase, keys=8, base=0.0, sy=None):
    """A looping eased sine as keys [t, rot] (phase in seconds)."""
    out = []
    for i in range(keys + 1):
        t = length * i / keys
        v = base + amp * math.sin(2 * math.pi * (t - phase) / length)
        k = [r(t), r(v), 0, 0]
        if sy is not None:
            k.append(r(1 + sy * math.sin(2 * math.pi * (t - phase) / length)))
        out.append(k)
    return out

clips = {}
# idle: swing on the thread, abdomen breathes, legs flex in a staggered wave (lower legs lag: follow-through)
L = 3.2
idle = {"hang": wave(L, 1.2, 0.0), "abdomen": [[0, 0, 0, 0, 1], [1.6, 0, 0, 0, 1.025], [3.2, 0, 0, 0, 1]],
        "ceph": wave(L, -0.8, 0.35)}
for s in "lr":
    for n in range(1, 5):
        ph = n * 0.38 + (0.0 if s == "l" else 0.55)
        a = side_sign(s) * leg_in(n)
        idle[f"leg_{s}{n}"] = wave(1.6, 2.2 * a, ph)
        idle[f"leg_{s}{n}_lo"] = wave(1.6, 3.5 * a, ph + 0.22)
    idle[f"palp_{s}"] = wave(1.6, 3.0 * side_sign(s), 0.2 if s == "l" else 1.0)
    idle[f"fang_{s}"] = wave(3.2, 1.5 * side_sign(s), 0.0)
clips["idle"] = {"view": "front", "length": L, "loop": True, "tracks": idle}

# feed: the front pair (leg 4, next to the fangs) pulls in to the mouth and works; fangs chew; abdomen pulses
F = 1.2
feed = {"abdomen": [[0, 0, 0, 0, 1], [0.3, 0, 0, 0, 1.035], [0.6, 0, 0, 0, 1], [0.9, 0, 0, 0, 1.035], [1.2, 0, 0, 0, 1]],
        "hang": [[0, 0.4], [0.6, -0.4], [1.2, 0.4]]}
for s in "lr":
    g = side_sign(s)
    feed[f"leg_{s}4"] = [[t, r(g * (-9 + w)), 0, 0, 0.96] for t, w in [(0, 0), (0.3, -2), (0.6, 0), (0.9, -2), (1.2, 0)]]
    feed[f"leg_{s}4_lo"] = [[t, r(g * (-14 + w))] for t, w in [(0, 0), (0.15, -6), (0.3, 0), (0.45, -6), (0.6, 0), (0.75, -6), (0.9, 0), (1.05, -6), (1.2, 0)]]
    feed[f"leg_{s}3"] = [[0, r(g * -4)], [0.6, r(g * -6)], [1.2, r(g * -4)]]
    feed[f"leg_{s}3_lo"] = [[0, r(g * -6)], [0.6, r(g * -9)], [1.2, r(g * -6)]]
    feed[f"palp_{s}"] = [[t, r(g * w)] for t, w in [(0, -10), (0.15, -4), (0.3, -10), (0.45, -4), (0.6, -10), (0.75, -4), (0.9, -10), (1.05, -4), (1.2, -10)]]
    off = 0.075 if s == "r" else 0.0
    feed[f"fang_{s}"] = [[0, r(g * 2)]] + [[r(0.075 + off + 0.15 * i), r(g * (9 if i % 2 == 0 else -2))] for i in range(7)] + [[1.2, r(g * 2)]]
clips["feed"] = {"view": "front", "length": F, "loop": True, "tracks": feed}

# telegraph (the web's wind-up, stretched to telegraph_seconds): legs draw in and up, the body rises
# (anticipation), a tremble at the top, then a quick snap open as the web leaves at the end.
T = 1.2
tel = {"hang": [[0, 0, 0, 0], [0.85, 0, 0, -24], [1.0, 0, 0, -25], [1.12, 0, 0, -20], [1.2, 0, 0, -18]],
       "abdomen": [[0, 0, 0, 0, 1], [0.85, 0, 0, 0, 0.95], [1.05, 0, 0, 0, 0.95], [1.2, 0, 0, 0, 1.04]],
       "ceph": [[0, 0], [0.85, 0, 0, -4], [1.05, 0, 0, -4], [1.2, 0, 0, 2]]}
for s in "lr":
    g = side_sign(s)
    for n in range(1, 5):
        a = g * leg_in(n) * (0.45 if n == 4 else 1.0)
        tel[f"leg_{s}{n}"] = [[0, 0], [0.85, r(14 * a)], [0.92, r(15.5 * a)], [0.98, r(13 * a)], [1.05, r(15 * a)], [1.2, r(-9 * a)]]
        tel[f"leg_{s}{n}_lo"] = [[0, 0], [0.9, r(20 * a)], [1.07, r(20 * a)], [1.2, r(-12 * a)]]
    tel[f"palp_{s}"] = [[0, 0], [0.85, r(-14 * g)], [1.05, r(-14 * g)], [1.2, r(10 * g)]]
    tel[f"fang_{s}"] = [[0, 0], [0.85, r(-3 * g)], [1.08, r(-3 * g)], [1.2, r(14 * g)]]
clips["telegraph"] = {"view": "front", "length": T, "loop": False, "tracks": tel}

# drop: legs splay a little and paddle while it lowers (blended in by the drop amount)
D = 2.0
drop = {}
for s in "lr":
    g = side_sign(s)
    for n in range(1, 5):
        a = g * leg_in(n)
        spread = {1: 1.0, 2: 0.9, 3: 0.5, 4: 0.3}[n]
        drop[f"leg_{s}{n}"] = wave(D, 1.5 * a, n * 0.3, base=-7 * a * spread)
        drop[f"leg_{s}{n}_lo"] = wave(D, 2.0 * a, n * 0.3 + 0.2, base=-9 * a * spread)
    drop[f"palp_{s}"] = [[0, r(6 * g)], [1.0, r(8 * g)], [2.0, r(6 * g)]]
clips["drop"] = {"view": "front", "length": D, "loop": True, "tracks": drop}

out = {
    "_note": "The attic spider's cutout rig (user decision 2026-12-04: animated like the family's walks, not from AI sheets). Parts are cut from spider_design.png by tools/art/spider_rig_cut.gd (the \"cut\" block) into rig/; built by tools/art/rig_build.py spider into assets/art/characters/spider/. Canvas px of the 1024 painting; clip dx/dy in built px (scale 0.5). hang: no image, the pivot at the spinnerets, swings the whole spider on its thread. Leg 4 is the front pair next to the fangs.",
    "cut": src["cut"], "scale": 0.5, "height_m": 1.0, "px_per_m": 100,
    "views": {"front": {"foot": [512, 950], "parts": parts}},
    "points": {"attach": ["abdomen", 514, 176], "abdomen": ["abdomen", 513, 320], "head": ["ceph", 513, 525],
               "eye_l": ["ceph", 490, 572], "eye_r": ["ceph", 535, 572], "mouth": ["ceph", 512, 665]},
    "clips": clips,
}
open(path, "w").write(json.dumps(out, indent="\t") + "\n")
print("wrote", path, len(parts), "parts", list(clips))
