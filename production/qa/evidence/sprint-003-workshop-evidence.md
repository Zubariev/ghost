# Test Evidence: S3-A3 — Workshop

> **Story**: `production/sprints/sprint-003.md` § "S3-A3" (no story file)
> **Story Type**: Visual/Feel (with Logic tests) — evidence in `production/qa/evidence/`, gate BLOCKING
> **Date**: 2026-11-29
> **Tester**: Claude (session review of user-run captures)
> **Build / Commit**: uncommitted working tree on branch feat/godot-setup-room-spike, sprint 003

---

## What Was Tested

Open window regenerated as an edit of the closed one (#16), both states in one crop box, defringed, glass masks remade; eight decor props (tool board, jar shelf, sacks, vice on its post, stool, tin lantern on the workbench, sawhorse, plank stack). After user review the pegboard, shelf and plank stack were repainted straight-on (#33–35), and the pegboard was narrowed so the open casements stay clear.

---

## Acceptance Criteria Results

| # | Criterion (short) | Result | Notes |
|---|---|---|---|
| AC-1 | Open window matches the closed frame, no shattered pane | PASS | `window_open.png` from #16; `night-15-workshop.png` shows it open. |
| AC-2 | Rack and every new sprite pass the alpha audit (bright fringe ≤ 0.05) | PASS | `sprite_hygiene_test` (workshop sprites). |
| AC-3 | 8–10 new props, ≥ 14 pieces, no new blockers on paths | PASS | `workshop_layout_test.gd` (≥ 14, new pieces are decor) and `workshop_paths_test.gd`. |
| AC-4 | Hiding spots and interaction points keep ids and positions | PASS | `workshop_layout_test.gd` (five gameplay pieces). |
| AC-5 | Captures at day and night | PASS | See below. Extra: `test_wall_decor_leaves_the_open_window_clear` (user review; watched failing). |

---

## Screenshots

Files confirmed on disk in `production/qa/evidence/sprint-003-props/`.

| # | File | Supports |
|---|---|---|
| 1 | day-15-workshop.png | AC-3, AC-5 |
| 2 | night-15-workshop.png | AC-1, AC-5 (open window clear) |

---

## Test Conditions

- **Platform / hardware**: Linux, Godot 4.7.2, 1280×720 windowed captures run by the user (`bash tools/play.sh …`).
- **Framerate during test**: not recorded.
- **Suite at sign-off**: 709 tests green, no exit leak.

---

## Observations

- The first wall pieces were drawn turned (the old prompt suffix asked for a three-quarter view); the straight-on prompts are the pattern for future wall pieces.

---

## Sign-Off

| Role | Name | Date | Signature |
|---|---|---|---|
| Lead (designer, solo developer) | User | 2026-11-29 | [x] Approved — signed off after the window-clear recapture 2026-11-29 |
