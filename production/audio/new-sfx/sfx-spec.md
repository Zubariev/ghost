# New SFX Spec: scare voices, caught, respawn, game over

> **Status:** APPROVED. The user approved the changeset on 2026-12-01 through AskUserQuestion,
> relayed by the `/team-audio new-sfx` coordinator.
>
> | Part | Status (2026-12-01) |
> |---|---|
> | Data (`assets/data/audio/audio_events.json`) | Done |
> | `AudioEvents` accessors (`src/game/audio/audio_events.gd`) | Done |
> | `SoundBoard` wiring, `house_game.gd`, unit tests | Routed to `godot-gdscript-specialist` |
> | File renames | Done by the coordinator |
>
> **Parent spec:** `production/audio/game-audio/sfx-spec.md`. These rules carry over from it:
> - the event ids and the buses;
> - the -6 dB ceiling;
> - "only the room on screen is heard";
> - caught must not be a jump scare.
>
> **No sound bible exists.** The direction comes from parent spec §1 and §5 and from the user
> decisions recorded in the `_source` field of `audio_events.json`.

## 0. User decisions (2026-12-01)

| # | Decision |
|---|---|
| D1 | **The moments are confirmed.** `ghost_was_cought` = the ghost is caught (`StealthSystem.contact`). `respowned_on_back_yard` = the ghost reappears at its return point (`ghost_returned`). `game_over_loose` = the game is lost. `surprise-scary_male` / `_female` = an adult family member is startled; the voice follows the character's gender. |
| D2 | **`surprise-scary.mp3` is the kids' voice.** The son and daughter share it with no pitch difference. The voice mapping stays data-driven (`scare_voices`). |
| D3 | **The lose stinger plays on any loss,** whenever the end summary shows a loss: a final catch or the days running out. |
| D4 | **The respawn sound (about 7 s, by the user's ear) plays in full** over the background music. No `max_seconds` cut and no ducking. |
| D5 | **Music ducking under `sfx_caught` is deferred** (not requested). |
| D6 | **The credits for all six files read "source to confirm".** |
| D7 | **The files are renamed** to snake_case (section 2). |

## 1. What the code actually does (verified 2026-12-01)

These facts drive every decision below. They were checked in `src/game/stealth/stealth_system.gd`,
`src/game/house_game.gd`, `src/game/family/family_motion.gd` and `src/game/audio/sound_board.gd`.

| Fact | Where | Consequence |
|---|---|---|
| `noticed(npc_id)` puts the person in `Phase.REACTING`. Their marker is **"?"**. | `stealth_system.gd:285-291`, `family_motion.gd:214` | `noticed` is not the startle moment. Parent spec §5 is corrected to match. |
| `contact(npc_id, how)` puts the person in `Phase.FRIGHT`, which shows the **"!"** marker and the `fright` clip. | `stealth_system.gd:294-301`, `character_animator.gd:72` | **The family member is startled on contact (when they catch the ghost).** The scare voices go here. |
| `_contact` emits `contact`, then right away `_return_or_end()` emits either `ghost_returned` (after `_nav.place(return room)`) or `respawns_exhausted`. | `stealth_system.gd:297-327` | Caught, then returned (or game over), happen **in the same frame**. Without sequencing, the sounds would all start at once and mush together. |
| `respawns_exhausted` -> `morale.lose(LOSS_CAUGHT)` -> `_show_outcome_if_over()` in the same `_process` -> `hud.show_outcome` -> `outcome_shown(false)` -> `SoundBoard._on_outcome` sets `_ended`. | `house_game.gd:297-301, 825-828`; `game_hud.gd:802-804` | On a final catch, `_ended` is set in the same frame as the contact. A delayed sound must not be re-checked against `_ended` when it fires. The lose stinger is played *by* `_on_outcome`. |
| `contact` fires while the ghost is still in the contact room. All three `how` values need the ghost to be in, or hidden in, the person's room. The board treats `_navigator.room_id` as the room on screen. | `stealth_system.gd:234-245, 269, 312` | The scare and caught sounds are always in the room on screen, so they are room-gated by construction (section 3.1). |
| A loss also happens when the days run out (`LOSS_TITLE`). | `game_hud.gd:806-807` | Under D3, the stinger plays then too. |
| `SoundBoard.attach` has no `StealthSystem` parameter yet. | `sound_board.gd:39-40`, `house_game.gd:248` | It gains a `stealth` parameter. `house_game.gd:248` is its only game caller. |

## 2. Files

The coordinator renamed the files on 2026-12-01, before the first Godot import, so no `.import`
or UID files existed yet.

| Uploaded name | Size | Length | File (`assets/audio/sfx/`) | Event id |
|---|---|---|---|---|
| `surprise-scary_male.mp3` | 27 KB | ~1.1-1.7 s (est.) | `scare_male.mp3` | `sfx_scare_male` |
| `surprise-scary_female.mp3` | 34 KB | ~1.4-2.1 s (est.) | `scare_female.mp3` | `sfx_scare_female` |
| `surprise-scary.mp3` | 14 KB | ~0.6-0.9 s (est.) | `scare_child.mp3` | `sfx_scare_child` |
| `ghost_was_cought.mp3` | 32 KB | ~1.3-2.0 s (est.) | `ghost_caught.mp3` | `sfx_caught` (existing id) |
| `respowned_on_back_yard.mp3` | 252 KB | **about 7 s (user)** | `ghost_returned.mp3` | `sfx_ghost_returned` (existing id) |
| `game_over_loose.mp3` | 129 KB | ~5-8 s (est.) | `game_over_lose.mp3` | `music_endgame_lose` (existing id) |

- "est." means the length was estimated from the file size, not measured. Confirm it in the Godot
  import dock.
- Every file's `credit` reads "<original name> (source to confirm)" (D6). Under parent spec §6, the
  files must not ship until their source and license are known.

## 3. Event specifications

- All levels are **provisional starting points**: they are unmeasured (section 6).
- No level is above -6 dB (parent spec §5).

### 3.1 `sfx_scare_*`: a family member is startled (the "!" moment)

- **Trigger:** `StealthSystem.contact(npc_id, how)`, connected in `SoundBoard.attach`. It plays
  for every value of `how`: "deep", "found" and "used".
- **Which voice:** `AudioEvents.voice_for(npc_id)` reads `scare_voices[npc_id]`.
  - Nothing about the voices is in GDScript.
  - A person not in the map, or one whose event has no file, stays silent: `voice_for` returns "".
  - There is no fallback voice. A fallback would hide a missing mapping.
- **Room gating: no extra check.**
  - A contact always happens in the ghost's room, which is the room on screen. `contact` is emitted
    before `_respawn()` moves the ghost.
  - A check on the person's room (`FamilyMotion.room_of`) could wrongly silence a catch the player
    can see, for example one made at a doorway.
  - The invariant is recorded in a code comment instead.
- **Feel:** a short gasp or yelp, so the player hears whom they scared. The startled one is the
  character, so the sound must not land as a jump scare on the player.

| Event id | File | Bus | volume_db | pitch | pitch_var | cooldown_seconds | Used by |
|---|---|---|---|---|---|---|---|
| `sfx_scare_male` | scare_male.mp3 | SFX | -10.0 | 1.0 | 0.04 | 1.0 | father, grandpa |
| `sfx_scare_female` | scare_female.mp3 | SFX | -10.0 | 1.0 | 0.04 | 1.0 | mother, grandma |
| `sfx_scare_child` | scare_child.mp3 | SFX | -10.0 | 1.0 | 0.04 | 1.0 | son (about 12), daughter (about 6): D2 |

- **Volume:** -10 dB, 4 dB under the other one-shots, because screams have a high crest factor.
- **pitch_var:** small (+/-4%), so each voice still reads as its gender and age.
- **Cooldown:** 1 s per event id. This is a safety net: the first contact already moves the ghost
  away.

### 3.2 `sfx_caught`: the ghost is caught (existing id)

- **Trigger:** `StealthSystem.contact`, the same handler as 3.1. It is requested right after the
  voice and starts **0.25 s later** (`delay_seconds: 0.25`), so the two onsets do not stack.
- **Bus / level:** SFX, -8.0 dB, no pitch_var. It is the signature "you were caught" sound and
  stays the same every time. Cooldown 1 s.
- **Rule:** loudness-matched, not a jump scare (parent §5). If it measures hot, lower it; never
  raise it.
- **Ducking:** deferred (D5).

### 3.3 `sfx_ghost_returned`: the ghost reappears at the return point (existing id)

- **Trigger:** `StealthSystem.ghost_returned()`, connected in `SoundBoard.attach`, with
  `delay_seconds: 1.6`. It starts after `sfx_caught` has mostly played out. Tune the delay to the
  caught file's real length.
- **Gating:** when it fires, the ghost is already in the return room (`respawn_room` in the ghost
  config). That is the room on screen. The credit does not name the back yard, because the return
  room is data and can change.
- **Bus / level:** SFX, -10.0 dB, no pitch_var.
- **Length:** **played in full, about 7 s, with no `max_seconds` and no ducking (D4).** It overlaps
  the return room's music.
- **Known overlap:**
  - A new catch within about 7 s of a respawn would start its voice and sting over the tail of this
    sound.
  - If that catch is the final one, the tail also runs under the lose stinger, because a sound that
    has already started is not stopped at the end.
  - This is accepted for now. Listen for it in the section 6 pass.
- **Never on game over:** `ghost_returned` and `respawns_exhausted` are mutually exclusive in
  `_return_or_end`.

### 3.4 `music_endgame_lose`: game over (existing id)

- **Trigger:** `SoundBoard._on_outcome(won == false)`, **on any loss (D3)**.
  - The board requests the stinger itself, after starting the music fade and setting `_ended`.
  - It uses an internal request that skips the `_ended` gate. Every other sound stays blocked after
    the end.
  - **Win:** `_on_outcome(true)` requests `music_endgame_win`. That event has no file, so the win
    stays silent and no orphan entry is added.
- **Delay:** `delay_seconds: 1.5`.
  - On a final catch, the voice (t=0), the sting (t=0.25) and the stinger (t=1.5) follow one
    another while the music fades out (`end_fade_seconds`, 3 s).
  - On a loss by days, it is a 1.5 s beat of fading music, then the stinger.
- **Bus / level:** Music, -8.0 dB, no loop, no pitch_var.
  - It sits on the Music bus because it is the end-of-game cue that replaces the track, so it
    follows the Music slider.
  - If it turns out to be voice or foley rather than music, move it to SFX.
- **Length:** no cut, about 5-8 s (est.).
- **Leaving the summary early:** the board is freed and its players stop (`_exit_tree`), so the
  stinger never overlaps the menu music.

## 4. Sequencing (one frame in the code, spread out in sound)

```
Catch with recoveries left:      Final catch:                       Days run out:
t=0.00  sfx_scare_<voice>        t=0.00  sfx_scare_<voice>          t=0.00  music fades (3 s)
t=0.25  sfx_caught               t=0.00  music + loops fade (3 s)   t=1.50  music_endgame_lose
t=1.60  sfx_ghost_returned       t=0.25  sfx_caught
        (~7 s, in full, over     t=1.50  music_endgame_lose
         the return room music)
```

**Rule for the implementer:**
- Whether a delayed one-shot plays is decided when it is *requested*. It is not re-checked when it
  fires.
- On a final catch, `sfx_caught` is requested before `_ended` is set (`contact` comes first), so it
  still plays at t=0.25.
- A request made after `_ended` is dropped, as today. The one exception is the board's own outcome
  stinger.
- Schedule delays with a node-bound tween (`create_tween().tween_interval(d)`, then
  `tween_callback(_start.bind(id))`), not a lambda. A node-bound tween dies with the board.

## 5. Data (`assets/data/audio/audio_events.json`, done 2026-12-01)

New optional event fields. Their defaults leave every existing entry unchanged:

- `delay_seconds` (float, default 0.0): seconds between the request and the start.
  Read by `AudioEvents.delay_seconds(id)`.
- `cooldown_seconds` (float, default 0.0): a repeat of the same id inside this window is dropped.
  Read by `AudioEvents.cooldown_seconds(id)`.

New top-level key, read by `AudioEvents.voice_for(npc_id)`:

```json
"scare_voices": {"father": "sfx_scare_male", "grandpa": "sfx_scare_male",
                 "mother": "sfx_scare_female", "grandma": "sfx_scare_female",
                 "son": "sfx_scare_child", "daughter": "sfx_scare_child"}
```

- Six events were added: `sfx_scare_male`, `sfx_scare_female`, `sfx_scare_child`, `sfx_caught`,
  `sfx_ghost_returned` and `music_endgame_lose`. Their values are as in section 3. None has
  `max_seconds`.
- A dated 2026-12-01 note recording D1-D6 was appended to `_source`.

## 6. Loudness

- The levels are unmeasured: there was no LUFS meter or ffmpeg in this session. All volumes are
  starting points, set relative to the existing -6 dB one-shots.
- Before tuning, normalise the six files to about -16 LUFS integrated, -1 dBTP (parent §5), for
  example with Audacity's Loudness Normalization.
- **Listening pass** with `bash tools/play.sh audio-log`:
  - two catches with recoveries left;
  - a catch within about 7 s of a respawn (the overlap in 3.3);
  - the final catch;
  - a loss by days.
- In each case, check that no onset jumps above the music bed.

## 7. Accessibility (each moment keeps a visual cue)

| Moment | Event | Visual cue today | Status |
|---|---|---|---|
| A family member is startled | `sfx_scare_*` | "!" marker plus the `fright` clip (`family_motion.gd:214`), `ghost_startle(true)` | OK; the sound is redundant |
| Caught | `sfx_caught` | log line `LOG_CONTACT_<how>` naming the person (`house_game.gd:811`), ghost startle, recoveries counter | OK |
| Ghost returned | `sfx_ghost_returned` | log `LOG_RESPAWNED`, `set_recoveries` (`house_game.gd:820-823`), the view cuts to the return room | OK |
| Game over (lost) | `music_endgame_lose` | end summary (`LOSS_CAUGHT_TITLE` / `LOSS_TITLE`) | OK |

- **No gap is BLOCKING.**
- The voice tells gender and age. The log line names the person, so that information is never
  audio-only.

## 8. Open questions

All the questions from step 1 are answered (section 0). These remain:

1. **Sources and licenses of the six files** (D6: "source to confirm"). They must be known before
   release.
2. **Tuning by ear.** The delays (0.25 s, 1.6 s, 1.5 s) and levels need tuning, as does the 3.3
   overlap of a catch within about 7 s of a respawn.

## 9. Second batch (2026-12-06, user request): doll, flicker thunder, lamp repaired, tricycle

Five new files in `assets/audio/sfx/`. Lengths and lead-ins were measured in Godot 4.7.2: the file was
decoded with `AudioStreamPlayback.mix_audio`, and the lead-in is where the signal first goes over 5% of the
file's peak. The method was checked against `ghost_caught`, which gave 0.75 s, the value already tuned.
Only the room on screen is heard, as before: an anomaly's sounds belong to that anomaly's room.

| Event | File (length, lead-in) | Where it plays | Settings |
|---|---|---|---|
| `loop_doll_anomaly` | `DollAnomaly.mp3` (8.0 s, none; about 1 s of silence at the end) | Plays from the firing of the tea party (`anomaly_loops.tea_party`) until the anomaly ends (`AnomalySystem.is_active`), while the children's bedroom is on screen. The sequence takes about 13 s, longer than the file, so the file loops. | SFX -10 dB, loop |
| `sfx_doll_snap` | `dollMoves.mp3` (2.2 s, 0.05 s) | The doll's head snaps round (phase `turn`). There is no snap with reduced motion, because the head turns smoothly. | SFX -10 dB, start 0.05, max 0.3 s (one clack), pitch ±4% |
| `sfx_doll_walk` | `dollMoves.mp3` | The doll starts its stiff walk (phase `walk`). | SFX -10 dB, start 0.05, full clip |
| `sfx_flicker_thunder` | `Flickerthunder.mp3` (68.6 s, 0.75 s; several thunders, the first is used) | The first dark cut of each burst of the workshop flicker: 4 cracks about 1.6-1.9 s apart. With reduced motion it plays once, at the first burst. | SFX -8 dB, start 0.75, max 2.0 s, cooldown 1.5 s, pitch ±6% |
| `sfx_lamp_fixed` | `fatherFixedLamp.mp3` (0.46 s, 0.02 s) | Any lamp goes from `out` to `lit` (`objects["lamp:lit"]`). Only a repair task does that, by anyone. | SFX -8 dB, start 0.02, pitch ±5% |
| `sfx_tricycle_push` | `freesound_community-bicycle-103280.mp3` (11.9 s, 0.8 s of quiet creak) | The ghost pushes the back yard tricycle (`tricycle_toy`): once per push start (`PropPush.pushed`, cue `push:tricycle_toy`). | SFX -10 dB, start 0.8, max 1.4 s (the 0.9 s roll plus its tail), cooldown 0.5 s |
| `loop_tricycle` | same file | The daughter rides her tricycle in the hall (`activity_loops.tricycle`; it had no sound before). | SFX -14 dB, loop |

How it works in code:
- An anomaly visual (`AnomalyDoll`, `AnomalyFlicker`) names its sound moments with
  `cues_between(from_s, to_s, reduced)`. Each frame it emits them through
  `RoomStage.sound_cue("<id>:<cue>", room)`.
- `PropPush.pushed` becomes `sound_cue("push:<kind>", room)`.
- `SoundBoard` maps a cue with the data's `cues` and plays it only when that room is on screen
  (`SoundBoard.cue_choice`).
- `SoundBoard.anomaly_loops_now` adds the anomaly loops of the room on screen to the room's loops.

Tests: `tests/unit/audio/anomaly_sfx_test.gd`.

Open questions:
- Tune the levels by ear (they are unmeasured).
- `DollAnomaly`, `dollMoves`, `Flickerthunder` and `fatherFixedLamp`: sources to confirm. The bicycle is
  freesound community, bicycle 103280.
- The walk can be longer than the 2.2 s clip, so its end is silent apart from the loop.
- The tilt snaps during the offer are left silent on purpose.
