# T2 rebuild: current source contracts and fragile assumptions

Research date: 2026-11-06. This is a read-only investigation of the existing working-tree source and recorded validation, plus this planning document. No Blender/game launch, export, runtime modification, deployment or existing-asset edit was performed. Existing pending source/assets were inspected as the current candidate; this is not a claim about committed HEAD.

## Scope to preserve

The user's subsequent planning clarification is recorded in
[the rebuild plan](t2-rebuild-plan-20261106.md): former plating becomes the actual
outer body panels, without a duplicate original shell underneath, and petrol-blue
body paint becomes slightly lighter. Existing-source measurements below describe
the old model; they do not require retaining its layered construction or exact
body color. Game identities and behavior remain the compatibility constraints.

The current project instructions define an exterior-only drivable T2, with existing-item recovery. A rebuild does not authorize facility installation, operation, simulation, a separate interior map, or changes to other mods. The opt-in mod is `CamperVanUI_T2Preview`, vehicle identity `Base.CVUIVWT2`, and remains under the separate `previews/VWT2` root. The main deployer does not deliver that root. Sources: `AGENTS.md:3`, `previews/VWT2/README.md:3`, `previews/VWT2/42/mod.info`.

For a visual replacement compatible with existing saves, preserve the full script name, existing part IDs, native item/container ownership, mount slots, and passenger ordering. Preserve `FrontLeft` index 0, `FrontRight` index 1, and `CVUICamperRear` index 2; the zero-capacity `CVUICamperPlace` marker must not become storage. Preserve native door state for awning endpoints and clear only transient moving state on reload. Sources: `tools/vw-t2/CheckNativeScripts.java:42`, `tools/vw-t2/vehicle.txt.in:28`, `previews/VWT2/common/media/lua/shared/CVUIT2_Parts.lua:9`, `tests/t2_awning_spec.lua:83`.

The recovery-only profile explicitly retains `TruckBed`, `SeatRearRight`, `DoorMiddleRight` and `CVUICamperRear`; new geometry should not silently rename them. Decorative roof objects remain decorative. The existing cargo capacity 160, mass 1100, engine force 2800 and maximum speed 75 are current script settings, not immutable real-world specifications or newly approved balance. Sources: `previews/VWT2/common/media/lua/shared/CVUIT2_Parts.lua:29`, `tools/vw-t2/vehicle.txt.in:23`, `previews/VWT2/README.md`.

## Measured baseline versus proposed budgets

The latest retained importer report records 20 FBXs, 8 independent panes, 4 wheels, 3 passengers, 44 parts before camper mounts, maximum 59,390 imported vertices in one mesh, and maximum 55 bones. Summing its mesh triangle counts gives 189,099 triangles. These are measured existing assets, not recommended targets for a rebuilt vehicle. Source: `docs/evidence/t2-collision-20261103/native-validation.json`; current package summary in `previews/VWT2/README.md`.

The importer harness requires one mesh per FBX, fewer than 65,000 imported/split vertices, valid normals/UV0, at most 60 bones, normalized weights and at most 4 bone influences per vertex. Imported/split vertex count includes UV and normal seam splits, so Blender's editable vertex count alone cannot certify it. Source: `tools/vw-t2/CheckT2Assets.java:45`, `tools/vw-t2/CheckT2Assets.java:77`, `tools/vw-t2/CheckT2Assets.java:92`.

**Historical scratch proposal:** the first plan targeted approximately 58–60k total triangles. The user subsequently clarified that the actual approved old model should be refined, retaining its body forms, detailed equipment and heavy rounded guards, with polygon reductions optional. That scratch target no longer governs the current art candidate. The hard existing import guard remains <65k vertices and <=60 bones; a per-mesh warning around 40k imported vertices is still useful for headroom. Actual performance requires controlled game measurements. Twenty FBXs are the present registration contract, not a demonstrated optimum draw-call count. See the current original-model refinement record.

## Coordinates, export and rig contract

