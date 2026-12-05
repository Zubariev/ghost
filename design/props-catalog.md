# Props catalogue — filling every room

**Status: PROPOSED by the team, scope accepted by the user 2026-12-05** (brainstorm: three art directors,
narrative director, level designer; each judged the room screenshots in
`production/qa/evidence/sprint-003-props-v2/` against `assets/data/house/furniture.json` and the room docs in
`docs/art/environments/`). Nothing here is built yet. Every placement is a proposal; each piece gets its own
furniture entry and must stay off walking footprints, doorways and the zones below.

## User decisions (2026-12-05)
- **Document all of it first**, then write image prompts that each paint **8–10 props on one sheet** (a grid of
  single objects on white), cut into separate sprites — fewer generations, one consistent style per sheet.
- **1990s family items are in** (CRT TV, cordless phone, cassette player, posters, colour photos, fridge): the
  modern family set against the ghost's c.1900 house.
- **The hall tricycle is always parked** by the coat stand (the daughter rides it 14:00–17:00; the tricycle
  anomaly rolls it to the stairs).
- **Story props are decor only for now** (no inspection or lore log). The dead girl's name and the hour the clock
  stopped stay **undecided** (OPEN): those props are painted without a legible name or a readable hour.
- States (★) are **later**: a ★ prop is painted in its normal state now; its second state needs a design decision.

## Keys
- Size: **S** small tabletop · **M** medium floor · **L** large floor · **W** wall-hung · **C** ceiling (no place
  for ceiling pieces in the room view yet — OPEN, decide before painting them).
- Role: decor unless marked **story** (old family c.1901 / modern family), **hide** (new hiding spot), **block**
  (sight blocker), **search** (search spot for loot), **anchor** (anomaly object). ★ = candidate for a later state.

## Never place props in
- Doorways (the door cell + 0.6 m inward + 0.125 m clearance).
- Stair footprints and paths: hall stairs (u ≈ 0.14–0.35, v < 0.2) and its path points; the foot of the hall
  stairs (the tricycle and girl anomalies resolve there); the upper-corridor stairwell (u 0.168–0.518,
  v 0.02–0.38) and its approach (u 0.12, v 0.40); the basement stairs (u 0.5, v 0.09).
- The attic spider's descent column and trade reach (u ≈ 0.75–1.0, v 0–0.35).
- Family walking routes and seats: the hall runner, the dining chairs' ring (check against the walk grid,
  `cell_m` 0.125). Props stay near walls.
- The parents' bedroom centre floor (the puddle spreads there).

## Balance rules (level designer)
- At most **one new hide spot per room**, and only in the kitchen (pantry cupboard, if the table hide is weak) and
  the parents' bedroom (folding screen). Others stay at 2–3 hides.
- About **two sight blockers** in the whole house (library bookshelf, basement rack; the attic dummy optional),
  each cutting one sightline only.
- Search spots go where the family sits or walks, so looting costs exposure.

## Rooms

### Hall (emptiest ground-floor room: bare side walls, open stone floor)
| Prop | Where | Size | Role |
|---|---|---|---|
| Hall mirror with hat shelf | back wall, right of the door | W | ★ wrong reflection |
| Barometer | back wall, left of the door | W | ★ needle to "Stormy" |
| Longcase clock | right wall, near the back | L | ★ stops |
| Console table + 1990s cordless phone and answering machine | left wall, mid-depth | M + S | 1990s; ★ rings/blinks |
| Umbrella stand with a child's umbrella | beside the coat stand | M | search |
| Shoe rack with sneakers and galoshes | front-left near the door | M | modern family |
| Framed silhouettes | left wall | W | |
| **Tricycle** (always parked) | by the coat stand, right wall | M | anchor (tricycle anomaly) |
| Mourning portrait: gentleman, wife and a girl posed oddly still | back/left wall | W | story (old) |

