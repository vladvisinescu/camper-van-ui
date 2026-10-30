# 0.3 native validation checklist

Host checks are automated; the checklist below tracks real game checks.
The isolated Mac PZ Testing installation is a B42.21.0 snapshot.
Use a backup/test save. No native runtime validation is claimed by host tests.

## Steam Deck user acceptance — 2026-10-31

- [x] Overall appearance of the delivered mod.
- [x] Normal Steam Deck controller use.
- [x] General gameplay.
- [x] Save, quit and reload with expected state retained.

The user reported the mod looks good on Deck, clarified that gameplay/controller
use is good, and confirmed "Yes all good" after the save/reload check was explained.
These are user-observed native results. They supersede older generic Deck,
controller, gameplay and save/reload pending statements for the tested setup.
Multiplayer, exhaustive other-profile/edge-case coverage and measured performance
remain separate checks. Recorded on COD-33/183/193/194/196/209/210/212.

## COD-196 dependency-removal acceptance — pending

The 2026-10-29 source no longer depends on NeatUI; older results below describe
previous payloads. Host/installed-Lua checks and offline previews do not establish
native acceptance of the replacement. Use separately authorized fresh private
fixtures for NeatUI absent and NeatUI present/coexistence. Leave all existing
shared/global/save lists and other mods unchanged. See
[the current checklist](neatui-removal-20261029.md).

## Rain runtime results — 2026-10-18

Tested in the isolated B42.21.0 installation, in a backed-up copy of its latest
sandbox save, using `Base.76chevyK20brickingIt`. CamperVanUI and NeatUI are enabled
globally and in this save. The save also needed damnlib and both Chevrolet packs
enabled before the K20 had a usable native vehicle model. Only this test save's
mod list was changed, with backups; other copied mod payloads were untouched.

The manual helper in `tests/native/rain_runtime.lua` supplied equipment, a key,
Mechanics XP and God mode, forced rain through native climate debug controls,
and logged native tank amounts/weight. It queues the normal outside installation
and vehicle-entry actions. It is excluded from the deployable payload.

Passed in the game:

- Outside timed installation of the empty tank and kit; locked access correctly
  prevented installation until unlocked. The kit reserved 5 cargo units.
- Inside Water-tab Enable/Disable clicks completed normally. No generator or
  camper battery was installed, and no collector visual/deployment was used.
- Full-intensity rain added approximately 0.167 L per game minute after fresh
  samples, matching the provisional 10 L/game-hour rate. Water was tainted;
  mounted tank weight increased by the same number of litres.
- Disabling held the tank at 1.1715698 L through successive native minute samples.
  Dry weather showed Waiting for rain and held the amount constant with opt-in on.
- A debug-prepared clean 39.9 L tank became tainted and stopped at exactly 40 L;
  the panel showed Tank full and mounted tank weight was 48.
- Actual driving showed Paused: moving at 3.68 and 45.96 km/h with the tank at
  10 L. Parking retained opt-in and resumed collection after fresh samples.
- Returning to the main menu and reloading retained exactly 11.3389015 L,
  19.3389015 mounted weight, opt-in and the 5-unit reservation. Rain resumed
  collection after reload. This reload comparison used dry weather.
- Radial Reach's vehicle-action provider included Camper Van UI under More
  vehicle actions; executing its normal prepare/execute path opened the panel.
  Mouse selection of that entry in Radial Reach's wheel was not verified.

At the end of the initial run, pending native checks included enclosed
garages/overhangs, unloading and long gaps, old-save migration, damaged/missing equipment and removal races,
other vehicle profiles, Deck controller interaction and multiplayer. Host coverage
of these rules is separate from native verification. The no-Steam Mac copy cannot
exercise Steam multiplayer. The session was left paused with climate overrides
and the diagnostic observer removed. Follow-up coverage is recorded below.

## Full native checklist

### Further Mac checks — 2026-10-19

Continued in the same isolated B42.21.0 K20 save. Native fluid testing found
that ordinary `TaintedWater` makes `FluidContainer:isPoisonous()` true; the old
blanket poison check incorrectly rejected rainwater for filling and washing.
Water-only validation now examines a native fluid sample and accepts exactly
Water/TaintedWater constituents, releasing the sample afterward. Petrol, bleach
and added poison remain invalid, including tiny contaminants that could have
fallen below the previous volume tolerance.

Passed after a full restart with that fix:

- Native clean and tainted bottle-to-tank transfers, drawing the mixture back,
  conservation of litres, taint and mounted tank mass. Petrol and a 0.00001 L
  PoisonPotent admixture were rejected without changing the tank.
- Broken collector, broken tank and missing tank blocked production. Disabling
  remained possible with the damaged/missing equipment. These fixtures called
  the authoritative service with real native parts/items.
- Injected legacy deployed/stowed ModData migrated once, preserving the real
  collection item and five-unit reservation. Injecting a six-hour update gap
  discarded pending production and required a fresh first sample. These are
  native-object fixture checks, not an old save-file or streaming test.
