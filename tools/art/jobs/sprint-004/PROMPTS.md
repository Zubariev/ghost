# Sprint 004: image prompts to run by hand

Written 2026-12-05 for sprint 004 (`production/sprints/sprint-004.md`): S4-05 the figure in the flicker (#1, #2),
S4-06 the puddle (#3), S4-08 the woman in the screen (#4), and the curse icon (#5). S4-04 (the tower) needs no new
image. Tone and homage limits: `design/anomalies.md`; style: `docs/art/ART_DIRECTION.md` §3 and §10.

## How to run

```sh
~/.venvs/playwright/bin/python tools/art/kichat_browser.py --jobs tools/art/jobs/sprint-004/jobs.json 1 2 3 4 5
```

Or one at a time (`... jobs.json 2`). By hand instead: run each prompt below in ki-chat with the **Image** switch on,
attach the file named under **Attach**, and save the result under `art/concepts/props/` at the **Save as** path, with
that exact lowercase name (`anomaly/` and `icons/` are new folders). Then tell Claude which ones are in: it cuts them
into the game and makes captures.

**Order:** #1 and #2 first (S4-05 is blocked on them), then #3, then #4 (S4-08 comes last in the sprint), then #5.

## Rules every prompt follows (today's lessons)

- **One object, one image.** No sheets, no frames, no poses side by side: generators change the object between
  frames. All motion (flicker, the figure stepping closer, the puddle spreading, the arms sliding out) is done in code.
- **Flat front view or straight top-down only.** Generators invent perspective badly; nothing here is seen at an angle.
- **Plain white background** (the cut-out needs it), except #3, which is a texture filling the image edge to edge.
- **Nothing else from the game is painted in:** no lamps, furniture, rugs, windows, rooms, people, TVs. Those are
  separate pieces in the game.
- **The storybook style block** from sprint 003 ends every prompt.

## What to check before telling Claude (all images)

Run it again if any of these is true:

- The background is not plain white (grey wash, floor, wall, a painted shadow under the object, a vignette, a frame).
  #3 is the exception: there must be **no** background at all, only liquid to every edge.
- Anything other than the one object is in the picture (a second bulb, a lamp, a chair, a room, a person, a TV).
- Text, a signature, a watermark or a logo appears.
- It looks photoreal, 3D-rendered, anime or clean vector instead of painted gouache with uneven ink contours.
- It came back as several views or a sheet.

Per image checks are under each entry.

---

## S4-05: The figure in the flicker (workshop)

### 1. `workshop/hanging_bulb.png`
- **Attach:** `art/concepts/props/workshop/lantern.png` (only its metal, painting style and colours; not the lantern)
- **Save as:** `art/concepts/props/workshop/hanging_bulb.png`

```text
An old bare incandescent light bulb hanging from the ceiling on a long twisted brown fabric cord: a clear pear-shaped glass bulb with a thin looped filament visible inside, screwed into a small dark Bakelite socket, under a small shallow cone shade of chipped dark-green enamelled tin, cream inside, with a little rust at the rim. The twisted cord runs straight up from the shade to the very top edge of the image and is cut off there. The bulb is switched off: clear pale glass with a faint warm-grey tint, no glow, no light rays, no halo, no light spilling around it. Seen exactly from the front at eye level, perfectly symmetrical, no perspective, no tilt, hanging perfectly still. Tall narrow portrait format, about three times as tall as wide, the shade and bulb in the lower half. A single object, centred, on a plain pure white background, no shadow, no ceiling, no wall, no workbench, no tools, no lantern, no other lamps, no other furniture or objects, no people, no text, no frame.  Hand-painted storybook style: visible gouache and watercolour texture, uneven pigment, soft paper grain and brush marks, organic dark-brown and dusk-blue ink contours of varying thickness, natural asymmetry, like a page of a hand-painted children's picture book, not clean digital cartoon lines. Muted autumn palette.
```

**Check:** one bulb, one shade, one cord (no chandelier, no second bulb, no lantern frame copied from the reference);
the cord reaches the top edge; the bulb is **not lit** (the game makes the light and the flicker); seen straight on,
not from below.

### 2. `anomaly/silhouette.png`
- **Attach:** nothing (a reference image would pull in clothes or a face)
- **Save as:** `art/concepts/props/anomaly/silhouette.png`

```text
A tall, thin, faceless human silhouette standing perfectly straight and still, full figure from the top of the head to the feet, arms hanging down at its sides, the arms slightly too long so the hands reach past the knees, long thin fingers. The figure is one flat ink-dark shape of very deep warm charcoal brown, almost black but not pure black, with no features at all: no face, no eyes, no mouth, no hair detail, no clothes, no folds, no buttons, no skin, nothing inside the shape. Its edges are soft and slightly feathered, bleeding a little into the paper like ink dropped in water, most of all around the head, the fingers and the feet. A very thin, faint pale ghost-cyan rim light (#A8D5D9) traces part of its outline, as if lit from behind. Exactly front view, symmetrical, no perspective, no pose, no walking, no shadow cast on the ground. Tall narrow portrait format, about three times as tall as wide. A single figure, centred, on a plain pure white background, no floor, no wall, no window, no door, no room, no lamp, no furniture, no other people, no blood, no text, no frame.  Hand-painted storybook style: visible gouache and watercolour texture, uneven pigment, soft paper grain and brush marks, organic dark-brown and dusk-blue ink contours of varying thickness, natural asymmetry, like a page of a hand-painted children's picture book, not clean digital cartoon lines. Muted autumn palette.
```

**Check:** no face, eyes, mouth, glowing eyes or teeth (a face turns it from unease into horror, §10); no clothing
detail (coat, hat, buttons); full figure with feet inside the image; arms straight down and apart from the body
(white between arm and hip helps the cut); not pure black (warm charcoal); the ink bleed is soft but the shape still
reads at a glance. The cyan rim may be lost in the cut against white; if it is, that is fine, the game can add it.

---

## S4-06: The puddle (parents' bedroom)

### 3. `anomaly/puddle_texture.png`
- **Attach:** nothing
- **Save as:** `art/concepts/props/anomaly/puddle_texture.png`

```text
Looking straight down from directly above at a surface completely covered by a thick, still, glossy dark liquid, like old dark wine: deep wine red made from muted terracotta (#A94F42) darkened toward a cool night charcoal (#343747), richer and redder in some places and almost charcoal in others, with slow soft swirls of pigment and a few small, soft, pale highlights of sheen scattered evenly across it. Even overall brightness, no single big reflection, no light source reflected in it. Seen straight from above, perfectly flat with no perspective, filling the whole image edge to edge, a seamless tileable texture, no edge of the puddle, no rim, no border, no floor visible, no floorboards, no rug, no splatter, no drops, no drips, no bubbles, no footprints, no handprints, no objects in it or around it, no people, no text, no frame. Square format.  Hand-painted storybook style: visible gouache and watercolour texture, uneven pigment, soft paper grain and brush marks, organic dark-brown and dusk-blue ink contours of varying thickness, natural asymmetry, like a page of a hand-painted children's picture book, not clean digital cartoon lines. Muted autumn palette.
```

**Check:** liquid touches all four edges (no puddle shape, no floor showing at the corners); no splashes, drops,
footprints, bubbles or reflected window; the red stays dark and muted (not bright blood red, not glossy plastic); no big
bright highlight (it repeats visibly when tiled). Not truly seamless is expected; Claude can make it tile
(`texture_prep.gd`).

---

## S4-08: The woman in the screen (children's bedroom, *The Ring* homage)

Homage limits (`design/anomalies.md` R10): a folklore archetype only. No name, no well, no videotape, no "seven
days", no TV or monitor, no recreated film shot. Not photoreal, not anime, no gore.

### 4. `anomaly/screen_woman.png`
- **Attach:** nothing (a family character as reference would give her a face)
- **Save as:** `art/concepts/props/anomaly/screen_woman.png`

```text
A ghostly woman from Japanese folklore (a yūrei), shown from the top of her head down to her waist only: very long, straight, wet-looking black hair falling down over her whole face and over her shoulders and chest, so that no face, no eyes and no skin of the face show at all, only a curtain of hair. She wears a plain long-sleeved gown of faded off-white, a soft pale grey-cream like old linen, with a few simple folds, and a thin dusk-blue ink contour around it. Her upper body leans a little forward toward the viewer. Both arms are stretched out to the front and slightly down and apart, one on each side, thin pale grey-white arms with long thin fingers and open hands, reaching toward the viewer; each arm is painted fully, from shoulder to fingertips, clearly separate from her body and her hair with plain white background showing between each arm and her body, the arms not crossing the body, not overlapping the hair, no strong foreshortening. Seen exactly from the front, nearly symmetrical, no perspective. A single figure, centred, cut off cleanly at the waist, on a plain pure white background, no shadow, no television, no monitor, no screen, no frame around her, no well, no water, no room, no floor, no furniture, no lamp, no other people, no blood, no text. Muted, quiet and eerie rather than gory, not photoreal, not anime, not a copy of any film character.  Hand-painted storybook style: visible gouache and watercolour texture, uneven pigment, soft paper grain and brush marks, organic dark-brown and dusk-blue ink contours of varying thickness, natural asymmetry, like a page of a hand-painted children's picture book, not clean digital cartoon lines. Muted autumn palette.
```

**Check:**
- **Face:** none visible, not an eye peeking through the hair, no mouth, no teeth.
- **Arms:** two arms, two hands, five fingers each; each arm has white background between it and the body all along
  its length (Claude cuts the arms off as separate parts; if they overlap the gown or the hair, run it again).
  Hands open, not clawed or bloody.
- **Gown:** pale grey-cream with a visible contour, **not pure white** (pure white disappears in the cut-out).
- **Homage limits:** no TV, monitor, screen glow, static, well, stone ring, water, tape; does not look like a still
  from the film; not photoreal, not anime.
- Cut at the waist (the monitor hides the rest); not a full figure crawling.

---

## Curses (inventory icon)

### 5. `icons/curse.png`
- **Attach:** nothing
- **Save as:** `art/concepts/props/icons/curse.png`

```text
A small round old wax seal with a short piece of knotted cord pressed into it: a thick, slightly uneven blob of dark grey wax with a softly melted rim, stamped in the middle with a simple swirl mark, and a short length of dark twisted cord tied in a single tight knot, its two frayed ends sticking out below the seal. One small pale ghost-cyan glint (#A8D5D9) on the top edge of the wax. A bold, simple, compact shape that reads clearly when very small, like an inventory icon. Seen exactly from the front, flat, no perspective, no tilt. Square format, the seal and cord filling most of the image. A single object, centred, on a plain pure white background, no shadow, no paper or letter under it, no envelope, no candle, no table, no other objects, no people, no letters or numbers, no text, no frame.  Hand-painted storybook style: visible gouache and watercolour texture, uneven pigment, soft paper grain and brush marks, organic dark-brown and dusk-blue ink contours of varying thickness, natural asymmetry, like a page of a hand-painted children's picture book, not clean digital cartoon lines. Muted autumn palette.
```

**Check:** one seal, one knot (not a sheet of nine, not a row of variants); no letter, envelope or candle; the wax is a
**neutral dark grey**, not red (the game tints it per curse, and a red base would fight every tint); the stamp mark is
a simple swirl, not a letter, rune, skull or real-world symbol; still readable when you shrink the image to a
thumbnail.
