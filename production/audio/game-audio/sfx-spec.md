# Game Audio Spec: Ghost vs. Humans: House Takeover

Status: DRAFT for user review (sound-designer, /team-audio, team.size individual). No code yet.
Date: 2026-11-29. Source files: `SFX/` (commit 96f69df). Code hooks were found by search. Rows marked
"location to confirm" were not verified.

## 1. Direction

**No sound bible exists** (`design/audio/sound-bible.md` is missing). This section stands in for one,
and I recommend promoting it into a sound bible once you approve it.

- **Identity:** a storybook sound. The house is soft and wooden, with close foley and gentle mischief.
  The ghost is felt rather than heard: it has no voice and no whoosh, and its actions are heard
  through the objects it touches.
- **Cozy vs haunted:** the same events sound in both moods. Haunted rooms get treatment, not new
  files: a little more reverb, -2 to -4 semitones of pitch on one-shots, and a low-pass on the
  ambience. Cozy rooms stay dry and full-range. (Proposal; the mood signal is `room_light_changed` /
  `room_cleanliness_changed` in `src/sim/house/house_state.gd`.)
- **Music placement (proposal):**
  | Context | Track | Trigger |
  |---|---|---|
  | Main menu | The_Mischievous_Ghost | `MainMenu` scene ready (`src/game/menu/main_menu.gd`) |
  | House by day | The_Mischievous_Ghost (quieter, -4 dB) | `GameClock.phase_changed(true)` |
  | House by night | Stone_Whisper | `GameClock.phase_changed(false)` |
  | Attic (spider room) | Spidersong crossfades over the day or night track | `GhostNavigator.room_changed(room_id)` == `_spider_room()` |
  | Endgame (win or lose) | No dedicated track (gap). Fade the music out under the summary. | `_show_outcome_if_over()` -> `GameHud.show_outcome(won, ...)` |
  Crossfades last 2 s. The day/night switch also passes through `show_day_card` at dawn.
- **Mix priorities:** (1) warnings that the ghost has been noticed or caught, (2) results of the
  ghost's own actions, (3) family activity foley, (4) ambience, (5) music. The music sits under
  everything.
- **Room gating:** the view shows one room at a time. Positional sounds play only for the room being
  shown. Sounds from other rooms are silent (the default), or adjacent rooms play at -12 dB with a
  low-pass (open question Q4).

## 2. Sound-event table

Volumes are dB on the event, before the bus. Pitch is a random range in semitones. "Positional"
means panned by x inside the shown room, as an AudioStreamPlayer2D, and room-gated.

