# S3-B1 Respawn in the back yard — test cases

**How (from the game, 2026-11-29)**: F hide · hold E while hidden = search · Esc → «Зберегти гру» = save, main menu → load · drag an item (the spider nest) onto the ghost = use it · Esc → settings → «Менше руху» = reduced motion · H shows all controls. **Old save**: any save in the load list dated before 2026-11-28; if there is none, mark the case N/A (the automated `game_save_test.gd` covers old saves). **Victory**: no shortcut in normal play; G1 victory is in `sprint-003-endgame/` — mark N/A if not reached.

Story type: Integration | Evidence: production/qa/test-cases (playtest) | Gate: BLOCKING (qa.level minimal: AC walk in play)

## B1-01 — Caught by contact in the house
**Pre**: game running, ghost in a house room, a family member awake nearby.
1. Glide into a family member's deep sight until a deep contact (catch) happens.
2. Watch where the ghost appears.
**Expected**: ghost reappears in the back yard next to the old tree, on the floor, not inside furniture, a hiding spot or under the clothesline; any harm action is cancelled.
Actual: as expected
Pass/Fail: PASS (user, 2026-11-29)

## B1-02 — Found while hiding
**Pre**: ghost hidden in a hiding spot in the house; family member approaching.
1. Stay hidden until the family member finds the ghost.
2. Watch the result.
**Expected**: ghost respawns at the same back-yard point, shown unhidden (not still in a hiding state); room and floor shown on HUD/minimap match the back yard.
Actual: as expected
Pass/Fail: PASS (user, 2026-11-29)

## B1-03 — Seen using a hiding spot
**Pre**: family member watching a hiding spot.
1. Enter the hiding spot while the family member sees it (F next to a spot while someone is watching).
**Expected**: same back-yard respawn; ghost unhidden.
Actual: as expected
Pass/Fail: PASS (user, 2026-11-29)

## B1-04 — Caught while already in the yard
**Pre**: ghost in the back yard; family member enters the yard.
1. Let the family member make a deep contact with the ghost.
**Expected**: ghost is returned to the respawn point in the back yard; no freeze, no error; game continues.
Actual: as expected
Pass/Fail: PASS (user, 2026-11-29)

## B1-05 — Save/load during the fright
**Pre**: a catch has just happened (fright in progress).
1. Save during the fright (see How above).
2. Load that save.
**Expected**: ghost in the back yard, unhidden; fright/catch state same as before saving.
Actual: as expected
Pass/Fail: PASS (user, 2026-11-29)

## B1-06 — New game still starts in the Hall
**Pre**: at least one catch made in a previous run.
1. Return to the main menu and start a new game.
**Expected**: ghost starts in the Hall, not the back yard.
Actual: as expected
Pass/Fail: PASS (user, 2026-11-29)
