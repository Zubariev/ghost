## Smoke Check Report
**Date**: 2026-11-29 (01:25, unattended: the user asked for the sprint to be finished overnight)
**Sprint**: Sprint 003 — World Polish, Gameplay Systems & Immersion (`production/sprints/sprint-003.md`)
**Engine**: Godot 4.7.2 (GDScript)
**QA Plan**: `production/qa/qa-plan-sprint-003-2026-11-28.md`
**Argument**: sprint

**Environment**: `project-coherence.sh`: 5 checked, 0 differ, 1 not checked (no renderer set in project.godot).
CI configured (`.github/workflows/tests.yml`). This session cannot open a Godot window (the sandbox lacks the X11
and Wayland libraries), so no build was launched and no screenshot taken here.

---

### Automated Tests

**Status**: PASS (682 tests, 682 passing; 0 errors, 0 failures, 0 flaky, 0 orphans)
Command: `godot --headless -s -d --remote-debug tcp://127.0.0.1:0 res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://tests --ignoreHeadlessMode`
(after `--import`). Exit leak check (`--verbose --quit-after 120`): no leaked objects.

---

### Test Coverage

| Story | Type | Test File(s) | Coverage Status |
|-------|------|--------------|----------------|
| P0 prep | Config/Data | `tests/integration/scenario/day_log_guard_test.gd`, `tests/unit/art/sprite_alpha_test.gd` | COVERED |
| S3-B1 respawn point | Logic | `ghost_respawn_data_test.gd`, `tests/integration/save/ghost_respawn_test.gd` | COVERED |
| S3-B2 respawn limit | Logic | `ghost_respawns_test.gd`, `stealth_respawn_limit_test.gd`, `ghost_respawn_limit_test.gd`, morale tests | COVERED |
| S3-E1 item ecology | Logic | `loot_ecology_test.gd`, `ghost_loot_ecology_test.gd`, `loot_ecology_data_test.gd` | COVERED |
| S3-E2 trash bin | Integration | `trash_bin_test.gd`, `ghost_loot_discard_test.gd`, `hud_drag_test.gd`, `bin_shake_test.gd` | COVERED |
| S3-C1 minimap | UI | `tests/unit/ui/minimap_model_test.gd` + `hud-test` screenshots | COVERED / MANUAL |
| S3-D1 stairs | Logic + Visual | `family_stairs_test.gd`, `stairs_data_test.gd` + `sprint-003-stairs/` | COVERED / MANUAL |
| S3-G1 endgame | UI (+Integration) | `tests/integration/save/endgame_test.gd` + `sprint-003-endgame/` | COVERED / MANUAL |
| S3-B3 sight light | Visual/Feel | `sight_light_test.gd` + `sprint-003-light/` | MANUAL |
| S3-F1 nest burst | Visual/Feel | `nest_use_test.gd`, `nest_burst_test.gd`, `nest_burst_save_test.gd` + `sprint-003-nest/` | MANUAL |
| S3-A4 doors | Visual/Feel | `door_art_test.gd`, `door_geometry_test.gd` + `sprint-003-doors/` | MANUAL |
| S3-A5 windows | Visual/Feel | `window_rule_test.gd` (captures pending) | MANUAL |
| S3-A6 rugs | Visual/Feel | `rug_overlap_test.gd`, `rug_variant_test.gd` (textures and captures pending) | MANUAL |
| S3-F3 easel | Visual/Feel | `sprite_hygiene_test.gd` (capture pending) | MANUAL |
| S3-A1 front yard | Visual/Feel | `backdrop_test.gd`, `yard_geometry_test.gd` (art not made: image service down) | MANUAL |
| S3-A2 attic | Visual/Feel | `attic_descent_test.gd` (art not made) | MANUAL |
| S3-A3 workshop | Visual/Feel | `workshop_paths_test.gd`, `sprite_hygiene_test.gd` (art not made) | MANUAL |
| S3-F2 kitchen food | Visual/Feel | — (art not made) | MANUAL |

**Summary**: 8 covered (logic/integration), 10 manual, 0 missing, 0 expected.

---

### Manual Smoke Checks

- [ ] Build launched this session — **NOT RUN: build not launched this session** (no window possible here; the
      user was asleep). The batches below were not asked.
- [-] Game launches without crash — not checked
- [-] New game starts — not checked
- [-] Sprint mechanics (respawn limit, bin, nest, monocle light, stairs) — not checked by hand (covered by tests)
- [-] Save / load — not checked by hand (covered by tests)
- [-] Performance — not checked this session

---

### Missing Test Evidence

All Logic and Integration stories have test coverage.

---

### Verdict: NOT ASSESSED

The automated suite passes (682/682), but Batch 1 could not be executed: no build was launched this session. Next
step for the user: run `bash tools/play.sh`, start a new game, play a few minutes (catch, bin, nest, monocle,
stairs), save and load, then re-run `/smoke-check sprint` — or answer its Batch 1/2 questions.
