# Test Evidence: S3-A6 — Rugs audit and variety

> **Story**: `production/sprints/sprint-003.md` § "S3-A6" (no story file)
> **Story Type**: Visual/Feel (with Logic tests) — evidence in `production/qa/evidence/`, gate BLOCKING
> **Date**: 2026-11-29
> **Tester**: Claude (session review of user-run captures)
> **Build / Commit**: uncommitted working tree on branch feat/godot-setup-room-spike, sprint 003

---

## What Was Tested

Six new rug textures (prompts #25–30) keyed as rug variants: hall runner, upper-corridor rag runner (turned to run along the corridor), bathroom bath mat, children's starry round rug, parents' braided oval, library green rug; living and dining rooms keep the Persian rug. Rug sizes adjusted so nothing straddles an edge.

---

## Acceptance Criteria Results

| # | Criterion (short) | Result | Notes |
|---|---|---|---|
| AC-1 | At least 5 rug textures; the bathroom shows no Persian rug | PASS | 7 textures; `rug_overlap_test` (varied rugs and the bath mat; mutation caught). |
| AC-2 | No footprint straddles a rug edge except chairs at a table | PASS | `rug_overlap_test` (restored overnight version + new check). |
| AC-3 | Rug and furniture data are the only edits | PASS | `visual_style.json` rugs, `furniture.json` rug pieces. |
| AC-4 | Captures of every rug room | PASS | See below. |

---

## Screenshots

Files confirmed on disk in `production/qa/evidence/sprint-003-props/`.

| # | File | Supports |
|---|---|---|
| 1 | day-08-hall.png | AC-1, AC-4 |
| 2 | day-14-upper_corridor.png | AC-1, AC-4 |
| 3 | day-13-upper_bathroom.png | AC-1, AC-4 |
| 4 | day-04-children_bedroom.png | AC-1, AC-4 |
| 5 | day-12-parents_bedroom.png | AC-1, AC-4 |
| 6 | day-10-library.png | AC-1, AC-4 |
| 7 | day-11-living_room.png | AC-4 |
| 8 | day-05-dining_room.png | AC-2, AC-4 |

---

## Test Conditions

- **Platform / hardware**: Linux, Godot 4.7.2, 1280×720 windowed captures run by the user (`bash tools/play.sh …`).
- **Framerate during test**: not recorded.
- **Suite at sign-off**: 709 tests green, no exit leak.

---

## Observations

- The hall runner's gold diamonds are lost at game scale; it reads as a plain red rug (candidate to redo).

---

## Sign-Off

| Role | Name | Date | Signature |
|---|---|---|---|
| Lead (designer, solo developer) | User | 2026-11-29 | [x] Approved — signed off in the sign-off round 2026-11-29 |