| Layer | Current convention | Source |
| --- | --- | --- |
| Authoring | Metres; front `-Y`, vehicle left `+X`, up `+Z` | `tools/vw-t2/authoring/export-game-assets.py:120` |
| Body/leaf export | Raw FBX point `[-10*x, 10*(z-axleHeight), 10*y]`; recentered to axle height | `tools/vw-t2/authoring/export-game-assets.py:18`, `:121` |
| Wheels | Local origin at measured wheel center; raw FBX `[-10*x, 10*z, 10*y]` | same file `:19`, `:122`; `tools/vw-t2/authoring/rig-game-assets.py:238` |
| FBX options | `global_scale=.01`, no leaf bones, `-Z` forward, `Y` up, baked per-frame animation, no simplification | `tools/vw-t2/authoring/export-game-assets.py:82` |
| PZ registration | Model script `scale=0.1`; vehicle model `scale=1.0`; shader `vehicle`; `invertX=false` | `tools/vw-t2/build-preview.py:162`, `tools/vw-t2/vehicle.txt.in:8` |

The combination is proven by current importer corner comparisons; individual factors should not be copied or changed independently without re-running those comparisons. A new exporter may simplify the authoring workflow, but must demonstrate equivalent final native-space coordinates, handedness, normals, wheel spin axes, and animation bind closure.

Current source pivots, in authoring metres: front left `[.865,-1.75,1.1]`, front right `[-.865,-1.75,1.1]`, slider `[-.85,-.12,1.0]`, hatch `[0,1.96,1.74]`. Front leaves rotate about source Z by -65°/+65°; hatch rotates about source X by +80°. The slider first pops outward -0.095 m in X, then slides aft +0.94 m in Y. These are existing visual choices, not dimensions guaranteed for a newly modeled body. Measure hinges on the new geometry and intentionally retain or update the corresponding contract. Sources: `tools/vw-t2/authoring/prepare-game-assets.py:246`, `tools/vw-t2/authoring/rig-game-assets.py:298`.

Rigid leaves and their panes share matching two-bone skeletons: fixed `VehicleRoot` plus the hinge/slider bone, with rigid 1.0 weights. Protective bars belong to solid leaf/hardware meshes, not glazing; they must survive window removal. Source: `tools/vw-t2/authoring/rig-game-assets.py:265`, `:298`.

The package renders only each Closing FBX. `Open` reverses the clip; `Close` plays forward; `Opened`/`Closed` hold the appropriate endpoint. The awning take is actually `Native awning export`, not the file stem. Current leaf clips are 1 second and awning clip 1.6667 seconds; authoritative movement is blocked for 2.2 seconds. Changing timing must account for both animation and Lua gate. Sources: `tools/vw-t2/build-preview.py:176`, `previews/VWT2/common/media/lua/server/CVUIT2_Awning.lua:15`, importer report above.

**Important repair for a future pipeline:** authoring currently asserts `<=64` bones, while the shipped native shader contract is `<=60`. The old awning had 62, then `export-awning.py` proved seven leaf bones stationary and merged their weights into the root, producing 55 with deformation error below 1e-6 m over all sampled frames. Do not recreate a known over-budget rig and rely on a late rescue step. Establish <=60 at rig construction and import, preferably with additional design headroom. Sources: `tools/vw-t2/authoring/rig-game-assets.py:330`, `:343`, `tools/vw-t2/authoring/check-game-source.py:22`, `tools/vw-t2/export-awning.py:25`, `:42`, `:57`.

## UVs, native masks and material behavior

