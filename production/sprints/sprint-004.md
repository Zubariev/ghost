# Sprint 004 — 2026-12-05 to 2026-12-12: Curses and the first room anomalies

Planned 2026-12-05 with `/sprint-plan` from a team consultation (game, systems, level, UX designers; producer).
**Approved by the user 2026-12-05.** Workflow `minimal`, review mode `solo` (*PR-SPRINT skipped — Solo mode*).
No story files exist (`production/epics/` is absent) and none are invented: this document is the plan, as in sprints
001–003. No `production/sprint-status.yaml` (user choice). No milestone, no risk register. Baseline to hold:
**851 gdUnit4 test cases green** (commit `e8cbc0e`). Design: `design/anomalies.md` (approved 2026-12-05) plus the
curse rules below.

**QA plan: run `/qa-plan sprint` before implementation begins** (user decision 2026-12-05).

## Sprint goal
The ghost crafts a curse, drags it onto a hiding spot in a room whose roots knot he owns, and the curse fires that
room's anomaly when its target is there; at least the kitchen tower and the workshop figure in the flicker work end to
end, with all tests green.

## Goal prerequisites
| Needed to show the goal | Status |
|---|---|
| Playable house (`src/game/house_game.tscn`), gdUnit4 | exists (851 green) |
| Curse rules | decided 2026-12-05 (below) |
| Silhouette image (flicker), hanging-bulb prop image | **missing** — prompts written in S4-04/S4-05; the user generates them |
| Windowed capture of the anomalies | built by S4-07 (`anomaly-test`); the user runs it (the session cannot open a window) |

## Curse rules (user decisions 2026-12-05)
1. **One curse per anomaly**: 9 recipes. Owning a room-bond knot unlocks that room's curse recipes (R2, R3, R10 unlock
   two each). R3 and R10 knot costs +1 bone; others unchanged.
2. **Recipes** (systems designer, provisional): 5–7 units of existing materials; the wake and the puddle (several
   targets) also need 1 ectoplasm. No new material.

   | Knot | Curse → anomaly | Ingredients |
   |---|---|---|
   | R2 | bell → tricycle rides alone | rusty_nail 2, old_thread 2, cobweb 2 |
   | R2 | mourning → girl at the stairs | cobweb 3, old_thread 2, candle_stub 1 |
   | R3 | shroud → the wake | ectoplasm 1, old_thread 3, candle_stub 2 |
   | R3 | stillness → all heads turn | bone 2, candle_stub 2, dust 2 |
   | R4 | clatter → the tower | rusty_nail 3, fly 3, dust 1 |
   | R6 | flicker → figure in the flicker | candle_stub 2, ink 1, rusty_nail 2 |
   | R8 | claret → the puddle | ectoplasm 1, fly 2, ink 1, dust 2 |
   | R10 | doll → tea party | old_thread 2, feather 2, dust 2 |
   | R10 | static → woman in the screen | ink 2, cobweb 2, rusty_nail 1 |
3. **Placing**: drag the curse from the inventory onto one of its room's two hiding spots, ghost in range — drag and
   drop only, like the elixirs and the monocle (user decision 2026-12-05: no slot keys; 1/2/3 stay the speed keys). Placing costs **20 energy** (14 in the bonded room) and the
   "energy above cost" rule applies. Placing is the cast: the ghost hides in the spot for 4–8 game minutes; spotted →
   the curse and the energy are lost, usual detection penalty.
4. **Works now or refused** (user decision 2026-12-05, replaces the waiting trap): a drop is accepted only if, at that
   moment, every condition holds (right room and spot, the target present doing the listed activity, knot owned, not
   fired today, energy above cost, nobody at the spot). Otherwise it is refused with a warning naming the reason,
   nothing is spent and the curse stays in the inventory. When accepted, the cast runs and the anomaly fires at its end
   if the condition still holds; if the target left during the cast, the curse and energy are refunded with a warning.
5. **Limits**: each anomaly fires once per day; one cast at a time.
6. **Roots**: each room knot's details list the curse(s) it unlocks; curse items are drawn as a code-made scrap of old
   paper.
7. **Feedback**: a small ghost-cyan mark on cursed furniture (player only), a "Curses" line in the room panel; time keeps
   running while dragging; one first-time hint.
8. **Hits**: as approved (−15 one target); the wake capped at −8 per diner.
9. **Anchors** (level designer): tower → kitchen table; flicker → workshop crate; puddle → parents' double bed; tea party →
   toy box; woman in the screen → computer desk (made a hiding spot); the wake → dining table; all heads turn →
   sideboard (heads turn toward the sideboard corner: every seat is taken); tricycle → hall chest; girl at the stairs →
   stairs (she stands at their front edge).

## Tasks

