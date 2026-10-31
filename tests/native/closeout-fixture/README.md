# Private native closeout fixture

Not a deployable gameplay addon. Copy only into a fresh disposable PZ Testing
profile with CamperVanUI, its VanSeats addon and T2 preview explicitly enabled.
It creates real test-only 14-unit/40 L tanks and native batteries, registers them
at boot on both authority/client sides, and runs only in `CVUI_Closeout_20261031`.

The recorded run stages these scripts/items into the **copied private core**
payload with `ZZ_Closeout*` / `zz_closeout_items.txt` names. The standalone helper
mod was initially skipped by the native dependency loader; do not infer tests ran
from an enabled-list entry. Check actual logs and world identity. Never copy any
helper or fixture item to Deck, normal Mac data, or source common/42.

`CloseoutNative.lua` exercises real service/item/access paths. It preserves a
partially completed fixture across boots rather than replaying installation.
Only a subsequent normal save/reload after the explicit item-ID baseline can
prove cross-boot item identity.

`CloseoutT2.lua` accepts fixed `N:prepare`, `N:recover`, `N:stow`, `N:glass`, `N:restore`, `N:panes`
commands in private `Lua/CVUI-t2-request.txt`. Do not replay preparation after a
vehicle exists or an unknown result. It logs native state separately from visual
observations. `panes` creates a fresh T2 and checks each of its eight real native
glass items independently; use it once per test boot. The initial two missing
side-pane definitions are fixed in the companion vehicle script. Door/glass mutations are injected test fixtures, not claims of
normal player mechanics actions. Inspect renders at the finished phases.

Native debugger Break On Error must be resumed for a caught failing assertion
to finish; a paused debugger is not a terminal runtime. Use normal quit/save and
verify the process stopped before changing private runtime payloads.
