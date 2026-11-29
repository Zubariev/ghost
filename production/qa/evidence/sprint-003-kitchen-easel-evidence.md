# Test Evidence: S3-F2 and S3-F3 — Kitchen food art and easel painting

> **Story**: `production/sprints/sprint-003.md` § "S3-F2 and S3-F3" (no story file)
> **Story Type**: Visual/Feel — evidence in `production/qa/evidence/`, gate BLOCKING
> **Date**: 2026-11-29
> **Tester**: Claude (session review of user-run captures)
> **Build / Commit**: uncommitted working tree on branch feat/godot-setup-room-spike, sprint 003

---

## What Was Tested

F2: the user's browser edit of the kitchen table (prompt #31: bowl with dumplings, wooden spoon, rolling pin with flour) cut in at the same box, anchor and size. F3: the easel's cut repaired without a repaint (`tools/art/fill_canvas.gd`): canvas holes 35 % → 0 %, bright fringe 0.14 → 0.004.

---

## Acceptance Criteria Results

| # | Criterion (short) | Result | Notes |
|---|---|---|---|
| F2 AC-1 | Table replaced at the same size, anchor and scale | PASS | Same `props.py` box; visual_style entry identical. |
| F2 AC-2 | Bowl, spoon and rolling pin readable at 1280×720 and 1600×900 | PARTIAL | Readable at 1280×720; no 1600×900 capture was taken. |
| F2 AC-3 | Organic contour, painterly texture, warm palette | PASS | Kitchen capture. |
| F2 AC-4 | Alpha audit passes | PASS | Cut-out checked. |
| F2 AC-5 | Kitchen capture by day and night | PASS | See below. |
| F3 AC-1/2 | Easel same size and anchor; canvas ≥ 99.5 % opaque; fringe ≤ threshold | PASS | `sprite_hygiene_test` (easel; failed on the old sprite). |
| F3 AC-3/4 | Still a child's picture; children's room captures day and night | PASS | House with sun; captures below. |

---

## Screenshots

Files confirmed on disk in `production/qa/evidence/sprint-003-props/`.

| # | File | Supports |
|---|---|---|
| 1 | day-09-kitchen.png | F2 |
| 2 | night-09-kitchen.png | F2 |
| 3 | day-04-children_bedroom.png | F3 |
| 4 | night-04-children_bedroom.png | F3 |

---

## Test Conditions

- **Platform / hardware**: Linux, Godot 4.7.2, 1280×720 windowed captures run by the user (`bash tools/play.sh …`).
- **Framerate during test**: not recorded.
- **Suite at sign-off**: 709 tests green, no exit leak.

---

## Observations

- No 1600×900 capture (F2 AC-2).

---

## Sign-Off

| Role | Name | Date | Signature |
|---|---|---|---|
| Lead (designer, solo developer) | User | 2026-11-29 | [x] Approved — signed off in the sign-off round 2026-11-29 |
