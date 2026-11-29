# QA Strategy: Sprint 003 (team-qa Phase 2)
**Date**: 2026-11-29
**Author**: qa-lead
**Settings**: qa.level=minimal (automated tests WAIVED as QA evidence for Logic/Integration/Config; screenshots and user sign-off required for Visual/Feel and UI at every level), team.size=individual, collaborative
**Inputs**: `production/qa/qa-plan-sprint-003-2026-11-28.md` (types inferred, no story files, no GDDs), `production/sprints/sprint-003.md`, 13 evidence docs `production/qa/evidence/sprint-003-*-evidence.md`, `production/qa/smoke-2026-11-29.md`

**Smoke Check**: PASS — production/qa/smoke-2026-11-29.md
**Open bugs in scope**: none on file

Note: `production/qa/bugs/` does not exist, so this is "no bug records", not a verified-clean bug list. The user played the build during the smoke check and reported nothing failing.

## Strategy Table

Automated tests are WAIVED for QA evidence at minimal. The files named are the developer's existing guard (all 709 green in the smoke check; every file named in the smoke report exists on disk), listed for reference, not as a gate.

| Story | Type | Automated Required | Manual Required | Blocker? |
|-------|------|--------------------|-----------------|----------|
| S3-P0 Prep | Config/Data | WAIVED (advisory). Baseline recorded; smoke is the gate. | Smoke pass (done). Confirm day-log baseline file exists (D1 depends on it). | No |
| S3-A1 Front yard | Visual/Feel (+Config/Data) | WAIVED. Guard: `tests/integration/data/yard_geometry_test.gd`, `tests/unit/art/{backdrop,night_lights,open_side_wall}_test.gd` | Screenshots + sign-off: DONE (evidence doc signed 2026-11-29). Residual: none recorded. | No |
| S3-A2 Attic | Visual/Feel (+Config/Data) | WAIVED. Guard: `attic_geometry_test.gd`, `attic_descent_test.gd` | Screenshots + sign-off: DONE (2026-11-29). Lantern offset was moved after the last capture; user signed that capture (advisory re-look). | No |
| S3-A3 Workshop | Visual/Feel | WAIVED. Guard: `workshop_layout_test.gd`, `workshop_paths_test.gd`, `sprite_hygiene_test.gd` | Screenshots + sign-off: DONE (signed after the window-clear recapture). Day and night captures exist. | No |
| S3-A4 Doors | Visual/Feel (+Logic) | WAIVED. Guard: `door_art_test.gd`, `door_geometry_test.gd` | Screenshots + `DOORS.md` audit (exists) + sign-off: DONE. | No |
| S3-A5 Windows | Visual/Feel (+Config/Data) | WAIVED. Guard: `window_rule_test.gd` | Sign-off DONE; `WINDOWS.md` exists. **PARTIAL**: AC-4 has no side-by-side before/after set (after captures against the `sprint-003-baseline` captures only). Accepted by the user. | No (carry as recorded partial) |
| S3-A6 Rugs | Visual/Feel | WAIVED. Guard: `rug_overlap_test.gd`, `rug_variant_test.gd` | Screenshots + sign-off: DONE. Note the sprint log says the hall runner's gold diamonds are lost at play scale (redo candidate, not a criterion). | No |
| S3-B1 Respawn point | Logic | WAIVED. Guard: `tests/integration/save/ghost_respawn_test.gd`, `tests/integration/data/ghost_respawn_data_test.gd` | Manual AC walk (no evidence doc exists): hit by contact, found hiding and hiding-spot use; ghost lands unhidden in the back yard; new game starts in the Hall; caught while already in the yard; save/load during the fright. The QA plan's "headless log + one back-yard capture" under `sprint-003-respawn/` was never produced (directory absent). | No |
| S3-B2 Respawn limit / Game Over | Integration (+Logic, UI) | WAIVED. Guard: `ghost_respawn_limit_test.gd`, `stealth_respawn_limit_test.gd`, `ghost_respawns_test.gd` | Manual walk of four real catches (the smoke check passed "respawn and Game Over on the 4th catch", unspecific). Also: simultaneous catches use one recovery, peripheral notice uses none, save after catch 2 leaves 1, an old save loads with 3. **UI screenshots needed**: HUD marks at 3/2/1/0 left and "last chance" tint (AC-4). No dedicated HUD capture is on file; marks appear only incidentally (endgame e03 sets the count directly, so it is not play evidence). The caught-loss banner is retained (`sprint-003-endgame/e03-loss-caught.png`). | **Conditional**: UI evidence is BLOCKING at every level. Cleared by one retained HUD capture (or the user confirming that an existing capture shows the marks and the 0-left tint). |
| S3-B3 Monocle light | Visual/Feel (+Logic) | WAIVED. Guard: `sight_light_test.gd`, `monocle_test.gd` | Sign-off DONE (2026-11-28). **NOT VERIFIED**: AC-3 (kitchen by day and library at night were not shot; no luminance contrast measured, though the AC requires a measured target) and AC-6 (no reduced-motion run). | No (user accepted; carry both as unverified, see Concerns) |
| S3-C1 Minimap | UI | WAIVED. Guard: `minimap_model_test.gd`, `crayon_map_test.gd` | Screenshots + sign-off: DONE (crayon redesign signed 2026-11-29). Recorded change: AC-3 panel style was replaced by the user's crayon-on-paper direction (the criterion text is stale). | No |
| S3-D1 Stairs | Integration (+Visual/Feel) | WAIVED. Guard: `tests/unit/movement/family_stairs_test.gd` | Capture review + day-log comparison + sign-off: DONE (2026-11-28). **NOT VERIFIED**: AC-2 (side walk clip reused, not back/front; stride, lean and no-pop transition not recorded) and the two-people-on-stairs half of AC-3. | No (carry both as unverified) |
| S3-E1 Item ecology | Logic (+Config/Data) | WAIVED. Guard: `loot_ecology_test.gd`, `ghost_loot_ecology_test.gd`, `loot_ecology_data_test.gd` | Manual AC walk (no evidence doc): review `sprint-003-loot/distribution.md` (exists) against the 70/70/60/70 percent targets; in-play spot-check (kitchen flies, yard bones); same stock on repeated search and after load; early-game bone/dust supply still sufficient for recipes and roots. Optional playtest (new-player search guessing) is advisory. | No |
| S3-E2 Trash bin | Integration (+UI) | WAIVED. Guard: `trash_bin_test.gd`, `hud_drag_test.gd`, `bin_shake_test.gd` | Capture + step-through + sign-off: DONE (2026-11-29). **NOT VERIFIED**: AC-8 discard mode (not implemented, a pre-declared deferral; the QA plan item is conditional on scope) and the painted-sprite half of AC-1 in the E2 doc (superseded: the A1 doc records the painted bin, prompt #32; annotate the E2 doc). AC-4 N/A. | No |
| S3-F1 Nest feedback | Visual/Feel | WAIVED. Guard: `nest_burst_test.gd`, `nest_use_test.gd`, `nest_burst_save_test.gd` | Burst/refusal captures + sign-off: DONE (2026-11-28). **NOT VERIFIED**: AC-2 "does not block input" is not recorded as tested or seen. The smoke check passed "nest burst" without that detail. | No (one-minute in-play check) |
| S3-F2 Kitchen food | Visual/Feel | WAIVED. Guard: `sprite_hygiene_test.gd` | Sign-off DONE (shared F2/F3 doc). **PARTIAL**: AC-2 readable at 1280x720 only; no 1600x900 capture. | No (carry as recorded partial; one capture closes it) |
| S3-F3 Easel | Visual/Feel | WAIVED. Guard: `sprite_hygiene_test.gd` | Children's room day and night captures + sign-off: DONE. | No |
| S3-G1 Endgame buttons | UI (+Integration) | WAIVED. Guard: `tests/integration/save/endgame_test.gd` | Screenshots e01-e04 on disk + sign-off DONE. Residual: Tab/Enter by hand and "per outcome" button behaviour are not recorded; the smoke check covered "На головну" after the 4th catch only. | No |
| S3-P5 Integration | Integration | WAIVED. Guard: `house_game_size_test.gd`, `game_save_test.gd` | Smoke PASS (done). All 13 evidence docs signed. Remaining: this QA cycle, the sign-off report, and the `house_game.gd` net-growth guard (about 120 lines) and demo spec v0.18 / art docs listed in the sprint scope were not confirmed in my inputs. | No |

## Evidence Check

- Evidence docs on disk: 13, all with an approved sign-off row (A1, A2, A3, A4, A5, A6, B3, C1, D1, E2, F1, F2/F3, G1). No evidence doc for B1, B2, E1, P0, P5 (expected for Logic/Integration/Config at minimal, but B2's UI part needs screenshots).
- Screenshot files named in the evidence docs: every one resolves on disk. Three names that did not resolve under `evidence/` (`backdrop_front_yard_mansion.png`, `window_open.png`, `map_paper.png`) are asset files, and all three exist under `assets/art/`; they are not missing evidence.
- The QA plan names evidence folders that do not exist (`sprint-003-respawn/`, `sprint-003-monocle/`, `sprint-003-spider/`, `sprint-003-areas/`). The retained captures live under other folders (`sprint-003-art/`, `-attic/`, `-light/`, `-nest/` and others). Plan paths are stale, not evidence gaps, except B1's capture and the B2 HUD capture, which have no substitute.
- A3 and C1 were first rejected by the user, then recaptured and signed off. The sign-off dates are consistent with the progress log.

## Manual QA Effort Estimate

Most stories are already signed off. Remaining work is walking the Logic/Integration criteria that have no evidence doc and closing recorded partials.

| Block | Stories | Sessions |
|-------|---------|----------|
| Logic/Integration AC walk in play | B1, B2 (four catches, save/load, old save), E1 spot-check and distribution review | 0.5 |
| One capture session to close UI/visual gaps | B2 HUD at 3/2/1/0, B3 kitchen-day and library-night plus reduced-motion, F2 at 1600x900 | 0.25 |
| Spot checks of unverified items | F1 input not blocked, G1 Tab/Enter and per-outcome, D1 two people on stairs | 0.25 |
| Sign-off report, bug triage (none open), tidy evidence annotations | all | 0.25 |
| **Total** | | **about 1.25 sessions** (optional playtests for E1 and B2 add 1 each, advisory) |

## Concerns

1. B2 UI evidence gap: HUD recovery marks (3/2/1/0 and the "last chance" tint) have no dedicated retained screenshot; UI evidence is BLOCKING at every level. This is the only conditional blocker.
2. Signed-off stories with unverified criteria recorded by their own docs: B3 AC-3 (measured contrast, kitchen-day and library-night) and AC-6 (reduced motion); D1 AC-2 and half of AC-3; F1 AC-2 input; E2 AC-8 and AC-1 sprite. The user signed each; I recommend recording them as accepted partials in the sign-off report rather than re-opening the stories. B3 AC-3 is the weakest (the AC itself requires a measured target).
3. Recorded partials: A5 AC-4 (no side-by-side before/after) and F2 AC-2 (no 1600x900 capture).
4. B1 has no manual evidence beyond tests and the smoke batch; the plan's back-yard capture was never taken. At minimal this is waived for a Logic story, so it is advisory.
5. No `production/qa/bugs/` directory: "none on file" cannot be read as "bug-free"; the sign-off report should say so.
6. Sprint DoD items not evidenced in my inputs: `/code-review` for the sprint, and the sprint-log task marks; the sign-off report should confirm both.
