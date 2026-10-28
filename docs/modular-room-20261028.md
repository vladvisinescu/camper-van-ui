# Modular camper room prototype — 28 October 2026

Tracking: [COD-183](https://piurel.atlassian.net/browse/COD-183), first implementation
[COD-192](https://piurel.atlassian.net/browse/COD-192).

## Source and authorization

Baseline: `0baec4c474e97df453422ca9c792eb81909bbd13`, clean main. The user asked
the Cortado session to notify **Camper Van UI — Modular visual camper room** to
start its prepared task when that work finished. The handoff was verified from
the human message in thread `01a17a49-4541-7410-810f-d8b1807f39cc`.

This resumes the visual room workstream. COD-41/46/47 and unrelated compatibility
work remain parked. Blender and the user's retained gallery are untouched.

## Architecture

The scene uses a **draw list**: plain rectangle/color commands generated once
per existing one-second panel refresh, then rendered by ordinary ISPanel drawing
calls. It has no native vehicle handle, gameplay commands, external assets or
server code. `Layouts` provides slot coordinates in a 640×440 logical canvas;
`Modules` draws each appliance in local 0–1 coordinates; `Character` adds the
bed-relative figure. The same transform drives **hit testing**, which maps a
mouse position to a selected object. A mirrored data layout demonstrates reuse.

The wide window grows to at most 1000×700 so the room remains beside the original
scrollable controls. Below 850 pixels of panel width it preserves the existing
full-width facility view. Room selection only changes sections and focus;
existing timed actions/server checks remain responsible for actual use.

Installation truth comes from the existing snapshot. A missing or unconfigured
appliance becomes a dashed empty slot. Damaged equipment gets a distinct edge.
Only asleep players actually occupying a usable camper bed get the schematic
sleeping figure. Front-seat sleep and sleeping outside the vehicle do not.
Native Campers! beds are checked against the occupied bed part.

## Deliberate prototype limits

* This is a concept floorplan, not an exact scan of every supported camper.
* All eight existing equipment types have selection targets. No new fridge
  item, vehicle part, recipe, cooling simulation or inventory was added.
* A fridge is drawn only in an explicitly labelled offline design fixture.
* The figure has schematic clothes, with no native 3D avatar/rendering promise.
* Sleep closes the controls before vanilla confirmation. `SleepView` observes
  the native modal and actual asleep state, displays the room beside the native
  clock, then restores controls on cancel/wake. It neither replaces callbacks
  nor acquires input focus. Its native acceptance is limited to the K20 fixture
  described below; other profiles, controller and multiplayer remain pending.
* No public scene API was introduced. The internal definition boundary can be
  evaluated before committing to third-party version/lifecycle contracts.

## Validation

`./scripts/validate.sh` passes the existing suites plus:

* `room_scene_spec.lua`: installed/absent/unconfigured/damaged art, missing/broken
  bed occupant rejection, layout reuse, drawing bounds and scaled mouse mapping;
  drag-out and outside-release cancellation; equipment removed during a click
  still causes inspection only.
* `room_occupant_spec.lua`: actual sleep, inside/rear-seat identity, usable bed
  and exact native-bed occupancy.
* `window_spec.lua`: wide room/details composition, keyboard/controller room
  inspection without installation/use, existing control dispatch, narrow view,
  tab/back lifecycle and action-dock containment.

Five offline previews execute the actual `Room/Panel:prerender` path through a
logging draw boundary, then rasterize its commands with Pillow. The surrounding
explanation is a presentation sheet, not a reconstruction of the entire game
window; fonts use the host system. Modes: installed, sleeping, empty, reversed,
fridge-study. These are **offline rendered UI previews, not game screenshots**.

The first visual-review slice launched no game and deployed no payload. The
following continuation adds separately observed native evidence. Host doubles
cannot establish Kahlua, native focus/rendering, multiplayer or Deck acceptance.

## Next review and native checks

Review the overall floorplan/art style, module positions and occupant treatment.
Continue native checks for scroll clipping, keyboard/joypad focus and back,
outside installation controls, other equipment and Campers! bed ownership.
Keep the public API lower priority than these checks and retain Deck disablement.

## Native continuation — COD-193

The user requested continuation with “ok go on with mod”. A private copied
Build 42.21.0 app, UserData and disposable world `CVUIRoom_20261028_Run1` were
prepared under `PZ Testing/Sessions/CamperVanUIRoom_20261028`. The helper in
`tests/native/room_runtime.lua` is copied only into that private runtime; it is
not part of the deployable payload. It uses fixed commands, never eval.

Observed at 1280×800 (Retina screenshots are 2560×1656 including the titlebar):

* Full room and NeatUI details/action dock rendered; mouse bed selection opened
  the existing Sleep section without starting sleep.
* Cancelling the native confirmation restored camper controls.
* Accepting native confirmation produced actual sleep, a bed-relative occupant
  and visible native sleep clock. After waking, the Sleep tab returned and
  vanilla's “Can't get back to sleep” restriction remained effective.
* Removing the bed and microwave through the fixture refreshed their graphics
  to empty slots while the window stayed open. This is presentation refresh
  evidence, not acceptance of normal outside timed-action installation/removal.
* Thin native rectangles originally lost subpixel strokes. The panel now keeps
  a minimum one-pixel stroke; dashed slot boundaries were visibly retained.

The helper directly places the player in the rear seat and mounts native items;
ordinary entry, inventory/cargo transactions and all other profiles are outside
this check. The fixture's initial God mode cleared fatigue, and its initial
response writer returned nil; both helper defects were corrected before the
successful sleep run. The copied old world emits existing missing clothing,
asset and map warnings. No room/sleep-view Lua exception appeared in the final
run. Keyboard navigation was inconclusive with the debug console focused;
controller, narrow native windows, split-screen, multiplayer and Deck are not
claimed as passed.

`room_sleep_view_spec.lua` checks confirmation/cancel/wake, read-only sampling,
old-world/player rejection, death, wrong bed and independent player instances.
Snapshots are sampled once per second; native sleep controls retain ownership.
No textures, libraries or new persistent/network data were added.

The isolated app was quit normally (`GameThread exited`); all 947 source save
and settings files in the preparation hash manifest remained unchanged. The
private helper was removed after the test. Blender, shared Tour, normal game
and Deck were untouched. Native screenshots are retained in this chat's local
`camper-native-evidence/` directory. Upload to COD-193 awaits explicit approval
after automatic approval review rejected the upload. The first pass's offline
sheets remain separately labelled on COD-192.
