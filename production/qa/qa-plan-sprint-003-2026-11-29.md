# QA Plan: Sprint 003 — QA cycle 2026-11-29 (/team-qa)

**Scope**: 17 stories + P0, P5. Types and status: `production/qa/team-qa-strategy-sprint-003-2026-11-29.md`. qa.level minimal: tests waived (709 green as the developer's guard).

**Manual QA (one play session)**
- **B1**: caught by contact, while hiding, in the yard → ghost unhidden in the back yard; new game starts in the Hall.
- **B2**: 4 real catches; simultaneous contacts cost one; save after catch 2 → load → 1 left; 4th catch → loss banner, "На головну" works. **Screenshots** of the HUD at 2, 1, 0 left (with the last-chance tint) → `production/qa/evidence/sprint-003-respawn/`.
- **E1**: kitchen flies, yard bones; same stock on a repeated search and after load; review `sprint-003-loot/distribution.md`.
- **Spot checks**: B3 kitchen by day, library at night, "Менше руху"; D1 stairs walk without a pop, two people on the stairs; F1 burst does not block input; G1 Tab/Enter on the end screens. Optional: F2 at 1600×900.

**Out of scope**: A1, A2, A3, A4, A6, C1, F3 (signed, evidence complete); E2 discard mode (deferred); advisory playtests; non-PC platforms.

**Entry**: smoke PASS (`smoke-2026-11-29.md`); stable build; Must Have stories done or signed (sprint log).
**Exit**: every in-scope story PASS / PASS WITH NOTES / FAIL with a bug filed; B2 HUD screenshots on disk.
