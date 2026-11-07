# T2 Blender authoring reviews

## Approved game conversion

The user subsequently approved the game version. `../prepare-refined-game.py`
adapts the final window-bar/vent review to the retained native pipeline, restoring
original region ownership by exact face geometry and explicitly assigning the
new curved body skins and fitted fasteners. It preserves edge-distance fields
until baking and does not reuse removed overlay indices.

`verify-game-fasteners.py` independently compares the final READY's evaluated
fastener surfaces and retained vertices with the approved review, and verifies
that every head/washer pair shares one native part. See the
[conversion record](../../../docs/t2-game-refinement-20261106.md) for the source
pin, artifact locations, actual polygon counts and validation evidence.

## Latest window bars and vents revision

`window-bars-vents.py` starts from the saved original-model refinement, enlarges
only the eight window perimeters using their retained original paths, and changes
only the original rear-vent regions to warm grey. Visible horizontal cores retain
their coordinates; topology is unchanged. `verify-window-bars-vents.py` compares
the saved result against the prior source. `render-window-bars-vents.py` renders
front, rear and both vent details.

```sh
/Applications/Blender.app/Contents/MacOS/Blender \
  --background --factory-startup --disable-autoexec --threads 8 \
  .local/t2-original-refinement-20261106/T2_Original_Refined_REVIEW.blend \
  --python-exit-code 1 \
  --python tools/vw-t2/rebuild/window-bars-vents.py \
  --python tools/vw-t2/rebuild/verify-window-bars-vents.py \
  --python tools/vw-t2/rebuild/render-window-bars-vents.py
```

Latest source: `.local/t2-window-bars-vents-20261106/T2_Window_Bars_Vents_REVIEW.blend`.
See the [review and validation record](../../../docs/t2-window-bars-vents-20261106.md).
Those authoring commands remain Blender-only; the separately authorized native
conversion is documented above.

## Current approved original refinement

The user clarified that the original model should be refined, retaining its
shape, detailed equipment and heavy rounded guards. The earlier scratch builder
below is a preserved study and is not the current candidate.

`refine-original.py` derives actual body panels from the original curved paint
surfaces, removes overlay plates, restores the ivory window band, creates metric
edge-driven rust and restrained fading, reseats fasteners, refits supports, and
optionally simplifies only dense props. `verify-original.py` reopens the saved
scene and checks contact, guard signatures and protected source/payload hashes.
`render-original.py` makes front, rear, detail and reduced-lighting renders.

```sh
/Applications/Blender.app/Contents/MacOS/Blender \
  --background --factory-startup --disable-autoexec --threads 8 \
  .local/t2-petrol-beige-20261103/T2_Reviewed_Source.blend \
  --python-exit-code 1 \
  --python tools/vw-t2/rebuild/refine-original.py \
  --python tools/vw-t2/rebuild/verify-original.py \
  --python tools/vw-t2/rebuild/render-original.py
```

Current source: `.local/t2-original-refinement-20261106/T2_Original_Refined_REVIEW.blend`.
See the [current review record](../../../docs/t2-original-refinement-20261106.md).
No native export, game access or deployment is part of this authoring workflow.

## Earlier scratch rebuild study

These tools create a new editable T2 **Blender review**, independently of the
existing mod payload. They do not export FBXs, run a native game loader, access
the game, install anything or deploy to the Deck. Stop at the rendered review
unless the user subsequently authorizes the next stage.

Use a separate background Blender process with factory startup and automatic
script execution disabled. Do not run the builder in the user's live Blender.

- `inspect-source.py` reads the retained petrol/beige review for component
  measurements and records protected-source/payload checksums. It imports no
  geometry into the rebuilt scene.
- `build-review.py` starts from an empty scene and authors the integrated body,
  roof, doors, glass, wheels, fittings, cargo, guards and articulated awning.
  All materials are editable Blender nodes; there are no external image files.
- `verify-review.py` reopens the saved `.blend` and independently samples washer
  underside faces against their support triangles at four animation states. It
  checks head orientation, eight panes and baseline preservation.
- `render-review.py` renders the saved scene. Default views are front overall,
  rear with awning extended, fastener detail and reduced lighting. `doors-open`
  is another supported view; `--draft` writes smaller previews locally.

From the repository root, after the source inventory exists:

```sh
/Applications/Blender.app/Contents/MacOS/Blender \
  --background --factory-startup --disable-autoexec --threads 8 \
  --python-exit-code 1 \
  --python tools/vw-t2/rebuild/build-review.py \
  --python tools/vw-t2/rebuild/verify-review.py \
  --python tools/vw-t2/rebuild/render-review.py \
  -- front-overall rear-extended fastener-detail front-shade doors-open
```

Editable source: `.local/t2-rebuild-20261106/T2_Rebuilt_Review.blend`.
Frames 1/121 are stowed, 31 opens the leaves, and 61 extends the awning.
Door pivots, object animation and canopy shape keys remain editable. Native
skeletal conversion, `GameUV` atlasing, stock-shader texture generation and
runtime acceptance have not been performed. `ReviewUV` currently supplies local
material controls, rather than a delivery atlas.

The scene's evaluated triangle count includes inward panel thickness, tiny
fittings and registration lettering, excluding only the studio. It is a Blender
cost measurement, not an imported vertex count or a performance result. The
source contains many separate editable objects; runtime partitioning remains
future work.

See the [render record](../../../docs/t2-rebuild-render-20261106.md) for results
and actual Blender renders. Large/editable files under `.local/` are ignored by
Git; preserve the saved source/archive independently of a repository clone.