### Living room (fullest room; blank side walls, bare front corners)
| Prop | Where | Size | Role |
|---|---|---|---|
| 1990s CRT TV on a stand | left wall, front | M | 1990s; ★ static / switches on |
| Wall sconces | both sides of the fireplace | W | |
| Candelabra | on the mantel | S | ★ candles light themselves |
| Photo frames and a vase | side table | S | ★ vase falls |
| Magazine rack | right wall | M | |
| Sewing/knitting basket | by grandma's armchair | S | search |
| Mantel clock stopped, pendulum tied with black ribbon | mantel | S | story (old); hour OPEN |

### Dining room (bare walls, empty front-left floor)
| Prop | Where | Size | Role |
|---|---|---|---|
| Plate rail with blue-and-white plates | back wall, full width | W | ★ a plate falls |
| Still-life painting | left wall | W | |
| Wall clock | back wall left of the window | W | ★ |
| Two brass candlesticks | on the sideboard | S | ★ |
| Chandelier | over the table | C | ★ sways (ceiling OPEN) |
| Tea trolley with a thermos | front-left corner | M | |
| Fruit bowl | sideboard or table | S | |
| Daughter's paint set + jam-jar of brush water | corner | S | story (modern) |
| Child-size place setting at the table end | table end | S | anchor (the wake / heads turn) |
| Sideboard drawer | existing sideboard | — | search |

### Kitchen (bare yellow upper wall and left wall)
| Prop | Where | Size | Role |
|---|---|---|---|
| Copper-pan shelf | back wall above the counter | W | |
| Onion and garlic strings, dried herbs | back-left corner | W | |
| Wall clock and calendar | upper back wall | W | ★ pages flip |
| Utensil rack (spoons, ladles) | above the stove | W | ★ rattles |
| Late-1980s refrigerator with a chore chart | left wall, back | L | 1990s; ★ door swings |
| Dresser with crockery | left wall, mid-depth | L | |
| Radio-cassette player | on the counter | S | 1990s; ★ plays itself |
| Grandma's dented recipe tin | shelf | S | story (modern); search |
| Mother's cleaning caddy | under the sink | S | story (modern) |
| Pantry cupboard | back wall corner | L | hide (only if the table hide is weak) |

### Library (bare side walls, empty front-right)
| Prop | Where | Size | Role |
|---|---|---|---|
| Library ladder | leaning on the centre shelf | M | |
| Marble bust on a pedestal | front-right corner | M | ★ head turns |
| Rolled maps in a stand | right wall by the desk | M | search |
| Portrait of the gentleman ghost | left wall | W | story (old); ★ eyes follow |
| Green-shaded desk lamp + magnifying glass | desk | S | |
| Pile of books | floor by the reading chair | S | |
| Hourglass or small clock | a shelf | S | |
| Black-bordered household ledger, entries stop in 1901 | desk | S | story (old) |
| Tall bookshelf | between the door and the reading chair | L | block (one sightline) |

### Workshop (nearly full; blank left wall)
| Prop | Where | Size | Role |
|---|---|---|---|
| 1990s hardware-store calendar | left wall | W | 1990s |
| Bicycle | right wall, front | L | modern family |
| Paint tins and a jar of brushes | on the crate | S | |
| Clamps on a rail | back wall right of the window | W | |
| Toolbox | under the workbench | S | |
| Dust sheet over a broken chair | back-left corner | M | ★ sheet slips |
| Father's dog-eared tool catalogue | on the bench | S | story (modern) |
| Tool drawer cabinet | under the tool rack | M | search |
| Wood shavings, oil stain | painted into the floor | — | floor art |

### Upper corridor (bare walls; left half and stairwell area empty)
| Prop | Where | Size | Role |
|---|---|---|---|
| Grandfather clock | back wall, left of the back door | L | ★ stops/chimes |
| Half-moon console + vase of dried flowers | right wall, front | M | ★ vase tips |
| 2–3 small framed prints | left of the back door | W | |
| Brass sconce (unlit) | between doors | W | |
| Newel-post lamp | left end of the rail | S | |
| 1990s colour family snapshots | back wall, right | W | 1990s |
| Covered mirror (a sheet never taken down) | a wall | W | story (old) |
| Linen cupboard | right end | L | search |

