# Test Evidence: S3-A1 — Front yard overhaul

> **Story**: `production/sprints/sprint-003.md` § "S3-A1" (no story file)
> **Story Type**: Visual/Feel (with Logic tests) — evidence in `production/qa/evidence/`, gate BLOCKING
> **Date**: 2026-11-29
> **Tester**: Claude (session review of user-run captures)
> **Build / Commit**: uncommitted working tree on branch feat/godot-setup-room-spike, sprint 003

---

## What Was Tested

The front yard repainted to the reference: a mansion backdrop across the back wall and into the sky strip (`backdrop_front_yard_mansion.png`, 4.0 m), an open iron-fence side wall with standing posts and a soft floor shadow, cobbles with leaves, grass beds with a soil band and ink rim under the hedges, oak and hydrangeas, the swing oak with a lantern, fountain, bench, the painted bin (prompt #32), and night lights (lit windows and lanterns kept warm by `NightLights` in the tinted room). Several review rounds with the user (fountain moved, beds, posts, border, bin).

---

## Acceptance Criteria Results

| # | Criterion (short) | Result | Notes |
|---|---|---|---|
| AC-1 | Composition spike shown and accepted before full art | PASS | Facade spike (prompt #1) accepted with a crop by the user. |
| AC-2 | Mansion spans the back wall at day, dusk and night; warm windows against a cooler surround | PASS | `day-04`, `evening-04`, `night-04-front_yard.png`; night lights via the light masks. |
| AC-3 | Every existing gameplay piece unchanged; new pieces decor only (the bin the one gameplay piece) | PASS | `yard_geometry_test` and its snapshot (bin at (0.74, 0.9), source note); decor fields limited. |
| AC-4 | Ghost reaches the whole floor; oak, posts and bin hide nothing | PASS | Paths unchanged (decor has no footprint); captures show hedges and bin clear. |
| AC-5 | No sprite above the alpha-audit threshold | PASS | Cut-outs checked on a dark background; bench patch cleared. |
| AC-6 | The sprint-002 porch is part of the facade | PASS | The entrance, steps and door are in the backdrop painting. |

---

## Screenshots

Files confirmed on disk in `production/qa/evidence/sprint-003-attic/`.

| # | File | Supports |
|---|---|---|
| 1 | day-04-front_yard.png | AC-2, AC-4 |
| 2 | evening-04-front_yard.png | AC-2 |
| 3 | night-04-front_yard.png | AC-2 (night lights) |

---

## Test Conditions

- **Platform / hardware**: Linux, Godot 4.7.2, 1280×720 windowed captures run by the user (`bash tools/play.sh …`).
- **Framerate during test**: not recorded.
- **Suite at sign-off**: 709 tests green, no exit leak.

---

## Observations

- The hedges, oak and bin read clearly; leaves lie on the cobbles. Recorded PROVISIONAL in `docs/art/environments/FRONT_YARD.md`.

---

## Sign-Off

| Role | Name | Date | Signature |
|---|---|---|---|
| Lead (designer, solo developer) | User | 2026-11-29 | [x] Approved — signed off in the sign-off round 2026-11-29 |
