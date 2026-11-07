# T2 rebuilt model Blender review

**Superseded art study:** the user subsequently clarified that the approved old
model should be refined, preserving its forms and detailed equipment. Continue
from the [original-model refinement](t2-original-refinement-20261106.md), not this
simplified scratch model. This source and its renders remain preserved for reference.

6 November 2026. The user authorized rebuilding through Blender rendering and
explicitly required stopping before game work. This record covers the new
authoring scene and its offline checks. No game/native loader, installed runtime,
enabled list, save or Deck deployment was used. The live Blender scene was left
alone; construction and rendering used separate background Blender processes.

## New construction

The former plating now defines the actual outer body panels. There is no original
vehicle mesh under it. New panel surfaces include inward thickness, door/window
returns, roof, wheel-arch openings, enclosure and a simple cab. Panel seams are
construction boundaries, rather than edges of overlays suspended above a shell.

The vehicle, wheels, guards, roof rack/cargo, electrical/medical details and awning
were authored afresh from parameters. The retained source supplied measurements
and design references only. Petrol-blue paint is lighter, with localized chips
and oxide at panel boundaries. Beige roof, charcoal hardware and the current
cargo layout remain the visual direction.

There are 144 body fastener locations. Each washer underside fits its actual
support triangles and each hex-head axis follows the mounting normal. Rack pads
also follow the new roof surface. The animated source keeps eight independent
panes, hinged leaves, a sliding door and an extending/folding awning. All visible
roof equipment remains decorative.

## Verification and limits

The [saved-scene report](evidence/t2-rebuild-20261106/review-validation.json)
samples all 144 washer locations at frames 1, 31, 61 and 121: **36,864 surface
samples** across the stowed, doors-open and awning animation states. Sampled gaps,
penetration and fastener axis error are checked against the planned 0.25 mm / 2°
tolerances. Maximum sampled gap is 0.0014 mm, maximum intersection 0.0693 mm,
and maximum axis error 0.0271°. This is finite mesh-contact sampling, not mechanical
certification.
All 42 protected retained-source and existing-preview files match their starting
checksums. The old layered body is not present in the new scene.

The [build summary](evidence/t2-rebuild-20261106/build-summary.json) records the
evaluated authoring cost, components, materials and animation states: **64,724
triangles** across 813 editable mesh/text objects. This is near the proposed
60k-triangle target; it is not a native imported-vertex or
performance measurement. The studio is excluded from the count.

The scene uses editable Blender materials, local `ReviewUV` coordinates, object
animation and canopy shape keys. Native skeletal conversion, a packed `GameUV`
atlas, stock-shader texture outputs and vehicle integration remain future work.
No native appearance, collision, persistence or performance result is claimed for
this replacement. Current delivered game assets remain unchanged.

## Editable source and reproduction

- [Saved Blender source](../.local/t2-rebuild-20261106/T2_Rebuilt_Review.blend).
- [Local source archive](../.local/t2-rebuild-20261106/T2_Rebuilt_Review_Source.zip)
  includes the saved scene, authoring scripts and measurement/build records.
- [Authoring tools](../tools/vw-t2/rebuild/README.md), including builder, independent
  contact verification and render commands.
- `.local/t2-rebuild-20261106/reference-measurements.json` retains the component
  inventory. `protected-before.json` retains the baseline hashes.
- Frames 1/121: stowed; frame 31: leaves open; frame 61: awning extended.

The source and its local archive require separate backup because `.local/` is
ignored. The repository retains the authoring scripts, compact evidence and
renders. No commit or push was requested.

## Blender renders

All images below are **actual Blender Cycles renders**, using the new geometry
and materials. They are not in-game captures or AI-generated concept images.
The reduced-lighting view keeps camera/exposure fixed while lowering illumination;
it is a source-material review, not proof of the native PZ shader's appearance.

![Rebuilt T2 overall](evidence/t2-rebuild-20261106/front-overall.png)

![Fitted body fasteners](evidence/t2-rebuild-20261106/fastener-detail.png)

![Rear kit and extended awning](evidence/t2-rebuild-20261106/rear-extended.png)

![Petrol blue under reduced lighting](evidence/t2-rebuild-20261106/front-shade.png)

![New leaves open in Blender](evidence/t2-rebuild-20261106/doors-open.png)
