# Test Evidence: S3-E2 — Front-yard trash bin (with the shake)

> **Story**: `production/sprints/sprint-003.md` § "S3-E2 — Front-yard trash bin" (no story file)
> **Story Type**: Visual/Feel + UI (with Logic tests) — evidence in `production/qa/evidence/`, gate BLOCKING
> **Date**: 2026-11-29 (logic 2026-11-28)
> **Tester**: Claude (session review of user-run captures)
> **Build / Commit**: uncommitted working tree on branch feat/godot-setup-room-spike, sprint 003

---

## What Was Tested

The front-yard `trash_bin` piece (0.94, 0.72; footprint 0.25×0.25; rules in `loot.json` `bin`, reach 1.6 m, confirm 8 s): drag-to-bin discard via `GhostLoot.discard`, Shift for the whole stack, the monocle's two-step confirmation, `GhostStats.discarded`, and the `BinShake` rock plus a floating "−n <item>". Capture: `bin-test`, 11 shots cropped round the bin. Source: progress log, 2026-11-28 and 2026-11-29 S3-E2 entries.

**Acceptance criteria covered**: AC-1 (piece), AC-2, AC-3, AC-6, AC-7, AC-9. AC-5 (test, 2026-11-29). AC-1 (painted sprite, part of S3-A1), AC-8 not verified; AC-4 not applicable.

---

## Acceptance Criteria Results

| # | Criterion (short) | Result | Notes |
|---|---|---|---|
| AC-1 | `trash_bin` piece in the front yard, footprint in `movement.json`, geometry snapshot updated on purpose, painted sprite | PASS (piece) / NOT VERIFIED (sprite) | Piece and snapshot done. The bin is a code-drawn placeholder "until A1 paints it"; no painted sprite recorded. |
| AC-2 | Drop ring on the bin within 1.6 m while dragging; drop discards; Shift carries the stack (×n) | PASS | `tests/unit/ui/hud_drag_test.gd` (2), `tests/integration/save/trash_bin_test.gd`; mutation "reach check removed" caught. Implemented as `GhostLoot.discard` (not `remove`). "−2 Пил" seen in capture. |
| AC-3 | Only inventory counts change; nothing becomes searchable again; emptied kind frees its slot | PASS | `tests/unit/ghost/ghost_loot_discard_test.gd` (6). |
| AC-4 | Discarding below a crafting claim releases the claim | N/A | Checked, not needed: the crafting star takes units out of the inventory, so no claims exist. |
| AC-5 | Crafted items and elixirs can be discarded | PASS | `tests/integration/save/trash_bin_test.gd` `test_crafted_items_and_elixirs_go_into_the_bin_too` (added 2026-11-29): both elixirs and the spider nest go in, counted in the stats. |
| AC-6 | Monocle asks for confirmation; confirmed → removed, `Monocle` records `gone` | PASS | 3 tests in `tests/unit/monocle/monocle_test.gd`; mutation "confirmation removed" caught. b07 asks, b08 thrown away (slot gone). |
| AC-7 | Short shake and floating "−n Пил"; discard counted in the stats summary | PASS (shake, text) | `tests/unit/art/bin_shake_test.gd` (4), `trash_bin_test.gd` +1 (mutation "shake on every drop" caught). Capture: tilt one way at 0.13 s, the other at 0.23 s, settled by 0.38 s; "−2 Пил", "−1 Кістка", "−1 Монокль". Deviation: the whole bin rocks (≤ 6°, hop ≤ 4 px, 0.5 s), not the lid. Summary line "Викинуто в бак: n" implemented; not recorded as seen in a capture. |
| AC-8 | Keyboard/click discard mode | NOT VERIFIED | Not implemented (deferral candidate 2). |
| AC-9 | Drag units stay one per drag for the ghost drop | PASS | The ghost still takes one unit (`hud_drag_test.gd`). |

---

## Screenshots

All 11 files confirmed on disk in `production/qa/evidence/sprint-003-bin/`.

| # | Filename | What It Shows | AC |
|---|---|---|---|
| 1 | `b00-beside-the-bin.png` | Ghost beside the bin | AC-1, AC-2 |
| 2–5 | `b01-shake-0.05s.png` … `b04-shake-0.38s.png` | Shake: tilt, tilt back, settle | AC-7 |
| 6 | `b05-after.png` | After the stack discard | AC-2, AC-7 |
| 7 | `b06-bone-0.1s.png` | "−1 Кістка" over the bin | AC-7 |
| 8 | `b07-monocle-asks.png` | Monocle first drop: warning | AC-6 |
| 9 | `b08-monocle-gone-0.1s.png` | Monocle thrown away | AC-6 |
| 10 | `b09-after-all.png` | Final state, monocle slot gone | AC-3, AC-6 |
| 11 | `b10-reduced-motion-0.1s.png` | Reduced motion: bin still | AC-7 |

---

## Test Conditions

- **Game state at start**: `bin-test` capture mode, ghost within reach of the bin in the front yard.
- **Platform / hardware**: Linux, Godot 4.7.2, 1280×720 windowed captures run by the user (`bash tools/play.sh bin-test`).
- **Framerate during test**: not recorded.
- **Special setup**: "Менше руху" on for b10.

---

## Observations

- Defect found and fixed in review: two texts from the same floor point did not stack, so "−1 Кістка" covered the top of "−1 Монокль". Floor-point texts now stack 16 px apart. Regression test `test_two_texts_over_the_bin_at_once_do_not_overlap` in `tests/integration/save/trash_bin_test.gd`, watched failing on the old code. Not recaptured (optional); the shots on disk predate the fix.
- Suite 661 green at sign-off, no exit leak.

---

## QA cycle 2026-11-29

- 2026-11-29: the painted bin sprite (AC-1) is recorded in `sprint-003-front-yard-evidence.md` (prompt #32).

---

## Sign-Off

| Role | Name | Date | Signature |
|---|---|---|---|
| Lead (designer, solo developer) | User | 2026-11-29 | [x] Approved — "E2 signed off" |
