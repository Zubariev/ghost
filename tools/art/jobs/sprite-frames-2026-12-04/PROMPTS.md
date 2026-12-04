# Sprite sheets 2026-12-04: image prompts to run by hand

Written 2026-12-04 by the art director from the existing sheets in `assets/art/characters/animation/`, the
`CharacterAnimator` state table (`src/game/art/character_animator.gd`, `CHARACTER_PIPELINE.md` §6), each
character's `rig_src.json`, the dining-table places in `assets/data/house/furniture.json` (`object_seats.meal_food`,
in the load order of `src/sim/house_sim.gd`) and the spider code. Run each prompt in ki-chat with the **Image**
switch on.

## How to save

Download each result and save it at the **Save as** path below, with that exact lowercase name:

- family sheets: `art/concepts/characters/family/<id>/sheets/<action>_sheet.png`
- window: `art/concepts/props/window/<room>_window_open_sheet.png`
- spider: `art/concepts/props/spider/spider_design.png` and `art/concepts/props/spider/spider_<action>_sheet.png`

Create the `sheets/`, `window/` and `spider/` folders if they are missing. Re-run a prompt instead of keeping a result
that breaks a check in "Before you save" below.

## Next step

Tell Claude which sheets are in. Claude writes one job per sheet (like
`tools/art/jobs/sprite-frames-2026-12-01/eat.json`), cuts the frames with
`godot --headless --path . -s res://tools/art/sheet_frames.gd -- <job.json>` into
`art/concepts/characters/family/<id>/frames/<clip>_NN.png`, adds them to the part's `"frames"` and the clip's
`"fps"`/`"frames"`/`"loop"` in `rig_src.json`, rebuilds with `python3 tools/art/rig_build.py <id>` and takes
captures. The window and the spider also need small code changes (see their entries). That code work is Claude's
job, not part of these prompts.

## What the existing sheets show (match these)

| Sheet | Grid | Background | Cut mode | Lesson |
|---|---|---|---|---|
| Grandpa soup (side) | 4x2, 3:2 landscape | white, faint painted checkerboard | `white` | Cut cleanly. The painted chair had to be erased by hand-drawn polygons. |
| Daughter tricycle (side) | 4x2 | white, faint checkerboard | `white` | Cut cleanly. Wheel holes needed patching. |
| Father eating (front) | 6x2 | dark brown gradient | `alpha` (removed first) | Chair erased by polygons in every frame. |
| Grandpa reading (front) | 5x2 | dark gradient | `alpha` | Chair erased by polygons. |

So: **8 frames, 4 columns x 2 rows, landscape 3:2 (for example 1536x1024), plain flat pure white background.** White
sheets cut best; dark gradients needed extra work. Every chair the AI painted had to be erased by hand, which is
why the "no props" rule below matters. Feet, hips and the seat line must stay in the same place in every cell:
the cutter lines frames up on a static band (the shoes), so a figure that drifts or changes size jitters in game.

## Blocks used in every prompt

**STYLE** (CHARACTER_PIPELINE §5, verbatim):

> Whimsical gothic storybook illustration: hand-painted 2D, organic dark-brown ink contours of varying thickness
> (never black), gouache and watercolour textures with subtle paper grain, muted autumn colours, slightly exaggerated
> but believable proportions (head about one fifth of the height), expressive face, natural asymmetry. Not
> photorealistic, not 3D, not anime, not flat vector, not Victorian or fantasy clothing.

**SHEET**: an animation sprite sheet, 8 frames in a grid of 4 columns and 2 rows of equal cells, read left to right
then top to bottom, one figure per cell, centred in its cell with empty space all round. The same size, the same
scale, the same camera angle and the same position in every cell. The static parts stay in exactly the same place
in every cell; only the moving parts change. Plain flat pure white background in every cell, no checkerboard, no
gradient, no floor, no floor line, no shadow on the ground, no frame borders, no grid lines, no text, no numbers,
no labels.

