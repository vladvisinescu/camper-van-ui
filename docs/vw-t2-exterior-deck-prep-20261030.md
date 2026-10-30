# T2 plating, sparse lamp cages and antenna — Deck preparation

## Subsequent authorized Deck sync

The user then confirmed the Deck was awake and explicitly authorized sync.
`scripts/deploy-t2-steamdeck.sh` completed successfully: both `common/` and
`42/` checksum parity verified. The preview was already globally enabled.
The script retained mod/save lists and did not launch a game. Its preflight
refused running games and backed up the existing preview before transfer.
See `evidence/vw-t2-exterior-20261030/deck-sync.log`. Deck rendered appearance
and performance still need runtime review; local changes are uncommitted.

## Preparation result and scope

The user requested wraparound plating, sparse light cages suitable for Deck
rendering, then moving the antenna onto the rear work light and preparing the
Deck sync. The existing plating was explicitly approved. This session prepared
and verified the updated opt-in `previews/VWT2` payload locally. **No Deck SSH,
transfer, mod-list/save change, game launch or native visual acceptance occurred.**
Main `common/` and `42/` gameplay files remain unchanged. No commit/push was made. The subsequent transfer is recorded above.

## Exterior

- Curved 8 mm blue front/rear plating, 18 mm body stand-off, with apertures
  around independently measured headlight bezels, indicators and rear lamps.
  Front cooling grille, number plates and rear hatch seam remain clear.
- Six lamp cages: circular headlight rims, rectangular indicator/rear guards.
  Headlights/rear lamps have three internal bars; indicators have one. Bars
  are 12–15 mm diameter with 30 mm minimum clearance in front of the measured
  lens plane. Rear cages follow the corner slope. No wire mesh was added.
- All seven antenna meshes moved together by `(0.550, 0.225, 0.058)` metres.
  The foot is centered at `(0, 1.755, 2.239)` m, above the rear work-light visor
  on an 8 mm mounting saddle. The work light remains decorative.

The original accepted master and original READY remain untouched. Editable
review: `.local/t2-deck-prep-20261030/T2_Plating_Cages_Antenna_REVIEW.blend`.
Derived game source and packed textures:
`.local/t2-deck-prep-20261030/pipeline/assets/T2_Game_Source_READY.blend`.

## Export and checks

A fresh shared atlas was baked using the established upstream tools read-only.
Runtime maps are derived from the matching 4K tier at 2K, retaining native
texture origin, lamp selectors, rust/damage and opaque-black floor/shell texel.
The explicit `tools/vw-t2/exterior-20261030.lock.json` pins this derivative;
the builder's original pins remain the default.

Fixed plating joins the body, and cages join exterior hardware, spreading the
new geometry across existing meshes. The central upper rear trim and its
fasteners follow the animated hatch. No new model slots or bones were added.
The 55-bone awning reduction compared 101 frames with zero deformation change.

- `scripts/validate.sh`: all 20 host Lua specs passed; Python tools parse.
- Installed B42 importer and actual VehicleScript loader: all 20 FBXs passed.
- Maximum imported vertices per mesh: **58,242**, below 65,000; maximum bones: 55.
- Atlas mean error against independent box downsample: 0.520/255; strongly
  different pixels: 0.0472%. All seven corruption controls rejected.
- Rendered triangles: **177,219** versus the prior 140,514 including shell;
  texture decoded RGBA8 storage is unchanged at 62,915,584 bytes before mipmaps.
  This is a geometry increase, not a measured Deck frame-rate result.

Evidence is in `docs/evidence/vw-t2-exterior-20261030/`; detailed process logs
remain in `.local/t2-deck-prep-20261030/`. Native/Deck light rendering, hatch
appearance, performance and other previously open acceptance require game review.

## Prepared sync

Package: `.local/t2-deck-prep-20261030/CamperVanUI_T2Preview-20261030.tar.gz`.
Its 34 files contain only `CamperVanUI_T2Preview/common/` and `42/`; every
archive entry was read back and checksum-compared with the staged payload.
No test helper is included. Exact package SHA-256 and file hashes are recorded
in `.local/t2-deck-prep-20261030/sync-ready.json`; compact metadata is in evidence.
The previous preview is backed up locally in `previous-preview.tar.gz`.

The existing `scripts/deploy-t2-steamdeck.sh` is the prepared transfer route.
It backs up the previous Deck preview, refuses a running game, syncs only this
opt-in preview's common/42 directories and verifies checksum parity. It does
not launch the game or edit mod/save lists. It was subsequently run successfully after the user explicitly authorized transfer; see the section at the top.

## Actual Blender Cycles renders

![Rear overall](evidence/vw-t2-exterior-20261030/rear-antenna-overall.png)
![Antenna on work-light housing](evidence/vw-t2-exterior-20261030/antenna-worklight-detail.png)
