# Test Evidence: S3-B3 — Monocle as light (sight light)

> **Story**: `production/sprints/sprint-003.md` § "S3-B3 — Monocle as light" (no story file)
> **Story Type**: Visual/Feel (with Logic tests) — evidence in `production/qa/evidence/`, gate BLOCKING
> **Date**: 2026-11-28
> **Tester**: Claude (session review of user-run captures)
> **Build / Commit**: uncommitted working tree on branch feat/godot-setup-room-spike, sprint 003

---

## What Was Tested

The monocle's flat cones replaced by a warm floor light (`SightLight`, `RoomStage._draw_cones`, `visual_style.json` `sight_light`): bright core equal to the `stealth.json` detection zone, glow to 1.1× fading out, warm pool at the feet, per-light-level strength; drawn after rugs and before anything standing. Third `light-test` capture (7 shots). Source: progress log, 2026-11-28 S3-B3 entries.

**Acceptance criteria covered**: AC-1, AC-2, AC-4, AC-5. AC-3 and AC-6 not verified.

---

## Acceptance Criteria Results

| # | Criterion (short) | Result | Notes |
|---|---|---|---|
| AC-1 | Pure `SightLight` geometry; bright core equals detection range and angle exactly; glow at `glow_factor` ≈ 1.1; detection tests untouched and green | PASS | `tests/unit/stealth/sight_light_test.gd` (5); mutation "core 5% too far" caught. Detection never reads the light. Suite 641 green, no exit leak. |
| AC-2 | Light on the floor under furniture and characters; NPC small warm halo | PASS | Drawn as a floor item after rugs, before standing pieces; warm pool at the feet. Bathroom: light runs under the laundry basket, which covers it (correct). |
| AC-3 | Readable in a bright room (kitchen by day) and a dark one (library at night) with a measured contrast target | NOT VERIFIED | The capture picked rooms by time (parents', grandparents' bedrooms, bathroom, hall, dining room, corridor); kitchen-by-day and library-at-night were not shot, and no luminance contrast was measured. Light read in every captured room. |
| AC-4 | Ghost, characters and furniture never covered | PASS | Third capture: no one covered by light. |
| AC-5 | Toggle (Q), monocle lifetime and sprint 001 tests unchanged | PASS | Full suite green (641). The no-monocle shot (l06) shows no light. Q toggle not separately exercised in the capture. |
| AC-6 | "Менше руху" run shows no pulsing | NOT VERIFIED | No reduced-motion run of the light is recorded. |

---

## Screenshots

All 7 files confirmed on disk in `production/qa/evidence/sprint-003-light/`.

| # | Filename | What It Shows | AC |
|---|---|---|---|
| 1 | `l00-parents_bedroom-0610.png` | Parents' bedroom 06:10, light clear | AC-1, AC-2 |
| 2 | `l01-grandparents_bedroom-0620.png` | Grandparents' bedroom, deep and wide fans | AC-1, AC-2 |
| 3 | `l02-upper_bathroom-0630.png` | Bathroom: weakest but readable; basket covers light | AC-2, AC-4 |
| 4 | `l03-hall-0710.png` | Hall | AC-2, AC-4 |
| 5 | `l04-dining_room-0720.png` | Dining room: four lights overlapping round the table | AC-2, AC-4 |
| 6 | `l05-upper_corridor-0810.png` | Corridor: deep zone bright over the rug, glow fading to the front | AC-1, AC-2 |
| 7 | `l06-upper_corridor-no-monocle.png` | Same room without the monocle: no light | AC-5 |

---

## Test Conditions

- **Game state at start**: `light-test` walks the clock in 10-minute steps and shoots the first 6 rooms where someone who can notice faces into the room, then one room without the monocle.
- **Platform / hardware**: Linux, Godot 4.7.2, 1280×720 windowed captures run by the user (`bash tools/play.sh light-test`).
- **Framerate during test**: not recorded.
- **Special setup**: none beyond the capture mode.

---

## Observations

- First capture: no light in any shot (empty rooms, or the person faced the wall) — capture fault, not drawing; fixed.
- Second capture: light too weak; rugs drawn over it, night grade dimmed it. Fixed by drawing after rugs and `strength` per light level (dark 1.5, dim 1.25, bright 1.35).
- Bathroom is the weakest reading (small dark room).

---

## QA cycle 2026-11-29

- 2026-11-29 /team-qa: AC-3 (kitchen by day, library at night) and AC-6 (reduced motion) walked in play by the user: PASS. No measured contrast figure.

---

## Sign-Off

| Role | Name | Date | Signature |
|---|---|---|---|
| Lead (designer, solo developer) | User | 2026-11-28 | [x] Approved — "B3 signed off" |
