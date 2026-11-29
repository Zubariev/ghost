# Test Evidence: S3-D1 — Stair traversal (family on the stairs)

> **Story**: `production/sprints/sprint-003.md` § "S3-D1 — Stair traversal" (no story file; the sprint plan is the story record)
> **Story Type**: Visual/Feel (with Logic tests) — evidence in `production/qa/evidence/`, gate BLOCKING
> **Date**: 2026-11-28
> **Tester**: Claude (session review of user-run captures)
> **Build / Commit**: uncommitted working tree on branch feat/godot-setup-room-spike, sprint 003

---

## What Was Tested

Family members climbing and descending the staircase between the hall and the upper corridor instead of vanishing into it: the stair segment in `FamilyMotion`, the staircase paths from `movement.json` `stairs`, the display-only guard, and the `stairs-test` captures (hall going down/up, corridor behind the balustrade). Source: sprint-003 progress log, 2026-11-28 entries for S3-D1.

**Acceptance criteria covered**: AC-1, AC-3 (part), AC-4, AC-5, AC-6, AC-7. AC-2 and the second half of AC-3 not verified.

---

## Acceptance Criteria Results

| # | Criterion (short) | Result | Notes |
|---|---|---|---|
| AC-1 | Stair segment wherever a route changes floor; climb along `movement.json` `stairs` path; room changes only at the crossing, `door_crossed` unchanged | PASS | `tests/unit/movement/family_stairs_test.gd` (6), `tests/integration/data/stairs_data_test.gd`, `tests/integration/movement/house_movement_test.gd` (changed on purpose: between floors it now expects the staircase path ends). Room changes once, at the paths' far ends. `person()` exposes `lift`, `alpha`, `climb`; the log does not name `climb_up`/`climb_down` poses. |
| AC-2 | Up = back-facing walk, down = front-facing with shorter stride, rise, lean; step-off; no pop | NOT VERIFIED | Log: painted rigs reused with the **side** walk clip (not back/front). Stride, lean and the no-pop transition are not recorded. Step-off seen (father stepping off at the bottom, hall capture). |
| AC-3 | Hold/retarget/incident on the stairs deferred to segment end; two people on the stairs draw in order, no overlap | PASS (hold, new goal) / NOT VERIFIED (two people) | Hold (fright) and new goal wait: `family_stairs_test.gd`, mutation "no finish the stairs first" caught. Incidents not named; the 0.15-min stagger draw order is not recorded. |
| AC-4 | 3-day headless day log identical before and after | PASS | `tests/integration/scenario/day_log_guard_test.gd` (fixture `tests/unit/fixtures/day_log_baseline.txt`); drawn day = bare day in `house_movement_test.gd`. |
| AC-5 | Every floor change in all six schedules gives exactly one stair segment in the right direction | PASS | `stairs_data_test.gd`: real house, a real day at 20 frames/min — every hall↔corridor trip climbs on both sides, nearly invisible at the switch; nobody lifted off the stairs. |
| AC-6 | `stairs-test` captures show up and down for two characters | PASS | Hall: children coming down, father stepping off. Corridor (re-capture): son's head and shoulders above the rail, a child fading left; coming up, daughter at the landing, son behind her. |
| AC-7 | No new assets | PASS | Painted rigs reused; capture accepted, so the painted-climb-frames follow-up is not triggered. |

---

## Screenshots

All 28 files confirmed on disk in `production/qa/evidence/sprint-003-stairs/`.

| # | Filename | What It Shows | AC |
|---|---|---|---|
| 1 | `st01-corridor-setting-off.png` | Upper corridor, trip starting | AC-6 |
| 2–6 | `st02`–`st06-corridor-going-down.png` | Going down behind the balustrade (st04 son above the rail, st05 child fading) | AC-1, AC-6 |
| 7–14 | `st07`–`st14-hall-coming-down.png` | Hall: children on the treads, father stepping off | AC-2 (step-off), AC-6 |
| 15 | `st15-hall-after-breakfast.png` | Hall before the trip up | AC-6 |
| 16–23 | `st16`–`st23-hall-going-up.png` | Hall: going up the treads, fading at the top | AC-1, AC-6 |
| 24–28 | `st24`–`st28-corridor-coming-up.png` | Corridor: daughter at the landing, son arriving | AC-6 |

---

## Test Conditions

- **Game state at start**: `stairs-test` capture mode; settles everyone once before the trip, then follows the walk and switches rooms without settling.
- **Platform / hardware**: Linux, Godot 4.7.2, 1280×720 windowed captures run by the user (`bash tools/play.sh stairs-test`).
- **Framerate during test**: not recorded.
- **Special setup**: none beyond the capture mode. Suite at sign-off: 628 green (627 before the corridor fix).

---

## Observations

- First capture showed nobody on the stairs (capture settled people at their goals); fixed in the capture.
- Second capture: corridor feet sank below the balustrade base (y 422–457 vs 405); path now stays behind the railing and sinks only to −0.12 m; guard added in `stairs_data_test.gd` (fails on old data).
- Arrivals by one route stop on the same landing point and overlap briefly (also at doors; not new).
- Side fix: the three catch messages now say "на задній двір" (S3-B1 follow-up).

---

## QA cycle 2026-11-29

- 2026-11-29 /team-qa: AC-2 stairs walk (no pop) and two people on the stairs walked in play by the user: PASS.

---

## Sign-Off

| Role | Name | Date | Signature |
|---|---|---|---|
| Lead (designer, solo developer) | User | 2026-11-28 | [x] Approved — "D1 signed off" |
