# Volkswagen T2 Survival

Standalone Project Zomboid Build 42 mod. The existing IDs
`CamperVanUI_T2Preview` and `Base.CVUIVWT2` identify the package and vehicle.
It carries its own rear-seat marker, awning controls, meshes and textures.
CamperVanUI is optional and adds the existing equipment recovery UI when present.
Use the debug vehicle spawner to place the T2.

## Included

- One exterior-only vehicle, two cab seats and one fixed camper position reached
  through the sliding door. No interior map or walkable room.
- Twenty render parts: body, four wheels, four door leaves, eight glass panes,
  fixed exterior/roof hardware and the awning. The combined roof is used once;
  optional separate roof alternatives are not also rendered.
- Native engine, starter battery, fuel tank, keys, brakes, suspension, tires,
  maintenance, headlights/brake lamps and cargo contracts derived from the
  installed B42 van. The private baseline template avoids an assumed `Van`
  template alias. All eight normal camper mount slots start empty.
- Recovery-only CamperVanUI profile: remove existing mounted items, drain tanks
  into real containers and recover microwave food. New facility installation,
  operation and simulation are disabled by the user's 31 October design decision.
  The zero-capacity rear marker preserves the driver at seat index zero.
- V-menu awning controls inside and beside the unlocked sliding door. Authority
  rechecks script identity, player, proximity/floor, occupancy, locks, parked
  state and towing. Native door state stores the target endpoint. Driving is
  blocked while extended or moving; towing/external movement requests retraction.
- Independent intact/missing/broken glass visibility. Protective bars belong
  to the solid door/hardware meshes and remain when glass is removed.
- The 2026-11-06 approved original-model refinement replaces the hovering overlay
  plates with the actual curved body skin. It retains lighter faded petrol,
  an ivory window band and beige roof, fitted fasteners and heavy rounded guards.
  Only window perimeters are thickened; the horizontal bar cores remain as
  reviewed. Both rear vents use a slightly darker warm grey. The new native
  conversion preserves the same gameplay definitions and identities. See the
  [conversion and acceptance record](../../docs/t2-game-refinement-20261106.md).
  Earlier controller/general-gameplay acceptance remains historical; measured
  performance and wider multiplayer acceptance are separate.

The roof generator, LPG bottle, jerrycan, boxes, medical box, filler and work
light are decorative. They grant no installed equipment, free fuel, storage,
water, electrical supply or emitted work light. Armor adds no new protection
mechanic. Physics, 160 cargo units, base mass and performance are provisional.

The 2026-11-03 collision correction removes the inherited vanilla van's
half-size compound boxes and explicitly enables the T2's full-size chassis.
This is file-validated and synced to Deck with checksum parity on 2026-11-03;
the game-closed preflight passed. A subsequent isolated Mac native test passed
low-speed front/rear and front-to-side T2 contact without half-body penetration.
Existing Deck save/reload and wider collision behavior remain separate.
see [the collision diagnosis](../../docs/t2-collision-20261103.md).

## Animation and texture decisions

Each moving part renders its **Closing** FBX once. The native Open action plays
that same clip in reverse; Opened/Closed hold its endpoints. This matches the
installed vehicle API and avoids rendering both exported takes. Moving panes
share their parent leaf's native animation player and matching skeleton.

The 62-bone supplied awning exceeded the stock shader's 60-matrix palette. Seven
stationary bones were merged into the fixed root: **55 bones**, with less than
0.001 mm evaluated deformation change over 101 original animation frames in the
current derivative. Only derived local sources are saved; the original handoff
and the approved art review remain unchanged.

The optional 2K maps in the art handoff do not share the READY model's atlas
layout. Runtime albedo and semantic selectors are now downsampled from the
matching, checksum-pinned **4K** maps; no original art is modified. Albedo uses
Lanczos filtering and exact semantic labels use nearest-neighbor filtering.
The delivered maps remain 2K. Derived delivery PNGs are vertically converted
for the native texture origin: the first actual
game render exposed the opposite convention to the offline UV assumption. Native quarter-step mask
colors are generated from UV ownership and lamp labels; the SemanticID authoring
palette is not treated as a PZ mask. Glass uses a neutral mask and its own part
visibility, avoiding the native six-window mask limit for eight actual panes.
Cracked-glass shading/roll-down motion are not implemented; these panes are
fixed glazing. Headlights/brake lamps follow native battery/bulb state. Signals
and the work lamp remain unlit decorative surfaces.

An inset black cabin shell and floor prevent terrain/daylight showing through
the vehicle. The derived body appends 8 vertices and 24 triangles, preserving
every original exterior vertex, normal and UV. Its opaque black texel sits in
unused atlas padding. This is visual geometry only: native collision, seats,
storage and camper gameplay are unchanged; there is no walkable interior.

Albedo/mask/lights use 2k maps, auxiliary wear maps use 1k, and the all-clear
overlay is 16-square. They share normalized UV coordinates. Estimated RGBA8
decoded storage is about **60 MiB before mipmaps**, separate from measured VRAM.
Rust/scratch alpha is restricted to paint/armor/metal labels, excluding glass,
rubber and cloth. Supplied PBR normal/roughness maps are retained in the original
art package, not silently assumed to work in the native shader.

The 2026-11-03 **2K UV repack** reallocates texture space to visible paint,
plating and license plates, targeting the approved B comparison. Painted surfaces
now average about 191 pixels/metre instead of 92, while delivered texture sizes
and the nominal decoded memory budget stay unchanged. Small metal fasteners keep
their original zinc colors. All authoring channels and matching native masks
were rebuilt; original geometry, custom normals and gameplay are preserved.
Use `uv-repack-20261103.lock.json` and `appearance-uv-repack-20261103.lock.json`
with their matching retained source/AO. See the
[repack record and comparison](../../docs/t2-uv-repack-20261103.md).
This revision is file-validated and was explicitly synced to Deck on 2026-11-03
with `common/` and `42/` checksum parity. The preview was already globally enabled;
save/mod lists were preserved. New in-game visual acceptance remains pending.

## Validation and provenance

See [integration record](../../docs/vw-t2-integration-20261029.md),
[native file checks](../../docs/evidence/vw-t2-integration-20261029/native-validation.json)
and [asset manifest](asset-manifest.json). Source tools and instructions are in
[tools/vw-t2](../../tools/vw-t2/README.md).

The current package contains **189,099 triangles**, including the existing
24-triangle floor/shell; the UV repack adds no geometry. This is not a runtime
performance claim. All twenty FBXs pass the actual bundled B42 importer, with
maximum 59,390 vertices and 55 bones. Current results are in the
[repack file checks](../../docs/evidence/t2-uv-repack-20261103/native-validation.json).
The subsequent [collision file checks](../../docs/evidence/t2-collision-20261103/native-validation.json)
also verify the effective collider and ten corruption controls.
The actual VehicleScript loader resolves
44 parts before the eight camper mounts, three ordered passengers and four
wheels. These checks do not boot the game, create Bullet physics, compile the
GPU shader or prove multiplayer/controller behavior.

Retain [ATTRIBUTION.md](ATTRIBUTION.md) and `provenance/`. This repository is
private; unresolved user-supplied electrical-box provenance still prevents
assuming public distribution permission. No publishing is authorized.
