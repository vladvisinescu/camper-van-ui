# T2 offline integration tools

These tools read the asset handoff and installed game as references. They do not
launch/install a game, modify enabled-mod lists or access the live Blender scene.
`fbx_normals.py` and `CheckT2Assets.java` were adapted from the established
RVInteriorRepair export/import tools at `dc4b889`; the importer now enforces the
stock shader's **60-bone** guard rather than the authoring package's 64.

1. Open the pinned READY file in a **background** Blender process with
   `--background --disable-autoexec --threads 4 --python-exit-code 1`, then
   `--python tools/vw-t2/export-awning.py -- FRESH_LOCAL_DIRECTORY`.
   The tool compares all original frames, merges only stationary bones and
   exports a new 55-bone Closing clip. It saves a derived `.blend` locally.
   The tested Mac's background Metal initialization needs the shell's ordinary
   unsandboxed execution permission; a restricted-shell crash is not an asset
   failure. Never run this exporter through the live Blender MCP.
2. Run `build-preview.py ASSET_DIRECTORY DERIVED_AWNING_DIRECTORY GAME_MEDIA`
   with Python containing Pillow/numpy. It validates source checksums and writes
   only `packages/VolkswagenT2/`, including model registration, measured wheels, native
   mask conversion, attribution and asset hashes. Existing output files listed
   by this builder are regenerated; it performs no recursive deletion.
3. With the same Pillow/numpy Python, run
   `check-native.py GAME_CONTENTS EXISTING_ECJ_JAR ORIGINAL_ASSETS FRESH_OUTPUT`.
   It pins the existing compiler checksum and compiles development-only Java
   checks outside the payload. It uses the installed B42 importer and actual
   VehicleScript loader against the raw vanilla template bodies. It deliberately
   does not call `VehicleScript.Loaded()`/Bullet or initialize a game world.
4. Run `./scripts/validate.sh`. This includes preview Lua syntax and focused
   awning-authority/glass-visibility regressions alongside the main mod checks.

The raw template registration in the native checker is an offline harness;
complete mod boot order and callbacks still require native acceptance. Generic
`ScriptParser.Block.prettyPrint()` drops a template header's third word, so the
checker registers raw template text rather than round-tripping those blocks.

Original local source and accepted master are linked in the
[upstream coding handoff](../../../RVInteriorRepair/docs/vw-t2-coding-handoff-20261028.md).
Generated Java classes, local derived sources and logs belong under ignored
`.local/`, not `common/` or `42/`. Native snapshots and runtime control require
their own authorized sandbox pass.

## Native follow-up corrections

The actual game pass required stripping the inherited vanilla skin, converting
only derived PNGs to the native texture origin, binding the awning to its actual imported take, `Native awning export`.
The current builder reproduces these corrections. File-only UV checks cannot
establish GPU texture origin, facing or appearance. Five negative controls now
include inherited skin and the awning take, alongside seat count,
glass parentage and the original over-budget rig.

The 2026-10-29 Mac retest isolated the remaining bodywork patches to stale
optional 2K atlases in the source handoff. The FBX UVs match the 4K layout.
The builder now downsamples the pinned 4K albedo and SemanticID, then applies
the native vertical conversion. `atlas_layout.py` checks alignment against an
independent box-filter reference; the native-check runner also verifies that
the supplied stale 2K image fails. This is the sixth negative control. The
UV/import checks alone had not detected a mismatched texture tier.

`interior_shell.py` appends an inset floor/blackout shell directly to the derived
static body FBX, preserving the existing attribute arrays as exact prefixes.
It does not open Blender or re-export the exterior. Twenty models and the
55-bone animation budget remain unchanged. Native checks verify new floor/shell
corners in addition to every original sampled corner; a seventh negative control
rejects the original body without that shell. The opaque black gutter texel is
also checked, because transparent padding would pick up native paint tint.

The model reconciler uses the public idempotent `VehiclePart:setModelVisible` on
a bounded cadence. `BaseVehicle.getModelInfoForPart` is private and must not be
called from Lua. Native spawn tracking also covers vehicles loaded from saves.
The development fixture in `tests/native/t2_runtime.lua` is world-gated and
accepts only fixed command names; never copy it into a delivered mod.