- Ordinary timed washing (instant actions disabled) cleaned two deliberately
  dirty/bloody body parts, consumed exactly 2 L tainted water and left worn items
  and their visuals unchanged. Insufficient water changed neither skin nor
  tank. A separate action cancelled after 30 native ticks also changed neither.
  No makeup was added for this check. The hidden rear seat lacks a WashFace
  animation node in the native debug log, although the timed action completed.
- Outside timed removal/reinstallation of the original rain kit preserved item
  identity, condition and custom metadata. Removal returned exactly five cargo
  units and cleared opt-in; reinstall reserved those units once and started
  disabled. Repeated reconciliation did not drift capacity. A native cargo
  fixture above the post-install limit rejected installation without consuming
  the kit or changing cargo; only the temporary fixture items were then removed.
- Actual streaming: teleported only the test character 500 tiles away using
  native debug facilities, observed the truck's square unload, waited more than
  nine game minutes with full-intensity rain, then returned. The reloaded truck
  retained opt-in and exactly 12.51047134399414 L after 9.26445 game minutes;
  no offline rain was credited. The observer and climate overrides were removed,
  and the prior disabled preference was restored. The distant map load reported
  missing vegetation tiles from this snapshot, separate from camper Lua errors.

The nearby map contains both a room and a roomless overhang with native
`isOutside() == false`. Debug-spawned shelter vehicles lacked physics controllers;
native `isStopped()` threw while the diagnostic observer queried them. The
experiment was paused, its trucks removed and the game restarted to clear the
observer. The unsupported fixture workflow was removed from the helper. This
classification inspection does not count as a passed garage/overhang gameplay
test; driving a real truck into suitable shelter remains pending. Other vehicle
profiles, real old-save files, removal races and multiplayer remain pending.

The fix passed all ten host suites and Lua syntax checks. Both Deck payloads
were synchronized and checksum-verified. No enabled-mod list was changed;
deployment still reported CamperVanUI enabled in the global default list.
After cleanup, a fresh game process loaded the save without the diagnostic
helper. No runtime exceptions or recurring inventory failures appeared during
the final observation. PZ Testing was left paused outside beside the K20.

### Rear-seat inventory error follow-up

After the driver-seat rain tests, entering the added K20 rear position exposed a
separate integration bug in B42.21.0: no native container was accessible there
without an installed microwave. `ISInventoryPage:refreshBackpacks` and `update`
then repeatedly called `getBottom()` on a missing last container button. This was
reproduced on the Mac from the saved rear position; all nine vehicle containers
reported inaccessible. The rain-production callback was not the failing path.

The fix chains `Vehicles.ContainerAccess.TruckBed` at boot, granting only the
occupant of this exact K20's camper position access to its existing `CH76Trunk`.
It adds no container or capacity and preserves the prior callback for cab seats,
outside access, other compartments and other vehicles. Native rear storage must
remain accessible during movement so the inventory list does not disappear again;
facility mutations still require parking. Host regression coverage is in
`tests/rear_cargo_spec.lua`. The shared boot hook also retries at game start:
single-player server vehicle functions are unavailable at main-menu boot.

Verified after a full Mac restart with the corrected hook: the affected save
loaded in rear seat 2, the existing trunk and its two contained bags produced
three native inventory buttons, and 100 explicit refresh/update cycles completed.
The inventory remained open through several minutes of normal gameplay. A Box of
Nails was taken by double-click and returned through a native transfer action;
cargo returned from 79.8 to its original 81.8 / 125. The fresh session log had no
`getBottom` failures or runtime exceptions. Native debug logs did report a missing
Loot animation node during each completed transfer; this is separate from the
inventory exception. Multiplayer and rear-passenger-in-motion checks remain
pending. The Mac was left paused. Deck payloads were synchronized without
changing any enabled-mod list; the user controls Deck enablement.

### Checklist

1. Restart an authorized isolated PZ fixture with Camper Van UI and its vehicle
   dependencies enabled. Test both NeatUI-absent and coexistence loads, then each vehicle pack separately,
   including GMC/Campers! without the Chevrolet pack. Check startup logs for script
   load errors and confirm no unsupported vehicles spawn from compatibility data.
2. Check normal driving in both GMC variants and K20. Existing front seats keep
   their index. Enter rear seats: the panel opens. Exit returns to world gameplay.
   On GMC LWB, install a rear seat through mechanics if missing. Campers! retains
   its existing seat menu, animations, awning and fake driver slot.
3. Check the two recipes in crafting: welding tools/fuel/mask and Welding 3 for
   the empty tank; tarp/pipes/tape Rain Collection Kit. Solar has no CVUI recipe; install
   a real PSR.SolarPanel only when its source mod is enabled.
   Verify exact recipe consumption, names and item fluid capacity.
