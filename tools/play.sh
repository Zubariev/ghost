#!/usr/bin/env bash
# Plays the game from the main menu (stage 6 vertical slice; main menu 2026-11-15).
#   bash tools/play.sh           play
#   bash tools/play.sh capture   start screen + scripted tour + loss run; screenshots to production/qa/evidence/stage6-slice/
#   bash tools/play.sh menu-test  main menu, settings, load, credits, exit (1280×720 and 1600×900) → production/qa/evidence/main-menu/
#   bash tools/play.sh font-test  candidate fonts with the game's Ukrainian text → production/qa/evidence/font-trial/specimen.png
#   bash tools/play.sh hud-test  HUD: help, map found in the library, slot bar, floats → production/qa/evidence/hud-slots-map/
#   bash tools/play.sh audio-log  play normally, printing every sound as it starts and stops (music, loops, one-shots)
#   bash tools/play.sh art-test  cozy and haunted storybook living room → production/qa/evidence/art-test-living-room/
#   bash tools/play.sh art-test <dir> --code-art   the same with every prop code-drawn (painted sprites off), for comparison
#   bash tools/play.sh character-test ghost   the painted ghost: idle in each view, gliding, turning, settling, reaching, hiding, behind/in front of the sofa, fright, dark room → production/qa/evidence/character-ghost-game/
#   bash tools/play.sh character-test father  the painted father: waking, walking, eating, workbench, anxious, repairing, fright, sofa → production/qa/evidence/character-father/
#   bash tools/play.sh character-test  the painted grandma pilot: cooking, walking, anxious, fright, armchair → production/qa/evidence/character-pilot-grandma/
#   bash tools/play.sh crafting-test  the crafting tree, hold E, the hollow: star, recipes, crafting, result → production/qa/evidence/sprint-001-crafting/
#   bash tools/play.sh areas-test  basement, attic, back and front yard by day and night, ghost at an outer wall → production/qa/evidence/sprint-001-areas/
#   bash tools/play.sh endgame-test  the end summary: victory, loss when the days run out, loss when caught after the last recovery → production/qa/evidence/sprint-003-endgame/
#   bash tools/play.sh bin-test  the front-yard trash bin: items going in, the bin's shake, the monocle's confirm, reduced motion → production/qa/evidence/sprint-003-bin/
#   bash tools/play.sh nest-test  the spider nest's burst frame by frame, a refused nest, reduced motion → production/qa/evidence/sprint-003-nest/
#   bash tools/play.sh light-test  the monocle's sight light: day, evening, night, and without the monocle → production/qa/evidence/sprint-003-light/
#   bash tools/play.sh stairs-test  the family going down the stairs (corridor railing, hall staircase) and up again → production/qa/evidence/sprint-003-stairs/
#   bash tools/play.sh spider-test  the attic spider: idle, lowering, eating, grown, hostile wind-up, web, hit → production/qa/evidence/sprint-002-spider/
#   bash tools/play.sh roots-test  the roots screen from the hollow: first visit, short, unlock, mid-progress, all owned → production/qa/evidence/sprint-002-progression/
#   bash tools/play.sh routines-test  every bathroom visit of day 1, the father dressing, the children's bedtime → production/qa/evidence/sprint-002-routines/
#   bash tools/play.sh doll-test     the tea party: the doll on the toy box, its head snap, the stiff walk with the tea set, the cup held out to the terrified daughter, aftermath, her flight (d00-d05) → production/qa/evidence/sprint-004-doll/
#   bash tools/play.sh screen-test   the woman in the screen: the son at his computer, static, the pale figure coming closer inside the monitor, leaning out through the glass with him terrified, aftermath, his flight (s00-s05) → production/qa/evidence/sprint-004-screen/
#   bash tools/play.sh anomaly-test  room anomalies: the workshop flicker (dark cuts with the silhouette, a lit pop, the father's fright, reduced motion) and the kitchen floating chairs (lift, mid-air, settle back), then the parents' bedroom puddle at night (p00-p05) → production/qa/evidence/sprint-004-anomalies/
#   bash tools/play.sh curse-test  placing curses by drag: the first-curse hint, the veil and outlines, a valid and a refused tooltip, the seep, the cast ring, the placed mark and room line → production/qa/evidence/sprint-004-curses/
#   bash tools/play.sh editor [room]  the prop layout editor (sandbox): move, scale, turn, mirror props; Ctrl+S saves into the game's data (docs/tools/prop-editor.md)
#   bash tools/play.sh editor roots   the editor's roots mode: knots, the coffin and the trunk foot of the roots screen; Ctrl+S saves into progression.json
#   bash tools/play.sh editor-capture [room]  the editor's screenshots → production/qa/evidence/prop-editor/
#   bash tools/play.sh push-test   the ghost pushes the back yard tricycle (not the hall one) from the left and the right (rolls away, mirrored), then with reduced motion → production/qa/evidence/tricycle-push/
#   bash tools/play.sh props-test  every room with its painted props, by day (cozy) and night (haunted) → production/qa/evidence/art-phase4-props/
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-/home/ther0/Games/godot}"
BASE=(--path . --windowed --resolution 1280x720)
GAME=res://src/game/house_game.tscn
if [[ "${1:-}" == "capture" ]]; then
	DIR="$PWD/production/qa/evidence/${2:-stage6-slice}"
	"$GODOT" "${BASE[@]}" res://src/game/title/title_screen.tscn -- "--capture=$DIR"
	"$GODOT" "${BASE[@]}" "$GAME" -- "--capture=$DIR"
	exec "$GODOT" "${BASE[@]}" "$GAME" -- "--capture=$DIR" --capture-loss
