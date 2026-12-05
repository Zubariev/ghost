# Room anomalies

**Status: APPROVED by the user, 2026-12-05** (team brainstorm: creative, game, narrative, art, systems,
technical art). The anomaly list and the rules are approved; every number is a provisional balance value.
Not built yet.

## Idea
- Owning a roots **room-bond** knot (`design/crafting-progression-catalog.md`, R1–R11) also unlocks that
  room's anomaly: one big, visible, horror-film scare the family clearly reacts to.
- Most anomalies are the ghost's era breaking into the modern home; together they hint at his story
  (around 1901 his little daughter died of fever and the house never left mourning). Never told outright.
- Tone: storybook-painted (`docs/art/ART_DIRECTION.md` §10). No gore: red stays ambiguous.
- Originality: nods to horror films are allowed as easter eggs; no film character's name, signature
  props or recreated shots.

## Anomalies
| Knot | Room | Anomaly | Target, condition | Hit |
|---|---|---|---|---|
| R8 | parents_bedroom | **The puddle.** A dark wine-red pool with a faint ghost-cyan rim spreads from nowhere in the middle of the room; blood or old claret, never said. No splatter, drips or footprints. They wake up scared. | father + mother, asleep | −10 each; replaces that night's sleep penalty (no stacking) |
| R10 | children_bedroom | **The tea party.** The ghost's dead daughter's porcelain doll in a black mourning sash comes alive, quietly sets a tea party for two, pours her a cup and waits. It never attacks. Easter egg in behaviour only (user 2026-12-05, a nod to a killer-doll film): it sits still on the toy box, its head snaps round, it climbs down and walks to her in a stiff, jerky waddle, its painted smile a little too wide, its head tilting in small snaps, a giggle line in the log. Never that film's look, name, props or lines: no red hair, striped shirt, dungarees, weapon or blood; it keeps our porcelain doll (pale face, dark ringlets, dark Edwardian dress, black mourning sash). Built: `AnomalyDoll`, code-drawn until `doll.png` is painted. | daughter, playing dolls | −15 |
| R10 | children_bedroom | **The woman in the screen** (easter egg: *The Ring*). A yūrei-style woman, long black hair over her face, white gown, appears in the monitor and comes out through the screen from the waist (user decision 2026-12-05). No name, no well, no videotape, no "seven days", no film shot recreated. Built (S4-08): `AnomalyScreen`, code-drawn until `screen_woman.png` is painted — the monitor goes to cold static, she appears far inside, comes closer until head and shoulders fill the glass, then pushes out into the room at near life size (depth-scaled like the family): head, hair, upper body and both arms reaching toward the son (`emerge.reach_m`, `emerge.height_m`), attached at the waist, never crawling or touching the floor; clipped to the glass inside, a soft fading edge past it, sorted in front of the monitor and behind a nearer son; holds with her hair swaying, withdraws, the screen goes black. No face is ever drawn (the hair covers it). The curse goes on the computer desk, a hiding spot since 2026-12-05 (user). **Needs the son's computer repaired and WORKING** (user decision 2026-12-05, `condition.objects {"computer": "working"}`): a broken computer refuses the curse even with the son at it (`CURSE_REFUSED_OBJECT`, "Комп'ютер має працювати, а син — сидіти за ним."), and if it breaks during the cast the cast is refunded at its end (curse and energy back, like a target who left; a fizzle stays reserved for being spotted). **Opaque and leaning to him** (user feedback 2026-12-05): hair, head, gown and arms fully opaque inside and outside the glass (only a few-px soft edge where she passes it), painted look — near-black hair with lighter strands, pale grey-cream gown with an ink outline and folds, pale grey arms, a faint ghost-cyan rim; she leans OUT forward and down toward the son (toward the camera, never up the wall), and is clipped to the room's inside (never past the walls or ceiling). **Beside him, readable** (user feedback 2026-12-05, s03 "a tall black slab of hair behind the son"): her head goes to his head plus `emerge.aside_m` (−0.55 m: to the open side of the room, over his shoulder), out of the glass's open-room side (`waist_shift`), so the son in front hides little of her; her hair is shorter and narrower (`hair_m` 0.3, `hair_w` 1.12 head radii, still covering the whole face), so her pale gown shoulders and both pale arms show, the arms reaching to his head from the side and stopping `hand_gap_m` short. The son stays terrified (fright pose) from the firing until he actually starts running out — never his activity pose in the moment after the sequence ends. Afterwards the computer is broken (`aftermath.objects`). **Open (user 2026-12-05):** the code-drawn emerged pose contorts (her body tips near-horizontal to reach the son's head height); the figure will be painted later (`screen_woman.png`, prompt #4 in `tools/art/jobs/sprint-004/`), and the pose should then be revisited (upright out of the monitor, arms reaching down to him). Static capped at 3 flashes/s at a constant brightness; reduced motion: a steady grey, slower approach and lean, no hair sway. | son, at the computer | −15 |
| R4 | kitchen | **The tower.** While grandma's back is turned, the chairs float around the room — the kitchen's own chairs lift off the floor and drift slowly, bobbing and turning, then settle back to their places — and every cupboard door hangs open (nod: *Poltergeist*; a room with three or more chairs may stack them into a teetering tower on the table instead). She drops the ladle and backs out. | grandma, cooking | −15 |
| R6 | workshop | **The figure in the flicker.** The hanging bulb flickers; a tall dark silhouette is seen first outside the window, then inside the room, closer with each flash, until it is right behind him (nod: *Lights Out*). He spins round, drops the hammer and runs. | father, at the workbench | −15 |
| R3 | dining_room | **The wake.** Mid-meal the tablecloth slowly rises in the shape of a small child lying among the plates (c. 1900 the dead were laid out on the dining table). Grandma crosses herself; father yanks the cloth off: nothing. | family, at a meal | −10 each diner |
| R3 | dining_room | **All heads turn.** Everyone except the daughter freezes mid-bite and slowly turns to the empty end of the table, then snaps back eating, remembering nothing. Only she screams. | daughter, at a meal | −15 |
| R2 | hall | **The tricycle rides alone.** Her empty tricycle rolls down the hall by itself, bell ringing, and stops at the foot of the stairs. | daughter, tricycle time (14–17) | −15 |
| R2 | hall | **The girl at the stairs.** A pale girl in an old dress stands at the foot of the stairs, holding out her hand (nod: *The Shining*, no twins, no carpet). | whoever passes | −15 |