### Must Have (critical path)
| ID | Task | Agent/Owner | Est. Days | Dependencies | Acceptance Criteria |
|---|---|---|---|---|---|
| S4-00 | Polish baseline: one full 3-day run with a restart, `--print-fps` logged | user + qa-tester | 0.5 | – | `production/qa/fps-2026-11-29.log` exists; `/gate-check polish` rerun; repeated at sprint end |
| S4-01 | Anomaly system: data table (anomaly, room, knot, target, activity, anchor, hit), own file outside `house_game.gd` (one hook line), once per day, saved and loaded (dawn expiry and cleaning wipes replaced by "works now or refused", 2026-12-05) | gameplay-programmer | 2 | – | Unit tests: fire conditions, once per day, refusal reasons, save/load; `house_game.gd` ≤ 1960 lines |
| S4-02 | Curse items and recipes: 9 items (`loot.json`), recipes (`recipes.json`) unlocked by R2/R3/R4/R6/R8/R10, R3/R10 +1 bone, shown in the crafting screen | systems-designer + gameplay-programmer | 1 | S4-01 | Data tests: each knot unlocks its recipes; crafting works |
| S4-03 | Placing: drag onto valid hiding spots (drag and drop only), highlights and tooltips, refusals (wrong room, already cursed, someone there), 20-energy cast with hide and fizzle, cyan mark, HUD "Curses" line, first-time hint | ui-programmer | 2.5 | S4-01, S4-02 | Unit tests: valid/invalid drops, fizzle, energy rule; screenshots |
| S4-04 | **The tower** (kitchen table): grandma cooking, back turned → chairs stack on the table, cupboards open; fright, −15 | technical-artist | 1.5 | S4-01 | Trigger test; screenshot of the tower |
| S4-05 | **The figure in the flicker** (workshop crate): new hanging-bulb prop flickers; silhouette first at the window, then closer each flash, then behind the father; fright, −15 | technical-artist | 2 | S4-01, images | Trigger test; screenshots of each step |

### Should Have
| ID | Task | Agent/Owner | Est. Days | Dependencies | Acceptance Criteria |
|---|---|---|---|---|---|
| S4-06 | **The puddle** (parents' bed): ambiguous dark-red pool with a cyan rim spreads while both sleep; they wake, fright, −10 each, replacing that night's sleep penalty | technical-artist | 2 | S4-01, texture image | Trigger and no-stacking tests; screenshot |
| S4-07 | `anomaly-test` capture mode (all built anomalies in one run); data: computer desk becomes a hiding spot; `design/anomalies.md` updated (curse rules, heads turn toward the sideboard) | gameplay-programmer | 0.5 | S4-04 | The user captures every built anomaly in one run |

### Nice to Have
| ID | Task | Agent/Owner | Est. Days | Dependencies | Acceptance Criteria |
|---|---|---|---|---|---|
| S4-08 | **The woman in the screen** (computer desk): yūrei-style figure clipped by the monitor slides partly out while the son games; fright, −15 (homage limits as in `design/anomalies.md`) | technical-artist | 2 | S4-01, S4-07, image | Trigger test; screenshot |

**Deferred to sprint 005:** the tea party (the doll's own cutout rig), the wake, all heads turn, the tricycle rides alone
(a hall tricycle object was not approved — open), the girl at the stairs.

## Capacity
- Total days: 6 (2026-12-05 to 2026-12-12), agents in parallel (~18 agent-days); the binding limit is the user's
  image-generation and capture loop (producer).
- Buffer (20%): reserved for reruns of images and captures.
- Available: Must ≈ 9.5 agent-days, Should ≈ 2.5, Nice ≈ 2.

## Carryover from Previous Sprint
| Task | Reason | New Estimate |
|---|---|---|
| — | Sprint 003 stories all signed off; the postponed Polish-gate run is S4-00 | — |

## Risks
| Risk | Probability | Impact | Mitigation |
|---|---|---|---|
| Generated images hallucinate (silhouette, bulb, puddle, woman) | High | Medium | Single objects on white, motion in code; reject and rerun |
| `house_game.gd` line cap (1934/1960) | Medium | High | One hook line; logic in own files |
| Several agents editing `room_stage.gd` | Medium | Medium | One owner at a time; each anomaly draws in its own helper (StairWell pattern) |
| The user's capture and sign-off loop | High | Medium | One `anomaly-test` mode; batch captures |
| Material supply is an estimate (40–50 units/day) | Medium | Medium | Check in the S4-00 run; recipes are data |
| Silhouette and bulb images missing at start | High | Medium | Prompts written first in S4-05; S4-04 needs no new image |

## Dependencies on External Factors
- The user generates images (silhouette, bulb, puddle texture, woman) with `tools/art/kichat_browser.py --jobs …`.
- The user runs the windowed captures (`bash tools/play.sh anomaly-test`) and signs off.

## Definition of Done for this Sprint
- [ ] All Must Have tasks completed
- [ ] All tasks pass acceptance criteria
- [ ] QA plan exists (`production/qa/qa-plan-sprint-004-[date].md`, from `/qa-plan sprint`)
- [ ] All Logic/Integration tasks have passing unit/integration tests (851+ green)
- [ ] Smoke check passed (`/smoke-check sprint`)
- [ ] QA sign-off report: APPROVED or APPROVED WITH CONDITIONS (`/team-qa sprint`)
- [ ] No S1 or S2 bugs in delivered features
- [ ] Retained screenshots in `production/qa/evidence/` for every built anomaly
- [ ] Design documents updated for any deviations (`design/anomalies.md`)
