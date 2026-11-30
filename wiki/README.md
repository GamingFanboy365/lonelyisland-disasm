# MediaWiki articles

Articles about Lonely Island and the VT03 in MediaWiki markup, based on the documentation
in `docs/` (which remains the authoritative, more detailed source). They use only plain
wikitext — tables, images, categories — so they work on any MediaWiki. The one exception
is a small navigation box at the bottom of the subject pages, supplied here as a template
(itself plain wikitext); without it the pages still work, with a red template link.

The game has no text and names nothing, so the subject pages use descriptive names
("pink companion", "bell shell game"); each page says so at the top.

| File | Page title |
|---|---|
| `Lonely_Island.mediawiki` | Lonely Island |
| `Lonely_Island-Technical_information.mediawiki` | Lonely Island/Technical information |
| `Lonely_Island-Unused_content.mediawiki` | Lonely Island/Unused content |
| `Lonely_Island-NES_conversion.mediawiki` | Lonely Island/NES conversion |
| `VT03.mediawiki` | VT03 |
| `Lonely_Island-Shape_house.mediawiki` | Lonely Island/Shape house |
| `Lonely_Island-Runner.mediawiki` | Lonely Island/Runner |
| `Lonely_Island-Janken.mediawiki` | Lonely Island/Janken |
| `Lonely_Island-Strawberry_maze.mediawiki` | Lonely Island/Strawberry maze |
| `Lonely_Island-Bell_shell_game.mediawiki` | Lonely Island/Bell shell game |
| `Lonely_Island-Penguin.mediawiki` | Lonely Island/Penguin |
| `Lonely_Island-Pink_companion.mediawiki` | Lonely Island/Pink companion |
| `Lonely_Island-Monkeys.mediawiki` | Lonely Island/Monkeys |
| `Lonely_Island-The_island.mediawiki` | Lonely Island/The island |
| `Lonely_Island-Volcano.mediawiki` | Lonely Island/Volcano |
| `Lonely_Island-Strawberries.mediawiki` | Lonely Island/Strawberries |
| `Lonely_Island-Bananas.mediawiki` | Lonely Island/Bananas |
| `Template-Lonely_Island_navigation.mediawiki` | Template:Lonely Island navigation |

A `-` in a file name stands for `/` in the page title (subpages), except in
`Template-…`, where it stands for the `Template:` namespace.

## Images to upload

| Upload as | From |
|---|---|
| `File:Lonely Island - island map.png` | `docs/images/map.png` |
| `File:Lonely Island - ending.png` | `docs/images/ending.png` |
| `File:Lonely Island - unused leftover tiles.png` | `docs/images/unused_bg_leftover_tiles.png` |
| `File:Lonely Island - unused palettes.png` | `docs/images/unused_palettes.png` |
| `File:Lonely Island - NES conversion of the map.png` | `docs/images/convert_map_auto.png` |
| `File:Lonely Island - NES port stage 2.png` | `docs/images/nes_port_stage2.png` |
| `File:Lonely Island - shape house.png` | `docs/images/shapes.png` |
| `File:Lonely Island - runner.png` | `docs/images/runner.png` |
| `File:Lonely Island - runner level.png` | `docs/images/scroll_level.png` |
| `File:Lonely Island - janken.png` | `docs/images/janken.png` |
| `File:Lonely Island - maze.png` | `docs/images/maze.png` |
| `File:Lonely Island - bells.png` | `docs/images/bells.png` |
| `File:Lonely Island - bells choosing.png` | `docs/images/bells_select.png` |
| `File:Lonely Island - all cleared.png` | `docs/images/map_all_cleared.png` |
| `File:Lonely Island - penguin.png` | `build/assets/metasprites/metasprite_03.png` ¹ |
| `File:Lonely Island - pink companion.png` | `build/assets/metasprites/metasprite_2B.png` ¹ |
| `File:Lonely Island - monkey.png` | `build/assets/metasprites/metasprite_37.png` ¹ |
| `File:Lonely Island - banana.png` | `build/assets/metasprites/metasprite_47.png` ¹ |

¹ Not in the repository: run `python3 tools/dump_assets.py --rom <your ROM>` first (add
`--scale 3` for enlarged copies under `build/assets/x3/`). The sprites are drawn on the
magenta transparent colour; make it transparent before uploading.

Screenshots of the game are the game's copyrighted imagery; upload them under the
wiki's fair-use or screenshot policy. The article text itself is CC0, like the rest of
this repository.

Categories used: `VT03 games`, `Famiclone games`, `Minigame collections`, `Lonely Island`,
`Lonely Island minigames`, `Lonely Island characters`, `Lonely Island locations`,
`Lonely Island items`, `Navigation templates`, `Unused content`, `Fan translations and ports`,
`Famiclone hardware` — rename them to fit
the target wiki.
