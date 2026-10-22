# Native microwave research — installed Build 42.20.4

The current implementation already uses a native `ItemContainer` of type
`microwave`, original food items, native Food processing, and an additive native
loot-window control handler. It supplies custom container temperature and
vehicle-owned power/timer state. It is not a complete native `IsoStove`.

## Findings

- Official `IsoStove` API describes an `IsoObject` created with a world cell,
  grid square and sprite. It owns activation, timer, temperature, sounds, metal
  checks and synchronization:
  https://projectzomboid.com/modding/zombie/iso/objects/IsoStove.html
- Installed `ISUI/Fireplace/ISMicrowaveUI.lua` sends `stove` commands containing
  x/y/z coordinates, timer and maximum temperature. It expects a real stove
  object, rather than a vehicle ID and part ID.
- Installed `ISUI/LootWindow/Handlers/StoveToggle.lua` specifically checks for
  `IsoStove`. This explains why a vehicle microwave needs its own handler.
- Installed `ItemContainer.isMicrowave()` checks container type. Custom
  temperature and waking item processing let native food heating run in the
  vehicle container. This does not bring all `IsoStove` features with it.

## Options and recommendation

1. Keep the current vehicle container and native food processing. Add native
   inventory handlers and, later, vehicle-aware timer/temperature controls.
   This retains the actual items and the engine's vehicle persistence/networking.
2. Deploy a real microwave onto a world square beside a parked truck. This can
   use the full native stove UI, but would require explicit deployment/stowing,
   power integration, inventory transfer and save/network lifecycle handling.
3. Maintain a hidden or continually relocated IsoStove under a vehicle. No
   supported attachment API was found in the inspected sources. Its coordinate
   addressing, world-object identity and separate persistence introduce risk.
   Do not implement this as a shortcut without a dedicated runtime experiment.

Recommendation: option 1 for the mounted microwave; consider option 2 only if
the user wants deployable campsite appliances. No microwave storage format or
existing inventory was migrated during this research.

## Rear entry

The K20 profile defines two cab passengers and no rear position. The mod adds
one passenger and a zero-capacity, fixed seating marker through an additive
vehicle script body. B42's inspected ScriptBucket/ScriptType code retains
multiple vehicle bodies and does not reset existing vehicle definitions before
merging. Native finalization then resolves the new seat mapping and scales the
position once; calling `VehicleScript.Loaded()` again from Lua would rescale
existing vehicle geometry and is deliberately avoided.

The overlay declares empty `FrontLeft` and `FrontRight` passenger blocks before
the rear position. Inspected `VehicleScript.LoadPassenger` appends new IDs but
updates existing IDs in place; these declarations preserve the original cab
settings while keeping the driver at index 0 regardless of body load order.
Without them, the rear position could become the driver slot when loaded first.

Entry delegates to `ISVehicleMenu.processEnter`; UI opening listens to native
`OnEnterVehicle` / `OnSwitchVehicleSeat` events. Rear coordinates are based on
the installed K20 TruckBed area. Native animation, collision, save/reload and
multiplayer occupancy require in-game verification.

Passenger API reference:
https://projectzomboid.com/modding/zombie/scripting/objects/VehicleScript.Passenger.html
