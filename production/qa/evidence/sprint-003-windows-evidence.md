# Test Evidence: S3-A5 — Windows audit

> **Story**: `production/sprints/sprint-003.md` § "S3-A5" (no story file)
> **Story Type**: Visual/Feel (with Logic tests) — evidence in `production/qa/evidence/`, gate BLOCKING
> **Date**: 2026-11-29
> **Tester**: Claude (session review of user-run captures)
> **Build / Commit**: uncommitted working tree on branch feat/godot-setup-room-spike, sprint 003

---

## What Was Tested

Windows tabulated in `docs/art/environments/WINDOWS.md` with a rule measured from the shipped images (sill 0.8–1.2 m, head 1.8–2.25 m, French windows only in ground-floor living spaces). The living-room and parents' bedroom outliers were re-cut smaller and raised (no repaint), glass masks remade.

---

## Acceptance Criteria Results

| # | Criterion (short) | Result | Notes |
|---|---|---|---|
| AC-1 | WINDOWS.md lists the windows and the rule | PASS | File exists. |
| AC-2 | Every outlier fixed or recorded as an exception | PASS | Two re-cut; `window_rule_test` (3; failed on the old images). |
| AC-3 | Open/closed, glass masks and draught still work | PASS | Existing window tests green. |
| AC-4 | Before/after captures of every windowed room | PARTIAL | After captures below; the before state is the sprint-003-baseline captures, not a side-by-side set. |

---

## Screenshots

Files confirmed on disk in `production/qa/evidence/sprint-003-props/`.

| # | File | Supports |
|---|---|---|
| 1 | day-11-living_room.png | AC-2, AC-4 |
| 2 | day-12-parents_bedroom.png | AC-2, AC-4 |
| 3 | day-09-kitchen.png | AC-4 |
| 4 | day-04-children_bedroom.png | AC-4 |
| 5 | day-15-workshop.png | AC-4 |
| 6 | night-15-workshop.png | AC-3 (open) |

---

## Test Conditions

- **Platform / hardware**: Linux, Godot 4.7.2, 1280×720 windowed captures run by the user (`bash tools/play.sh …`).
- **Framerate during test**: not recorded.
- **Suite at sign-off**: 709 tests green, no exit leak.

---

## Observations

- No side-by-side before/after set was made; the user signed off on the after captures.

---

## Sign-Off

| Role | Name | Date | Signature |
|---|---|---|---|
| Lead (designer, solo developer) | User | 2026-11-29 | [x] Approved — signed off in the sign-off round 2026-11-29 |
