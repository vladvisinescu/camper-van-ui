# T2 window perimeter bars and rear vents

6 November 2026. The user requested thicker outer window-barricade bars while
keeping the inner horizontal bars, plus slightly darker rear vent panels on both
sides. This is a narrow Blender-only revision of the
[refined approved original model](t2-original-refinement-20261106.md).

## Changes

- Eight outer window perimeters are enlarged from approximately 27 mm to 40 mm
  diameter along their main spans. The original centerline paths and surface
  layout are retained. Weld-junction vertices are retained where displacement
  would invert a triangle; the connected meshes remain manifold.
- Visible horizontal-bar core vertices keep their exact original coordinates.
  Their thickness and spacing remain the same; shared welded connections meet
  the larger perimeter. Perimeter mounting heads follow the enlarged tube surface.
- Both raised rear vent/louver assemblies use the same muted warm-grey material,
  darker than the surrounding warm ivory. Exact original UV-region ownership
  selects 978 faces on each side, without recoloring the windows or body band.
- Frame topology and triangle counts are unchanged. The original body geometry,
  front/rear guards, paint fading, rust, equipment and previous polygon savings
  remain intact.

## Verification

[Saved-scene validation](evidence/t2-window-bars-vents-20261106/validation.json)
compares all eight revised frames with the prior saved source. It checks exact
visible inner-bar core coordinates, unchanged topology, zero inverted triangles
and zero nonmanifold edges. Body coordinates and topology are identical; changed
body material indices are exactly the selected vent faces. Protected authoring
sources and the existing game preview retain their starting checksums.

These are source checks and Blender renders. No native export, game, installed
runtime, save, enabled list or Steam Deck operation occurred. The previous sources
remain preserved and this revision is saved separately.

## Artifacts

- [Current Blender review](../.local/t2-window-bars-vents-20261106/T2_Window_Bars_Vents_REVIEW.blend).
- [Local source archive](../.local/t2-window-bars-vents-20261106/T2_Window_Bars_Vents_Source.zip).
- [Change summary](evidence/t2-window-bars-vents-20261106/summary.json).
- Authoring: `tools/vw-t2/rebuild/window-bars-vents.py`, independent saved-scene
  verification: `verify-window-bars-vents.py`, rendering: `render-window-bars-vents.py`.

Editable source/archive are Git-ignored local artifacts; the scripts, evidence
and rendered images remain in the repository. No commit or push was requested.

## Blender Cycles renders

![Overall front](evidence/t2-window-bars-vents-20261106/front.png)

![Overall rear](evidence/t2-window-bars-vents-20261106/rear.png)

![Left rear vent and thicker window perimeters](evidence/t2-window-bars-vents-20261106/vent-left.png)

![Right rear vent and thicker window perimeters](evidence/t2-window-bars-vents-20261106/vent-right.png)