- Keep an intentional `GameUV` atlas and separate source UVs/material coordinates. Both native static/skinned loaders apply `1-V`; the exporter preflips FBX UVs and the builder flips derived delivery PNGs for the native texture origin. Offline visual assumptions previously passed file checks but appeared inverted in game. Preserve the complete convention and check it with an asymmetric numbered/chart fixture. Sources: `tools/vw-t2/authoring/export-game-assets.py:48`, `tools/vw-t2/build-preview.py:218`, `tools/vw-t2/CheckT2Assets.java:62`.
- The supplied historical 2K texture tier used a different layout than READY geometry. Current runtime textures derive from matching checksum-pinned 4K albedo and semantic maps. Color uses Lanczos; exact semantic labels use nearest-neighbor. A texture's resolution/name is insufficient proof of correspondence. Source: `tools/vw-t2/build-preview.py:68`.
- `SemanticID` is an authoring ownership/material label image, **not** the native PZ mask. The builder rasterizes moving-part UV ownership, assigns exact quarter-step native colors, then assigns lamp selectors. Eight panes exceed vanilla's six window mask slots, so each pane uses a neutral mask and separate native part/model visibility. Source: `tools/vw-t2/build-preview.py:90`, `:108`; `previews/VWT2/common/media/lua/shared/CVUIT2/Vehicle.lua:4`.
- Current delivered albedo/mask/lights are 2048²; rust/damage maps are 1024²; clear overlay is 16². The approximately 60 MiB RGBA8 total before mipmaps is decoded storage arithmetic, not a measured VRAM allocation. PBR normal/roughness/metallic authoring outputs are not assumed to work in the stock vehicle shader. Source: `tools/vw-t2/build-preview.py:20`, `:128`, `:138`; `previews/VWT2/README.md`.
- Native paint tint depends on alpha; the cabin blackout texel is opaque black, because transparent padding became tinted. Wear alpha is limited to paint/armor/metal, excluding glass/rubber/cloth. Lamp emission is assigned to headlights/rear lamps only; worklight/indicators remain decorative. Source: `tools/vw-t2/build-preview.py:108`, `:131`, `:222`.
- The 2K repack prioritizes paint, armor and plates; current measured paint density improved to roughly 191 pixels/metre from 92. Its configuration weights are **relative priorities**, not achieved pixels/metre. Four pixels of 4K packing margin become two at 2K; judge gutters at final resolution/mips. Sources: `tools/vw-t2/uv-repack-20261103.json`, `tools/vw-t2/atlas_repack.py:80`, `:104`, `previews/VWT2/README.md`.
- New geometry requires new UVs, Albedo/Opacity/SemanticID and material bakes, new native masks, and new contact AO. Old AO transfer is valid only when position/topology/custom-normal hashes and corner ordering are identical; it cannot transport shading onto rebuilt geometry. Sources: `tools/vw-t2/remap-contact-ao.py`, `tools/vw-t2/atlas_repack.py:39`, `tools/vw-t2/README.md`.

## Collision, visual enclosure and gameplay anchors

The inherited vanilla `VanCollision` disabled chassis collision and supplied boxes authored for scale 1.82. At T2 vehicle scale 1.0 these were approximately half-sized. The builder now strips that reference, explicitly enables the chassis, and checks effective loaded state: no custom compound shapes, dimensions `[1.85,1.50,4.40]` m, center `[0,.75,0]`. Do not reintroduce the template because the native mechanics are reused. Sources: `tools/vw-t2/build-preview.py:146`, `tools/vw-t2/vehicle.txt.in:17`, `tools/vw-t2/CheckNativeScripts.java:45`.

Keep mesh silhouette, chassis dimensions, wheel centers/radii, seat/entry offsets, interaction areas, tow points and shadow consistent as one measured blockout. Roof cargo/awning need not enlarge the chassis simply because their render bounds are larger; any collider change needs a deliberate gameplay/contact test. Existing fixed areas and positions are in `tools/vw-t2/vehicle.txt.in:29`; wheels derive from `integration-reference.json` rather than arbitrary labels (`tools/vw-t2/build-preview.py:168`).

The current model needed an inset double-sided floor/blackout shell because terrain/daylight showed through. It adds 8 vertices/24 triangles through post-export FBX surgery, samples an opaque black atlas gutter and changes no physics. A scratch build should model this enclosure intentionally and avoid depending on hardcoded post-export corners. Sources: `tools/vw-t2/interior_shell.py:64`, `:72`, `:126`.

Awning extension requires parked/not towing, validated player/vehicle/script identity, proximity/floor or occupancy, and unlocked sliding access. Driving remains blocked while extended or moving; external movement/towing retracts it. Native door state persists the target; weak-key tracking and transient moving flags are not durable identities. Sources: `previews/VWT2/common/media/lua/shared/CVUIT2/Vehicle.lua:30`, `previews/VWT2/common/media/lua/server/CVUIT2_Awning.lua:28`, `:48`.

