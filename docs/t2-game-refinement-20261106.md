# Approved original-body refinement — game conversion, 6 November 2026

The user approved the final window-frame/vent review and authorized the game
version. The source is the approved original-model refinement, not the retired
scratch reconstruction. The source and the user's live Blender session are
preserved; conversion uses separate background Blender copies.

## Appearance and ownership

- The original curved painted surfaces are the actual body, with 3 mm inward
  thickness. The old hovering plating and its duplicate painted surfaces are
  removed. The native conversion keeps that shell rather than adding the old
  18 mm duplicate inner-door skins.
- Lighter faded petrol, the ivory window band and beige roof are retained.
  Edge oxide uses actual metric body-edge distance and is baked afresh.
- Surface-seated fasteners retain their approved geometry. Their door, slider
  and hatch ownership is assigned explicitly so heads and washers follow the
  corresponding body surfaces.
- The original heavy rounded front/rear guards remain. The eight outer window
  frames retain the approved thicker geometry; the original visible horizontal
  bar cores remain. Both native rear vents retain the warm-grey material.

The old exporter indexed faces in the original mesh. Removing painted surfaces
invalidated those indices. `prepare-refined-game.py` reconstructs original UV
region ownership by exact face geometry, then explicitly partitions the new
body skins using their retained `OriginalBodyRegion` attribute. It retains the
`RefinedEdgeDistance` point field until baking. Purchased shader groups are
flattened in the disposable copy and their coordinates are frozen before joins.

The native door cuts produce microscopic coincident rim fragments. Cut fragments
with area below 1e-9 m² or an edge below 1 micrometre are discarded, only for the
newly cut body skins. Independent surface-area checking measures less than
0.000000214 m² difference across 45.865 m².
This avoids zero custom normals without moving the visible body surface.

## Geometry and animation checks

- Twenty authored render parts; 226,155 triangles before the existing 24-triangle
  blackout cabin/floor shell, or **226,179 delivered triangles**.
- The approved detailed source has 266,778 evaluated triangles. Conversion
  dissolves redundant edges and preserves the already reviewed prop reductions.
  The prior game payload had 189,099 triangles: this revision has about 19.6%
  more, so this is **not a runtime polygon-count or frame-rate improvement**.
  The detailed source is smaller than the original 306,271-triangle art master.
- Fixed geometry is balanced across the three existing always-visible static
  meshes. Authoring split-vertex counts are body 60,008, exterior 61,769 and
  roof/static equipment 59,823. Moving-part assignments remain separate.
- Independent closed-door error is below 0.000274 mm. Original awning motion
  is checked across 101 frames: cloth error below 1.523 mm and rigid-part error
  below 0.000675 mm. The intentional bad 20 mm mesh edit is rejected.
- The final native awning has 55 bones. Merging seven stationary bones changes
  evaluated motion by at most 0.000267 mm, below the retained 0.001 mm guard.
- All 174 head/washer pairs follow the same native part within each pair. An
  independent approved-to-game comparison measures retained vertices within
  0.000293 mm and sampled surfaces within 0.003433 mm. Surface distance uses a
  0.005 mm guard to accommodate float32 BVH queries on adaptive washer triangles.

Source checks are in `.local/t2-game-20261106/assets/source-verification.json`.
The approved review SHA-256 is
`58ff083b28dc2b31834e24a3464c39b8f0206780e6d6d743cd271070a64686d5`.
The generated READY source is pinned by `tools/vw-t2/refined-20261106.lock.json`.

## Packaging boundary

The opt-in identity remains `CamperVanUI_T2Preview` / `Base.CVUIVWT2`. The native
seats, seat indices, 160-unit cargo contract, fixed collision correction,
recovery-only camper facilities, independent panes, production awning controls
and decorative equipment behavior are preserved. No random spawns, facility
installations, interior map or new dependency is introduced.

Fresh albedo, roughness, metallic, opacity, normal and semantic atlases use the
retained priority packing. Runtime textures derive from the matching 4K layout
at 2K, including the established native vertical-origin conversion. Contact AO
is rebuilt from the new geometry. Old AO is not transferred onto the new UVs.

`build-preview.py --output` and `check-native.py --preview` allow a separate
candidate to be built and checked before replacing the opt-in preview. The
preceding preview is preserved under `.local/t2-game-20261106/before-preview`.

## Native Mac acceptance and delivery

**Passed in the isolated B42.21.0 disposable Mac fixture.** Front/rear appearance,
all four leaves opening/closing, production-authority awning extension/stowage,
and sliding-pane removal with its protective bars retained were observed in the
actual game. The pane was restored. Native seat-zero entry/exit methods were
exercised, with PZ MCP player-state readbacks. This does not claim new controller,
normal timed-entry-action or multiplayer acceptance.

The game saved and quit normally, then loaded the same private save on a new
boot. After dismissing the saved survival-guide overlay and resuming simulation,
fresh PZ MCP reads found one T2, the saved driver still aboard, and the one added
bandage in a 160-capacity TruckBed. An initial pre-resume vehicle scan was empty;
it was not treated as proof of absence. The subsequent current-epoch vehicle
handle was used for independent vehicle and container inspection.

The startup/read connection used the frozen `a264039` PZ MCP adapter in its own
temporary broker. Both installed brokers and their profiles were preserved.
The game has no MCP spawning/setter tools in that frozen catalog; the finite,
world-gated helper `tests/native/t2_refined_art_fixture.lua` performed only the
private fixture setup and explicit art-check commands. Screenshots are the
game's actual **1280 × 800 F10 PNGs**, triggered through CUA, not Blender renders.

The first private run stopped on an obsolete `InventoryItemFactory` reference in
that helper. It was closed normally and preserved; the corrected run used
`instanceItem`, verified against installed vanilla Lua, in a new private cache.
No delivered gameplay code was changed for that helper correction. The private
source fixture's 530 original files still match their before-test hashes. The
final private game saved/quit normally and its own temporary broker was stopped.

![Native game after reload](evidence/t2-game-refinement-20261106/native-after-reload.png)

![Native awning extended](evidence/t2-game-refinement-20261106/native-awning-extended.png)

The final installed B42 importer accepts all 20 FBXs: 226,179 triangles, at most
61,762 native vertices per mesh and 55 bones. All ten corruption controls are
rejected. Vehicle/baseline text and all 20 model declarations match the preceding
preview exactly; only the order of model declarations changes. Sixty protected
gameplay/metadata files and the approved art review are unchanged.

The candidate was then copied into the separate opt-in preview and synced by
`scripts/deploy-t2-steamdeck.sh`. Both `common/` and `42/` pass checksum parity.
Deck PZ was closed before and after delivery; protected global/save mod lists
and the latest-save selector retain their hashes. The preview was already
globally enabled. No helper, fixture save, enablement change or game launch was
delivered. Existing Deck vehicle appearance/reload remains for user review.

Evidence is under `docs/evidence/t2-game-refinement-20261106/`: native acceptance,
raw PZ MCP reads, source/fastener checks, importer/script-loader logs, normal
cleanup, payload preservation and Deck delivery receipts. The earlier preview
is retained under `.local/t2-game-20261106/before-preview/`. Changes are
uncommitted and unpushed.