## Reviewed exterior derivative — 2026-10-30

`plating-review.py`, `light-cage-review.py` and `antenna-worklight-review.py`
create successive independent Blender review copies. Run only in background
Blender. The original accepted master and READY file remain read-only.
`prepare-review-assets.py` adapts the established upstream preparation stages
without editing their files; the rear hatch trim/fasteners follow the hatch,
while fixed front/rear plating joins the body to keep every mesh below the
native 65,000-vertex limit. See `docs/vw-t2-exterior-deck-prep-20261030.md`.

For this derivative, pass `--source-lock tools/vw-t2/exterior-20261030.lock.json`
to `build-preview.py`. The original hardcoded source pins remain the default;
the explicit lock pins the reviewed derivative's READY and both 4K atlas hashes.
The awning reduction must come from that same READY file. Pass the original
known-stale `T2_Albedo_2k.png` as the fifth argument to `check-native.py`, since
the new bake's optional 2K tier can now be correctly aligned.

## Runtime texture readability pass

`bake-contact-ao.py` bakes 120 mm contact AO from the existing READY UV layout.
It isolates fixed/moving groups and excludes glass, wheels, awning and studio
floor. `appearance.py` applies restrained shading/tonal changes and ownership-
selected graphite front/rear bars. Both the treatment and inputs are pinned in
`appearance-20261030.lock.json`; supply it with `--appearance-lock` and the
`docs/evidence/vw-t2-appearance-20261030/contact-ao-4k.png` input with
`--contact-ao` to the builder. No appearance arguments retains the unprocessed
exterior build. The native checker accepts the same two paths after the known
stale PNG argument, preserving independent atlas-layout checking.

`check-appearance.py` compares real output pixels/model hashes against the
preceding payload, including alpha and headlight corruption controls.
`render-appearance-review.py` creates stepped-diffuse Blender comparisons at
1280×800 without PBR reflection detail; these are not game captures. See
`docs/vw-t2-appearance-20261030.md` for evidence and current delivery status.

## Repository-local authoring inputs and cleanup

All current T2 rebuild dependencies now live in this repository folder:

- `.local/vw-t2-source/`: original approved exterior master, source inventory,
  original model source, provenance and attribution, and original handoff
  (READY, models, textures and reference metadata). `local-source-sha256.json`
  inventories copied assets. External originals were copied, not removed.
- `.local/t2-deck-prep-20261030/`: combined plating/cages/antenna review,
  current READY and exported assets. Preserve these retained inputs.
- `.local/t2-appearance-20261030/`: editable appearance review; the appearance
  AO input is also retained in `docs/evidence/vw-t2-appearance-20261030/`.
- `tools/vw-t2/authoring/`: locally maintained copies of the upstream prepare,
  bake, rig, export, roof and corner scripts. The wrapper uses these scripts and
  the local source inventory; no sibling project checkout is required.

`.local/` is Git-ignored and excluded from deployment. These retained inputs
need their own intentional backup; a Git clone alone does not restore them.

Recreate the disposable `T2_Prepared_Bake.blend`, `T2_Atlased.blend` and
`T2_Game_Source.blend` checkpoints with:

```sh
python3 tools/vw-t2/regenerate-intermediates.py .local/t2-rebuild-check
```

Use a fresh output directory. This runs background Blender with factory startup
and automatic script execution disabled, leaving live Blender and game files
untouched. The macOS Blender executable is currently expected at
`/Applications/Blender.app/Contents/MacOS/Blender`.
These checkpoints are regenerable; the current READY and review files are kept.

## Grunge, compact rack and enamel derivative — 2026-11-03

See [the delivery record](../../docs/t2-grunge-rack-20261103.md). Freeze panel
boundary-distance fields with `freeze-armor-weathering.py` before optimization;
use `grunge-rack-20261103.lock.json` and `appearance-20261103.lock.json` together
with their exact retained READY and contact AO. The source PBR bake is not the
finished hardware albedo; the independent metal-color check must pass on the
final runtime PNG.

## Petrol/beige and darker charcoal derivative — 2026-11-03