No anomaly (bond only): living_room (R1), library (R5), upper_corridor (R7), grandparents_bedroom (R9),
upper_bathroom (R11).

## Rules
1. An anomaly is a new ghost action on its room, offered only when the room's knot is owned and its target
   is present doing the listed activity (from the schedules).
2. **Cost** 28 energy (bond rooms only). The action rule "energy must be above the cost" applies: an anomaly
   can never take the last energy, so it can never vaporise the ghost.
3. **Cast** 4–8 game minutes. Spotted during the cast → it fails, the energy is spent, the usual detection
   penalty applies.
4. **At meals** (dining room) the ghost casts from a hide spot (under the table, behind the sideboard),
   where a diner may glance over (small chance per minute), or casts into the empty room just before the meal.
5. **Hit** to resolve: −15 one target, −10 each when several are hit; only people in the room.
6. **Once per day per anomaly**; a room with two anomalies has one limit each.
7. The family reacts with the existing fright clip; sleepers in the puddle scene wake (new sit-up clip later;
   until then they stand and play fright). **Targets stay terrified in place for the whole anomaly, then leave
   the room** (user feedback and decisions 2026-12-05: grandma "drops the ladle and backs out", the father
   "spins round, drops the hammer and runs"; "can NPCs stay terrified during the anomaly till the end? — yes"):
   the activity stops at once and they stand frozen in the fright pose (held), not doing the activity, until the
   anomaly's visual ends — the tower: when the chairs settle at the end of the hour; the flicker: when the
   sequence ends (last burst + fright). At any game speed: the room view tells the logic when the visual ends;
   a safety cap in the data, and the data length when there is no view (headless, or a game loaded
   mid-anomaly). Only then they walk to a nearby room (the nearest through a door unless the data names one:
   kitchen → dining room, workshop → living room) and do not enter or cross the room for `avoid_minutes`
   counted from the END (30 game minutes for both, provisional). Then they resume the schedule; interrupted
   work is finished late, so the meal may be late. Data: `reaction` per anomaly in
   `assets/data/anomalies/anomalies.json` (`flee`; `delay_minutes` with no view and `max_fright_minutes` +
   `max_fright_margin` cap with a view, each minutes or `"until_visual_end"`; `avoid_minutes`; optional `refuge`).
8. **Lamps and aftermath** (user decisions 2026-12-05: "lamps turn on and off randomly while the anomaly goes,
   and are always off when it is done"; "after-effect: lamps off, room dirty, windows open"; "flee, then fix").
   While an anomaly runs every lamp in its room is shown flickering on and off at random (presentation only;
   at most 3 flashes in any second, photosensitivity; gentler and slower with reduced motion; data
   `lamp_flicker`). When it ends, its `aftermath` sets real state in that room only: every lamp out, the room
   dirty, every window open (`aftermath: {"lamps_off", "dirty", "windows_open"}` per anomaly), and any object it
   names set to a state (`aftermath.objects {id: state}`, objects of that room only; the screen breaks the son's
   computer: `{"computer": "broken"}`, user 2026-12-05, so the father's normal repair task fixes it and the curse
   needs it working again). This goes through
   the house state, so the usual rules apply: the room is dark and cold (dark/cold/dirt morale effects), an
   open window puts the fireplace out, and the family's normal tasks deal with it (the lamp is a repair task,
   the open window and the dirty room clean tasks). Order: the anomaly ends → aftermath → the targets flee →
   later the family fixes the mess. The mess takes **normal task priority** (user decision 2026-12-05): in a
   run-down house it waits its turn, so a haunted room stays dark and cold longer. Targets flee at a run
   (`flee_speed` 1.8 in `assets/data/sim/rules.json`, `flee_step_rate` 1.3 in `movement.json`, provisional) and
   walk back at normal pace.

## Open (decide at build or balancing)
- Haunted-room aftermath (a room avoided for a while), father investigating, mother cleaning the puddle:
  proposed, not decided. Puddle (S4-06): when it ends the pool fades away completely, no stain is left
  (user decision 2026-12-05; data `leave_stain` false); the room is left dirty by the aftermath as usual.
- Exact cast minutes per anomaly; whether the hall's passer-by must stay for the whole cast.
- Asset generation per anomaly (single objects on white; frame sheets only where needed).

## Build order (technical artist)
Anomaly framework first (data table + `src/game/house/anomalies.gd`; `house_game.gd` is at its line cap, one
hook line only; each anomaly draws from its own helper like `StairWell`) → cheapest visuals → the woman in the
screen → the puddle → the doll (its own small cutout rig, cut out of the daughter's dolls frames) last.
