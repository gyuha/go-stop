# Native card skin QA

Executed on the user's Mac in native Godot 4.7.2, OpenGL Compatibility (Metal / Apple M5). No browser used. Test saves are isolated under `/tmp/matgo-skin-qa-four/`.

`tools/qa/card_skin_visual_qa.gd` passed 388 assertions, no failures, all four decks available. It exercises real App title options and in-match menu selection, repeats every selection, verifies expected textures by card ID across hands/floor/captured cards, all stock deck layers, and popup card previews. It checks screen navigation, fresh App settings load, preservation of sound settings, invalid saved theme recovery, and 360×640 viewport layout. A null cached texture simulates one card load failure and verifies whole-deck original fallback plus recovery after restoring that cache entry; files are never renamed or changed.

`tools/qa/card_skin_restart_qa.gd` was run in two separate Godot processes (`-- --write`, then without arguments); character skin and sfx 0.45 survived the actual process restart. See restart logs.

Screenshots are real rendered native viewports of actual App/MatchScreen controls. The game board is a deterministic test fixture chosen to show representative hands, floor cards, captured piles and backs together; it is not a record of a played match. Options and all three new skin game captures were visually inspected, along with narrow options/game renders. Selection labels, previews, primary motifs, ribbons and bright-card markers remained visible; small dark decorative detail is naturally less distinct.

Known framework issue: MockAdService shutdown reports 5 ObjectDB instances / 2 resources still in use, also reproduced by the separate restart processes. Assertions and process exit succeeded. This does not establish Android/device performance or manual gameplay interactions. Synthetic Button.pressed events drive selection, rather than pointer clicks.

Run native visual capture:

```sh
godot --path /Users/gyuha/workspace/matgo --script res://tools/qa/card_skin_visual_qa.gd
```

Run isolated real process restart check:

```sh
godot --headless --path /Users/gyuha/workspace/matgo --script res://tools/qa/card_skin_restart_qa.gd -- --write
godot --headless --path /Users/gyuha/workspace/matgo --script res://tools/qa/card_skin_restart_qa.gd
```

Removed-theme recovery additionally verifies saved night becomes original while retaining sound preferences. The removed resources and 37 shared-file backups are recoverable in the Mac Trash; see docs/design/removals manifest.

Removed-theme recovery additionally verifies saved night becomes original while retaining sound preferences. The removed resources and 37 shared-file backups are recoverable in the Mac Trash; see docs/design/removals manifest.

Preview input QA sends actual mouse and screen-touch events through the Godot viewport (not direct pressed emissions), hits picture children and surrounding whitespace, repeats selected themes, checks all four themes on desktop and 360×640, and confirms synchronized label/preview selection, active game textures, and reloaded Wallet persistence.