elif [[ "${1:-}" == "menu-test" ]]; then
	DIR="$PWD/production/qa/evidence/${2:-main-menu}"
	"$GODOT" "${BASE[@]}" res://src/game/menu/main_menu.tscn -- "--capture=$DIR"
	exec "$GODOT" --path . --windowed --resolution 1600x900 res://src/game/menu/main_menu.tscn -- "--capture=$DIR/1600x900"
elif [[ "${1:-}" == "font-test" ]]; then
	exec "$GODOT" "${BASE[@]}" -s res://tools/font_specimen.gd -- "$PWD/prototypes/font-trial-2026-11-15/fonts" "$PWD/production/qa/evidence/font-trial/specimen.png"
elif [[ "${1:-}" == "hud-test" ]]; then
	exec "$GODOT" "${BASE[@]}" "$GAME" -- "--capture=$PWD/production/qa/evidence/${2:-hud-slots-map}" --hud-test
elif [[ "${1:-}" == "character-test" && "${2:-}" == "ghost" ]]; then
	exec "$GODOT" "${BASE[@]}" "$GAME" -- "--capture=$PWD/production/qa/evidence/character-ghost-game" --character-test=ghost
elif [[ "${1:-}" == "character-test" && "${2:-}" == "daughter" ]]; then
	exec "$GODOT" "${BASE[@]}" "$GAME" -- "--capture=$PWD/production/qa/evidence/character-daughter" --character-test=daughter
elif [[ "${1:-}" == "character-test" && "${2:-}" == "son" ]]; then
	exec "$GODOT" "${BASE[@]}" "$GAME" -- "--capture=$PWD/production/qa/evidence/character-son" --character-test=son
elif [[ "${1:-}" == "character-test" && "${2:-}" == "grandpa" ]]; then
	exec "$GODOT" "${BASE[@]}" "$GAME" -- "--capture=$PWD/production/qa/evidence/character-grandpa" --character-test=grandpa
elif [[ "${1:-}" == "character-test" && "${2:-}" == "mother" ]]; then
	exec "$GODOT" "${BASE[@]}" "$GAME" -- "--capture=$PWD/production/qa/evidence/character-mother" --character-test=mother
elif [[ "${1:-}" == "character-test" && "${2:-}" == "father" ]]; then
	exec "$GODOT" "${BASE[@]}" "$GAME" -- "--capture=$PWD/production/qa/evidence/character-father" --character-test=father
elif [[ "${1:-}" == "character-test" ]]; then
	exec "$GODOT" "${BASE[@]}" "$GAME" -- "--capture=$PWD/production/qa/evidence/${2:-character-pilot-grandma}" --character-test
elif [[ "${1:-}" == "crafting-test" ]]; then
	exec "$GODOT" "${BASE[@]}" "$GAME" -- "--capture=$PWD/production/qa/evidence/${2:-sprint-001-crafting}" --crafting-test "${@:3}"
elif [[ "${1:-}" == "areas-test" ]]; then
	exec "$GODOT" "${BASE[@]}" "$GAME" -- "--capture=$PWD/production/qa/evidence/${2:-sprint-001-areas}" --areas-test "${@:3}"
elif [[ "${1:-}" == "endgame-test" ]]; then
	exec "$GODOT" "${BASE[@]}" "$GAME" -- "--capture=$PWD/production/qa/evidence/${2:-sprint-003-endgame}" --endgame-test "${@:3}"
