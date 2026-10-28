# Microwave countdown and inventory label — 2026-10-28

Tracking: COD-194 / COD-183. Follows the diorama native checkpoint at `8a6631a`.
The user authorized fixing both open findings and related microwave issues.

## Reproduction and owning engine behavior

The private K20 fixture has an installed microwave and camper battery, with no
camper generator. Baseline diagnostics observed `CamperVanUIParts.update` on the
native part but **zero callbacks** as world age advanced from about 31.90 to
33.39 hours. The microwave stayed active with `remaining=10`, charge `1`, and
food heat about `1.6`. This was a scheduling failure, not a formatting failure.

Read-only inspection of the installed 42.21.0 source/archive established:

- `BaseVehicle.update()` calls `updateParts()` when `needPartsUpdate()` is true,
  the mechanics UI is open, or the vehicle alarm is active. The rear passenger
  position does not qualify as the driver.
- `Vehicles.Update.Engine` clears that flag once the engine is cold, stopped
  and driverless.
- `VehicleParts.updatePart()` dispatches a declared Lua callback after at least
  one game minute, using the native part's last-update clock. An empty generator
  slot does not itself block the callback.

The original generator-slot callback still owns one camper update per vehicle.
No global scan, per-frame simulation or new runtime dependency was added.

## Implementation

`CamperVanUI/Updates.lua` chains the existing vanilla engine callback, then keeps
native part updates awake only for an active camper appliance, enabled rain
collection, or a usable installed solar panel. Without camper work, it leaves
vanilla idle behavior intact. Client instances do not own this scheduling.

Starting/resuming camper work wakes the native scheduler. If it was asleep, the
camper callback clock starts from current world age and clears pending elapsed
work, avoiding an immediate stale-time shutdown or offline energy charge.

The initial native implementation installed the engine hook at `OnGameBoot`,
before the server vehicle table existed. That failed load is preserved. The
final implementation loads vanilla `Vehicles/Vehicles` and chains the hook from
`common/media/lua/server/CamperVanUI_Updates.lua`, after the required functions
are available. The shared boot phase only patches vehicle scripts.

The final partial cooking interval debits battery charge for only the remaining
cycle duration. Manual stop clears the remaining timer instead of resetting it
to ten minutes. Existing reload, movement, authority and long-gap shutdown rules
remain in place.

The installed build uses JSON translations. Added `IG_UI.json` supplies the
microwave inventory label and existing camper seat/space names; `Recipes.json`
supplies the three existing recipe names. Legacy text files remain for older
builds, with the microwave entry included there too. The native inventory obtains
its title from `IGUI_VehiclePart` plus the container's `microwave` type; native
food-processing container semantics are unchanged.

## Validation

The regression fails before the fix at “starting a camper must wake native part
callbacks.” It exercises the actual server bootstrap, cold-engine sleep on every
minute, a battery-only ten-minute cycle, idle/client isolation, rain/solar demand,
clock rebasing, hook idempotence and final partial-minute battery accounting.
The full host suite passes. Both JSON files parse successfully.

Native evidence uses the existing private Build 42.21.0 app, disposable
`CVUIDiorama_20261028_Run2`, K20 and a real apple in the native container. Both
starts used the normal UI and timed action. Fixture code only prepares/reads
state and pauses after observed automatic cutoff; it does not drive the timer.

- First cycle: countdown visibly decreased (screenshot at 5.0 minutes), native
  callbacks reached ten, remaining reached zero, active became false, and charge
  changed from `1` to `0.9500100016593933` (native float precision).
- After returning to idle: `needPartsUpdate=false`, food heat returned to `1`,
  and battery charge stayed unchanged.
- Second cycle: starting from the cold scheduler woke it again; the dashboard
  was closed during operation. It reached zero and stopped, ending at charge
  `0.9000099897384644`.
- Native food inventory visibly displays **Camper microwave**, capacity five.

A final save/reload preserved item ID `913917693`, cargo capacity `80`, timer `0`,
inactive state and battery charge `0.9000099897384644`. The native container's
custom temperature was `1`, and the translated inventory name remained present.
The private game saved/exited normally; its JVM is absent, temporary helper was
moved into the private backup, and the previous latest-save selection restored.
Final audit: **947 shared files unchanged; 49 production payload files identical**
between source and the private runtime. The new disposable save remains available.

Multiplayer,
other vehicle profiles, physical controllers and Steam Deck runtime behavior are
not established by these Mac single-player checks. Solar/rain scheduling has host
coverage here, not a fresh native weather/solar acceptance pass.

Evidence lives in the originating chat's `microwave-fix-evidence/`: baseline
starvation trace, failed early-hook startup log, successful cycle logs, screenshots,
reload journal, and final payload/isolation hashes. New screenshots were not
uploaded to Jira.
