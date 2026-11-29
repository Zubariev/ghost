# Game Audio — design (2026-11-29, /team-audio)

Working spec: `production/audio/game-audio/sfx-spec.md` (sound-designer). Data: `assets/data/audio/audio_events.json`. Code: `src/game/audio/` (`AudioEvents` decides, `SoundBoard` plays). No sound bible yet — draft `design/audio/sound-bible.md` before the next audio pass.

## Direction
Storybook haunted house: warm, small, close sounds; music sets the room's mood. Only the room on screen is heard (user decision): sound never warns of what the player cannot see, so every gameplay signal keeps its visual cue.

## Music (user decisions)
| Where | Track |
|---|---|
| Main menu, the house (day and night; night 4 dB quieter) | The Mischievous Ghost |
| Attic | Spidersong |
| Basement | Stone Whisper |
| End summary | music fades out (no endgame track yet) |
Changes crossfade over 2 s.

## Events with sound
Loops (room on screen): footsteps, stairs, cooking (3 variants), the son's computer, the family meal (`festing`), day ambience through an open window. One-shots: window closed, lamp out, door, search finished, bag full (first 0.8 s), note/map opened, craft, upgrade (pitched up).

## Buses and settings
Master → Music, SFX, Ambience, UI (`default_bus_layout.tres`). Sliders: Загальна гучність (Master), Музика (Music), Звуки (SFX + UI), Атмосфера (Ambience); saved in settings.

## Silent until files exist
Noticed, caught, stove and computer sabotage, window opening, lamp relit, hide/unhide, loot taken, the bin, the spider, energy low/not enough, ghost act done/cancelled, discovery, win/lose stingers (about 25; spec §2).

## Licences (unverified)
MusicGPT tracks: commercial use depends on the plan. Pixabay-style creator files (universfield, soundreality, floraphonic, freesound_community): attribution likely optional. Eight files have no known source. `CREDITS_AUDIO` is a draft.

## Known engine behaviour
An MP3 playing when the game is hard-quit is reported "still in use" by the headless leak check; harmless (reproduced without game code).
