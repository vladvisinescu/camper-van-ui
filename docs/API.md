# Camper Van UI API 1.0.0

Require `CamperVanUI_API` for shared registration; `CamperVanUIAPI` is the public
global. The client automatically adds telemetry/dashboard capabilities via
CamperVanUI_APIClient. API version is independent of the mod version. Always
check hasCapability; getCapabilities returns a copy. No new mod dependency is
introduced. There are no public gameplay mutation methods.

## Scope decision — 31 October 2026

Read-only telemetry and compatibility registration are active. Further dashboard-
access integration is permanently **Won't do** (COD-218). The shipped dashboard
methods and capability below remain available for existing consumers.

## Client presentation

`getTelemetry(player, vehicle?)` defaults to the player's current vehicle.
Returns a copied plain-Lua snapshot or nil/reason. Only locally loaded, supported,
currently accessible vehicles are read. freshness is loaded, sampledAt is the
local timestamp in milliseconds; there is no remote simulation or cached claim.
Consumers retaining last-known values must label them separately. Public reads
skip client capacity reconciliation and temperature writes; no simulation runs.

Fields retain the existing dashboard units: equipment installation/condition,
active/remaining minutes and per-camper-battery charge (0–1); charge is the sum
of the two camper reserves (0–2), never the starter battery. Generator tankFuel
and reserveFuel are litres; source describes camper supply. water has amount,
capacity and clean quality; equipment rain/solar include status/reason, with
rainEnabled. reserved is cargo reservation; storage lists used/capacity per
compartment; used/capacity describe primary storage. nativeBeds is copied.
vehicleId/scriptName identify this loaded target, not durable save ownership.

`canOpenDashboard(player, vehicle?)` returns boolean/reason.
`openDashboard` repeats current availability and uses the existing Window/focus
path, returning true if open. Repeated calls keep an open dashboard open. Missing
UI returns false/ui_unavailable. Capability names: telemetry.read/dashboard.open.
The same panel/native gameplay controls retain normal validation.

## Boot-time compatibility

Capabilities profiles.register/items.register are shared; register the exact
same addon on server and clients during OnGameBoot after scripts exist. Max 64
registrations. Registration closes on game start/global data initialization.
IDs must be namespaced, unique and at most 80 chars. Return is true or
false/reason; failed registration makes no partial changes. No hot replacement,
unregister, new equipment categories or arbitrary simulation callbacks are offered.

`registerProfile(id, scriptName, definition)` accepts name, cargoPart, cargoParts
(optional list including primary), area, door, rear (passenger IDs), optional
nativeBeds, moduleCargo (existing module keys → listed cargo part), and
openDoorOutside. Lists are bounded (cargo/rear 16, native beds 8). Inputs are
copied. The named script/model, access area/door, cargo/native-bed parts, rear
inside/outside positions (index > 0 preserves driver), and every existing module
mount must already exist. The addon must supply needed vehicle-script assets;
registration alone never supplies a vehicle, seats or absent mounts. On live
vehicles, external profiles additionally require real cargo containers and door, native
bed parts whose container seat is a declared rear passenger, and module mounts
wired to CamperVanUIParts.create/init (generator also CamperVanUIParts.update).
These native script callback names are the equipment-asset contract; a named
empty part without wiring cannot enable a profile.
Existing native occupancy, bed eligibility, mass, cargo and server paths remain.
Asset presence is not native gameplay certification: verify actual cargo/door,
seating/native-bed behavior and save reload in game before shipping an addon.

`registerCompatibleItem(id, category, fullType)` accepts an existing module key.
The real script must exist, have condition and match the category's base native
item type. Batteries must be native drainables; water must have an empty native
40 L FluidContainer, retaining current capacity rules. A transient native item
is used only at boot for validation, never retained or installed. The actual
items and their metadata remain owned by the native installation/service path.
Tank installation records its real empty dry weight on the vehicle part; mounted
fluid mass adds to that value and removal restores it. Legacy mounts fall back to
their native script dry weight. Compatible tanks are not forced to the core tank's
8-unit dry weight.
Optional item mods stay optional; missing scripts return useful rejection codes.

## Additional vehicle addon

The user selected the vanilla `Base.VanSeats` passenger van. `addons/VanSeats`
supplies the native mounts and registers that exact script through the public
contract. It preserves native seats and existing cargo. Install it separately on
server and clients; it is not silently enabled by the core mod. T2 remains
exterior-only.

## Examples and acceptance

CompatibilityExample shows the registration shape and fails safely unless its
external vehicle/item assets exist. CamperStatus is a separately installed,
optional Zom-Boy app: both public APIs only, manual refresh/on-open sampling, no
idle scan. Copy its directory as a mod only when both providers are installed;
no core mod requires it. Dashboard opening is available through the separate client API; the status app stays within the terminal focus path.

Host tests cover rejected/missing/duplicate assets, copied definitions, live
cargo/door checks, item semantics, missing access/unloaded telemetry and dashboard
opening, plus existing cargo/fluids/rain/sleep/authority suites. Native SP/MP,
existing-save/profile/item round trips, optional app focus and 1280×800/controller
acceptance remain pending. No new in-game results are claimed by these checks.