| Event id | Trigger (code location) | File | Bus | Loop? | Volume dB | Pitch var | Positional? | Notes |
|---|---|---|---|---|---|---|---|---|
| `music_menu` | MainMenu ready (`main_menu.gd`; exact hook: location to confirm) | music/The_Mischievous_Ghost | Music | yes | -6 | none | no | Keeps playing into the house by day if the same track continues |
| `music_day` | `GameClock.phase_changed(true)` (`src/core/time/game_clock.gd:23`) | music/The_Mischievous_Ghost | Music | yes | -10 | none | no | 2 s crossfade |
| `music_night` | `GameClock.phase_changed(false)` | music/Stone_Whisper | Music | yes | -10 | none | no | 2 s crossfade |
| `music_attic` | `GhostNavigator.room_changed` (`src/game/ghost/ghost_navigator.gd:15`) into the spider room | music/Spidersong | Music | yes | -10 | none | no | Leaving the attic crossfades back to the day or night track |
| `music_endgame_win` | `GameHud.outcome_shown(true)` -> `SoundBoard._on_outcome` | no file (gap) | Music | no | - | - | no | Fades the music for now. Needs a short win stinger. |
| `music_endgame_lose` | `GameHud.outcome_shown(false)` -> `SoundBoard._on_outcome`, on **any** loss (user 2026-12-01) | game_over_lose (was game_over_loose) | Music | no | -8 | none | no | Played by the board after its end fade starts (bypasses `_ended`), `delay_seconds` 1.5. See `production/audio/new-sfx/sfx-spec.md` §3.4. |
| `amb_window_open_day` | `HouseState.object_state_changed(id, &"open")` for kind `window` in the shown room, by day; stops on `&"closed"` or at night | window is opened day | Ambience | yes | -14 | none | no (room-wide) | About 3 min, so set a loop point. Night window ambience: no file (gap). |
| `sfx_window_close` | `object_state_changed(id, &"closed")`, kind `window` (mother's `clean` repair) | closeWindow | SFX | no | -6 | +/-1 | yes | |
| `sfx_window_open` | `object_state_changed(id, &"open")`, kind `window` (ghost `GHOST_OPEN_WINDOW`) | no file (gap) | SFX | no | - | - | yes | Do not reverse closeWindow without approval |
| `sfx_lamp_out` | `object_state_changed(id, &"out")`, kind `lamp` | lamp_brokenSFX | SFX | no | -6 | +/-2 | yes | All lamps share this. The 3-4 pitch steps act as variants. |
| `sfx_lamp_relit` | `object_state_changed(id, &"lit")`, kind `lamp` (father's repair) | no file (gap) | SFX | no | - | - | yes | |
| `sfx_stove_jam` | `object_state_changed("stove", &"broken")` | no file (gap) | SFX | no | - | - | yes | Critical sabotage, so it needs its own sound |
| `sfx_computer_break` | `object_state_changed("computer", &"broken")` | no file (gap) | SFX | no | - | - | yes | |
| `sfx_groceries_hide` | `object_state_changed("grocery_basket", &"hidden")` | no file (gap); paper foley is a possible stand-in | SFX | no | -8 | +/-1 | yes | Using the paper file here is your call (Q5) |
| `loop_cooking` | `NpcRoutine.activity_started` / `activity_completed` / `activity_skipped` (`src/sim/npc/npc_routine.gd:34-37`) for `grandma_cook_lunch`, `grandma_cook_dinner` (`assets/data/schedules/grandma.json`) | foodPrep, foodPrep2, foodPrep3 | Ambience | yes (chain) | -12 | none | yes (kitchen) | Shuffle the three files without repeating one back to back. Stop on completed or skipped. |
| `loop_computer_typing` | `activity_started` / `activity_completed` for the son's computer activity (activity id: location to confirm) | freesound_community-keyboard-sound-46875 | Ambience | yes | -14 | +/-0.5 per restart | yes (children's bedroom) | Stops when the computer becomes `broken` |
| `foley_repair` / `foley_clean` | `NpcRoutine.task_started` / `task_completed` (`npc_routine.gd:38-39`) | no file (gap) | SFX | - | - | - | yes | Father repairing, mother cleaning |
| `sfx_family_footsteps` | Polled per walker: `FamilyMotion.is_walking(index)` (`src/game/family/family_motion.gd:185`) | universfield-footsteps-walking-278819 | SFX | yes while walking | -16 | +/-1.5 per walker | yes | Each walker gets their own pitch, so the six are told apart by pitch |
| `sfx_family_stairs` | Walker on a staircase: `FamilyMotion._on_stairs()` is private (`family_motion.gd:350`), so it needs a public accessor (location to confirm) | freesound_community-steps-on-wooden-stairs-90107 | SFX | yes while on stairs | -14 | +/-1 | yes | Replaces the walking loop while on the stairs |
| `sfx_door_pass` | `FamilyMotion.door_crossed(index, from, to, ...)` (`family_motion.gd:40`), only between door pairs (not stairs) | soundreality-opening-door-411632 | SFX | no | -10 | +/-1.5 | yes | Plays when either `from` or `to` is the shown room. Cooldown 1.5 s per door. |
| `sfx_search_done` | `GhostLoot.searched(spot_id, slots)` (`src/game/ghost/ghost_loot.gd:32`) | searchFinnished | SFX | no | -6 | +/-1 | no | Search progress loop while E is held: no file (gap) |
| `sfx_loot_take` | `GhostLoot.taken(item_id)` (`ghost_loot.gd:34`) | no file (gap) | SFX | no | - | - | no | |
| `sfx_note_open` | `GameHud.show_note(...)` (`game_hud.gd:641`): lore notes and the crayon map; also `show_map(true)` | floraphonic-handle-paper-foley-1-172688 | UI | no | -8 | +/-1 | no | |
| `sfx_discovery` | `GameHud.show_discovery(...)` (`game_hud.gd:621`; the monocle) | no file (gap) | UI | no | - | - | no | |
| `sfx_inventory_full` | `GameHud.flash_slots_full()` (`game_hud.gd:471`; called from `_take_loot`, `_trade_with_spider`, monocle pickup) | inventoryFull | UI | no | -8 | none | no | Roughly 15 s by file size, so trim it to under 1 s (Q2). Cooldown 0.5 s. |
| `sfx_not_enough_energy` | `GameHud.flash_not_enough_energy()` (`game_hud.gd:664`) | no file (gap) | UI | no | - | - | no | |
| `sfx_energy_low` | `GhostEnergy.low_warning` (`src/game/ghost/ghost_energy.gd:24`) | no file (gap) | UI | no | - | - | no | |
| `sfx_ghost_act_done` | `GhostCasting.completed(object_id)` (`src/game/ghost/ghost_casting.gd:26`) | no file (gap) | SFX | no | - | - | no | Generic "magic done" layer. Optional if the object sounds above are enough. |
| `sfx_ghost_act_cancel` | `GhostCasting.cancelled` | no file (gap) | SFX | no | - | - | no | |
| `sfx_hide` / `sfx_unhide` | `_toggle_hide()` (`src/game/house_game.gd:467`) | no file (gap) | SFX | no | - | - | yes | |
| `sfx_craft_made` | `CraftingScreen.craft()` returns true (`src/game/crafting/crafting_screen.gd:173`) | craft finished | UI | no | -6 | +/-1 | no | |
| `sfx_craft_upgrade` | `CraftingScreen.upgrade()` returns true (`crafting_screen.gd:183`) | craft finished (+3 st) | UI | no | -6 | none | no | Same file, pitched up |
| `sfx_root_unlock` | `RootsScreen.node_unlocked` (`roots_screen.gd:158`) | no file (gap) | UI | no | - | - | no | |
| `sfx_spider_trade` | `SpiderTrade.traded` (`src/game/ghost/spider_trade.gd:21`) | no file (gap) | SFX | no | - | - | yes | |
| `sfx_spider_web_hit` | `_update_spider()` when `_spider_web.update(...)` returns true (`house_game.gd:591`) | no file (gap) | SFX | no | - | - | yes | A telegraph sound (web phase TELEGRAPH) is also a gap |
| `sfx_nest_used` | `NestUse.nest_used(room_id, at)` (`src/game/ghost/nest_use.gd:8`) | no file (gap) | SFX | no | - | - | yes | |
| `sfx_bin_discard` | `_discard_dropped()` when `gone > 0` (`house_game.gd:637`) | no file (gap) | SFX | no | - | - | yes | |
| `sfx_noticed` | `StealthSystem.noticed(npc_id)` (`src/game/stealth/stealth_system.gd:27`) | no file (gap) | SFX | no | - | - | no | Gameplay-critical (section 5). Cooldown 2 s. |
| `sfx_npc_search_start` | `StealthSystem.search_started` (`stealth_system.gd:28`) | no file (gap) | SFX | no | - | - | yes | |
| `sfx_caught` | `StealthSystem.contact(npc_id, how)` (`stealth_system.gd:31`) | ghost_caught (was ghost_was_cought) | SFX | no | -8 | none | no | Gameplay-critical. `delay_seconds` 0.25 after the scare voice, cooldown 1 s. Music ducking deferred (user 2026-12-01). New-sfx spec §3.2. |
| `sfx_scare_male` | `StealthSystem.contact(npc_id, how)` -> `scare_voices[npc_id]`: father, grandpa | scare_male (was surprise-scary_male) | SFX | no | -10 | +/-4% | no | The person's cry at the FRIGHT "!" moment. Cooldown 1 s. New-sfx spec §3.1. |
| `sfx_scare_female` | as above: mother, grandma | scare_female (was surprise-scary_female) | SFX | no | -10 | +/-4% | no | As above. |
| `sfx_scare_child` | as above: son, daughter (one voice, no pitch difference; user 2026-12-01) | scare_child (was surprise-scary) | SFX | no | -10 | +/-4% | no | As above. |
| `sfx_ghost_returned` | `StealthSystem.ghost_returned` (`stealth_system.gd:33`) | ghost_returned (was respowned_on_back_yard) | SFX | no | -10 | none | no | About 7 s, played in full over the music, no ducking (user 2026-12-01). `delay_seconds` 1.6. New-sfx spec §3.3. |
| `sfx_npc_broke` | `MoraleSystem.npc_broke` (`src/sim/morale/morale_system.gd:25`) | no file (gap) | SFX | no | - | - | no | |
| `sfx_day_card` | `GameHud.show_day_card(day)` (`game_hud.gd:701`) | no file (gap) | UI | no | - | - | no | |
| `ui_button` | `PlaqueButton` pressed (`src/game/menu/plaque_button.gd`; hook: location to confirm) | no file (gap) | UI | no | - | - | no | |
| `festing` | unknown | festing | ? | ? | - | - | ? | Purpose unclear (Q1). About 28 s by size. |

## 3. Buses and ducking

`Master` -> `Music`, `SFX`, `Ambience`, `UI` (`default_bus_layout.tres`; setting it up is the
programmer's job).

- `SFX` carries a `Reverb` effect, bypassed in cozy rooms and wet in haunted rooms. It also carries a
  `LowPassFilter` for adjacent-room sounds, if Q4 says yes.
- `Ambience` carries a `LowPassFilter` that drops toward 4 kHz at night and in haunted rooms.
- Ducking:
  - `sfx_caught` and `sfx_noticed` duck Music by -8 dB and Ambience by -6 dB (attack 50 ms,
    release 1.5 s).
  - Open notes, discovery, crafting and roots screens duck Ambience by -6 dB.
  - The outcome summary fades Music to -inf over 2 s.
  - Simplest implementation: a code-driven tween on the bus volume. A sidechain compressor is not
    needed at this scale.
- Masking: typing, cooking and footsteps are all broadband mid-range foley. They are kept at
  -12 to -16 dB so the ghost's action results stay clear.

## 4. Technical notes

- **Location:** move the files into `assets/audio/{music,sfx,ambience}/` with snake_case names
  (`close_window.mp3`, `lamp_out.mp3`, `search_finished.mp3`, `window_open_day.mp3`,
  `food_prep_1..3.mp3`, ...). Spaces in `window is opened day.mp3` and `craft finished.mp3` are
  fragile in paths.
  - Move them inside the Godot editor's FileSystem dock, or `git mv` each file together with its
    `.import` file, so the UIDs survive. After that, delete `SFX/`.
  - Keep the original download names in a `SOURCES.md` next to the files. They identify the license
    source (section 6).
- **Streaming vs preloaded:**
  - Keep MP3 (AudioStreamMP3) for the music, `window_open_day`, `food_prep_*` and `keyboard`. These
    are decoded while they play, so the 2.5-2.9 MB files cost little memory.
  - Load them on demand when their context starts, not at game start.
  - Short one-shots under 100 KB (lamp, search, door, close window, paper, craft) may be preloaded.
    Optionally re-import them as WAV for tighter onset; that is your call.
- **Import (Godot import dock):**
  - Enable `loop` on the music, `window_open_day`, `keyboard`, `footsteps_walking` and
    `stairs_steps`.
  - Set `loop_offset` past any fade-in. The loop points need listening; they cannot be set from the
    file sizes.
  - The cooking chain does not loop each file; the player picks the next file.
  - `bpm` and `beat_count` are not needed.
- **Data file** (proposed `assets/data/audio/audio_events.json`, snake_case per
  `.claude/rules/data-files.md`):
  ```json
  {
    "version": 1,
    "events": {
      "sfx_lamp_out": {"files": ["res://assets/audio/sfx/lamp_out.mp3"], "bus": "SFX",
        "volume_db": -6.0, "pitch_semitones": 2.0, "loop": false, "positional": true,
        "cooldown_s": 0.0, "max_voices": 2},
      "loop_cooking": {"files": ["res://assets/audio/ambience/food_prep_1.mp3", "res://assets/audio/ambience/food_prep_2.mp3", "res://assets/audio/ambience/food_prep_3.mp3"],
        "bus": "Ambience", "volume_db": -12.0, "pitch_semitones": 0.0, "loop": true,
        "positional": true, "selection": "shuffle_no_repeat"}
    },
    "music": {"menu": "music_menu", "day": "music_day", "night": "music_night", "attic": "music_attic"},
    "ducking": {"caught": {"Music": -8.0, "Ambience": -6.0, "release_s": 1.5}}
  }
  ```
  Field meanings: `volume_db` is the event level before the bus; `pitch_semitones` is the +/- random
  range; `max_voices` caps overlapping copies. An event with no file is left out until its file
  arrives (no orphaned entries).
- Audio reacts only to existing signals. It is presentation and does not change gameplay. It is
  skipped in capture runs (`_capture_dir()`).

## 5. Accessibility

| Gameplay information | Event | Visual cue today | Status |
|---|---|---|---|
| A person noticed the ghost | `sfx_noticed` | "?" marker (`Phase.REACTING`; corrected 2026-12-01, it said "!") plus `ghost_startle(false)` | OK; the sound is redundant |
| A person is startled (they caught the ghost) | `sfx_scare_male` / `_female` / `_child` | "!" marker and `fright` clip (`Phase.FRIGHT`), log line naming the person | OK; the sound is redundant |
| A person is searching | `sfx_npc_search_start` | "?" marker | OK |
| Caught | `sfx_caught` | log line `LOG_CONTACT_*`, `ghost_startle(true)`, recoveries counter | OK |
| Inventory full | `sfx_inventory_full` | `flash_slots_full()` plus log | OK |
| Not enough energy / low energy | `sfx_not_enough_energy` / `sfx_energy_low` | `flash_not_enough_energy()` / log `LOG_LOW_ENERGY` | OK |
| Search finished | `sfx_search_done` | loot grid opens | OK |
| Spider web hit | `sfx_spider_web_hit` | log `SPIDER_WEB_HIT` (telegraph visuals: location to confirm) | OK; confirm the telegraph is visible |
| Family footsteps or doors in adjacent rooms (only if Q4 = yes) | footsteps / door | none for unseen rooms | **BLOCKING if adopted:** it would be an audio-only warning, so it needs a visual edge cue first |

- **Volume sliders (BLOCKING for the first audio build):**
  - Settings gets Master, Music, Effects (SFX), Ambience and Interface (UI) sliders, plus a mute.
  - They replace the placeholder string `SET_AUDIO_LATER` in `assets/i18n/strings.csv`. New Ukrainian
    keys are needed: `SET_VOL_MASTER`, `SET_VOL_MUSIC`, `SET_VOL_SFX`, `SET_VOL_AMBIENCE`,
    `SET_VOL_UI`.
  - Store them in `GameSettings`.
- **No sudden loud events:**
  - No event is set above -6 dB.
  - `sfx_caught` must be loudness-matched to the others, not a jump scare.
  - Normalize all files to about -16 LUFS integrated before setting levels. The uploads vary.
- **Off-screen audio:** cut, or kept low-pass, so that it is never the only source of information.

## 6. Licensing (unverified; check each source page)

- **Creator-prefixed files:**
  - `floraphonic-...-172688`, `freesound_community-...-46875`, `-90107`, `soundreality-...-411632`
    and `universfield-...-278819` follow the Pixabay download naming (creator-title-id).
    "freesound_community" is, as far as I know, the Pixabay account that re-hosts older Freesound
    uploads.
  - The Pixabay Content License has generally not required attribution. However, I cannot confirm
    the terms that apply to these specific items. Record each item's page URL and the license text
    as of the download date in `SOURCES.md`.
  - Crediting the creators in `CREDITS_AUDIO` is good practice in any case.
- **Files without a creator prefix:** closeWindow, craft finished, festing, foodPrep 1-3,
  inventoryFull, lamp_brokenSFX, searchFinnished and window is opened day. The source and license are
  unknown (Q3), and they should not ship until those are known.
- **MusicGPT tracks:**
  - Commercial-use rights for AI-generated music usually depend on the subscription plan at the time
    of generation. I cannot source MusicGPT's current terms.
  - Check the terms that applied to your account when you generated the tracks, keep a copy, and
    note whether attribution is required.
  - Also note that AI-generated audio may not be copyright-protectable.
  - `CREDITS_AUDIO` currently reads "[ще немає]" (none yet) and must be updated.

## 7. Open questions

1. What is `festing.mp3` for? (It is about 28 s long.)
2. `inventoryFull.mp3` is about 15 s by file size. Is it a sting with a long tail or silence, or is it
   a different sound? May I trim it to the first hit?
3. Where did the unprefixed files come from, and under what license?
4. Should family sounds from adjacent rooms be audible (low-passed)? Doing so adds a stealth
   warning, which needs a visual cue (see section 5).
5. May the paper foley stand in for hiding the groceries, or should it wait for its own file?
6. Do you approve the music placement in section 1? The open points are an endgame stinger and
   whether the menu and the day share a track.
7. Can the many gaps in section 2 be filled? Priority order: noticed, caught, stove, computer,
   window open, hide, bin.
   - **Partly filled 2026-12-01** (`production/audio/new-sfx/sfx-spec.md`): `sfx_caught`,
     `sfx_ghost_returned` and `music_endgame_lose`, plus the new `sfx_scare_*` voices.
   - **Still open:** `sfx_noticed`, `music_endgame_win`, and the rest of the list.
8. Do you approve moving `SFX/` to `assets/audio/` and renaming the files?
