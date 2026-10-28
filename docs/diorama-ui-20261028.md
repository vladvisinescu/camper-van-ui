# Approved diorama UI: offline implementation slice

Tracking: [COD-183](https://piurel.atlassian.net/browse/COD-183),
[COD-194](https://piurel.atlassian.net/browse/COD-194). Baseline `7994a82`.

## Scope and current evidence

The user approved the v12 room and v18 contained olive/green UI, said to proceed,
then assigned desktop focus to another chat and requested all useful offline
work. This pass performs no game launch, desktop control, Blender edit, shared
runtime update or Steam Deck sync. Contrast remains at the approved palette.
Native acceptance of this replacement UI is still pending. The earlier K20
native evidence belongs to the older schematic UI and must not be reused as
acceptance of this build.

This is an actual Lua implementation with production sprite composition and
existing action dispatch, rather than a screenshot placed behind dummy controls.
The T2-inspired room is a generic presentation for existing supported profiles;
no Volkswagen vehicle profile, walkable interior or new gameplay item is added.

## Structure

* `Room/Assets.lua`: dimensions and opaque bounds for six generated alpha PNGs.
* `Room/Scene.lua`: state-to-sprite selection, dashed wireframe strokes, polygons
  and one padded draw/hit transform in a 1492x1054 logical canvas.
* `Room/Panel.lua`: lazy texture loading with bounded retry, native stencil
  clipping, highlighting and safe press/release inspection.
* `UI/Inspector.lua`: presentation rows and action availability from existing
  snapshots, Actions and Service validators. It performs no installation itself.
* `UI/Theme.lua`: Camper-owned olive/green terminal styling. No ZomBoy dependency.
* `Window.lua`: persistent room, contextual inspector, equipment list, focus,
  scrolling and action dispatch. Narrow screens keep the entire inspector.

The existing NeatUI scroll view remains the content viewport. Mono UI text uses
Build 42's `UIFont.Code`; colors match the approved source palette. The frame is
procedural so it scales to compact windows without stretching a baked chassis.

## Equipment and interaction contract

| Visual / action | Owner and behavior |
| --- | --- |
| Microwave | `microwave` installation state, real native appliance/container |
| Display/keypad | `generator` installation state; idle art has no active screen glow |
| Dispenser/roof hose | `rain` collection kit; the tank remains independent |
| Mattress / sleeper | `bed`; sleeper only for actual sleep in an occupied usable bed |
| Batteries, solar, tank and all eight modules | Equipment & maintenance and contextual rows |

Missing/unconfigured art is a hollow wireframe with no captions, plus signs or
question marks. Installed equipment stays solid when off, empty or damaged;
damage gets a separate edge and state text. Requiring collector/tank/water is
not inferred from the drawing: actual Water actions retain existing validation.
The lamp is decorative illustration, not a new world light or power consumer.

Room or list selection only inspects. A missing microwave inside shows its item,
screwdriver/cargo requirements and the native outside-access rejection. Outside,
explicit Install dispatches `Actions.run`; the scene does not change optimistically.
Only a subsequent snapshot with installed equipment draws the appliance. Start,
stop and inventory then use existing controls/validators. Maintenance, refuel,
fluid actions, rain opt-in and native-bed mechanics remain available in their
proper contexts. No server/shared gameplay module was changed.

Escape/B returns to Overview before closing; explicit X close still closes.
Tab/RB cycles focus, D-pad/arrow navigation and Enter/A inspect/use, E/X opens
all equipment and LB returns to Overview. Native keyboard/controller focus is
not accepted from host doubles. Native sleep confirmation retains ownership;
cancel/wake restores the same contextual view.

## Assets and size

Six built-in imagegen outputs are copied unmodified into
`common/media/textures/CamperVanUI/Room/`. Empty alpha margins are accounted for
by draw metadata, not destructive source edits. Generated PNG pixels have real
alpha, and source metadata is checked against the files. The six PNGs total
approximately 4.6 MiB on disk; native decode/GPU/cache costs are unmeasured.
Texture packing/downsampling can follow measured native evidence. No external
runtime libraries, compiled extensions or copied ZomBoy assets are required.

The approved source image stays unchanged in the chat's mockup folder. These
are production layers derived from it; they are not guaranteed pixel-identical
cutouts. Final placement and native filtering need visual review. Exact successful
prompts/source IDs are in `diorama-asset-prompts.json`; opaque bounds/dimensions
are in `diorama-assets.json`.

## Offline validation

`./scripts/validate.sh` passes all suites, including unchanged gameplay tests.
New/updated checks cover:

* 256 loadouts: sprite ownership, missing/unconfigured/installed/damaged states,
  bed/sleep rejection and independent collector/tank behavior.
* Polygon hits, padded viewport fit, press/release cancellation, native stencil
  boundary and bounded recovery after a transient texture lookup failure.
* Microwave inspection -> blocked inside action -> outside request -> no
  optimistic install -> snapshot refresh -> solid art and operation controls.
* Every module's inside/outside action context, passive modules, native beds,
  keyboard/controller method boundaries and 1280x800 through 640x480 layouts.
* Native-confirmation cancellation and restoration of the same inspector.

`tools/room-preview/check-assets.py` uses Pillow read-only to validate dimensions,
alpha, source bounds, metadata and hashes. `tools/room-preview/render.py` executes
the production Window, Content and Room draw paths through an explicit simulated
ISUI/NeatUI/game boundary. Fonts, filtering, buttons and game state are approximate.
Nine output modes cover home, missing/outside/installed/running microwave,
equipment, empty, narrow and sleeping-art state. Each image is labelled OFFLINE.
They establish neither Kahlua behavior nor native focus, timing or persistence.

## Next native pass when desktop focus is available

### Focus-free follow-up: compact inspector navigation

The user explicitly retained the desktop-focus restriction. Read-only comparison
with the installed B42.21 `ISUIElement` / `ISPanelJoypad` and NeatUI scroll source
confirmed the methods used here. A compact 640x480 damaged-microwave case exposed
an offline navigation defect: selecting a details row taller than the viewport
aligned its footer, and the next Down press skipped its unread contents.

Oversized rows now enter at the title when navigating down, or the footer when
navigating up. Further arrow/D-pad presses read the row in at most 48-pixel steps
before selecting the next row. Mouse scrolling and the separate action dock are
unchanged. The focused regression failed before the fix and passes afterward.

`tools/room-preview/check-framework.lua /path/to/niscrollview.lua` additionally
loads the installed NeatUI implementation read-only, using a simulated ISUI
boundary. It verifies actual framework child-scroll deltas, forward/back reading
and offset preservation across the periodic row refresh. It does not validate
Java, Kahlua, actual device focus or native rendering. The normal portable suite
needs no installed Workshop framework. `compact-details` / `compact-scrolled`
offline render modes show the title and the next reading step respectively.

### Pending game checks

1. Verify current launcher/runtime ownership and the named isolated fixture;
   do not assume another chat's handoff grants exclusive desktop use.
2. Load this payload in a separate copied/owned test world, inspect all sprite
   edges, padding, font sizes and actual native clipping at 1280x800.
3. Exercise room/list selection, scroll, keyboard/controller navigation and back;
   confirm gameplay focus returns after close.
4. Install/remove a real microwave through normal outside timed actions and
   observe the wireframe/sprite transition without a fixture inventory shortcut.
5. Verify real food-inventory/heating controls and blocked reasons. Recheck sleep
   confirmation, cancellation and wake with the layered bed art.
6. Review contrast in context. Keep Deck/multiplayer/profile acceptance separate;
   do not mark native checks passed from these offline outputs.

## Subsequent native checkpoint

See [native acceptance and microwave alignment](diorama-native-20261028.md) for
the isolated K20 game results, corrections, cleanup and remaining acceptance gates.
