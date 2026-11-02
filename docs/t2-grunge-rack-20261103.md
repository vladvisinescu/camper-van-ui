# T2 grunge, shorter rack and dark enamel — 3 November 2026

The user approved the grungier blue plating, requested another rack shortening,
selected aged enamel for the roof box, then explicitly requested a darker finish
and Deck delivery. This changes only the opt-in T2 exterior assets.

## Delivered

- All 15 blue armor panels retain the original blue texture beneath patchy
  paint loss, edge chips, oxide, seam dirt, road film and runoff streaks.
  Purchased Style Mat scuff/roughness/height maps contribute baked detail.
- The empty rack front is trimmed another 700 mm: nominal length 2.70 → 2.00 m.
  Full-thickness front rails are welded into the closed manifold skeleton;
  the leading foot pair is refitted to the solid curved roof. Cargo is unmoved.
- The roof chest uses dark weathered taupe enamel, chipped steel edges and
  restrained rust; brown straps and graphite clasps remain.
- Connected guards, closer articulated awning, roof flashing and seal remain.
  Exterior-only vehicle identity and gameplay behavior are unchanged.

## Conversion and validation

The rejected first conversion dissolved vertices carrying the procedural
boundary-distance attribute and spread speckled edge wear across panels.
`tools/vw-t2/freeze-armor-weathering.py` rasterizes each original panel's field
into a packed 1024-square scalar EXR before simplification. The field is sampled
in explicit original object coordinates, so it survives joins and low-poly
optimization without adding runtime geometry or image files. The accepted bake
was visually inspected after conversion. Material names retain `blue_metal_plate`
for the existing semantic Armor role.

The raw PBR albedo bake is pale on highly metallic hardware. The separately
pinned appearance pass restores the established graphite albedo. The final
runtime PNG passes independent color/alpha checks for 18 hardware owners,
including rejection of deliberately whitened bars. A texture-only Blender
preview confirms the final PNG on the exported geometry; it is not a game capture.

- Host Lua validation and regression suite pass after packaging.
- Independent source checks pass: 101 awning frames, cloth error under 2.5 mm,
  rigid/closed-leaf recovery, protected original body/wheel/glass surface area,
  and rejected 20 mm cloth corruption.
- Installed B42.21 importer and VehicleScript loader pass all 20 delivered FBXs,
  sampled corner/normal/UV checks, aligned 2K atlas and floor/shell checks.
- Largest imported mesh: 59,390 vertices, below 65,000; native awning: 55 bones.
- All seven native/script/atlas corruption controls pass.

This is source, file/import and visual texture verification. No new in-game
appearance, driving or performance acceptance is claimed; COD-219 remains separate.

## Retained inputs and reproduction

Canonical local review copies and stage outputs are retained under
`.local/t2-grunge-rack-20261103/`. `T2_Reviewed_Source.blend` is the editable
attribute-based review; `T2_Frozen_Grunge_Source.blend` is the packed bake input.
Accepted stages are under `v2/assets`, `v2/awning` and `v2/ao`. Earlier scratch
stages in the sibling RVInteriorRepair workspace are not deployment inputs.
These ignored inputs need separate backup; Git retains runtime assets/evidence.

`grunge-rack-20261103.lock.json` pins the frozen review, READY and 4K atlases;
`appearance-20261103.lock.json` pins the same READY/atlases, contact AO and
established graphite treatment. Use the retained seven-stage
`prepare-metal-review.py` workflow documented in the preceding metal/roof record.
Generate the integration reference from current `rigs.json` part/wheel/animation
rows and totals, retaining the original measured coordinate/clip conventions;
carry forward unchanged attribution/provenance. Reduce the awning and bake AO
from that exact READY, then supply both new locks and matching AO to
`build-preview.py`. The retained rebuild/package scripts record the exact run.

## Deck delivery

User confirmed saved/quit; process preflight independently confirmed closure.
`scripts/deploy-t2-steamdeck.sh` synchronized only the exact T2 preview common/
and 42/ directories and verified both with checksum dry runs. Preview was already
globally enabled. Four recorded save-mod-list/settings hashes are unchanged.
No game launch, save change or enabled-list edit was performed. A recovery copy
of the prior preview is retained locally; no Deck backups were added.

## Visual evidence

Actual Blender source render:
![Dark enamel source](evidence/t2-grunge-rack-20261103/dark-enamel-source.png)

Blender preview of the delivered game texture, without PBR reflections:
![Final runtime texture](evidence/t2-grunge-rack-20261103/final-texture-preview.png)
