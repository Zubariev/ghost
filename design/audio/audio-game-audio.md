# Game Audio — design (2026-11-29, /team-audio; catch, return and lose sounds added 2026-12-01)

Working spec: `production/audio/game-audio/sfx-spec.md` (sound-designer). Data: `assets/data/audio/audio_events.json`. Code: `src/game/audio/` (`AudioEvents` decides, `SoundBoard` plays). No sound bible yet — draft `design/audio/sound-bible.md` before the next audio pass.

## Direction
Storybook haunted house: warm, small, close sounds; music sets the room's mood. Only the room on screen is heard (user decision): sound never warns of what the player cannot see, so every gameplay signal keeps its visual cue.

## Music (user decisions)
| Where | Track |
|---|---|
| Main menu, the house (day and night; night 4 dB quieter) | The Mischievous Ghost |
| Attic | Spidersong |
| Basement | Stone Whisper |
| End summary | music fades out; on any loss the lose stinger plays (`game_over_lose`); a win stays silent (no file) |
Changes crossfade over 2 s.

## Events with sound
Loops (room on screen): footsteps, stairs, cooking (3 variants), the son's computer, the family meal (`festing`), day ambience through an open window. One-shots: window closed, lamp out, door, search finished, bag full (first 0.8 s), note/map opened, craft, upgrade (pitched up).

### Catch, return and lose (2026-12-01, user decisions; spec `production/audio/new-sfx/sfx-spec.md`)
| Moment (signal) | Sound | Notes |
|---|---|---|
| A family member notices the ghost (`StealthSystem.noticed`, their "?" appears) | their gasp: father, grandpa → `scare_male`; mother, grandma → `scare_female`; son, daughter → `scare_child` (shared, no pitch change) | Per person in data (`scare_voices`); someone not in the map stays silent. 1 s cooldown. |
| A family member catches the ghost (`StealthSystem.contact`, the "!" fright) | `ghost_caught` | Plays at once. |
| The ghost is back at its return point in the back yard (`ghost_returned`) | `ghost_returned` | 0.5 s after the catch; plays in full (about 7 s) over the music, no cut, no ducking. |
| Any loss (end summary shows a loss) | `game_over_lose` (Music bus) | As the summary shows, while the music fades. |

The new files open with silence (up to 0.8 s), so each event skips it with `start_seconds`; the user heard them late at first (2026-12-01) and the delays were shortened; on a second listen the gasp still came late, so it moved from the catch to the "?" moment. No extra room check: noticing and catching both happen in the room on screen. Every moment keeps its visual cue ("?" for the gasp, "!" and the fright clip, the contact and respawn log lines, the recoveries counter, the end summary).

## Buses and settings
Master → Music, SFX, Ambience, UI (`default_bus_layout.tres`). Sliders: Загальна гучність (Master), Музика (Music), Звуки (SFX + UI), Атмосфера (Ambience); saved in settings.

## Silent until files exist
Noticed, stove and computer sabotage, window opening, lamp relit, hide/unhide, loot taken, the bin, the spider, energy low/not enough, ghost act done/cancelled, discovery, the win stinger (about 23; spec §2).

## Licences (unverified)
MusicGPT tracks: commercial use depends on the plan. Pixabay-style creator files (universfield, soundreality, floraphonic, freesound_community): attribution likely optional. Eight files have no known source, plus the six added 2026-12-01 (scare_male, scare_female, scare_child, ghost_caught, ghost_returned, game_over_lose): source to confirm before release. `CREDITS_AUDIO` is a draft.

## Known engine behaviour
An MP3 playing when the game is hard-quit is reported "still in use" by the headless leak check; harmless (reproduced without game code).
