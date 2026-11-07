# T2 TextureCraft comparison — 3 November 2026

The user authorized an isolated TextureCraft comparison on a copy: one blue
panel and one roof accessory. This study uses the current petrol-blue/beige T2
and its delivered 2K albedo. It changes no deployable mod files or original art.

## Reviewed study

- Front-center fitted blue plate: broken paint wear along the upper seam and
  boundaries, with existing petrol paint and rust retained.
- Taupe roof box: rubbed enamel rim, short handling scuffs and restrained seam dirt.
- Identical static mesh, UV atlas, camera, lighting and resolution before/after.
  All artistic layers affect base color only; PBR reflection/normal detail is
  not used to exaggerate the comparison.

TextureCraft 0.3.0 performed the weathering, mesh-map baking, project saving,
texture export and final rendering. Background Blender prepared the static
study copy from the pinned READY, with the awning stowed; the original files
were read only. Its existing atlas ownership separates the selected plate,
box and protected remainder into three study mesh parts.

The stock curvature bake spread wear across large low-poly faces. A geometric
edge-distance control map, rasterized on the unchanged UVs, confines the panel's
native TextureCraft chip generator to its boundaries. Geometry masks limit
every weathering layer to the selected parts. The box also uses TextureCraft's
native textured mask brushes. The desktop control channel's displayed textures
lagged command state; final evidence uses synchronous renders from the matching
official TextureCraft CLI, not those preliminary desktop captures.

## Verification and limits

Independent UV raster checks find 28,508 changed texels, all inside the two
selected parts: **zero changed texels outside their UV coverage**. All 42
protected source/payload files retain their original checksums. The before and
after projects contain byte-identical embedded meshes. See
[verification](evidence/t2-texturecraft-20261103/verification.json) and
[project hashes](evidence/t2-texturecraft-20261103/projects.json).

These are offline TextureCraft renders, not in-game captures or new native
acceptance. The imported/exported baseline is not a pixel-identical round trip
of the native PNG; the measured surface RGB mean error is 9.88/255. Both study
states use that same baseline. A future game integration must preserve native
alpha/masks and reconcile color sampling before replacing any runtime texture.
No game launch, Deck access, deployment, enablement or save modification occurred.

The visual gain is modest at whole-vehicle scale. The box benefits more clearly
from controlled edge wear; the panel's seam chips remain visibly limited by the
existing 2K atlas density. This is a review candidate, not a shipped improvement.

## Editable artifacts

Final projects, input snapshot, exports, recipes and logs are retained under
`.local/t2-texturecraft-20261103/` (Git-ignored):

- `T2_TextureCraft_Before.tcraft`
- `T2_TextureCraft_After.tcraft`
- `textures-before-final/T2_Albedo.png`
- `textures-after-final/T2_Albedo.png`
- `finalize-cli.py` and `verify-and-present.py`

Git retains this record and the comparison evidence; editable projects need
separate backup. No commit or push was requested.

## TextureCraft renders

![Matched detail comparison](evidence/t2-texturecraft-20261103/before-after-details.png)

![Matched whole-vehicle comparison](evidence/t2-texturecraft-20261103/before-after-overall.png)
