# S3 spot checks — B3, D1, F1, G1

**How (from the game, 2026-11-29)**: F hide · hold E while hidden = search · Esc → «Зберегти гру» = save, main menu → load · drag an item (the spider nest) onto the ghost = use it · Esc → settings → «Менше руху» = reduced motion · H shows all controls. **Old save**: any save in the load list dated before 2026-11-28; if there is none, mark the case N/A (the automated `game_save_test.gd` covers old saves). **Victory**: no shortcut in normal play; G1 victory is in `sprint-003-endgame/` — mark N/A if not reached.

Story types: B3 Visual/Feel, D1 Integration, F1 Visual/Feel, G1 UI | Evidence: play walk (+ captures per story) in production/qa/evidence/ | Gate: BLOCKING

## B3-01 — Monocle light, kitchen by day
**Pre**: monocle owned; daytime; family member in the kitchen.
1. Enter the kitchen; press Q to turn the monocle on.
2. Look at the person's sight light on the floor.
**Expected**: lantern-like light readable on the bright floor; ghost, characters and furniture not covered; NPC has a small warm halo.
Actual: as expected
Pass/Fail: PASS (user, 2026-11-29)

## B3-02 — Monocle light, library at night
**Pre**: monocle owned; night; family member in the library.
1. Enter the library; press Q.
2. Look at the sight light.
**Expected**: light readable in the dark room; ghost, characters and furniture not covered.
Actual: as expected
Pass/Fail: PASS (user, 2026-11-29)

## B3-03 — Monocle with "Менше руху"
**Pre**: "Менше руху" on (see How above).
1. Press Q with a family member in view.
2. Watch the light for ~10 s.
3. Press Q again.
**Expected**: no pulsing; Q toggles the light off as before.
Actual: as expected
Pass/Fail: PASS (user, 2026-11-29)

## D1-01 — Stairs without a pop
**Pre**: a family member about to change floor between hall and upper corridor.
1. Watch them climb up (and later one coming down).
2. Watch the step-off at the top/bottom.
**Expected**: visibly walks along the staircase (back-facing up, front-facing down); no pop or jump between the last climb frame and arrival.
Actual: as expected
Pass/Fail: PASS (user, 2026-11-29)

## D1-02 — Two people on the stairs
**Pre**: two family members due on the stairs at nearly the same time (watch the morning floor changes; N/A if it never happens).
1. Watch both on the stairs.
**Expected**: drawn in order, no overlap; neither freezes mid-stairs.
Actual: as expected
Pass/Fail: PASS (user, 2026-11-29)

## F1-01 — Nest burst does not block input
**Pre**: spider nest usable; ghost in a clean indoor room.
1. Use the nest (see How above).
2. During the burst, move the ghost / open the bar.
**Expected**: burst ≤ 1.5 s with "Кімната вкрилась павутинням"; input responds during it; room ends in the dirty look.
Actual: as expected
Pass/Fail: PASS (user, 2026-11-29)

## F1-02 — Refused nest use
**Pre**: ghost in an already dirty room or outdoors.
1. Use the nest.
**Expected**: a clear refusal text; no burst.
Actual: as expected
Pass/Fail: PASS (user, 2026-11-29)

## G1-01 — Keyboard on the loss banner
**Pre**: loss banner shown (B2-06 or days loss).
1. Check a button has focus without clicking.
2. Press Tab to move focus between "Грати знову" and "На головну".
3. Press Enter on "На головну".
**Expected**: default focus visible; Tab moves it; Enter opens the main menu.
Actual: as expected
Pass/Fail: PASS (user, 2026-11-29)

## G1-02 — Keyboard on the victory banner
**Pre**: victory banner shown (no shortcut: N/A unless reached in play).
1. Tab to "Грати знову"; press Enter.
**Expected**: the game restarts.
Actual: as expected
Pass/Fail: PASS (user, 2026-11-29)

## G1-03 — Nothing runs behind the banner
**Pre**: any end banner shown.
1. Watch the scene behind for ~10 s.
**Expected**: clock stopped; family and spiders not moving.
Actual: as expected
Pass/Fail: PASS (user, 2026-11-29)
