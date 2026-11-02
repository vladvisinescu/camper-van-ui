# T2 materials, connected guards and roof fit — 2 November 2026

The user requested purchased material use, tighter armor seams, continuous custom
metal bars, a shorter roof rack, closer awning and an explicit Deck sync after
fixing the rebuild. Work is confined to the opt-in `previews/VWT2` vehicle.
Main CamperVanUI gameplay, save data, enabled lists and normal Mac data are unchanged.

## Result

- Style Mat silver and graphite metal finishes and Material Pack 5 Le Havre
  canopy fabric are baked into the vehicle atlas. Purchased libraries themselves
  are not shipped. Existing TheoClarke/Poly Haven attribution remains intact.
- Front corner armor clearance is approximately 2.83 mm instead of 25.46 mm.
  Other seams are narrowed; weld beads connect only fixed front plates.
- Eight window guards, rear guard, four small lamp cages, roof rack and two
  work-light bars have consistent tube frames and closed connected surfaces.
  The preceding repaired front guard and headlight cages remain intact.
  Separate doors, hatch, bolted mounts and articulated awning members retain
  their identities. The full custom-metal inspection covers 113 mesh objects.
- The rack's empty front bay is shortened 380 mm: nominal rail length is now
  2.70 m instead of 3.08 m. Its front feet are refitted to the actual roof;
  cargo remains in place.
- The complete awning moves 100 mm inward and 55 mm down. Fixed overlapping
  flashing and a closed compressed gasket connect the solid roof to its cassette.
  These are modeled geometry/contact checks, not a game rain-simulation claim.

## Validation

Host validation passes. Independent source checks cover all 101 awning frames:
cloth approximation error is 1.523 mm maximum, rigid error below 0.001 mm, and
closed door recovery below 0.001 mm. A deliberate 20 mm cloth defect is rejected.
Original body/wheel/glass surface area is preserved through export partitions.
The stock-compatible 55-bone awning differs from its 62-bone authoring source
by less than 0.001 mm across 101 frames.

The installed B42.21 importer and VehicleScript loader pass all 20 delivered
FBXs, sampled position/normal/UV correspondence, aligned 2K atlases, floor/shell
and seven corruption controls. Largest imported mesh: **59,377 vertices**, below
65,000. Fixed front/rear guards and rear lamp cages are balanced into the existing
body mesh to retain headroom without adding models or changing surfaces.

The asset builder now reproduces the already-shipped rear-window creation and
install/remove contracts. It previously dropped these on regeneration; the native
loader caught that regression before deployment. Material luminance calculation
uses three explicit weighted channels to avoid NumPy/BLAS warnings; all treated
colors must be finite. No gameplay feature is added by these authoring fixes.

This is offline/native-import verification. New in-game appearance, driving,
physical controller, save/reload and performance acceptance remain user checks.
The earlier dated gameplay results are retained, not extended to certify this art revision.

## Editable source and reproduction

Authoritative packed source:
`.local/t2-metal-roof-20261102/T2_Reviewed_Source.blend`.
Its SHA-256 and final READY/atlas hashes are pinned by
`tools/vw-t2/metal-roof-20261102.lock.json`. These ignored local inputs require
an intentional backup; Git stores the runtime payload and compact evidence.
The original approved master and earlier READY files were not overwritten.

`prepare-metal-review.py` runs the retained authoring stages in fresh output
paths. Run background Blender with factory startup and autoexec disabled:

1. `prepare` from the reviewed source; pass output directory and review SHA.
2. `bake` from `T2_Prepared_Bake.blend`.
3. `rig`, then `verify`, from `T2_Atlased.blend` and `T2_Game_Source.blend` respectively.
4. `export` from `T2_Game_Source.blend`; `roof` and `corners` from the final READY.
5. Run `export-awning.py` on that same READY and `bake-contact-ao.py` for its new UVs.
6. Regenerate source/appearance locks; run `build-preview.py` with both locks
   and the matching AO. Use the retained original stale 2K image as the negative
   control for `check-native.py`.

The wrapper exposes purchased shader-group nodes only inside the disposable
copy and removes unused shader stubs. PZ receives a deliberate graphite albedo
treatment for all custom dark hardware, preserving the lighter awning cassette.
An independent runtime-atlas check covers 18 hardware owners and rejects an
intentionally white guard. It allows ordinary resampling coverage at UV edges. It freezes relocated cloth deformation in world coordinates, shifts the
cloth lattice consistently and preserves all original ownership/bindings.
`assets-v4` is the final validated stage. Earlier scratch stages are not delivery inputs.

## Delivery

Deck transfer must use `scripts/deploy-t2-steamdeck.sh` after its game-closed
preflight. Only the exact T2 preview common/42 directories are synchronized.
No game launch, enabled-list edits or gameplay-save changes are part of this update.
Both common/ and 42/ checksum parity passed after the game-closed preflight.
The T2 preview was already globally enabled. Four existing save/mod/settings
files have identical before/after hashes. Deployment receipt and comparison
are retained with this record.

## Visual review

Blender renders, not in-game screenshots:

![Connected window guard](evidence/t2-metal-roof-20261102/window-joint-detail.png)
![Shorter rack and closer awning](evidence/t2-metal-roof-20261102/roof-and-awning-detail.png)
