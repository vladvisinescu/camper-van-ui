# T2 approved original model refinement

The subsequent [window-bar and vent revision](t2-window-bars-vents-20261106.md)
adds thicker outer window perimeters and muted-grey bilateral rear vents to this
same refined original model. Its separately saved `.blend` is the latest review.

6 November 2026. **Current art direction:** refine the approved old model rather
than continue the separate simplified rebuild. The user clarified that the old
model was good and requested its pale window band and heavier rounded front/rear
guards, with body/plating inconsistencies corrected, aligned rust, subtle fading
and optional polygon savings.

The earlier [scratch rebuild](t2-rebuild-render-20261106.md) remains a preserved
study. It is not the current authoring or delivery candidate. All work in this
record stops at an offline Blender review; no game, native loader, deployment,
enabled-list or save access occurred.

## Refine the actual approved source

This revision starts from the retained petrol/beige `T2_Reviewed_Source.blend`.
The original wheels, glass, equipment, rack, detailed generator, LPG bottle,
jerrycan, electrical/medical details and awning remain the approved geometry.
The front and rear guard meshes and their transforms match the original exactly;
the heavier tubing and rounded joints are preserved directly.

The original curved body paint surfaces are separated into actual body panels.
The old overlay plates and their separate washer/rust batches are removed. There
is no second paint skin beneath the replacement panels, and their stand-off is
zero. Necessary panel thickness goes inward. Original body texture coordinates
and sampled custom-normal correspondence are retained; targeted interpolation
adds interior samples where a coarse face would spread edge rust incorrectly.
Maximum measured deviation from the original source surface is 0.474 mm.

The window surround is restored in pale warm ivory, distinct from the darker
beige roof. Petrol paint receives restrained fading and patina in fixed body
coordinates. Broken oxide uses distance in metres to real panel boundaries,
including the wheel arches, rather than the earlier repeated rectangular UV
border. Its edge is feathered and its color varies; there are no free-standing
rust patches hovering over the body.

## Contact and geometry checks

[Saved-scene validation](evidence/t2-original-refinement-20261106/validation.json)
checks 174 reseated body fasteners with 21,152 underside-face samples. Maximum
sampled gap is 0.221 mm, maximum penetration is 0.174 mm, and maximum head-axis
error is 0.028°. All remain within the planned 0.25 mm / 2° gates. Extra washer
subdivision is confined to contact faces that need it on tight original curves.
These are finite surface samples, not a structural or engine-physics result.

Existing support blocks are extended to the exposed original body where removing
the overlays otherwise reveals a gap; the equipment's outer placement stays the
same. Both original guard geometry signatures match. All 40 protected original
source and existing-preview files retain their starting checksums.

The **evaluated Blender source scene** falls from **306,271 to 266,778 triangles**,
a **12.9% reduction**. Savings come from removing redundant overlay construction
and selectively simplifying dense props. The body silhouette, wheels, window
guards, heavy front/rear guards and awning receive no blanket decimation.
Prop reductions retain the original textures and are accepted only below a 2 mm
sampled vertex-to-original-surface threshold; accepted maxima are below 0.66 mm.

These counts use the same evaluated source-scene basis before and after. They
are not directly comparable to the old 189,099-triangle game package or the
separate 64,724-triangle scratch study. Native partitioning, atlas preparation,
import limits and actual performance remain subsequent work.

## Saved artifacts

- [Refined original Blender source](../.local/t2-original-refinement-20261106/T2_Original_Refined_REVIEW.blend).
- [Local source archive](../.local/t2-original-refinement-20261106/T2_Original_Refined_Source.zip).
- [Authoring and verification scripts](../tools/vw-t2/rebuild/README.md).
- [Compact refinement report](evidence/t2-original-refinement-20261106/refinement-summary.json).

The approved original, earlier scratch study and current game payload are
preserved. The new editable source/archive are local and Git-ignored; scripts,
reports and renders are retained in the repository. No commit or push was requested.

## Blender renders

These are actual Blender Cycles renders of the refined **original** model.
Lighting/camera exposure are held fixed for the reduced-lighting paint check.
Source-material appearance does not establish native PZ shader acceptance.

![Approved-model refinement front](evidence/t2-original-refinement-20261106/front.png)

![Approved-model refinement rear](evidence/t2-original-refinement-20261106/rear.png)

![Surface-aligned rust and fasteners](evidence/t2-original-refinement-20261106/detail.png)

![Faded petrol paint in reduced illumination](evidence/t2-original-refinement-20261106/shade.png)