See [the delivery record](../../docs/t2-petrol-beige-20261103.md). Use
`petrol-beige-20261103.lock.json` and `petrol-appearance-20261103.lock.json`
with their matching local READY/atlas/AO. Reacquire named mesh data layers after
mode switches; do not retain RNA CustomData handles across UV edit operations.

## Priority 2K UV repack — 2026-11-03

See [the repack record and matched renders](../../docs/t2-uv-repack-20261103.md).
The bake stage accepts an explicit optional repack configuration; omitting it
preserves the original workflow. Start with a fresh copy of the retained
petrol/beige `T2_Prepared_Bake.blend` in a new local directory, then run:

```sh
/Applications/Blender.app/Contents/MacOS/Blender \
  --background --factory-startup --disable-autoexec --threads 4 \
  .local/NEW_REPACK/assets/T2_Prepared_Bake.blend --python-exit-code 1 \
  --python tools/vw-t2/prepare-metal-review.py -- bake \
  .local/NEW_REPACK/assets REVIEW_MASTER_SHA256 \
  --uv-repack tools/vw-t2/uv-repack-20261103.json
```

Replace the output directory and review-master SHA with the actual copied
source. `atlas_repack.py` scales connected islands by semantic priority and packs
them with cardinal rotation and gutters. It preserves `SourceUV` and checks
position, topology and custom-normal hashes before/after. Its report and corner
archive are saved beside the source. Minimum island size protects small zinc
bolts, and exact inspected source-region IDs select both license plates.
The weights are relative priorities: actual density is measured after packing.

Changing UVs requires fresh Albedo, Roughness, Metallic, Opacity, SemanticID and
Normal bakes, then the normal rig/export/roof/corner and native awning-reduction
stages. Do not reuse an old color/material atlas or tangent-space normal map.
`check-uv-layout.py` independently rasterizes triangle interiors at 4K and rejects
overlapping islands. Run it in background Blender on the repacked Atlased file.
Run `check-metal-materials.py` on the final packaged albedo; its 20 checks include
dark frames and grouped zinc bolts, with white/black corruption controls.

For unchanged geometry only, `remap-contact-ao.py` transports the existing scalar
AO using old/new corner archives, checking identical geometry hashes and triangle
indices. Its positional arguments are `OLD_CORNERS NEW_CORNERS OLD_AO OLD_READY
NEW_READY OUTPUT_DIR`. It does not ray-trace new AO; geometry changes require
`bake-contact-ao.py` instead. The source archive must use the original pre-strip
UVs and matching mesh/corner ordering, not an arbitrary exported FBX.

The current retained work is `.local/t2-uv-repack-20261103/`, including its READY,
all source channels, derived awning, AO transfer, local rebuild/package scripts,
validation logs and editable runtime review. Build with the paired
`uv-repack-20261103.lock.json` and `appearance-uv-repack-20261103.lock.json`, plus
that exact AO. Native atlas/mask/light/wear maps must all be regenerated together.
Runtime dimensions remain unchanged; importer checks are file validation and do
not establish in-game appearance or performance.

## Collision inheritance correction — 2026-11-03

`build-preview.py` now strips the private baseline's `VanCollision` reference:
its compound shapes were authored for the vanilla model's 1.82 scale and also
disable chassis collision. The T2 uses scale 1.0. Its vehicle template explicitly
enables the existing 1.85 × 1.50 × 4.40 m chassis instead. Removing the reference
prevents retaining unwanted custom boxes alongside the corrected chassis.

`CheckNativeScripts.java` checks effective loader state, dimensions and placement,
not just declared source text. The three additional negative controls reject
disabled/undersized chassis and reintroduced vanilla compound boxes, bringing
the native file harness total to ten. See
[diagnosis and local validation](../../docs/t2-collision-20261103.md).

The user-authorized native Mac pass subsequently checked three low-speed contact
cases using the exact corrected script: front-to-rear, front-to-front and
front-to-side. `tests/native/t2_collision_fixture.lua` is a fixed-command,
world-gated development helper retained outside deployable roots. It records
body outlines via native `getWorldPos`; `VehiclePoly` fields are not Lua-exposed,
and B42's file writer rejects `.csv`, so the raw comma-separated samples use
`.txt` in the private cache. See the linked diagnosis for screenshots, measured
results, source preservation, startup/cleanup evidence and acceptance limits.
