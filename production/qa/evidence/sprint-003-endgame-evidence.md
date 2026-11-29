# Test Evidence: S3-G1 — Endgame screen buttons

> **Story**: `production/sprints/sprint-003.md` § "S3-G1 — Endgame screen buttons" (no story file)
> **Story Type**: UI (with Integration tests) — evidence in `production/qa/evidence/`, gate BLOCKING
> **Date**: 2026-11-28
> **Tester**: Claude (session review of user-run captures)
> **Build / Commit**: uncommitted working tree on branch feat/godot-setup-room-spike, sprint 003

---

## What Was Tested

The end summary in the menus' look: walnut panel with an antique-gold border (`MenuPanel.BG/BORDER`), "Грати знову" and "На головну" as 260 px `PlaqueButton`s, "Грати знову" focused on open, titles per ending (win, days, caught — S3-B2), actions as methods `_restart` / `_go_to_title`. Capture: `endgame-test`. Source: progress log, 2026-11-28 S3-G1 entries.

**Acceptance criteria covered**: AC-1 to AC-5 (see notes for partial coverage).

---

## Acceptance Criteria Results

| # | Criterion (short) | Result | Notes |
|---|---|---|---|
| AC-1 | Both buttons are `PlaqueButton`s in the banner, default focus, Tab, Enter | PASS | `tests/integration/save/endgame_test.gd` (plaques and focus; mutation "no focus" caught). Capture: plaques read, "Грати знову" lit. Tab/Enter by hand not recorded. |
| AC-2 | `title_requested` leads to the main menu from won and lost outcomes; `restart_requested` reloads | PASS | `endgame_test.gd`: buttons lead to the two actions; main menu scene checked to exist. The log does not say the button test runs per outcome. |
| AC-3 | Nothing runs behind the banner while `is_over()`; headless run after the scene change exits without leaks | PASS | `endgame_test.gd`: clock, walking, energy, ghost unchanged over 30 frames of `_process`; "no exit leak". Stealth and spider updates are not named in the log. |
| AC-4 | Existing summary lines unchanged; B2 loss title and respawn line added | PASS | Summary already existed; titles for win, days, caught tested for all three endings. "Повернення ●●●" marks seen (stairs captures, e03). |
| AC-5 | Captures of the victory and both loss banners | PASS | e01, e02, e03: three titles fit the walnut/gold panel. |

---

## Screenshots

All 5 files confirmed on disk in `production/qa/evidence/sprint-003-endgame/`.

| # | Filename | What It Shows | AC |
|---|---|---|---|
| 1 | `e00-in-play.png` | Game in play before the end | — |
| 2 | `e01-victory.png` | Victory banner, plaques, "Грати знову" lit | AC-1, AC-5 |
| 3 | `e02-loss-days.png` | Loss by days banner | AC-4, AC-5 |
| 4 | `e03-loss-caught.png` | Loss when caught; respawn marks | AC-4, AC-5 |
| 5 | `e04-main-menu-plaque-lit.png` | Main menu (by filename; not described in the progress log) | AC-2 |

---

## Test Conditions

- **Game state at start**: `endgame-test` capture mode; the capture sets the respawn count directly.
- **Platform / hardware**: Linux, Godot 4.7.2, 1280×720 windowed captures run by the user (`bash tools/play.sh endgame-test`).
- **Framerate during test**: not recorded.
- **Special setup**: none. Suite 632 green, no exit leak.

---

## Observations

- e03 shows 3 respawns left only because the capture sets the count directly (in play they update).
- Nit: floating texts show faintly through the 94%-opaque panel.

---

## QA cycle 2026-11-29

- 2026-11-29 /team-qa: Tab/Enter on the end screens walked in play: PASS. S3-B2 HUD marks (3/2/1/0 left, last-chance tint) checked in play by the user; no retained screenshot, waived by the lead.

---

## Sign-Off

UI story: closed by the retained screenshots; a sign-off is welcome but not required. Awaiting user sign-off (the user's "done move forward" after the capture is not a sign-off).

| Role | Name | Date | Signature |
|---|---|---|---|
| Lead (designer, solo developer) | User | 2026-11-29 | [x] Approved — signed off in the sign-off round 2026-11-29 |
