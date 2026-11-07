# T2 plating sharpness comparison — 3 November 2026

The user authorized the proposed comparison on copies: the current 2K texture,
a fresh 4K panel bake on the existing atlas, and a 2K version giving the selected
front panel more UV space. No deployment, native game launch or original-art
modification was performed.

## Three variants

| Case | Color map | Selected plate allocation | Color-map storage |
| --- | --- | --- | --- |
| A | Delivered 2048² | About 68 px across | 16 MiB |
| B | 4096², existing UVs | About 136 px across | 64 MiB |
| C | 2048², reallocated UVs | 252 px across | 16 MiB |

Storage is uncompressed RGBA8 for the color map alone, before mipmaps; it is not
measured VRAM or a performance result. B adds 48 MiB by that calculation without
increasing the other maps. C keeps the texture dimensions unchanged.

B freshly bakes the exact `T2 kit | Front | fitted plate 1.2` from its retained
source shader at 4K and combines it with the remaining matching retained 4K
atlas. It uses the current appearance/AO treatment at the new resolution. C
freshly bakes the same source shader into a larger front-face allocation, with
the same Armor AO/contrast treatment. No new weathering, sharpening, neural
upscaling or PBR reflection/normal-detail enhancement is used.

## UV experiment

The original outward surface measures about 92 texture pixels per metre at 2K.
C projects its visible front faces into a reserved 252×295-pixel slot within the
right-hand 256-pixel strip of a 2K atlas. Its nominal horizontal density is
342 pixels/metre, approximately 3.7 times the original. The other UVs and their
bitmap content compact horizontally to 87.5% of their previous width. This is
a deliberately simple allocation experiment, not a production atlas pack.

The retained source shader contains real detail that was lost in the small
allocation: chipped boundaries and rust fragments resolve in both new bakes.
B also sharpens the original vents, license plate and other body surfaces.
C isolates the panel improvement; its license plate remains at the original
detail budget. A production repack should prioritize those visible features
and recover space from less important/repeated hardware.

## Verification

- All 68 protected source, previous-study and deployable files retain their hashes.
- Source panel/world-coordinate correspondence is exact (zero error).
- Positions and corner normals match across all three render variants.
- Identical cameras, diffuse lighting, linear filtering, exposure and resolution.
- Same parked/stowed READY snapshot; no geometry, animation or gameplay changes.
- 266 native-source front triangles receive the denser allocation in C.

See [verification](evidence/t2-texture-density-20261103/verification.json),
[atlas measurements](evidence/t2-texture-density-20261103/atlas-study.json) and
[render geometry checks](evidence/t2-texture-density-20261103/render-verification.json).

These are Blender texture-only renders, not in-game captures. C has not been
packaged for PZ: its native mask/light/wear maps and exported model UVs would all
need coordinated remapping and validation. B likewise needs a separately scoped
native shader/performance check before any delivery. Original Mac/Deck payloads,
enabled lists and saves remain untouched.

## Editable artifacts and reproduction

Study inputs, fresh bakes, atlases, all six full-resolution renders and scripts
are retained in `.local/t2-texture-density-20261103/` (Git-ignored):

- `T2_Panel_DenseUV_Source.blend`: source-material bake copy, with packed new bakes.
- `T2_DenseUV_Comparison.blend`: dense-UV READY comparison copy and render setup.
- `A-current-2k.png`, `B-fresh-4k-existing-uv.png`, `C-fresh-2k-dense-uv.png`.
- `bake-panel.py`, `compose-variants.py`, `render-study.py`, `present-and-verify.py`.

`bake-panel.py` starts from the retained petrol/beige `T2_Atlased.blend`, transfers
the exact owner-290 chart to its matching `T2_Prepared_Bake.blend` source object,
and bakes only that object. `compose-variants.py` applies the pinned appearance
treatment and transports existing low-frequency contact AO into the dense slot.
`render-study.py` starts from the same retained `T2_Game_Source_READY.blend` and
asserts geometry/normal invariance. Use background Blender with factory startup,
automatic scripts disabled and four threads. The Pillow/numpy helpers used
`PYTHONPATH=/private/tmp/t2-python-deps` in this session.

Git retains the review evidence and record, not the large editable sources.
No commit or push was requested.

## Visual comparison

![Three-way front panel comparison](evidence/t2-texture-density-20261103/three-way-panel-comparison.png)

![Three-way overall comparison](evidence/t2-texture-density-20261103/three-way-overall-comparison.png)
