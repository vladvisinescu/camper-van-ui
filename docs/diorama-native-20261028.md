# Diorama native acceptance — 2026-10-28

Tracking: COD-194 / COD-183. Source baseline `ee71a01`; native correction
replaces `Room/Panel.lua` line drawing with `drawLine(nil, ..., 1, ...)`.

The user explicitly returned desktop focus after the offline navigation pass.
Testing uses the existing private `PZ Camper Room.app`, Build 42.21.0,
1280x800 logical resolution, with copied disposable world
`CVUIDiorama_20261028_Run2`. The private payload/settings were backed up before
copying the 45 production files. No normal game, shared test runtime or Steam
Deck payload is changed.

## Findings and corrections

The initial native window rendered the layered shell/bed and contextual inspector.
However, `ISUIElement:drawLine2` uses the Java quad-texture overload: the observed
wireframe coordinates omitted the parent panel origin, floating above the room.
The corrected renderer uses `ISUIElement:drawLine` with a nil texture and one-pixel
thickness. A subsequent native run shows placeholders and selection outlines
aligned with their drawn installation slots. The offline draw boundary now uses
this method and checks its signature. Native mouse selection of the microwave
opens its requirements, with inside installation visibly disabled. The E shortcut
reaches Equipment & maintenance when the key is held long enough for the 30 FPS
game to sample it (150 ms in the automation).

The test-only fixture initially read index zero of an empty Java list; this was
corrected and its failed-run log preserved. The outside fixture also needed
fractional coordinates after `teleportTo`, which floors x/y in B42, and a corrected
loaded-vehicle scan when reopening outside. Read-only class-file inspection found
`IsoCell.getVehicles()Ljava/util/Set;` in the installed game archive, whereas the
installed `ISVehicleBloodUI.lua` example calls indexed `get`. The helper therefore
uses `iterator` / `hasNext` / `next`, with startup and missing-script guards.
These helper fixes are not shipped with
the gameplay mod. Assertions/errors in the fixture do not count as product
acceptance. The fixed-command helper provides setup/diagnostics without arbitrary
evaluation; install/remove must still execute through the normal mod UI.

## Microwave placement correction

The user identified a perspective mismatch and overlap with the shelf above.
The microwave now occupies `{356,465,200,160}` in scene coordinates, with a
vertical affine shear of `-.10`. This shifts the image edge slope while keeping
vertical edges upright. It uses the original PNG through a native textured quad;
no source pixels were repainted. The installation wireframe, selection polygon
and hit target were fitted to the same placement. The quad API takes absolute
screen coordinates, unlike the panel-local line API; a regression checks that
the panel origin is applied exactly once.

A fresh native reload verified the corrected fit and clickable selection outline.
The same installed item ID `913917693` and cargo capacity `80` survived the reload.
`microwave-aligned-native.png` is the final actual-game screenshot; earlier
installation/heating/sleep images precede this placement correction.

## Native results

Tests used the K20 single-player fixture and normal UI actions after test-only
position/inventory setup. Direct fixture placement is not normal entry acceptance.

| Check | Observed result |
| --- | --- |
| Inside installation | Disabled with get-out/work-beside-camper reason |
| Full cargo | Installation disabled with clear-space reason |
| Normal timed install | Capacity 95 to 80; reserved space 35 to 50; installed sprite |
| Food inventory | Opens native five-unit container |
| Empty start | Disabled until food is present |
| Start with apple | Timed action completes; active true; native heat about 1.6 |
| Stop | Active false; heat returns to 1 |
| Removal while occupied/running | Readable blocking reasons |
| Empty timed removal | Capacity 80 to 95; reserved 50 to 35; wireframe returns |
| Reinstallation and reload | Capacity 80; item ID 913917693 preserved |
| Sleep cancel | Vanilla confirmation cancels back to the same bed inspector |
| Sleep confirm | Native sleep starts; sleeping character art appears only while asleep |
| Natural wake | Same bed inspector restored after roughly twelve game hours |
| Keyboard/mouse | E reaches equipment; bed/microwave polygons select their inspectors |

The helper supplies items for reproducibility. Its carried-item boolean does not
establish inventory identity/count preservation; no native no-duplication claim
is made from that field. Host tests cover the item-preservation contracts.

## Follow-up resolution

The countdown and raw inventory-key findings below were subsequently fixed and
verified in the native game. See [microwave countdown and inventory label](microwave-countdown-20261028.md)
for the root cause, two complete cycles, cold restart and persistence evidence.
The findings below preserve the initial checkpoint's evidence limits.

## Open findings and acceptance limits

- In the battery-only fixture, heating and start/stop worked but the ten-minute
  display stayed at 10.0 while game time advanced. Countdown, automatic cutoff
  and energy accounting are not accepted; the root cause remains unverified.
- Native inventory shows raw `IGUI_VehiclePartmicrowave`. A translation attempt
  did not resolve it and was removed rather than reported as fixed.
- Physical controller, other vehicle profiles, normal entry, multiplayer and
  Steam Deck remain separate acceptance gates. No Deck deployment was performed.

## Evidence and cleanup

Local evidence is under the originating chat workspace's
`camper-diorama-native-evidence/`: final alignment screenshot, inventory-label
screenshot, installation/removal/heating/sleep screenshots, preserved failed
fixture logs, successful runtime logs and the native state journal. They were
not uploaded to Jira during this pass.

The private game saved and exited normally (`GameThread exited.`); its JVM was
absent afterward. The temporary native helper was moved into the private backup,
and the previous latest-save selection was restored. The new Run2 save remains
available. Final checks found **947 shared source/settings files unchanged** and
**45 production files identical** between the repository and private payload.
`final-isolation-and-payload.json` records hashes and cleanup results.

## Dependency assessment

Only `Content.lua` still imports NeatUI's scroll view and scrollbar; `42/mod.info`
declares its dependency. The diorama, chassis, inspector, buttons and navigation
otherwise use Camper-owned code on vanilla ISUI. Replacing that small scroll layer
with vanilla ISUI is recommended for a subsequent focused change. No dependency
removal is included in this native correction.
