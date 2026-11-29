## QA Sign-Off Report: Sprint 003
**Date**: 2026-11-29 · `/team-qa sprint` (team.size individual: qa-lead at gates, qa-tester for cases)
**qa.level**: minimal — tests waived as evidence (709/709 still ran); screenshots required.
**Smoke**: PASS — `production/qa/smoke-2026-11-29.md`. **Plan**: `qa-plan-sprint-003-2026-11-29.md`. **Cases**: `production/qa/test-cases/s3-*-cases.md` (31, all PASS).

### Test Coverage Summary
| Story | Type | Auto Test | Manual QA | Result |
|---|---|---|---|---|
| A1 Front yard | Visual/Feel | Waived | Screenshots + sign-off | PASS |
| A2 Attic | Visual/Feel | Waived | Screenshots + sign-off | PASS |
| A3 Workshop | Visual/Feel | Waived | Screenshots + sign-off | PASS |
| A4 Doors | Visual/Feel | Waived | Screenshots + sign-off | PASS |
| A5 Windows | Visual/Feel | Waived | Screenshots + sign-off | PASS WITH NOTES (AC-4 no before/after set, accepted) |
| A6 Rugs | Visual/Feel | Waived | Screenshots + sign-off | PASS |
| B1 Respawn point | Logic | Waived | AC walk 6/6 | PASS |
| B2 Respawn limit | Integration + UI | Waived | AC walk 7/7; HUD marks checked in play | PASS WITH NOTES (no retained HUD screenshot; waived by the lead) |
| B3 Monocle light | Visual/Feel | Waived | Screenshots + sign-off; spot checks 3/3 | PASS WITH NOTES (AC-3 contrast judged by eye, not measured) |
| C1 Minimap | UI | Waived | Screenshots + sign-off | PASS |
| D1 Stairs | Integration | Waived | Evidence + sign-off; spot checks 2/2 | PASS |
| E1 Item ecology | Logic | Waived | AC walk 6/6 | PASS |
| E2 Trash bin | Integration + UI | Waived | Screenshots + sign-off | PASS WITH NOTES (AC-8 discard mode deferred) |
| F1 Nest feedback | Visual/Feel | Waived | Screenshots + sign-off; spot check 1/1 | PASS |
| F2 Kitchen food | Visual/Feel | Waived | Screenshots + sign-off | PASS WITH NOTES (AC-2 no 1600×900 shot, accepted) |
| F3 Easel | Visual/Feel | Waived | Screenshots + sign-off | PASS |
| G1 Endgame buttons | UI | Waived | Screenshots + sign-off; Tab/Enter 1/1 | PASS |
| P0 Prep | Config/Data | Waived | Smoke PASS | PASS |
| P5 Integration | Integration | Waived | Smoke PASS; code review APPROVED WITH SUGGESTIONS | PASS |

### Bugs Found
None on file, none filed (`production/qa/bugs/` does not exist).

### Verdict: APPROVED WITH CONDITIONS

**Conditions**:
1. B2 HUD screenshot: the lead's waiver departs from "screenshots not waived at minimal"; recorded and dated in `evidence/sprint-003-endgame-evidence.md`. A later capture clears it.
2. B3 AC-3 asks for a measured contrast figure: measure it, or reword the AC to the visual check done.
3. Accepted partials, no action: A5 AC-4, F2 AC-2, E2 AC-8 (discard mode → backlog).
4. `house_game.gd` 1951/1960 lines: next sprint's wiring needs a split first.

### Next Step
Resolve the conditions before advancing (S3/S4: none open), then `/gate-check`.
