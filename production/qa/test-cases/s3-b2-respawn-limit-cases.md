# S3-B2 Respawn limit and Game Over — test cases

**How (from the game, 2026-11-29)**: F hide · hold E while hidden = search · Esc → «Зберегти гру» = save, main menu → load · drag an item (the spider nest) onto the ghost = use it · Esc → settings → «Менше руху» = reduced motion · H shows all controls. **Old save**: any save in the load list dated before 2026-11-28; if there is none, mark the case N/A (the automated `game_save_test.gd` covers old saves). **Victory**: no shortcut in normal play; G1 victory is in `sprint-003-endgame/` — mark N/A if not reached.

Story type: Integration (+ UI for the HUD marks) | Evidence: playtest + screenshots in production/qa/evidence/sprint-003-respawn/ | Gate: BLOCKING

## B2-01 — Catches 1–3 respawn; HUD counts down (screenshots)
**Pre**: new game; HUD shows three recovery marks next to the energy bar.
1. Get caught by deep contact (catch 1); user takes an OS screenshot -> `production/qa/evidence/sprint-003-respawn/hud-2-left.png`.
2. Catch 2; OS screenshot -> `hud-1-left.png`.
3. Catch 3; OS screenshot -> `hud-0-left.png`.
**Expected**: each catch respawns the ghost in the back yard and greys one mark (2, 1, 0 left); "last chance" tint only at 0 left; three screenshots on disk.
Actual: as expected
Pass/Fail: PASS (user, 2026-11-29)

## B2-02 — Simultaneous contacts cost one
**Pre**: fresh game or known count; two family members in one room.
1. Note recoveries left.
2. Glide so both see the ghost deeply at the same moment (same game minute).
**Expected**: one respawn; recoveries left drops by exactly 1.
Actual: as expected
Pass/Fail: PASS (user, 2026-11-29)

## B2-03 — Peripheral notice does not count
**Pre**: note recoveries left.
1. Let a family member notice the ghost only peripherally (no deep contact).
**Expected**: no respawn; recoveries left unchanged.
Actual: as expected
Pass/Fail: PASS (user, 2026-11-29)

## B2-04 — Save after catch 2, load keeps the count
**Pre**: 2 catches made (1 left).
1. Save (see How above).
2. Quit to main menu and load that save.
**Expected**: HUD shows 1 recovery left (two grey marks); next catch takes it to 0.
Actual: as expected
Pass/Fail: PASS (user, 2026-11-29)

## B2-05 — Old save starts at 0 used
**Pre**: a save made before sprint 003 (any pre-2026-11-28 save in the load list, else N/A).
1. Load it.
**Expected**: loads without error; HUD shows 3 recoveries left.
Actual: as expected
Pass/Fail: PASS (user, 2026-11-29)

## B2-06 — 4th catch ends the game
**Pre**: 3 catches made (0 left, last-chance tint).
1. Get caught a 4th time.
2. Read the banner.
3. Activate "На головну".
**Expected**: ghost is not moved; loss banner with the "caught" loss title and "Повернень використано: 3 з 3"; "На головну" opens the main menu.
Actual: as expected
Pass/Fail: PASS (user, 2026-11-29)

## B2-07 — HUD marks with "Менше руху"
**Pre**: "Менше руху" turned on (Esc → settings).
1. Get caught once; watch the mark change.
2. Reach 0 left; watch the last-chance tint.
**Expected**: marks and tint change without pulsing or motion.
Actual: as expected
Pass/Fail: PASS (user, 2026-11-29)
