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
* Existing Sleep closes the panel before the vanilla sleep confirmation. The
  state-bound pose is ready in the renderer, but ordinary sleep-view visibility
  and timing are not yet integrated or natively accepted. Preserve native sleep
  eligibility/confirmation while designing that next slice.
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

No game was launched, no live save or mod list changed, and no Mac/Deck payload
was deployed for this first visual-review slice. Host doubles cannot establish
Kahlua, native focus/rendering, multiplayer or Steam Deck acceptance.

## Next review and native checks

Review the overall floorplan/art style, module positions and occupant treatment.
Then validate the full panel at 1280×800 in the isolated Mac game: NeatUI scroll
clipping, mouse/joypad focus and back, installing/removing while the view is
open, state refresh, outside installation controls and native bed ownership.
Design the sleep presentation's visibility/confirmation lifecycle before
claiming the user can watch a sleeping character during ordinary play. Keep the
public API lower priority than these checks and retain Deck disablement.
