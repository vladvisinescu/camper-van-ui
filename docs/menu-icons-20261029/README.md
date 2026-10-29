# Original Camper Van UI menu icons — 2026-10-29

Four original icons replace the borrowed textures in the mod's live vehicle
radial entries. The current runtime family is **simplified v2**, following the
user's request to simplify the smaller icons. The detailed first artwork and
first exports are preserved separately.

| Menu entry | Symbol | Shipping texture |
| --- | --- | --- |
| Camper Van UI | Cream/sage camper with one copper cushion | `common/media/textures/CamperVanUI/Menu/camper.png` |
| Enter camper | Top-hinged hatch, bench, step and entry arrow | `common/media/textures/CamperVanUI/Menu/enter.png` |
| Camper equipment | Toolbox and spanner | `common/media/textures/CamperVanUI/Menu/equipment.png` |
| Microwave | Cooking window, bowl and timer knob | `common/media/textures/CamperVanUI/Menu/microwave.png` |

The radial wrapper loads these four namespaced paths directly. Labels,
callbacks, access rules and vanilla menu chaining retain their existing
behavior. There are no stock-art fallbacks. The old unused `Definitions.sections`
metadata is outside the live diorama/menu path and remains unchanged.

## Current simplified family

![Actual exports before and after, including actual 32px icons and enlarged pixels; offline preview](runtime-textures-preview-v2.png)

The built-in image generation tool edited each of the four extracted originals
separately, with true transparent output. Exact prompts are saved in
`simplified-prompts.json`; the generated source PNGs are in
`simplified-masters/`, with pinned hashes in `simplified-source-hashes.json`.
No other mod's artwork was supplied to the generator or copied into the assets.

The new designs reduce the subjects to broad color blocks and stronger outlines:

- Van: solid wheels, plain windows and a single cushion; no grille slats,
  spokes, handles or detailed interior.
- Entry: one bench block, a simple overhead hatch, a copper step and a large
  upward arrow; no layered cabin framing or tire detail.
- Equipment: flat toolbox, one latch, one handle and a bold spanner; no material
  texture or tiny fittings.
- Microwave: one cooking window, one bowl and one knob; no reflections, vents,
  timer markings or bevel layers.

This is **optical sizing**: small artwork gets fewer features and heavier
strokes so its meaning survives reduction. It supersedes the initial choice to
use only resized copies of the detailed artwork. The large originals remain
unchanged as reference material.

The exporter normalizes alpha noise at the extremes: below 8/255 becomes fully
transparent and above 247/255 becomes fully opaque. It fits each symbol proportionally onto a
32×32 logical pixel grid with one pixel of clear padding. Nearest-neighbor
resampling doubles that grid to a 64×64 RGBA shipping texture, producing crisp
2×2 pixel blocks without a smoothing filter. The preview's 32px row uses those
same logical pixels; the enlarged row magnifies them without interpolation.
Native game filtering and appearance still require a separate visual check.

Rebuild the current textures with a development Python containing Pillow:

```sh
python3 tools/menu-icons/export.py
```

Pillow is an authoring dependency only. The game uses its normal texture loader,
with no added runtime dependency. `textures.json` records the current sources,
bounds, export method and runtime hashes.

## Preserved first version

- `camper-menu-icons-concept-v1.png`: original 2172×724 concept board.
- `prompt.txt`: exact first generation prompt.
- `masters/`: extracted detailed symbols; their RGB matched the board exactly.
- `runtime-v1/`: first four 64px textures, manifest and contact sheet.
- `runtime-textures-preview.png`: initial detailed export preview.

The RV reference chat, “Design RV menu icons”, informed the initial audit and
export process. This family uses its own camper body, rear access, toolbox and
appliance motifs rather than that project's freestanding doors and key tags.

The first version removed the connected exterior blue-charcoal presentation
backdrop and resized the detailed source pixels proportionally with
premultiplied-alpha Lanczos. To explicitly restore that historical runtime
version, run `python3 tools/menu-icons/export.py --detailed`. The default always
exports simplified v2.

## Verification and delivery

The initial implementation passed `./scripts/validate.sh`, including Lua syntax
and the full existing host spec suite. The radial fixture verifies the four
owned texture paths alongside its existing access and open/close checks.

For the simplified revision, the focused radial fixture passed again. Asset
checks verified all four current source/runtime hashes, 64×64 RGBA dimensions,
transparent two-pixel borders, opaque interior pixels, exact 2×2 logical pixel
blocks, and a difference from each first export. Python syntax and
`git diff --check` passed. Both export previews were inspected at their actual
small sizes and under pixel magnification.

Native Mac rendering, physical controller and Deck appearance remain unverified.

## Approved Deck delivery

After reviewing simplified v2, the user explicitly requested “push all” and a
Deck sync. This authorizes this icon delivery over the earlier deployment
deferral. The existing `scripts/deploy-steamdeck.sh` completed successfully;
its output is saved in `deck-sync.log`.

Both `common/` and `42/` have checksum parity at the established active Proton
destination. The preflight dry run showed only the radial icon references and
four new textures differed. CamperVanUI was already enabled, and the global
enabled-mod list's SHA-256 stayed unchanged across delivery. The opt-in T2
preview is outside this script's payload and was not touched. No game was
launched or controlled and no gameplay save was changed.

The full host validator and icon asset checks passed again before delivery.
The icon implementation, authoring sources, prompts, previews and delivery
record are included in the requested repository push. Separate pending shared
MCP evidence is committed independently; it does not certify these icons in
game.