**NO PROPS** (the user's rule): the game already draws its furniture separately, so the painting must contain the
person and their small hand-held item only. Do NOT paint any chair, stool, bench, sofa, armchair, table, desk,
bed, lamp, stove, pot on a stove, sink, cupboard, shelf, easel, canvas on an easel, workbench, window, rug, floor or
wall, and nothing else from a room. Where the person sits, they sit on an invisible seat; where they work at
something, it is invisible and only their hands show where it is. Any furniture painted makes the image unusable.

**Before you save**: 8 cells, 4x2; the whole figure in every cell, nothing cropped; the same face, hair, clothes and
colours as the attached image; the feet (or seat line) at the same height in every cell; no furniture or room
object anywhere; white background without floor, shadow or text.

---

## Status of the requested sheets

| # | Sheet | Status |
|---|---|---|
| 1 | Window opening | TO DO (code change needed, see entry) |
| 2 | Mother eating | TO DO |
| 3 | Grandma eating | TO DO |
| 4 | Grandma cooking | TO DO |
| 5 | Daughter with doll | TO DO |
| 6 | Daughter painting | TO DO |
| 7 | Father fixing | TO DO |
| 8 | Mother cleaning | TO DO |
| 9 | Son reading comics | TO DO |
| 10 | Spider design | DONE (approved 2026-12-04) |
| 11-12c | Spider sheets | **DO NOT RUN** — user decision 2026-12-04: AI sheets hallucinate; the spider is a cutout rig (SPRITE_SPEC §7) |

None of the nine was already done. The frame animations that exist are father `eat`, grandpa `read` and
`sit_side` (soup), and daughter `tricycle`. The nine above still use one still painting each, or none.

Hand-held items: no doll, comic book, brush, palette, cloth, screwdriver, spoon or bowl is drawn by the game
separately (searched `src/game/art/` and `assets/data/`), so each is allowed in the hand. The dining table already
has porcelain plates painted on it by the game (`furniture_art.gd`), so the prompts below put the bowl in the
hand and never on a table.

---

## 1. Window opening (prop, not a person)

### 1. `window/living_room_window_open_sheet.png`
- **Attach:** `assets/art/props/living_room/window_closed.png` (and, if ki-chat takes two images,
  `assets/art/props/living_room/window_open.png` as the last frame)
- **Save as:** `art/concepts/props/window/living_room_window_open_sheet.png`
- **Game facts:** windows are painted per room in two states, `window_closed.png` and `window_open.png`
  (about 190x270 px), each with a `_glass` mask the game fills with the sky. The curtains are painted INTO the
  window image (green on a brass rod here; other rooms have their own), so they are not a separate prop. The sheet
  therefore keeps the curtains, unmoving, and only the two casement leaves swing. One sheet per room style;
  start with the living room.
- **Motion (8 frames, plays once, closed to open; played backwards to close):** 1 closed, latch down; 2 latch turned,
  leaves still shut; 3 leaves open a crack (about 10°), a thin dark gap in the middle; 4 about 25°; 5 about 45°;
  6 about 65°; 7 about 85°, overshooting a little; 8 settled exactly as in `window_open.png`.

```text
An animation sprite sheet of this exact window opening: a tall arched casement window with a walnut-brown frame, small square panes, an arched fanlight on top, two inward-opening casement leaves in the middle, green patterned curtains hanging at both sides, tied back with gold tassels, on a brass curtain rod. Keep the window, fanlight, rod and curtains exactly the same as the attached image, the same size, shape, colours and painting style, and in exactly the same place in every cell; the curtains and the outer frame never move. Only the two casement leaves move. Frame 1: closed, the latch down. Frame 2: closed, the latch turned up. Frame 3: both leaves open a crack, about ten degrees, a thin gap between them. Frame 4: open about twenty-five degrees. Frame 5: about forty-five degrees. Frame 6: about sixty-five degrees. Frame 7: about eighty-five degrees, swung slightly too far. Frame 8: settled wide open, like the second attached image. The leaves swing inward toward the viewer in perspective, hinged at the outer edges. Every glass pane is plain flat very pale grey-white with no reflections, no sky, no view through it. The window only: no wall around it, no sill furniture, no plants, no room, no person. An animation sprite sheet, 8 frames in a grid of 4 columns and 2 rows of equal cells, read left to right then top to bottom, one window per cell, centred in its cell with empty space all round. The same size, the same scale, the same camera angle and the same position in every cell. Plain flat pure white background in every cell, no checkerboard, no gradient, no shadow, no frame borders, no grid lines, no text, no numbers, no labels. Whimsical gothic storybook illustration: hand-painted 2D, organic dark-brown ink contours of varying thickness (never black), gouache and watercolour textures with subtle paper grain, muted autumn colours, natural asymmetry. Not photorealistic, not 3D, not flat vector.
```

---

## 2. Mother eating (clip `eat`, front view, seated)

### 2. `mother/sheets/eat_sheet.png`
- **Attach:** `art/concepts/characters/family/mother/canonical.png` (view guide if two images are allowed:
  `art/concepts/characters/family/mother/pose_sit.png`)
- **Save as:** `art/concepts/characters/family/mother/sheets/eat_sheet.png`
- **View, from the game:** her dining place is behind the table, next to the father's, facing the camera
  (`object_seats.meal_food[1]` = [3.0, 1.75]). She has no `sit_back` clip, and her seat is not at a table end, so
  today she falls through to the still `sit` pose. A front `eat` clip, like the father's, is what the animator
  picks once her rig has it. **Front view, seated, knees together, feet on the floor.**
- **Motion (8 frames, loop):** 1 bowl held in the left hand at chest height, spoon in the bowl; 2 spoon scoops; 3
  spoon rises, head level; 4 spoon at the mouth, eyes half closed; 5 lowers the spoon, small chew, a little smile;
  6 spoon back in the bowl, she glances down; 7 a small stir; 8 settling, as frame 1 (so it loops).

```text
An animation sprite sheet of this exact woman eating soup, sitting facing the viewer, straight-on front view, on an invisible seat at knee height, her knees together, both feet flat on the ground in exactly the same place in every frame, her back upright. She holds a small cream porcelain soup bowl in her left hand at chest height and a spoon in her right hand. Frame 1: spoon resting in the bowl, calm. Frame 2: she scoops soup with the spoon. Frame 3: the spoon rises toward her face. Frame 4: the spoon at her lips, eyes half closed. Frame 5: the spoon lowered a little, she chews with a small content smile. Frame 6: the spoon back in the bowl, she looks down into it. Frame 7: a small stir of the spoon. Frame 8: almost the same as frame 1, so the loop is seamless. Only her right arm, the spoon and her head move; her legs, feet, hips, body and the bowl hand stay exactly in place. Do NOT paint any chair, stool, table, plate on a table, or any furniture: she sits on an invisible seat and the game draws the chair and table separately. Only the bowl and spoon in her hands are allowed. Any furniture makes the image unusable. Keep her exactly the same person as the attached image: identical face, hair, earrings, clothing, colours, the same proportions and painting style. An animation sprite sheet, 8 frames in a grid of 4 columns and 2 rows of equal cells, read left to right then top to bottom, one figure per cell, centred in its cell with empty space all round. The same size, the same scale, the same camera angle and the same position in every cell. Plain flat pure white background in every cell, no checkerboard, no gradient, no floor, no floor line, no shadow on the ground, no frame borders, no grid lines, no text, no numbers, no labels. Whimsical gothic storybook illustration: hand-painted 2D, organic dark-brown ink contours of varying thickness (never black), gouache and watercolour textures with subtle paper grain, muted autumn colours, slightly exaggerated but believable proportions (head about one fifth of the height), expressive face, natural asymmetry. Not photorealistic, not 3D, not anime, not flat vector, not Victorian or fantasy clothing.
```

---

## 3. Grandma eating (clip `sit_side`, side view, seated)

### 3. `grandma/sheets/eat_side_sheet.png`
- **Attach:** `art/concepts/characters/family/grandma/canonical.png` (view guide:
  `art/concepts/characters/family/grandma/pose_sit_side.png`)
- **Save as:** `art/concepts/characters/family/grandma/sheets/eat_side_sheet.png`
- **View, from the game:** her place is the left end of the dining table (`meal_food[2]` = [1.3, 2.4]), a table end,
  so the animator shows `sit_side` (the profile). `sit_side` is only chosen while eating, so these frames
  replace her still `sit_side` pose, exactly as grandpa's soup sheet replaced his. **Side view, seated profile,
  facing the same way as `pose_sit_side.png`** (the game mirrors it for the other side), the same framing as
  grandpa's soup sheet.
- **Motion (8 frames, loop):** 1 bowl held at chest, spoon in it; 2 scoop; 3 spoon rising; 4 spoon at the mouth,
  she blows on it; 5 sips; 6 lowers the spoon, a contented nod; 7 spoon back into the bowl; 8 as frame 1.

```text
An animation sprite sheet of this exact elderly woman eating soup, seen from the side in profile, sitting upright on an invisible seat at knee height, her thighs level, lower legs straight down, both shoes flat on the ground in exactly the same place in every frame. She holds a small cream porcelain soup bowl with a blue rim in her far hand at chest height and a spoon in her near hand. Frame 1: spoon resting in the bowl. Frame 2: she scoops soup. Frame 3: the spoon rises toward her mouth. Frame 4: the spoon just before her lips, she blows on it gently. Frame 5: she sips from the spoon. Frame 6: the spoon lowered, a small contented nod. Frame 7: the spoon goes back into the bowl. Frame 8: almost the same as frame 1, so the loop is seamless. Only her near arm, the spoon and her head move; her legs, shoes, hips, back and the bowl stay exactly in place. Do NOT paint any chair, stool, table, plate on a table, or any furniture: she sits on an invisible seat and the game draws the chair and table separately. Only the bowl and spoon in her hands are allowed. Any furniture makes the image unusable. Keep her exactly the same person as the attached image: identical face, curly grey hair, glasses, earrings, clothing, apron, tights, shoes, colours, the same proportions and painting style. An animation sprite sheet, 8 frames in a grid of 4 columns and 2 rows of equal cells, read left to right then top to bottom, one figure per cell, centred in its cell with empty space all round. The same size, the same scale, the same camera angle and the same position in every cell. Plain flat pure white background in every cell, no checkerboard, no gradient, no floor, no floor line, no shadow on the ground, no frame borders, no grid lines, no text, no numbers, no labels. Whimsical gothic storybook illustration: hand-painted 2D, organic dark-brown ink contours of varying thickness (never black), gouache and watercolour textures with subtle paper grain, muted autumn colours, slightly exaggerated but believable proportions (head about one fifth of the height), expressive face, natural asymmetry. Not photorealistic, not 3D, not anime, not flat vector, not Victorian or fantasy clothing.
```

---

## 4. Grandma cooking (clip `cook`, back view, standing at the stove)

### 4. `grandma/sheets/cook_sheet.png`
- **Attach:** `art/concepts/characters/family/grandma/cook_back.png` (her current cook pose, derived from the
  canonical; it carries the exact back view)
- **Save as:** `art/concepts/characters/family/grandma/sheets/cook_sheet.png`
- **View, from the game:** "standing in an activity with a clip of that name: `cook` (back view at the stove)"
  (§6). **Back view, standing, her right arm raised and working in front of her**, as in `cook_back.png`. The
  stove and the pot are drawn by the game: neither is painted; she holds only a wooden spoon.
- **Motion (8 frames, loop):** 1 right arm forward, wooden spoon down in the (invisible) pot; 2-4 stirring circle:
  elbow out, back, in; 5 she lifts the spoon and her head tilts to taste; 6 a small nod; 7 the spoon goes back
  down; 8 as frame 1. Her left hand rests at her waist or holds the (invisible) pot handle, still.

```text
An animation sprite sheet of this exact elderly woman cooking, seen from directly behind (back view), standing at an invisible stove, her feet a little apart and flat on the ground in exactly the same place in every frame. Her right hand holds a long wooden spoon and stirs a pot in front of her that is NOT shown; her left hand rests still at the front, holding an invisible pot handle. Frame 1: the spoon down in front of her, elbow bent. Frame 2: stirring, elbow swings out to the right. Frame 3: elbow back. Frame 4: elbow in, completing a slow circle. Frame 5: she lifts the spoon toward her face, her head tilted, tasting. Frame 6: a small satisfied nod. Frame 7: the spoon goes back down in front of her. Frame 8: almost the same as frame 1, so the loop is seamless. Only her right arm, the spoon and her head move; her legs, shoes, skirt, apron bow and back stay exactly in place. Do NOT paint a stove, cooker, pot, pan, kettle, counter, shelf or any furniture or kitchen object: she stands at an invisible stove and the game draws the stove separately. Only the wooden spoon in her hand is allowed. Any furniture or kitchen object makes the image unusable. Keep her exactly the same person as the attached image: identical curly grey hair, glasses, earrings, pink sweater, cream apron with its bow, plum skirt, beige tights, brown shoes, colours, the same proportions and painting style. An animation sprite sheet, 8 frames in a grid of 4 columns and 2 rows of equal cells, read left to right then top to bottom, one figure per cell, centred in its cell with empty space all round. The same size, the same scale, the same camera angle and the same position in every cell. Plain flat pure white background in every cell, no checkerboard, no gradient, no floor, no floor line, no shadow on the ground, no frame borders, no grid lines, no text, no numbers, no labels. Whimsical gothic storybook illustration: hand-painted 2D, organic dark-brown ink contours of varying thickness (never black), gouache and watercolour textures with subtle paper grain, muted autumn colours, slightly exaggerated but believable proportions (head about one fifth of the height), expressive face, natural asymmetry. Not photorealistic, not 3D, not anime, not flat vector, not Victorian or fantasy clothing.
```

---

## 5. Daughter playing with a doll (clip `dolls`, front view, sitting on the floor)

### 5. `daughter/sheets/dolls_sheet.png`
- **Attach:** `art/concepts/characters/family/daughter/pose_dolls.png` (her current dolls pose; see the open
  question on her hair below)
- **Save as:** `art/concepts/characters/family/daughter/sheets/dolls_sheet.png`
- **View, from the game:** the `dolls` clip uses `pose_dolls.png`: **front view, sitting on the floor, legs out
  in a V, holding a rag doll.** The doll is not drawn by the game, so it stays.
- **Motion (8 frames, loop):** 1 doll held at her chest, as in the pose; 2 she lifts it up in front of her face;
  3 makes it dance left; 4 dance right; 5 hugs it, eyes closed, happy; 6 holds it out and "talks" to it, mouth
  open; 7 bobs it on her knee; 8 as frame 1.

```text
An animation sprite sheet of this exact little girl playing with her small red rag doll, straight-on front view, sitting on the ground with her legs stretched out in front of her in a wide V, her shoes and legs in exactly the same place in every frame. Frame 1: she holds the doll at her chest with both hands, smiling. Frame 2: she lifts the doll up in front of her face. Frame 3: she makes the doll dance to her left, her head tilting with it. Frame 4: the doll dances to her right. Frame 5: she hugs the doll tight, eyes closed, happy. Frame 6: she holds the doll out and talks to it, mouth open. Frame 7: she bobs the doll on her knee. Frame 8: almost the same as frame 1, so the loop is seamless. Only her arms, the doll and her head move; her legs, shoes, skirt and hips stay exactly in place. Do NOT paint any rug, cushion, chair, toy box, bed or any furniture or other toy: she sits on the bare invisible ground and the game draws the room separately. Only the one rag doll in her hands is allowed. Any furniture makes the image unusable. Keep her exactly the same child as the attached image: identical face, hair, hair bobbles and star clip, white blouse, mustard corduroy pinafore, red-and-white striped tights, red shoes, colours, the same proportions and painting style. An animation sprite sheet, 8 frames in a grid of 4 columns and 2 rows of equal cells, read left to right then top to bottom, one figure per cell, centred in its cell with empty space all round. The same size, the same scale, the same camera angle and the same position in every cell. Plain flat pure white background in every cell, no checkerboard, no gradient, no floor, no floor line, no shadow on the ground, no frame borders, no grid lines, no text, no numbers, no labels. Whimsical gothic storybook illustration: hand-painted 2D, organic dark-brown ink contours of varying thickness (never black), gouache and watercolour textures with subtle paper grain, muted autumn colours, slightly exaggerated but believable proportions (head about one fifth of the height), expressive face, natural asymmetry. Not photorealistic, not 3D, not anime, not flat vector, not Victorian or fantasy clothing.
```

---

## 6. Daughter painting (clip `draw`, side view, standing at the easel)

### 6. `daughter/sheets/draw_sheet.png`
- **Attach:** `art/concepts/characters/family/daughter/pose_draw.png` (her current draw pose)
- **Save as:** `art/concepts/characters/family/daughter/sheets/draw_sheet.png`
- **View, from the game:** the `draw` clip uses `pose_draw.png`: **side view, standing, profile facing left,
  brush raised in the near hand, palette in the other**; the game mirrors it to face the easel. The easel and
  canvas are drawn by the game (sprint 003): not painted. Brush and palette stay.
- **Motion (8 frames, loop):** 1 as the pose, brush raised; 2 brush forward, touching the (invisible) canvas; 3
  stroke down; 4 stroke across; 5 she leans back a little and looks, head tilted; 6 dips the brush in the palette;
  7 lifts it, checks it; 8 as frame 1.

```text
An animation sprite sheet of this exact little girl painting a picture, seen from the side in profile facing left, standing on both feet in exactly the same place in every frame. She holds a paintbrush in her raised near hand and a wooden paint palette with blobs of colour in her other hand at her waist. The picture she paints is NOT shown: the brush touches an invisible canvas in front of her. Frame 1: the brush raised in front of her, she concentrates. Frame 2: the brush moves forward and touches the invisible canvas. Frame 3: a stroke downward. Frame 4: a stroke across. Frame 5: she leans back a little, head tilted, looking at her work. Frame 6: she dips the brush into the palette. Frame 7: she lifts the brush and looks at its tip. Frame 8: almost the same as frame 1, so the loop is seamless. Only her brush arm, the brush and her head move; her legs, shoes, pinafore, body and the palette hand stay exactly in place. Do NOT paint an easel, canvas, picture, stand, table, stool or any furniture: she paints at an invisible easel and the game draws the easel separately. Only the brush and palette in her hands are allowed. Any furniture makes the image unusable. Keep her exactly the same child as the attached image: identical face, hair bun with yellow bobbles, white blouse, mustard corduroy pinafore, red-and-white striped tights, red shoes, colours, the same proportions and painting style. An animation sprite sheet, 8 frames in a grid of 4 columns and 2 rows of equal cells, read left to right then top to bottom, one figure per cell, centred in its cell with empty space all round. The same size, the same scale, the same camera angle and the same position in every cell. Plain flat pure white background in every cell, no checkerboard, no gradient, no floor, no floor line, no shadow on the ground, no frame borders, no grid lines, no text, no numbers, no labels. Whimsical gothic storybook illustration: hand-painted 2D, organic dark-brown ink contours of varying thickness (never black), gouache and watercolour textures with subtle paper grain, muted autumn colours, slightly exaggerated but believable proportions (head about one fifth of the height), expressive face, natural asymmetry. Not photorealistic, not 3D, not anime, not flat vector, not Victorian or fantasy clothing.
```

---

## 7. Father fixing something (clip `repair`, side view, kneeling)

### 7. `father/sheets/repair_sheet.png`
- **Attach:** `art/concepts/characters/family/father/repair_side.png` (his current repair pose)
- **Save as:** `art/concepts/characters/family/father/sheets/repair_sheet.png`
- **View, from the game:** a board repair task plays `repair` (§6: "a board task is `repair` or `clean`"),
  painted as `repair_side.png`: **side view, kneeling on one knee, profile facing left, screwdriver in hand.**
  Whatever he fixes (the broken lamp, stove, fuse box) is a game prop, so it is invisible here. His other clip,
  `tools` (back view at the workbench, `bench_back.png`), is a different activity; see the open questions.
- **Motion (8 frames, loop):** 1 as the pose, screwdriver low in front; 2 screwdriver in, wrist turns; 3 wrist
  turns further; 4 back; 5 he pauses and peers closer, head down; 6 wipes his brow with the back of the free
  hand; 7 free hand back to steady the invisible object; 8 as frame 1.

```text
An animation sprite sheet of this exact man repairing something, seen from the side in profile facing left, kneeling on one knee with the other foot forward, his knee, boots and legs in exactly the same place in every frame. He holds a screwdriver with a yellow handle in one hand and steadies an invisible object in front of him at knee height with the other hand. The thing he repairs is NOT shown. Frame 1: the screwdriver held low in front of him, concentrating. Frame 2: the screwdriver pushed in, his wrist turning. Frame 3: his wrist turns further. Frame 4: his wrist turns back. Frame 5: he pauses and peers closer, head lowered. Frame 6: he wipes his brow with the back of his free hand. Frame 7: the free hand goes back to steady the invisible object. Frame 8: almost the same as frame 1, so the loop is seamless. Only his arms, the screwdriver and his head move; his legs, boots, knee and hips stay exactly in place. Do NOT paint the thing he repairs, and do NOT paint any lamp, stove, fuse box, radiator, pipe, machine, toolbox, workbench, table, chair or any furniture: he works at an invisible object and the game draws it separately. Only the screwdriver in his hand is allowed. Any furniture or object makes the image unusable. Keep him exactly the same person as the attached image: identical face, messy dark hair, stubble, green-and-brown plaid flannel shirt over a grey T-shirt, ripped jeans with rolled cuffs, tan work boots, black wristwatch, colours, the same proportions and painting style. An animation sprite sheet, 8 frames in a grid of 4 columns and 2 rows of equal cells, read left to right then top to bottom, one figure per cell, centred in its cell with empty space all round. The same size, the same scale, the same camera angle and the same position in every cell. Plain flat pure white background in every cell, no checkerboard, no gradient, no floor, no floor line, no shadow on the ground, no frame borders, no grid lines, no text, no numbers, no labels. Whimsical gothic storybook illustration: hand-painted 2D, organic dark-brown ink contours of varying thickness (never black), gouache and watercolour textures with subtle paper grain, muted autumn colours, slightly exaggerated but believable proportions (head about one fifth of the height), expressive face, natural asymmetry. Not photorealistic, not 3D, not anime, not flat vector, not Victorian or fantasy clothing.
```

---

## 8. Mother cleaning (clip `clean`, side view, standing)

### 8. `mother/sheets/clean_sheet.png`
- **Attach:** `art/concepts/characters/family/mother/clean_side.png` (her current clean pose)
- **Save as:** `art/concepts/characters/family/mother/sheets/clean_sheet.png`
- **View, from the game:** a board cleaning task plays `clean`, painted as `clean_side.png`: **side view,
  standing in a step, profile facing left, one arm reaching out with a cloth, yellow rubber gloves.** What she
  wipes (a table, a cupboard, the window) is a game prop: invisible here.
- **Motion (8 frames, loop):** 1 arm reaching, cloth flat; 2-4 wiping circle (up, across, down); 5 a second smaller
  circle; 6 she draws the cloth back and looks at it; 7 shakes it out once; 8 as frame 1.

```text
An animation sprite sheet of this exact woman cleaning, seen from the side in profile facing left, standing with her feet apart in a small step, her sneakers and legs in exactly the same place in every frame. She wears yellow rubber gloves; her front arm reaches out at chest height and wipes an invisible surface with a grey-beige cleaning cloth, her other hand rests on her hip. The surface she wipes is NOT shown. Frame 1: arm reaching out, the cloth flat against the invisible surface. Frame 2: the cloth wipes upward. Frame 3: the cloth wipes across. Frame 4: the cloth wipes down, completing a circle. Frame 5: a second, smaller circle. Frame 6: she draws the cloth back and looks at it. Frame 7: she shakes the cloth out once. Frame 8: almost the same as frame 1, so the loop is seamless. Only her front arm, the cloth and her head move; her legs, sneakers, hips and the hand on her hip stay exactly in place. Do NOT paint the surface she cleans, and do NOT paint any table, cupboard, shelf, window, wall, sink, bucket, mop, broom or any furniture: she wipes an invisible surface and the game draws the furniture separately. Only the cloth in her gloved hand is allowed. Any furniture or object makes the image unusable. Keep her exactly the same person as the attached image: identical face, copper-red hair in a bun with a cream headband, hoop earrings, cream cable-knit sweater, grey-blue jeans with rolled cuffs, white sneakers, yellow rubber gloves, colours, the same proportions and painting style. An animation sprite sheet, 8 frames in a grid of 4 columns and 2 rows of equal cells, read left to right then top to bottom, one figure per cell, centred in its cell with empty space all round. The same size, the same scale, the same camera angle and the same position in every cell. Plain flat pure white background in every cell, no checkerboard, no gradient, no floor, no floor line, no shadow on the ground, no frame borders, no grid lines, no text, no numbers, no labels. Whimsical gothic storybook illustration: hand-painted 2D, organic dark-brown ink contours of varying thickness (never black), gouache and watercolour textures with subtle paper grain, muted autumn colours, slightly exaggerated but believable proportions (head about one fifth of the height), expressive face, natural asymmetry. Not photorealistic, not 3D, not anime, not flat vector, not Victorian or fantasy clothing.
```

---

## 9. Son reading comics (clip `read`, front view, seated)

### 9. `son/sheets/read_sheet.png`
- **Attach:** `art/concepts/characters/family/son/pose_read.png` (his current read pose)
- **Save as:** `art/concepts/characters/family/son/sheets/read_sheet.png`
- **View, from the game:** `son_comics_noon` / `son_comics_evening` (library) and `son_read_in_bed` all play
  `read`, painted as `pose_read.png`: **front view, seated on an invisible seat, knees apart, comic held open
  in both hands**, the same framing as grandpa's reading sheet. The comic is allowed (not drawn by the game).
- **Motion (8 frames, loop):** 1 as the pose, reading; 2 eyes move across the page; 3 a grin; 4 the right hand
  takes the corner of the page; 5 turns it, the page mid-air; 6 the page flat on the other side; 7 he leans in a
  little, eyebrows up; 8 as frame 1.

```text
An animation sprite sheet of this exact boy reading a colourful comic book, straight-on front view, sitting on an invisible seat at knee height, his knees apart, lower legs straight down, both sneakers flat on the ground in exactly the same place in every frame. He holds the open comic book in both hands at chest height. Frame 1: reading, calm. Frame 2: his eyes move across the page. Frame 3: he grins at something funny. Frame 4: his right hand takes the corner of the page. Frame 5: he turns the page, the page curved in mid-air. Frame 6: the page lies flat on the other side. Frame 7: he leans in a little, eyebrows raised, absorbed. Frame 8: almost the same as frame 1, so the loop is seamless. Only his hands, the comic's pages and his head move; his legs, sneakers, shorts and hips stay exactly in place. The comic's cover and pages show only simple colourful shapes, no readable words or letters. Do NOT paint any chair, armchair, sofa, bed, stool, table, lamp, bookshelf or any furniture: he sits on an invisible seat and the game draws the furniture separately. Only the comic book in his hands is allowed. Any furniture makes the image unusable. Keep him exactly the same boy as the attached image: identical face, freckles, messy brown hair, green hoodie over a navy-and-red striped T-shirt, khaki shorts, white socks, grey-and-white sneakers, colours, the same proportions and painting style. An animation sprite sheet, 8 frames in a grid of 4 columns and 2 rows of equal cells, read left to right then top to bottom, one figure per cell, centred in its cell with empty space all round. The same size, the same scale, the same camera angle and the same position in every cell. Plain flat pure white background in every cell, no checkerboard, no gradient, no floor, no floor line, no shadow on the ground, no frame borders, no grid lines, no text, no numbers, no labels. Whimsical gothic storybook illustration: hand-painted 2D, organic dark-brown ink contours of varying thickness (never black), gouache and watercolour textures with subtle paper grain, muted autumn colours, slightly exaggerated but believable proportions (head about one fifth of the height), expressive face, natural asymmetry. Not photorealistic, not 3D, not anime, not flat vector, not Victorian or fantasy clothing.
```

---

## Spider

**What makes the current spider off-style** (`assets/art/props/attic/spider_body.png` + `spider_art.gd`, capture
`production/qa/evidence/sprint-003-attic/spider-01-attic-trade.png`): the eight legs are drawn by code as uniform,
thin, straight charcoal strokes with no painted texture and no tapering contour, so they read as a vector icon next
to the gouache body. The body is two stacked near-round balls with near-black outlines (the style asks for
dark-brown ink, never black) and a busy rust-speckled texture, so it reads as a cartoon "bug ball" rather than a
storybook character. In game it is mostly a dark blob against the dark attic with little silhouette.

**Game facts:** the spider hangs from a thread (the thread is drawn by code from `thread_top`), head down below
the abdomen, about 100-150 px tall on a 1280x720 screen, and it grows with calories (the code scales it). States in
`spider_pose.gd`: `idle` (slow sway, legs stirring), `hostile` (the same, faster, red eyes lit by code), `feed`
(the front pair of legs brings food to the mouth), `telegraph` (head rears back, front legs lift: the web attack
wind-up), and `drop` (lowered on the thread, done by code). **It never walks or crawls in the game.** Moving it to
painted frames also means replacing the code-drawn legs in `spider_art.gd`, which is Claude's job afterwards.

### 10. `spider/spider_design.png` (single design image)
- **Attach:** optional: `assets/art/props/attic/spider_body.png` (what to move away from, only as a size and
  colour reference)
- **Save as:** `art/concepts/props/spider/spider_design.png`

```text
A character design of a big old attic spider, a whimsical gothic storybook creature, slightly creepy but charming, hanging head-down as if from a thread above it (the thread is NOT painted), seen from the front and slightly from above, symmetrical pose, centred. A large rounded pear-shaped abdomen at the top with a soft velvety texture in warm charcoal-brown and dusty plum with a muted rust-orange hourglass marking and a few pale dusty-grey speckles; a smaller head below it with a cluster of eight shiny round dark eyes, the two big front eyes with a warm amber highlight, small curved fangs. Eight long jointed legs spreading out to both sides in a clear readable fan, each leg tapering, with a knee bend and fine pale hairs, warm charcoal with rust-coloured joint bands. A strong clear silhouette that still reads when small, about a hundred pixels tall: the legs well apart from each other and from the body, no leg crossing another. Even neutral light, no cast shadows. Plain flat pure white background, no web, no thread, no ceiling, no beam, no floor, no shadow, no other objects, no text, no frame. Whimsical gothic storybook illustration: hand-painted 2D, organic dark-brown ink contours of varying thickness (never black), gouache and watercolour textures with subtle paper grain, muted autumn colours, expressive, natural asymmetry. Not photorealistic, not 3D, not anime, not flat vector, not a cute cartoon bug.
```

> **Do not run #11–#12c (user decision 2026-12-04).** Generated spider sheets hallucinate, so the spider is
> animated as a cutout rig cut from `spider_design.png` (`docs/art/SPRITE_SPEC.md` §7). Kept for the record only.

### 11. `spider/spider_crawl_sheet.png` (8-frame crawl, as asked)
- **Attach:** `art/concepts/props/spider/spider_design.png` (the chosen result of 10)
- **Save as:** `art/concepts/props/spider/spider_crawl_sheet.png`
- **Note:** no game state uses a crawl today (see the open questions). Make 12a first: it is what the game
  shows most of the time.
- **Motion (8 frames, loop):** an alternating-tetrapod gait seen from above: frames 1-4 legs L1, R2, L3, R4 step
  forward while the others push back; frames 5-8 the other set; the body bobs slightly, the body stays at the
  same point in every cell.

```text
An animation sprite sheet of this exact spider crawling forward toward the top of the image, seen from directly above, the body at exactly the same place in every cell, as if walking on a treadmill. Frames 1 to 4: the first left, second right, third left and fourth right legs step forward one after another while the other four push back. Frames 5 to 8: the other four legs step forward while the first set pushes back. Frame 8 leads seamlessly back into frame 1. The body bobs very slightly; the legs stay well apart and never cross. Do NOT paint any floor, beam, web, thread, ceiling or other object: the game draws the attic separately. Any background object makes the image unusable. Keep it exactly the same spider as the attached image: identical body shape, markings, eyes, leg colours, proportions and painting style. An animation sprite sheet, 8 frames in a grid of 4 columns and 2 rows of equal cells, read left to right then top to bottom, one spider per cell, centred in its cell with empty space all round. The same size, the same scale, the same camera angle and the same position in every cell. Plain flat pure white background in every cell, no checkerboard, no gradient, no shadow, no frame borders, no grid lines, no text, no numbers, no labels. Whimsical gothic storybook illustration: hand-painted 2D, organic dark-brown ink contours of varying thickness (never black), gouache and watercolour textures with subtle paper grain, muted autumn colours, natural asymmetry. Not photorealistic, not 3D, not anime, not flat vector.
```

### 12. Other spider states

The code has `idle`, `hostile`, `feed`, `telegraph` and `drop`. Sheets are needed for **idle** (12a, also used for
`hostile` played faster with the code's red eyes), **feed** (12b) and **telegraph** (12c). `drop` needs no
sheet: the code lowers the spider on its thread. All three are hanging views matching the design image.

#### 12a. `spider/spider_idle_sheet.png`
- **Attach:** `art/concepts/props/spider/spider_design.png`
- **Save as:** `art/concepts/props/spider/spider_idle_sheet.png`

```text
An animation sprite sheet of this exact spider hanging head-down as if from a thread above its abdomen (the thread is NOT painted), seen from the front and slightly from above, idle and breathing. The top of the abdomen, where the thread would attach, is at exactly the same point in every cell. Frame 1: rest, as in the attached image. Frames 2 to 4: the abdomen swells very slightly as it breathes, the legs stir out of step, one leg at a time lifting a little and settling. Frame 5: a small sway of the body to the left. Frame 6: back to centre. Frame 7: a small sway to the right. Frame 8: almost the same as frame 1, so the loop is seamless. Small movements only; the legs stay well apart and never cross. Do NOT paint any thread, web, beam, ceiling, floor or other object: the game draws the thread and the attic separately. Any background object makes the image unusable. Keep it exactly the same spider as the attached image: identical body shape, markings, eyes, leg colours, proportions and painting style. An animation sprite sheet, 8 frames in a grid of 4 columns and 2 rows of equal cells, read left to right then top to bottom, one spider per cell, centred in its cell with empty space all round. The same size, the same scale, the same camera angle and the same position in every cell. Plain flat pure white background in every cell, no checkerboard, no gradient, no shadow, no frame borders, no grid lines, no text, no numbers, no labels. Whimsical gothic storybook illustration: hand-painted 2D, organic dark-brown ink contours of varying thickness (never black), gouache and watercolour textures with subtle paper grain, muted autumn colours, natural asymmetry. Not photorealistic, not 3D, not anime, not flat vector.
```

#### 12b. `spider/spider_feed_sheet.png`
- **Attach:** `art/concepts/props/spider/spider_design.png`
- **Save as:** `art/concepts/props/spider/spider_feed_sheet.png`
- **Note:** the flies the ghost gives are an inventory item, so a fly in the legs is allowed. Remove it from the
  prompt if Claude finds the game draws the fly itself.

```text
An animation sprite sheet of this exact spider hanging head-down as if from a thread above its abdomen (the thread is NOT painted), seen from the front and slightly from above, eating a small fly. The top of the abdomen is at exactly the same point in every cell and the six back legs stay still. Frame 1: the two front legs reach down and out. Frame 2: they close around a tiny dark fly. Frame 3: they bring the fly up to the fangs. Frames 4 to 6: the fangs and front legs work at the fly, the fly getting smaller. Frame 7: the front legs open, empty. Frame 8: the front legs settle back down, so the loop is seamless. Do NOT paint any thread, web, beam, ceiling, floor or other object: the game draws them separately. Only the tiny fly is allowed. Any background object makes the image unusable. Keep it exactly the same spider as the attached image: identical body shape, markings, eyes, leg colours, proportions and painting style. An animation sprite sheet, 8 frames in a grid of 4 columns and 2 rows of equal cells, read left to right then top to bottom, one spider per cell, centred in its cell with empty space all round. The same size, the same scale, the same camera angle and the same position in every cell. Plain flat pure white background in every cell, no checkerboard, no gradient, no shadow, no frame borders, no grid lines, no text, no numbers, no labels. Whimsical gothic storybook illustration: hand-painted 2D, organic dark-brown ink contours of varying thickness (never black), gouache and watercolour textures with subtle paper grain, muted autumn colours, natural asymmetry. Not photorealistic, not 3D, not anime, not flat vector.
```

#### 12c. `spider/spider_telegraph_sheet.png`
- **Attach:** `art/concepts/props/spider/spider_design.png`
- **Save as:** `art/concepts/props/spider/spider_telegraph_sheet.png`
- **Note:** plays once (the web attack's wind-up) and holds the last frame; the web ball is drawn by code.

```text
An animation sprite sheet of this exact spider hanging head-down as if from a thread above its abdomen (the thread is NOT painted), seen from the front and slightly from above, winding up to spit a web. The top of the abdomen is at exactly the same point in every cell. Frame 1: rest. Frame 2: the head starts to rear back toward the abdomen. Frame 3: the two front legs lift up and outward. Frame 4: the front legs higher, the fangs open. Frame 5: fully reared, front legs raised high, threatening. Frame 6: a tense shiver, the same pose. Frame 7: the head snaps forward, mouth open. Frame 8: the head forward, front legs still raised, the moment of spitting. No web is painted. Do NOT paint any thread, web, web ball, beam, ceiling, floor or other object: the game draws them separately. Any background object makes the image unusable. Keep it exactly the same spider as the attached image: identical body shape, markings, eyes, leg colours, proportions and painting style. An animation sprite sheet, 8 frames in a grid of 4 columns and 2 rows of equal cells, read left to right then top to bottom, one spider per cell, centred in its cell with empty space all round. The same size, the same scale, the same camera angle and the same position in every cell. Plain flat pure white background in every cell, no checkerboard, no gradient, no shadow, no frame borders, no grid lines, no text, no numbers, no labels. Whimsical gothic storybook illustration: hand-painted 2D, organic dark-brown ink contours of varying thickness (never black), gouache and watercolour textures with subtle paper grain, muted autumn colours, natural asymmetry. Not photorealistic, not 3D, not anime, not flat vector.
```

---

## Open questions (for the user, before or while running)

1. **Window opening has no game state yet.** Windows switch between `window_closed.png` and `window_open.png` with
   no transition. A sheet needs a code change (play the frames on open and close). Curtains are painted into
   each room's window, so it is one sheet per room style (7 rooms + the attic's round window). Start with the
   living room and decide after seeing it.
2. **Spider crawl has no state.** The spider only hangs on its thread (`idle`, `hostile`, `feed`, `telegraph`,
   `drop`). Is the crawl for a future movement, or did "animated like father eating" mean its hanging idle loop
   (12a)? Recommendation: 10, then 12a, 12b and 12c; 11 only if a crawl is planned.
3. **Father "fixing something":** `repair` (kneeling side view, board repair tasks) is written. His `tools`
   activity at the workbench (`bench_back.png`, back view) is another clip; ask for a sheet if that is the one
   you meant.
4. **Daughter's hair differs between paintings:** two pigtails with a star clip in `pose_dolls.png`, one bun in
   `pose_draw.png` and on the tricycle. Each prompt keeps the look of the pose it attaches. Say if one hairstyle
   should win; then attach `canonical.png` instead.
5. **Mother eating view:** written as a front `eat` clip (her place faces the camera). That adds a new clip to her
   rig (the animator already prefers `eat` there), which is an EXPERIMENTAL-pipeline change like the father's.
6. **Spider restyle** replaces the approved-by-use code-drawn legs (user brief B2, 2026-11-27) with painted frames.
   This needs your go-ahead before Claude rewires `spider_art.gd`.

**#1 outcome (2026-12-04, user decision):** the generated window sheet was rejected (frames re-close, sashes
appear and vanish, a missing curtain, an object on the sill); kept as `window/living_room_window_open_sheet_rejected.png`.
The opening is animated in code from each room's approved `window_closed` / `window_open` paintings instead
(sashes swing toward their hinges with a short blend), for all rooms at once. Do not run #1 again.