### Parents' bedroom (right half bare, walls hold only the window)
| Prop | Where | Size | Role |
|---|---|---|---|
| Wedding photograph | back wall above the bed | W | modern family |
| Second nightstand | right of the bed | M | |
| Alarm clock and a book | nightstand | S | ★ rings |
| Vanity with mirror and stool | right wall, back | M | ★ face in the mirror |
| Armchair with a laid-out shirt | front-right corner | M | |
| Cedar chest | left wall | M | |
| Hat box | on the wardrobe | S | |
| Locket with a lock of fair hair (in a drawer) | dresser/nightstand | S | story (old) |
| Folding screen | corner away from the bed | L | hide |

### Grandparents' bedroom (balanced; empty walls, open front-right)
| Prop | Where | Size | Role |
|---|---|---|---|
| Lace-trimmed keepsake shelf | back wall right of the window | W | |
| Oval old portraits | above the dresser | W | |
| Music box | on the dresser (clear of the monocle spot) | S | ★ plays itself |
| Mantel clock | the shelf | S | ★ hands spin |
| Washstand with jug and basin | right wall | M | |
| Walking stick | leaning by the bed | S | |
| Sewing basket / sewing table | by the rocking chair / window wall | S/M | search |
| Crucifix or sampler | above the bed | W | |
| Grandpa's newspapers, pipe stand, reading glasses | by the armchair | S | story (modern) |

### Children's bedroom (too tidy; bare left wall and front-left)
| Prop | Where | Size | Role |
|---|---|---|---|
| Bookshelf of picture books | left wall, back | M | |
| Pinned drawings + height chart (one drawing: "the man in the attic") | back wall | W | story (modern) |
| Hanging model plane | ceiling above the desk | C | ★ sways (ceiling OPEN) |
| Doll's house | front-left corner | M | the daughter's |
| Toys on the floor (blocks, cassette player) | near the walls | S | ★ player starts |
| Posters (dinosaur, a band) and a shoebox of game cartridges | above/by the son's bed | W/S | 1990s |
| Night-light or globe | desk | S | |
| Faded sampler with an alphabet and a child's name and age | above the bed | W | story (old); name OPEN |
| Doll in a too-old lace bonnet | with the daughter's things | S | story (both eras) |
| Doll shelf | back wall | M | search |

### Upper bathroom (bare left wall; no towels or clutter)
| Prop | Where | Size | Role |
|---|---|---|---|
| Towel rail with towels | left wall | W | |
| Medicine cabinet | beside the sink mirror | W | ★ door swings |
| Shelf: toothbrush glass, soap dish, rubber duck | above the sink | S | ★ duck turns |
| Toilet with a high pull-chain cistern | back-left corner | M | |
| Stool with folded pyjamas | by the tub | S | |
| Bath toys | on the tub rim | S | |
| Laundry hamper | near the sink | M | search |
| The sink mirror fogs with a fingered message | existing mirror | — | ★ later |

### Basement (only stairs, 2 barrels and a crate; bare stone, ~80% empty floor)
| Prop | Where | Size | Role |
|---|---|---|---|
| Shelving of preserve jars | back wall left of the stairs (u 0.2) | L | ★ jars rattle; search |
| Coal furnace/boiler with a chute | back-right corner (u 0.82, v 0.05) | XL | ★ red glow, banging |
| Coal bin with a shovel | beside the furnace | M | |
| Pipes along the ceiling line | back and right walls | W | ★ knocking |
| Wine rack | left wall (u 0.03, v 0.5) | L | |
| Wringer mangle with a zinc washtub | left side (u 0.2, v 0.7) | M | |
| Workbench with hanging tools | right wall (u 0.97, v 0.55) | L | |
| Burlap sacks of potatoes and flour | beside the crate | M | |
| Lantern on a hook | post under the stairs | S | |
| Root bins (apples, turnips) | u 0.4, v 0.25 | M | |
| Cobweb clusters | corners | decal | |
| Shape under a sheet | u 0.55, v 0.75 | M | ★ moves |
| Brown medicine bottles ("fever powders"), some unopened | shelf by the stairs | S | story (old) |
| Moving boxes: «XMAS», «GRANDPA'S BOOKS», «DON'T OPEN, MUM» | open floor | M | story (modern) |
| Tall rack | mid-room, offset from the stairs | L | block |

