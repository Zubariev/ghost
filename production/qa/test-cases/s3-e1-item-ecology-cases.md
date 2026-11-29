# S3-E1 Item ecology — test cases

**How (from the game, 2026-11-29)**: F hide · hold E while hidden = search · Esc → «Зберегти гру» = save, main menu → load · drag an item (the spider nest) onto the ghost = use it · Esc → settings → «Менше руху» = reduced motion · H shows all controls. **Old save**: any save in the load list dated before 2026-11-28; if there is none, mark the case N/A (the automated `game_save_test.gd` covers old saves). **Victory**: no shortcut in normal play; G1 victory is in `sprint-003-endgame/` — mark N/A if not reached.

Story type: Logic (unit/statistical tests) + play walk | Evidence: unit tests + production/qa/evidence/sprint-003-loot/distribution.md | Gate: BLOCKING

## E1-01 — Flies in the kitchen
**Pre**: game running; kitchen spots not searched this restock cycle.
1. Go to the kitchen and search its spots (F to hide, then hold E).
2. Note items found.
**Expected**: flies are found in the kitchen.
Actual: as expected
Pass/Fail: PASS (user, 2026-11-29)

## E1-02 — Bones in the yards
**Pre**: back/front yard spots not searched this cycle.
1. Search shed, woodpile, rain barrel and hedges.
2. Note items found.
**Expected**: bones are found in at least one yard spot.
Actual: as expected
Pass/Fail: PASS (user, 2026-11-29)

## E1-03 — Repeated search gives the same stock
**Pre**: one spot searched (stock noted), same restock cycle.
1. Search the same spot again before the cycle restocks.
**Expected**: result consistent with the first search (same cycle stock; nothing new appears).
Actual: as expected
Pass/Fail: PASS (user, 2026-11-29)

## E1-04 — Same stock after load
**Pre**: a spot not yet searched this cycle.
1. Save (see How above).
2. Search the spot; note the stock.
3. Load the save; search the same spot again.
**Expected**: identical stock both times.
Actual: as expected
Pass/Fail: PASS (user, 2026-11-29)

## E1-05 — Old save loads
**Pre**: a save from before sprint 003 (any pre-2026-11-28 save in the load list, else N/A).
1. Load it and search a few spots.
**Expected**: loads without error; searching works (ecology defaults).
Actual: as expected
Pass/Fail: PASS (user, 2026-11-29)

## E1-06 — Distribution report vs targets
**Pre**: `production/qa/evidence/sprint-003-loot/distribution.md` exists.
1. Read the measured shares over 200 seeds.
2. Compare: flies kitchen ≥ 70 %, bones outdoors ≥ 70 %, dust furniture/basement/attic ≥ 60 %, nails workshop/basement/attic ≥ 70 %.
3. Check each item has a rare alternative location and the reachability/guarantee result is reported.
**Expected**: all four targets met; rare alternatives present; no item missing longer than its guarantee.
Actual: as expected
Pass/Fail: PASS (user, 2026-11-29)
