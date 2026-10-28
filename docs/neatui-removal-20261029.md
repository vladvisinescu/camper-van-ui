# COD-196 — native scrolling and compact inspector

Implemented in source on 2026-10-29, from baseline `f95a24c` / deployed production
`c69d866`. Host checks and offline preview review are complete. Fresh native,
physical controller and Steam Deck acceptance of this replacement remain pending.
The user's current Deck payload, game session and all enabled-mod lists are untouched.

## Implementation

- `Content.lua` now derives from vanilla `ISPanel`. Its Java-backed element is
  instantiated before configuring `setScrollChildren(true)`. The canvas opts in
  to native parent scrolling; its layout Y stays zero. No manual child-delta
  scrolling remains. The scrollbar opts out and the action dock remains a sibling
  in `Window.lua`.
- Native `setYScroll` owns clamping to `[min(0, viewportHeight-contentHeight), 0]`.
  Mouse wheel, scrollbar, reset and arrow/D-pad navigation all use that offset.
  Wheel input moves immediately in 32-pixel increments; inherited NeatUI animation
  state is gone. Oversized rows retain top/down and bottom/up entry and bounded
  reading steps of at most 48 pixels before navigation leaves the row.
- The owned `UI/ScrollBar.lua` uses original primitive drawing in the existing
  14-pixel gutter. A shared thumb calculation drives drawing, track clicks and
  dragging. Pointer capture supports dragging/releasing outside and is cancelled
  on reset, close or disappearance of overflow. Tiny tracks cannot divide by zero.
  This avoids stock ISScrollBar's wider arrow-based geometry and any framework
  textures, vendored code or added framework dependency.
- A stencil (rendering clip) begins in the viewport's `prerender` and ends in
  `render`, surrounding its children without clipping the action dock. Canvas hit
  tests also reject the clipped region, independently of visual clipping.
- Row rebuilds preserve valid offsets. Extent/height changes clamp immediately;
  width setters and native `onResize` recompute wrapping, canvas width and bar
  position. The gutter remains reserved even without overflow, avoiding reflow
  when the scrollbar appears. This does not add a resizable-window interaction.
- `42/mod.info` no longer imports/requires or advertises NeatUI. Leave NeatUI
  installed/enabled for other mods. No gameplay, persistence, server authority,
  cargo/item/resource code, vehicle profile or sprite asset changed.

## User-requested typography and ZomBoy reuse

The user additionally requested reuse of suitable ZomBoy code and a denser,
tidier right inspector. Local adaptations of
`ZomBoy_TerminalWindow.fitTextToWidth` and `setTabAppearance` now provide measured
ellipsis fitting and a button-style state guard. Styling tables are rebuilt only
when a button changes appearance. No ZomBoy require/global or runtime dependency
was added, and ZomBoy's source was not modified.

Inspector headings use `UIFont.Small`, the installed game's semibold UI face;
details keep `UIFont.Code`, a regular mono face. Both inspected font assets have
16-pixel native line height. Text roles distinguish headings, details, missing
states, ready states and amber action requirements without removing state words.
Rows use 8-pixel inner padding, 6-pixel gaps, one pixel of line leading and a
3-pixel heading/detail gap. Summary statuses share the title line only when both
fit; otherwise all text wraps. Eight equipment summaries fit in the 1280x800
fixture, while longer module explanations remain vertically scrollable.

## Host evidence

- `bash scripts/validate.sh`: all **17 host spec files** passed, plus Lua syntax
  checks across common/42/tests/examples/tools. Existing gameplay regressions
  remain in the suite; no new gameplay/API scope is introduced.
- `tests/scroll_spec.lua`: tall-row reading, stable refresh, exactly one transform,
  scrolled clicks, clipping/input bounds, release/reset cancellation, wheel,
  drag/track, resizing, empty/exact-fit content and balanced stencil lifetime.
- `tests/window_spec.lua`: all eight inline summaries fit at 1280x800; action
  dock separation, periodic refresh/selection preservation, compact navigation,
  capture release and existing keyboard/joypad callback behavior pass.
- The offline ISUI boundary no longer supplies framework globals or automatic
  clipping. It models native initialization and both rendering phases; production
  stencil calls must be balanced. Physical input and Java are still simulated.
- `check-native-scroll.lua` replaces `check-framework.lua`. It loads the installed
  B42.21 `ISUIElement.lua`, `ISPanel.lua` and `ISBounds.lua` read-only against a
  small Java boundary. Actual vanilla Lua lifecycle, scroll clamping, native
  resize callback, refresh, capture calls and stencil calls passed. This is host
  integration, not an actual game load or native rendering/input acceptance.
- Static scan: no NeatUI/NIScroll reference in the 38 deployable Lua/metadata files.
- Asset metadata/dimensions/transparency/checksums passed for all six original
  sprites. All 11 offline render modes completed. Python fixture tools passed
  syntax/help checks; no runtime fixtures were created.

Reproduction (run from the repository; use Python with Pillow for previews):

```sh
bash scripts/validate.sh
/opt/homebrew/bin/lua tools/room-preview/check-native-scroll.lua "/path/to/game/media/lua/client/ISUI"
python3 tools/room-preview/check-assets.py
python3 tools/room-preview/render.py /tmp/cvui-preview
```

Saved reports and previews: [evidence directory](evidence/neatui-removal-20261029/).
These renders execute production Lua against a simulated game boundary; fonts
and filtering are approximations. They are not viewport screenshots or game renders.

![Compact equipment list at 1280x800](evidence/neatui-removal-20261029/equipment.png)

![Compact module details and fixed dock](evidence/neatui-removal-20261029/compact-details.png)

## Native acceptance — still required

Only after separate coordination/authorization, use fresh uniquely named private
fixtures. `prepare-room.py` now requires `--session` and `--neatui absent|present`;
it does not overwrite existing sessions. The generated diagnostic helper's world
guard is bound to the selected private world. The absent variant omits NeatUI's
payload and both private enabled lists; the present variant includes it for
coexistence. Neither variant edits any existing shared/normal/Deck setting.

- [ ] Fresh isolated boot with NeatUI absent: no missing requires/globals, panel
  opens through normal vehicle access, all eight modules work.
- [ ] Separate fresh boot with NeatUI enabled: no collisions or other-mod regressions.
- [ ] Actual mouse wheel, thumb/track clicks, outside release, clipped row hits
  and dock separation at 1280x800 and compact dimensions.
- [ ] Font weight/size, text colors, wrapping and spacing in the actual renderer;
  native screenshots of the equipment list and a tall-row detail view.
- [ ] Refresh, action-count changes, focus/selection, Back/close and sleep return;
  save/reload and a small existing-gameplay smoke pass on the copied world.
- [ ] Physical controller acceptance, separate from host joypad callback coverage.
- [ ] Coordinated checksum-verified Deck preview sync and physical Deck acceptance;
  preserve all existing enabled-mod lists and keep NeatUI available for other mods.

Multiplayer and broader profile acceptance remain separate existing gates. No
game was launched, attached, controlled or stopped; no runtime copy or deployment
was performed; no other chat was notified.
