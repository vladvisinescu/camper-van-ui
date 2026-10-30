# T2 runtime appearance pass — 2026-10-30

## Confirmed delivery

The user subsequently requested another sync attempt. It completed successfully:
both `common/` and `42/` checksum parity verified, and the preview was already
globally enabled. No mod/save lists were changed and no game was launched.
See `evidence/vw-t2-appearance-20261030/deck-sync-success.log`. Actual Deck
appearance remains for user review; changes remain uncommitted/unpushed.

## Scope and initial delivery attempts

The user approved the proposed PZ appearance improvements, requested dark-gray
front/rear bars (not black), and confirmed the previous plating looks good.
The validated update is staged in `previews/VWT2`. The first Deck sync attempt
stopped at **Game running: defer T2 synchronization**, before backing up or
replacing files. The user was asked to save and quit. A later bounded retry could not reach Deck SSH (connection timed out). Both
attempts stopped during preflight; the updated texture has not been transferred.
No game was stopped, launched, loaded or modified by this pass. Main common/42 gameplay is unchanged.

## Worthwhile changes retained

- Short-range 120 mm ambient occlusion (AO), baked in Blender with 32 samples,
  gently adds contact shading around fixed fittings and recesses. Fixed body,
  exterior and roof hardware share occlusion. Each moving door/hatch is baked
  independently. Studio floor, glass, rotating wheels and deforming awning are
  excluded; no cast sunlight or closed-door shadow is baked onto the body.
- Bright paint gets a restrained highlight roll-off. Glass receives a subtle
  cool-gray tone while retaining its alpha. The blue armor keeps its hue and
  shape, with restrained contact shading and contrast.
- Front/rear bumper guards and lamp cages use graphite gray. Source ownership
  selects these pieces; roof rack, window guards and bolt finishes are not
  recolored. Target base is RGB `(64,69,74)` with surface variation; the actual
  selected-pixel mean is approximately `(52,56,60)`, above black.
- Runtime texture stays 2048². No new model, shader, normal-map dependency or
  recurring gameplay code was added. Higher resolution was not needed for
  this bounded readability pass.

## Validation and limits

All 20 host Lua specs, authoring-tool syntax and whitespace checks passed.
The installed B42 importer and actual VehicleScript loader pass all 20 FBXs
and the existing seven corruption controls with the enhanced atlas included
in the independent box-filter reference. Source/UV/animation hashes are unchanged.

`check-appearance.py` independently compares the actual delivered PNG and
manifest with the preceding payload: only `CVUIT2.png` changes; all 20 model
hashes, alpha, lamp/mask/damage/rust images, wheel/cloth/decal texels and the
blackout-shell gutter are unchanged. It protects 166,600 texels and rejects
injected alpha and headlight-pixel mutations. Decoded texture storage remains
62,915,584 bytes before mipmaps; triangle/bone counts are unchanged.

The before/after PNGs are **Blender comparisons at 1280×800**, with stepped
diffuse lighting and studio PBR reflections disabled. They are a useful
texture comparison, not an in-game screenshot or a simulation of every PZ
lighting/reflection setting. Actual Deck appearance/performance needs game review.

## Artifacts and reproduction

- Editable packed review: `.local/t2-appearance-20261030/T2_Runtime_Appearance_REVIEW.blend`.
- Original master and READY remain unchanged; the builder still uses the pinned
  READY from `.local/t2-deck-prep-20261030/pipeline/assets/`.
- `bake-contact-ao.py` creates the AO input; `appearance.py` applies the
  source-locked material treatment. `appearance-20261030.lock.json` records
  exact input hashes and settings. AO is authoring input, not a shipped map.
- The builder takes `--appearance-lock tools/vw-t2/appearance-20261030.lock.json`
  and `--contact-ao docs/evidence/vw-t2-appearance-20261030/contact-ao-4k.png`, in
  addition to the existing exterior source lock. `check-native.py` takes the
  appearance lock and AO path after the known-stale PNG argument.
- Logs and prior PNG/manifest backup are in `.local/t2-appearance-20261030/`.
  Evidence and runtime invariant results are in the directory linked below.

![Before — simplified Blender texture preview](evidence/vw-t2-appearance-20261030/before-stepped-preview.png)
![After — simplified Blender texture preview](evidence/vw-t2-appearance-20261030/after-stepped-preview.png)
