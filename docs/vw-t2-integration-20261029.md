# VW T2 coding handoff pickup — 29 October 2026

**Historical offline integration record.** The user subsequently authorized a
native smoke test and quick Deck delivery. See the [current native/Deck
record](vw-t2-native-deck-20261029.md); statements below describe the first offline
commit and are superseded by that follow-up where indicated.
The user directed this session to the coding handoff at the end of
“Find Free Models for the Mod.” Its final user request and handoff were read
directly; asset preparation was pushed there as `dc4b889`. This pass implemented
the receiving project's first vehicle integration using its current code.

## Scope and artifacts

The staged companion mod is [previews/VWT2](../previews/VWT2/README.md), ID
`CamperVanUI_T2Preview`, script `Base.CVUIVWT2`. It requires CamperVanUI and
uses its existing facilities. It is deliberately outside the primary `common/`
and `42/` deployment roots. Neither normal Mac/Deck payloads nor mod lists,
saves, live Blender or game processes were changed. There was no notification
to other sessions. Concurrent COD-196 changes were preserved and committed by
their owning session; this work does not claim their native acceptance.

Source: `RVInteriorRepair/.local/vw-t2-20261028/T2_Game_Assets_20261028_R2/`.
READY SHA-256:
`fbe82cb1ddab613145620e7cde81904e92a913d35205f3d17c66ce57b4b34c5f`.
Accepted high-detail master SHA-256:
`8fb14c8af29d02ad91f640d76c02752d6062f877b1ba7619447af6bcd331b539`.
The original READY/master were read only. The derived source is
`.local/t2-integration/native-awning-r1/T2_Native_Source.blend` in this project.
No new visual design or source topology reduction was introduced beyond the
equivalent awning rig simplification.

## Implemented contracts

The vehicle registers twenty render parts, eight independent panes and four
measured wheels. A private copy of the installed vanilla Van definition serves
as a named template, preserving its native mechanical/keys/engine contracts
without assuming a `Van` vehicle-template alias. The stable cab order is
FrontLeft 0 / FrontRight 1; the fixed rear camper position is 2 and uses the
existing zero-weight/zero-capacity marker. Sliding door entry, cargo, the camper
profile and empty equipment mounts reuse existing native/server paths.

Each moving leaf uses one Closing take played forwards/backwards, with matching
glass parentage. The native `ModelInfo.getAnimationPlayer()` follows a pane's
parent part; the imported pane/leaf skeletons share that rig. Opened/Closed
bindings hold endpoints after load. Native door state persists the awning's
target, while a transient movement flag blocks driving during its 2.2-second
transition. The installed `BaseVehicle.isOperational()` invokes every part's
`checkOperate` callback, including the awning. Live drive prevention remains an
acceptance item rather than a result of this source inspection.

The server rechecks player/vehicle identity, access, floor, occupancy, locks,
motion and towing. Client-supplied numeric IDs resolve only the current native
object and are never used as durable ownership. Duplicate/busy transitions and
malformed requests are rejected. Towing/external movement requests a stow.
Reload clears the transient flag and retains the target endpoint. The update
registries contain only T2 instances registered by native part init; there are
no global vehicle scans or persistent Java objects.

Glass visibility follows eight actual part/window states with cached changes.
Native mask matrices only address six pane slots, so all glass uses a neutral
mask and separate models. Removing or breaking a pane does not remove its bars.
There is no roll-down or cracked-glass shader in this slice. Native alpha,
glazing visibility after network/model rebuilds and exact animation alignment
still need rendered acceptance.

2k source albedo is unchanged. Native masks are generated from the supplied UV
ownership and semantic lamp roles, using exact zone labels and indexed padding
so dilation cannot invent mixed RGB selectors. Wear is atlas-local and excludes
non-metal materials. The seven texture resources estimate about 60 MiB RGBA8
storage before mipmaps; no VRAM/performance measurement is claimed. The roof
props remain decorative and grant no facilities, free items or capacities.
No armor protection bonus or natural spawn distribution was added.

## Validation completed

- [Native file report](evidence/vw-t2-integration-20261029/native-validation.json):
  actual installed B42 `VehicleScript.Load` resolves **44 parts before camper
  mounts, three passengers, four wheels** and twenty model declarations. All
  twenty FBXs import with finite normals/UVs and valid weights/closed poses;
  largest mesh **50,928 vertices**. The checker manually provisions raw native
  templates and does not prove the full game boot/load order.
- [Awning comparison](evidence/vw-t2-integration-20261029/awning-reduction.json):
  **62 → 55 bones**, seven stationary bones merged into the root, **101 frames**
  compared, **0 m maximum deformation change**. The original 62-bone FBX is
  deliberately rejected by the stricter native shader guard.
- Three negative controls reject incorrect seat count, detached sliding glass
  and the over-budget original awning. Existing source corner references check
  imported positions, UV conversion and normals for the staged FBXs.
- [Host validation](evidence/vw-t2-integration-20261029/host-validation.log): all
  **19 Lua specs** pass, including permission/access rejection, lock/occupancy,
  movement/towing, transition endpoints, reload, eight independent panes,
  reinstall and unload cleanup. Preview Lua syntax is included in the project
  validator. These are simulated engine boundaries, not native gameplay results.

## Next native pass

After explicit sandbox authorization, stage the current main mod and this
separate opt-in preview in the isolated Mac environment. Use a new disposable
save and one manually spawned `Base.CVUIVWT2`; preserve normal saves/mod lists
and the active Deck setup. First verify boot, texture/shader appearance, wheel
handedness/ride height, body/collision footprint and all three entry/exit paths.
Then exercise doors/glass, lights, braking/steering/reverse/loaded cargo, awning
deploy/stow/drive lock/towing, camper installation, cooking/sleep and save/reload.
Compare 2k/4k only if native clarity warrants the larger albedo.

Physical controller, performance and multiplayer require separate evidence.
The current main mod also contains COD-196 UI changes awaiting native acceptance;
do not treat this file-only pass as a NeatUI-removal acceptance result. Keep this
new vehicle off Deck pending its native pass and separate preview delivery.

## Visual evidence

These are the handoff's **actual Blender Cycles renders**, retained to identify
the accepted asset. They are not new game captures or proof of native rendering.

![Accepted prepared exterior](evidence/vw-t2-integration-20261029/source-closed.png)
![Accepted prepared doors and awning](evidence/vw-t2-integration-20261029/source-open.png)
