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
   only `previews/VWT2/`, including model registration, measured wheels, native
   mask conversion, attribution and asset hashes. Existing output files listed
   by this builder are regenerated; it performs no recursive deletion.
3. Run `check-native.py GAME_CONTENTS EXISTING_ECJ_JAR ORIGINAL_ASSETS FRESH_OUTPUT`.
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

The model reconciler uses the public idempotent `VehiclePart:setModelVisible` on
a bounded cadence. `BaseVehicle.getModelInfoForPart` is private and must not be
called from Lua. Native spawn tracking also covers vehicles loaded from saves.
The development fixture in `tests/native/t2_runtime.lua` is world-gated and
accepts only fixed command names; never copy it into a delivered mod.
