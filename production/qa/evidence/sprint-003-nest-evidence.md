# Test Evidence: S3-F1 — Spider nest activation feedback (burst)

> **Story**: `production/sprints/sprint-003.md` § "S3-F1 — Spider nest activation feedback" (no story file)
> **Story Type**: Visual/Feel (with Logic tests) — evidence in `production/qa/evidence/`, gate BLOCKING
> **Date**: 2026-11-28
> **Tester**: Claude (session review of user-run captures)
> **Build / Commit**: uncommitted working tree on branch feat/godot-setup-room-spike, sprint 003

---

## What Was Tested

The burst when the nest dirties a room: `NestUse` wraps `SpiderTrade.dirty_room` and fires `nest_used(room_id, at)` once per use; `NestBurst` (presentation, never saved) plays 1.4 s of 7 code-drawn spiders and creeping web threads with a floating "Кімната вкрилась павутинням", ending on the `RoomWear` dirty look; reduced motion gives a 0.6 s fade. Captures: living room (normal), kitchen (reduced motion, recaptured). Source: progress log, 2026-11-28 S3-F1 entries.

**Acceptance criteria covered**: AC-1, AC-2 (input part not verified), AC-3, AC-4, AC-5, AC-6.

---

## Acceptance Criteria Results

| # | Criterion (short) | Result | Notes |
|---|---|---|---|
| AC-1 | Burst only when `dirty_room` returns true (`nest_used` once per use); refused use shows a clearer text, no burst | PASS | `tests/unit/ghost/nest_use_test.gd` (4). Refusal lines `LOG_NEST_REFUSED_DIRTY` / `_OUTDOORS`; already-dirty refusal seen in n07. Outdoors refusal covered by test only. |
| AC-2 | ≤ 1.5 s, does not block input, last frame equals the dirty look (`RoomWear` dirt reaches 1) | PASS (duration, end look) / NOT VERIFIED (input) | 1.4 s; dirt eases in over 1 s; n06 visibly dirty after. `tests/unit/art/nest_burst_test.gd` (7). Input not blocking is not recorded as tested or seen. |
| AC-3 | 6–8 tiny spiders scatter and fade; webs creep along floor and wall edges; floating text | PASS | ≈7 spiders over the rug at 0.35 s, threads to the corners at 0.65–0.95 s, floating text seen. Deviation: spiders are code-drawn (body, head, eight legs), not the scaled painted body — at 6 px the painting would not read. |
| AC-4 | With "Менше руху" a brief fade, not a motion | PASS | Kitchen recapture: n09 pale veil over the whole floor at once, n10 fading, n11 dirty; no spiders or threads at any point. |
| AC-5 | Saving during the burst does not replay it after a load | PASS | `tests/integration/save/nest_burst_save_test.gd` (3); mutation "no stop on load" makes the no-replay test fail. |
| AC-6 | Gameplay effect unchanged | PASS | `NestUse` wraps `dirty_room` without changing it; suite 655 green, no exit leak. |

---

## Screenshots

All 12 files confirmed on disk in `production/qa/evidence/sprint-003-nest/`.

| # | Filename | What It Shows | AC |
|---|---|---|---|
| 1 | `n00-living-room-clean.png` | Living room before use | AC-2 |
| 2–6 | `n01-burst-0.1s.png` … `n05-burst-1.3s.png` | Burst at 0.1 / 0.35 / 0.65 / 0.95 / 1.3 s: spiders, threads, floating text | AC-2, AC-3 |
| 7 | `n06-after-dirty.png` | Living room dirty (corner webs, dust, dull wash) | AC-2 |
| 8 | `n07-refused-already-dirty.png` | Refusal line, no burst | AC-1 |
| 9 | `n08-kitchen-clean.png` | Kitchen clean, without the old line | AC-4 |
| 10–12 | `n09-reduced-motion-0.1s.png`, `n10-reduced-motion-0.4s.png`, `n11-reduced-motion-after.png` | Reduced motion: veil, fading, dirty | AC-4 |

---

## Test Conditions

- **Game state at start**: `nest-test` capture mode; the room is cleaned first (a new game starts with every room dirty, so the nest only works after the family has cleaned).
- **Platform / hardware**: Linux, Godot 4.7.2, 1280×720 windowed captures run by the user (`bash tools/play.sh nest-test`).
- **Framerate during test**: not recorded.
- **Special setup**: "Менше руху" on for n09–n11.

---

## Observations

- First review: the reduced-motion veil was brown-grey and vanished on the red kitchen tiles; changed to pale web colour, 0.4 fading out. The kitchen "clean" shot had been taken before cleaning, with the old refusal line; order fixed and n08–n11 recaptured.
- The burst stops on leaving the room and on any load.

---

## QA cycle 2026-11-29

- 2026-11-29 /team-qa: "the burst does not block input" walked in play by the user: PASS.

---

## Sign-Off

| Role | Name | Date | Signature |
|---|---|---|---|
| Lead (designer, solo developer) | User | 2026-11-28 | [x] Approved — "F1 signed off" |
