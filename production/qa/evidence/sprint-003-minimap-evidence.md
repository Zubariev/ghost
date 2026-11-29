# Test Evidence: S3-C1 — Minimap redesign

> **Story**: `production/sprints/sprint-003.md` § "S3-C1" (no story file)
> **Story Type**: UI — evidence in `production/qa/evidence/`, gate BLOCKING
> **Date**: 2026-11-29
> **Tester**: Claude (session review of user-run captures)
> **Build / Commit**: uncommitted working tree on branch feat/godot-setup-room-spike, sprint 003

---

## What Was Tested

The minimap shows rooms and the ghost only (`MinimapModel`, no NPC data). After user review ("drawn and lost by the daughter, so it must look like a children's drawing on crumpled paper") it was redrawn as a crayon drawing on generated crumpled paper (prompt #36, `assets/art/ui/map_paper.png`): wobbly crayon outlines and scribble fills (`CrayonMap`, seeded per room), a roof over the top floor, a sun, a red ring round the ghost's room, the glowing ghost marker; panel 300×160. The map-found note was redrafted to match (draft for the user).

---

## Acceptance Criteria Results

| # | Criterion (short) | Result | Notes |
|---|---|---|---|
| AC-1 | MinimapModel: rooms, floors, outdoor flags, ghost room; no NPC data; one ghost marker | PASS | `minimap_model_test.gd`. |
| AC-2 | NPC colours and dots gone | PASS | Code removed in S3-C1. |
| AC-3 | Panel style; distinct ghost marker, pulsing unless reduced motion | PASS (changed) | The user replaced the gothic panel direction with the daughter's crayon drawing; marker and ring distinct on every crayon colour. |
| AC-4 | Map appears only once found, stays in MAP_SIZE, floor stacking kept | PASS | `31-hud-no-map-hint.png` (no map), `33`, `34`; `crayon_map_test.gd` (outline and scribble stay on the plan; mutation caught). |
| AC-5 | Capture at 1280×720 | PASS | See below. |

---

## Screenshots

Files confirmed on disk in `production/qa/evidence/sprint-003-map/`.

| # | File | Supports |
|---|---|---|
| 1 | 31-hud-no-map-hint.png | AC-4 |
| 2 | 32-library-bookshelf-map-in-grid.png | AC-4 |
| 3 | 33-map-found-note.png | AC-4 (new note) |
| 4 | 34-slots-map-family-bar-floats.png | AC-3, AC-5 |

---

## Test Conditions

- **Platform / hardware**: Linux, Godot 4.7.2, 1280×720 windowed captures run by the user (`bash tools/play.sh …`).
- **Framerate during test**: not recorded.
- **Suite at sign-off**: 709 tests green, no exit leak.

---

## Observations

- The map-found text is a [ЧЕРНЕТКА] draft for the user to rewrite.

---

## Sign-Off

| Role | Name | Date | Signature |
|---|---|---|---|
| Lead (designer, solo developer) | User | 2026-11-29 | [x] Approved — signed off in the sign-off round 2026-11-29 |