elif [[ "${1:-}" == "bin-test" ]]; then
	exec "$GODOT" "${BASE[@]}" "$GAME" -- "--capture=$PWD/production/qa/evidence/${2:-sprint-003-bin}" --bin-test "${@:3}"
elif [[ "${1:-}" == "nest-test" ]]; then
	exec "$GODOT" "${BASE[@]}" "$GAME" -- "--capture=$PWD/production/qa/evidence/${2:-sprint-003-nest}" --nest-test "${@:3}"
elif [[ "${1:-}" == "light-test" ]]; then
	exec "$GODOT" "${BASE[@]}" "$GAME" -- "--capture=$PWD/production/qa/evidence/${2:-sprint-003-light}" --light-test "${@:3}"
elif [[ "${1:-}" == "stairs-test" ]]; then
	exec "$GODOT" "${BASE[@]}" "$GAME" -- "--capture=$PWD/production/qa/evidence/${2:-sprint-003-stairs}" --stairs-test "${@:3}"
elif [[ "${1:-}" == "spider-test" ]]; then
	exec "$GODOT" "${BASE[@]}" "$GAME" -- "--capture=$PWD/production/qa/evidence/${2:-sprint-002-spider}" --spider-test "${@:3}"
elif [[ "${1:-}" == "roots-test" ]]; then
	exec "$GODOT" "${BASE[@]}" "$GAME" -- "--capture=$PWD/production/qa/evidence/${2:-sprint-002-progression}" --roots-test "${@:3}"
elif [[ "${1:-}" == "routines-test" ]]; then
	exec "$GODOT" "${BASE[@]}" "$GAME" -- "--capture=$PWD/production/qa/evidence/${2:-sprint-002-routines}" --routines-test "${@:3}"
elif [[ "${1:-}" == "curse-test" ]]; then
	exec "$GODOT" "${BASE[@]}" "$GAME" -- "--capture=$PWD/production/qa/evidence/${2:-sprint-004-curses}" --curse-test "${@:3}"
elif [[ "${1:-}" == "anomaly-test" ]]; then
	exec "$GODOT" "${BASE[@]}" "$GAME" -- "--capture=$PWD/production/qa/evidence/${2:-sprint-004-anomalies}" --anomaly-test "${@:3}"
elif [[ "${1:-}" == "doll-test" ]]; then
	exec "$GODOT" "${BASE[@]}" "$GAME" -- "--capture=$PWD/production/qa/evidence/${2:-sprint-004-doll}" --anomaly-test --doll "${@:3}"
elif [[ "${1:-}" == "screen-test" ]]; then
	exec "$GODOT" "${BASE[@]}" "$GAME" -- "--capture=$PWD/production/qa/evidence/${2:-sprint-004-screen}" --anomaly-test --screen "${@:3}"
elif [[ "${1:-}" == "push-test" ]]; then
	exec "$GODOT" "${BASE[@]}" "$GAME" -- "--capture=$PWD/production/qa/evidence/${2:-tricycle-push}" --props-test --push-test "${@:3}"
elif [[ "${1:-}" == "props-test" ]]; then
	exec "$GODOT" "${BASE[@]}" "$GAME" -- "--capture=$PWD/production/qa/evidence/${2:-art-phase4-props}" --props-test "${@:3}"
elif [[ "${1:-}" == "editor" && "${2:-}" == "roots" ]]; then
	exec "$GODOT" "${BASE[@]}" res://src/tools/editor/roots_editor.tscn
elif [[ "${1:-}" == "editor-capture" && "${2:-}" == "roots" ]]; then
	exec "$GODOT" "${BASE[@]}" res://src/tools/editor/roots_editor.tscn -- "--capture=$PWD/production/qa/evidence/prop-editor"
elif [[ "${1:-}" == "editor" ]]; then
	exec "$GODOT" "${BASE[@]}" res://src/tools/editor/prop_editor.tscn -- "--room=${2:-living_room}"
elif [[ "${1:-}" == "editor-capture" ]]; then
	exec "$GODOT" "${BASE[@]}" res://src/tools/editor/prop_editor.tscn -- "--room=${2:-living_room}" "--capture=$PWD/production/qa/evidence/prop-editor"
elif [[ "${1:-}" == "audio-log" ]]; then
	exec "$GODOT" "${BASE[@]}" -- --audio-log   # play normally; every sound is printed as it starts and stops
elif [[ "${1:-}" == "art-test" ]]; then
	exec "$GODOT" "${BASE[@]}" "$GAME" -- "--capture=$PWD/production/qa/evidence/${2:-art-test-living-room}" --art-test "${@:3}"
fi
exec "$GODOT" "${BASE[@]}"