4. Install/remove each module with full and nearly-full cargo. Confirm refused
   installations retain items; repeat/reload without capacity drift. Native camper
   beds use original mechanics: remove one for 25 space; fill that space; reinstall
   must fail until enough is cleared. Check both current and newly spawned campers.
5. Fill the tank from a clean bottle, then a tainted one; draw back into an empty
   bottle. Verify litres and contamination, weight, persistence and empty-only
   removal. Reject petrol/poisoned sources. Reload with partially full water.
6. Wash dirty/bloody skin with sufficient and insufficient water. Confirm water
   is debited only on completed actions; clothes and makeup stay unchanged.
7. Run microwave on each battery separately, then both. Stop/start, exhaust charge,
   switch generator off, and interrupt by moving. Check cooking and cooling in
   native food inventory. No food replacement or instant cooking.
8. Refuel generator outside: reject running/full reserve; preserve leftover bottle
   fuel. Vehicle petrol drains before reserve; trailer has reserve only. Charging
   changes the actual installed batteries and survives removal/reload.
9. Solar outdoors/day versus indoors/night, full bank, empty bank, movement and
   reload. Rain enabled/disabled, outdoors/indoors/under an overhang, full tank,
   contamination of clean tank water, broken/missing equipment, movement and reload.
   No accumulated production after an unloaded gap >5 minutes.
10. Multiplayer: two simultaneous installers/transfers; switch/remove items while
    actions queue; walk away or drive away; reconnect/stream vehicle; verify client
    inventory, fluid contents, part state, temperature and all cargo capacities.
11. Steam Deck 1280x800: all sections and up to 15 action buttons fit; keyboard,
    controller selection/tooltips, close/focus, inventory microwave button.

Native references inspected: B42 FluidContainer.Transfer and fluid item components;
InventoryItem/getWeight and BaseVehicle.updateTotalMass; vehicle update callbacks;
ISWashYourself body visual operations; welding/electrical craftRecipe syntax;
installed KI5 vehicle parts, seat mappings and cargo/access definitions.

Arcadia/VFluid were read-only references. No code is loaded from either library.

## UI layout

- At 1280x800, visit Overview, Power, Water, Cooking and Sleep inside and outside.
- Verify Overview shows vehicle condition (matching the mechanics screen) and a compact installed-components condition list, with no missing-equipment tiles or container cards.
- Verify remaining storage stays visible on every tab and reflects free space across the cargo compartments.
- Scroll a long page: actions must stay at the bottom, with no content drawn over them.
- Check battery charge, tank level and active cooking-cycle bars against their numeric values.
- Check mouse wheel, Up/Down tile selection, tab switching, Tab/X action selection and Enter/A activation.
- Power must show generator, battery 1 and battery 2 on one row. Missing equipment tiles are grey with explicit status.
- Clicking a missing tile outside installs that exact component through a timed action; inside, missing tools/materials or full cargo must block it with an explanation.
- Clicking installed equipment selects its dock controls without immediately removing or operating it.
- With fewer actions, the content viewport should expand; long action names should truncate with full text in the tooltip.

## Movable microwave identity

- Pick up a world microwave, carry it in the main inventory and install through the camper panel.
- Save/reload: the microwave should remain recognized when its native movable item ID changes.
- Remove/reinstall the same item; condition, metadata and cargo reservation should be preserved.
- Previously unconfigured microwaves can be removed and installed once to establish installation provenance.

## Microwave transfers

- With the camper microwave off, transfer food in and out using drag/drop and context-menu transfers. No `Activated()` exception should occur.
- While heating, transfers should stop with a switch-off message; after stopping, retry successfully.
- Confirm food still heats after transfer, and ordinary world microwaves still stop automatically when transferring items.
- Repeat in multiplayer to verify native item transactions and both inventories agree.


## Fixed rain collection

- Install a collection kit outside; operate Enable/Disable rain collection inside
  while parked. No deployment, exterior model, sprite or placed object is expected.
- Check Collecting, Disabled, Waiting for rain, Paused: moving, Blocked: indoors,
  no/damaged tank, damaged kit and Tank full explanations. Verify the taint warning.
- Enable indoors or in dry weather, then park outside in rain. Collection should
  start after fresh samples; it does not require generator fuel or battery charge.
- Move, stop, leave shelter and reload. Enabled preference persists, with no water
  credited for moving, dry, sheltered, unloaded time or the first post-load sample.
- Load an older save with a deployed/stowed kit. It migrates to enabled/disabled
  once; the original item, condition, metadata and 5-unit reservation remain intact.
- Disable even with a damaged kit or missing tank. Remove/reinstall the kit outside;
  capacity returns once and the reinstalled kit starts disabled.
- In multiplayer, interrupt the enable action by moving/exiting/changing equipment;
  verify server rejection, replicated preference, tank litres and mounted mass.
- Steam multiplayer cannot be exercised in the no-Steam Mac test copy.