## Pipeline assumptions to replace rather than copy

1. `prepare-game-assets.py` pins the old master SHA, finds source by creator property, partitions by original UV-region/polygon IDs and bounding boxes, and identifies wheels heuristically. These are old-source adapters, not reusable rebuild rules (`:18`, `:41`, `:52`). Author explicit stable part/semantic/motion metadata on the new model.
2. The builder asserts exactly 19 non-awning exports and uses the old READY hash/source-lock schema (`build-preview.py:30`, `:44`). A rebuild needs its own versioned source manifest and reviewed lock, not disabled integrity checks.
3. Native baseline copying depends on exactly one inherited skin and collision template. Re-audit when game build changes; effective loader checks catch inherited behavior that plain text inspection misses (`build-preview.py:149`, `CheckNativeScripts.java:53`).
4. Source region IDs and object name substrings drive license-plate priorities, weathering and attachment ownership. Replacing geometry invalidates those IDs; migrate to explicit semantic tags before baking (`atlas_repack.py:50`, `authoring/prepare-game-assets.py:104`).
5. Blender mode changes can invalidate RNA CustomData handles; reacquire UV/color/attribute layers afterward (`atlas_repack.py:124`). Exported custom normals are explicitly repaired because Blender quantization zeroed some rotated corners (`authoring/export-game-assets.py:87`).
6. `.local/` retains source masters/READY/checkpoints and is Git ignored. Existing locks/provenance are valuable, but a clone does not restore authoring files. Plan an explicit rebuild source archive/backup and provenance inventory (`tools/vw-t2/README.md`, repository-local authoring section).

### Explicit reference/validator regeneration for new topology

Do not reuse old `native-corners.tsv`, `uv-ownership.json.gz`, `rigs.json` vertex-owner arrays, `uv-repack-corners.npz`, baked AO or frozen weathering fields as new-model truth. `authoring/make-native-corner-reference.py:10` samples the current source-part geometry and filters optional roof variants by owner names; generate new references from the rebuilt authoring source before independent import comparisons. `authoring/split-roof-accessories.py:16` and `:70` rely on vertex-owner indices and old names; regenerate those arrays from explicit rebuild metadata. `check-metal-materials.py:22` selects exact/prefix owner names; port its approved material expectations to the new semantic labels, retaining meaningful corruption controls. `atlas_layout.py:20` fixes runtime resolution to 2K and `:24` fixes the current opaque shell gutter; update intentionally only if the new package changes those design contracts. `interior_shell.py:64` and `check-native.py:65` append old hardcoded shell corners; replace this special case when the enclosure becomes authored mesh geometry. Topology/hash equality guards for AO remapping should continue to reject a rebuilt model, because a new bake is required.

## Validation gates and remaining gaps

Reuse the meaningful invariants rather than assert matching implementation text: awning authorization/reload in `tests/t2_awning_spec.lua`; eight-pane break/remove/repair/unload behavior in `tests/t2_glass_spec.lua`; actual bundled importer and effective VehicleScript loader in `tools/vw-t2/check-native.py`; independent UV overlap/layout and metal-color checks. The native harness has ten corruption controls including stale atlas, over-budget awning, seat order and collision inheritance. Do not bypass them to fit new output; version expectations deliberately where the design changes.

File checks do not create Bullet physics, compile the GPU shader, establish visual appearance or prove multiplayer. Previous native/player evidence should be preserved, while a newly rebuilt mesh needs new scoped acceptance for entry/exit, all leaves/glazing, awning stow/extend/reload, nighttime lamps, paint/damage/rust, low-speed contacts, controller/Deck readability and save replacement. Performance remains unmeasured. Historical current save/Deck appearance evidence does not automatically accept the replacement.

No research here establishes an automatic Artcraft-to-PZ material/rig export path, a total geometry performance threshold, a need for a custom shader, safe renamed-part migration, or public redistribution permission for old electrical-box source. Those are open decisions/evidence gaps. Preserve existing provenance and do not infer that a visual rebuild inherits third-party redistribution rights.
