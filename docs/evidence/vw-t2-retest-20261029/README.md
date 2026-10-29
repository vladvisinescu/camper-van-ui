# T2 Mac retest — 2026-10-29

All PNGs are unedited CUA screenshots of the isolated PZ Build 42.21.0 game.

- `01-fresh-spawn.png`: reproduced stale atlas defect on a new native spawn.
- `09-floor-blackout-final-game.png`: final atlas, inset floor/shell, cold-loaded with no test helper; clean visible roof edge and black window void.
- `10-door-open-floor-game.png`: same final payload, sliding door opened through the private debug console; solid black cabin instead of visible terrain. This is visual evidence, not normal door-interaction acceptance. Fence/character partly obscure the threshold.
- `native-validation.json`: file-only actual bundled importer/vehicle-loader checks, including seven corruption controls; distinct from running-game evidence.
- `host-final.log`: 20 host Lua specs and project validation.
- `cleanup.json`: restored private settings and main payload; corrected opt-in T2 preview retained, helper absent. Disposable world retained. Deck unavailable; no Deck changes.

Runtime world: `CVUIT2_20261029_Run2`. Normal Mac game and gameplay saves were not used.