### Attic (wardrobe, chests, birdcages, rocking horse, round window exist; middle and front empty)
Keep u 0.75–1.0 / v 0–0.35 clear (the spider).
| Prop | Where | Size | Role |
|---|---|---|---|
| Dress-maker's dummy | left side (u 0.3, v 0.55) | M | ★ turns; block (optional) |
| Rocking chair under a sheet | u 0.45, v 0.4 | M | ★ rocks |
| Stack of framed portraits | leaning on the left slope | M | ★ eyes follow |
| Broken cheval mirror | right of the wardrobe | L | ★ reflection |
| Gramophone with a horn | on a stand (u 0.4, v 0.8) | M | ★ plays itself |
| Hat boxes | on the wardrobe or stacked | S | |
| Porcelain doll in a pram (its own design, not the living doll) | u 0.55, v 0.75 | M | |
| Tin soldiers and a spinning top | spilled from the open box | S | |
| Rolled rugs and a folded screen | right slope (u 0.96, v 0.5) | L | |
| Treadle sewing machine | u 0.2, v 0.9 | M | |
| Old cradle | u 0.85, v 0.6 (below the spider zone) | M | |
| Open steamer trunk with tied letters | u 0.6, v 0.3 | M | search |
| Tiny buttoned boots, one unlaced | beside the rocking horse | S | story (old) |
| Christening gown in black-edged tissue | in the front-right chest | S | story (old) |
| Doll's tea set, three cups, one small | on the draped table | S | story (old) |

### Front yard (front half of the cobbles empty; no gate)
| Prop | Where | Size | Role |
|---|---|---|---|
| Wrought-iron gate | in the front fence | XL | |
| Gas street lamp | front-left | L | ★ flickers |
| Stone urn planters | gate pillars / steps | M | |
| Gargoyle or crow on a fence post | fence | S | ★ head turns |
| Wheelbarrow with a rake, leaf piles | open cobbles | M | |
| Mailbox | by the path, not on it | M | search |
| Hitching post or carriage stone | front | S | |

### Back yard (lower half bare dirt, empty right fence)
| Prop | Where | Size | Role |
|---|---|---|---|
| Hand water pump with a trough | u 0.55, v 0.5 | M | |
| Chicken coop | right fence (u 0.95, v 0.4) | L | |
| Old well with a cover | u 0.15, v 0.85 | M | ★ (never a long-haired figure: the Ring nod exists) |
| Scarecrow at the vegetable bed | u 0.88, v 0.5 | L | ★ moves |
| Chopping block with an axe | beside the woodpile | S | |
| Tin washtub on a bench under the clothesline | u 0.5, v 0.15 | M | |
| Rusted iron hoop (1900) beside the tricycle decor | by the shed | S | story (both eras) |
| Wheelbarrow | near the shed | M | search |

## Open
- Ceiling pieces (chandelier, model plane): the room view has no ceiling layer yet.
- The dead girl's name (sampler) and the clock's hour (stopped clock): undecided; painted unreadable for now.
- Each ★ state, each new hide/search/block role: design sign-off before building.
- Large wall-standing pieces (fridge, dresser, TV, longcase clock, console table, bicycle) need footprint checks.

## Next
Image prompts as **sheets of 8–10 props** per prompt (a grid of single objects on white, one style block), grouped by
room or by material so a sheet stays consistent; cut with the existing tools (`tools/sprite_cutout.gd`,
`tools/art/props.py`), then placed as decor entries.
