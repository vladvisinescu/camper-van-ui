# T2 petrol blue, beige roof and darker bars — 3 November 2026

The user selected petrol blue with a warm grey roof, then requested a darker
beige roof, approved the preview and explicitly requested Deck delivery. The
same request included two personal day/night neighbourhood wallpapers; those
are separate AI-generated artwork, not game assets or native test evidence.

## Delivered appearance

- Intact armor paint is petrol blue; existing rust, chips, scuffs and seam grime
  remain. Frozen boundary-distance fields from the preceding grunge pass remain.
- Roof paint is darker warm beige. Original UV-region masks limit the new body
  colors to painted bodywork; original optics, glass, wheels and trim are retained.
- All 107 uses of the former graphite material use matte charcoal painted steel
  in the source. The runtime appearance base is now RGB 0.125/0.135/0.145 rather
  than 0.25/0.27/0.29, with the established bounded variation/contact shading.
  The final atlas was measured independently against the previous delivery.
- The 2.0 m rack, fitted feet, taupe enamel box, straps, closed/animated awning,
  flashing, connected guards and exterior-only gameplay scope remain unchanged.

## Authoring fixes

Two real rebuild failures were corrected before deployment. Material preparation
now skips replaced material datablocks without an actual mesh user. The atlas
baker reacquires `GameUV` by name after smart-project's edit/object mode switch:
Blender 5.1.2 rebuilt CustomData and the retained RNA handle aliased the unrelated
`T2_Grunge_EdgeDistance` field. The stale handle reported 108,919 entries and a
false negative UV range; the actual GameUV had 374,192 loops, all within [0,1].
The strict UV guard remains unchanged. The same prepared input then completed
the bake and downstream source/native checks. Neither correction changes
gameplay or silently accepts out-of-range UVs.

## Validation and delivery

- Full host Lua syntax/regression suite passes after packaging.
- Independent source surface-area, UV/normal, door recovery, 101-frame awning
  and rejected 20 mm cloth corruption checks pass.
- All 20 models pass the actual installed B42.21 importer/VehicleScript loader,
  corner/UV/normal correspondence, floor/shell and seven corruption controls.
- Largest native mesh: 59,390 vertices, under 65,000;
  native awning: 55 bones, under the stock shader's 60 limit.
- Independent atlas checks pass for 18 hardware owners and reject whitened bars.
  All 17 dark representative groups are substantially darker
  than the previous delivered atlas; the silver cassette remains distinct.
- A Blender texture-only preview was inspected on the exported geometry. This
  is not an in-game capture or a new runtime/performance acceptance claim.
- Game-closed process preflight passed. Scoped T2 common/ and 42/ deployment
  verified checksum parity; the preview was already globally enabled.
  Four recorded save-mod-list/settings hashes remain unchanged. No game launch
  or save/enabled-list modification was performed.

## Retained inputs

The packed approved review, asset stages, awning, AO, native checks, previous
payload backup and exact rebuild/package scripts are retained under
`.local/t2-petrol-beige-20261103/`. Git excludes those large editable inputs;
they require separate backup. The frozen original review is not overwritten.

Use `petrol-beige-20261103.lock.json` and
`petrol-appearance-20261103.lock.json` with the matching retained READY/4K atlas/
contact AO. The seven-stage `prepare-metal-review.py` workflow, awning reduction
and current measured integration reference remain the established rebuild route.
Run `check-native.py` with the original stale-2K negative control and the same
appearance/AO pair; run `check-metal-materials.py` on the delivered runtime PNG.

## Visual review

Actual approved Blender source render:
![Approved petrol/beige source](evidence/t2-petrol-beige-20261103/approved-source.png)

Blender preview of the delivered game texture:
![Final texture preview](evidence/t2-petrol-beige-20261103/final-texture-preview.png)
