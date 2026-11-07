# Camper Van UI

Development preview for Project Zomboid 42.20, using native ISUI. Living
facilities remain on the actual world vehicle: no interior map or teleportation.
No UI framework is required. Install whichever supported vehicle packs you want;
Campers!, Arcadia and VFluid are references, not dependencies or bundled code.

## Standalone Volkswagen T2

The [Volkswagen T2 Survival package](packages/VolkswagenT2/README.md) is a
separate mod staged in this repository. CamperVanUI is optional. It adds an exterior-only survival T2,
native doors/glass/wheels and an animated awning. New camper facility
installation/operation is disabled; existing mounted items remain recoverable,
including tank contents and microwave food. The user accepted Deck appearance,
controller use, general gameplay and save/reload on 31 October. Targeted new
regressions, parts/animation edge cases and multiplayer are recorded separately.
A separate Deck test save, `CVUIT2_DeckSmoke_20261029`, now contains a spawned T2.
Choose Load to use it; the usual Continue selection and global mod list were
preserved. It has no random spawns and uses its own optional deploy script.
See the [native/Deck test record](docs/vw-t2-native-deck-20261029.md).

## Optional vanilla passenger van addon

The user-selected [VanSeats addon](addons/VanSeats/README.md) registers the exact
vanilla `Base.VanSeats` script through the public compatibility API. It supplies
empty native equipment mounts, preserves all six seats and uses the two middle
seats as camper positions. Existing trunk space limits which modules fit.
Install it separately alongside the core mod; native acceptance is recorded in
the [closeout report](docs/closeout-20261031.md).

## Native scrolling and compact inspector — COD-196

Camper Van UI no longer requires NeatUI_Framework. Leave NeatUI installed/enabled
for any other mods that use it. The inspector uses native ISUI scrolling and an
owned narrow scrollbar; wheel, drag and keyboard/controller row navigation share
the same offset. Long rows remain readable in bounded steps, with a fixed action
dock below them. Wheel scrolling is immediate rather than animated.

The right list uses semibold headings, regular mono details, inline summary
statuses where they fit, and tighter padding/leading. Ready states, missing
modules and action requirements have consistent green/muted/amber roles, with
explicit text retained. All eight equipment summaries fit at 1280x800.

Host regressions and offline previews pass. A fresh isolated boot without NeatUI
also passed bounded native UI checks: wheel/track scrolling, scrolled selection,
compact typography and tall-row keyboard reading. Coexistence with NeatUI,
thumb dragging and exhaustive coexistence remain separate. The user has since
accepted Deck controller use, gameplay and save/reload for the tested setup. See the [native report](docs/shared-mcp-native-20261029.md).
The subsequent T2 delivery synced the current main payload to Deck; settings
remain unchanged. See
[implementation and acceptance notes](docs/neatui-removal-20261029.md).

## Diorama UI — COD-183 / COD-194

The first implementation of the approved pixel-art cutaway uses a persistent
room and a contextual inspector on the right, with no top tabs. The olive case,
green terminal text and amber focus/action accents follow the approved design.
All eight existing equipment types remain available through **Equipment &
maintenance**, including both batteries and solar which have no visible prop.

Select a room object to inspect its requirements or controls. A missing bed,
microwave, generator control panel or collector-linked dispenser is a hollow
dashed wireframe. Selection itself never installs or uses equipment. Normal
outside installation/repair/removal and existing server checks still apply.
Installed-but-off, empty or damaged equipment remains solid. The dispenser art
follows the roof collection kit; tank contents/usability remain separate.

Six transparent sprite layers separate the static shell, awake/sleeping bed,
microwave, generator controls and dispenser. The figure appears only for actual
sleep in a usable occupied camper bed. It is schematic artwork, not the player's
native clothed avatar. Cargo and other values come from current snapshots.
The T2-inspired floorplan is a generic presentation, not a new supported vehicle
profile or a measured interior scan.

Keyboard: Left selects room focus, Right selects inspector rows, Up/Down moves,
Tab cycles room/rows/actions, Enter activates the focused selection, E opens
equipment, Escape returns to Overview then closes. Controller: D-pad navigates,
A inspects/uses, X opens equipment, RB cycles focus, LB returns to Overview,
B goes back/closes. Compact windows retain the full inspector without the room.
The existing passive native-confirmation/sleep observer restores the same view.

Host Lua checks, asset integrity checks and offline production-UI renders pass.
**Native acceptance of this new UI is pending.** The user assigned desktop focus
elsewhere and requested all useful offline work; no game or Blender session was
controlled during this implementation pass. Contrast tuning is deferred until
native review. Steam Deck, multiplayer and other-profile acceptance remain open.

See [implementation and validation](docs/diorama-ui-20261028.md). Render the real
Lua layout through an explicitly simulated UI/game boundary using Pillow:

```sh
python3 tools/room-preview/check-assets.py
python3 tools/room-preview/render.py /absolute/private/output/folder
```

The previous [schematic prototype record](docs/modular-room-20261028.md) describes
historical stages and their separate native evidence. This pass adds no fridge,
walkable interior, public scene registration API or runtime dependency.

## Supported profiles

- Covered Chevrolet K20: `Base.76chevyK20brickingIt`.
- GMC G-Series: `Base.83gmcG1500lwb`, `Base.83gmcG1500aTeam`.
- KI5 Campers!: `Base.Trailer87Scamp13`, `Base.Trailer87Scamp16`,
  `Base.Trailer61Bambi16`, `Base.Trailer54FlyingCloud22`,
  `Base.Trailer61Airflyte`, `Base.Trailer61Astrodome`.

Enter a rear/camper position to open the panel automatically, or use V -> Camper
Van UI. Outside, use V -> Enter camper / Camper equipment beside the access door.
GMC vans reuse their original rear seats; install a missing rear seat through
vehicle mechanics. Campers! reuses its seats/beds and excludes its fake driver
position. K20 has our fixed rear marker, with the original driver at index zero.
Exit and save before updating seat definitions, then fully restart PZ.

## Facilities and controls

Install, remove and repair beside the parked vehicle with a screwdriver. Operate
inside. Microwave inventory and on/off controls also work outside through V or
the normal loot inventory controls. Campers! outside access requires the side
door open and unlocked. Other profiles use the unlocked rear door.

- **Bed:** install a mattress on the vans. On Campers!, use its original bed
  items and mechanics requirements; switch onto a usable bed before pressing
  Sleep. Vanilla sleep eligibility and multiplayer settings still apply.
- **Generator:** install a vanilla generator. Start/stop from Power; refuel its
  reserve outside using a carried pure-petrol container. Uses the vehicle tank
  first, then its own 10 L reserve. Trailers use the reserve only. It powers
  cooking and charges camper batteries, not buildings or the starter battery.
- **Battery bank:** two separately mounted vanilla car batteries. Their actual
  charge/condition persists on the same items. Cooking uses them when the
  generator is off. Remove batteries only with the microwave stopped.
- **Solar:** optionally install a real `PSR.SolarPanel` from Plysken Solar
  Revolution (Mechanics 2), then
  charge camper batteries while parked outside in daylight. No panel crafting recipe is supplied by Camper Van UI; the charging rate is provisional.
  Without a supported panel mod, solar is unavailable.
- **Microwave:** load its native 5-unit food container, then start a 10-minute
  cycle using generator or camper battery power. Native food processing handles
  heating, cooking and burning. Monitor food; no simulated IsoStove is created.
- **Water:** weld a 40 L tank (Welding 3), install outside (Mechanics 2), then fill
  or draw through the Water tab using carried native fluid containers. A held
  compatible container is selected first, otherwise the first suitable main-
  inventory item; the button names it. Draw into a bottle for native drinking.
  Clean/tainted mixtures persist through native FluidContainer transfers. The
  tank must be empty before installation or removal. No automatic purification.
- **Washing:** Water -> Wash yourself consumes one litre per dirty body part;
  cleans skin blood/dirt, not clothes or makeup. This is a custom timed action
  using native body visuals; it is not a world sink proxy.
- **Rain:** craft a fixed roof collection kit, install outside (Mechanics 1),
  then choose **Enable rain collection** from Water while inside and parked.
  No deployment, placed object, animation or exterior model is involved.
  It adds tainted water, provisionally up to 10 L/game hour at full rain.
  Rainwater contaminates clean tank water. Movement, shelter, dry weather,
  damaged/missing equipment and a full tank pause collection with an explanation.
  The enabled preference survives movement and reload; **Disable rain collection**
  opts out. Fresh valid updates resume collection without crediting unloaded time.

The generator, microwave, solar and rain have no unloaded catch-up simulation.
Batteries/water retain their stored contents.

## Provisional balance and cargo

| Module | Cargo reservation |
| --- | ---: |
| Bed | 25 |
| Microwave (including food space) | 15 |
| Generator | 40 |
| Each camper battery | 10 |
| Underbody water tank | 0 |
| Solar panel | 10 |
| Rain collection kit | 5 |

Vans reserve their main cargo. Campers! allocates generator/bed space to the
floor, microwave to bottom cabinets, batteries to side cabinets, and
solar/rain to top cabinets. The Overview and contextual inspector show real equipment status and cargo use.
Missing equipment shows its requirements; installed equipment exposes operations
and outside maintenance. Action buttons remain below the scrolling inspector.

Campers! capacities are treated as the furnished baseline: original installed
beds are already accounted for; removal releases 25 per original bed and
reinstallation consumes that allowance. The native installation test also checks
free cargo space. There is no duplicate mattress mount. Existing cargo is never
moved/deleted. A conflicting capacity reduction is held at the current contents'
weight until enough space is cleared. Multiplayer native mechanics races still
need in-game validation.

The water tank mounts underneath the vehicle, using no cargo space. Existing
installations regain their previous 30-unit reservation when reconciled after
loading. A loose tank still takes normal inventory space.

Reservations are space, not extra mass. Native parts retain actual installed
items. The water tank's mounted weight is its 8-unit dry weight plus litres;
removal is empty-only and restores dry weight. Generator rates: 0.25 L/hour idle,
0.5 while cooking or charging; battery charging 25% of one battery/hour;
cooking 30%/hour; solar up to 10%/hour. Repairs restore 10 condition using a
ripped sheet (bed), small metal sheet (tank), duct tape (collector), or electronics
scrap (other facilities). Values are not final balance commitments.

## Validation and deployment

Host checks:

```sh
for spec in tests/*_spec.lua; do /opt/homebrew/bin/lua "$spec" || exit; done
rg --files -g '*.lua' -0 | xargs -0 -n 1 /opt/homebrew/bin/luac -p
bash scripts/deploy-steamdeck.sh
```

Tests cover authority rejection, cargo reservation, native bed credits, item
preservation, fluid conservation/taint at the native API boundary, fuel priority,
battery discharge, solar/rain timing, washing, radial menus and UI controls.
Host doubles do not prove Kahlua, recipes, networking or native food behavior.
Fixed rain collection has also passed K20 single-player checks in PZ Testing:
installation, panel controls, native taint/volume/weight, capacity limit, movement
and save/reload. Exact scope and remaining checks are recorded in the checklist.
See [in-game checklist](docs/validation-0.3.md). Deployment does not launch PZ.

### Installation-state correction

New mounts are explicitly empty; only a completed Camper Van UI installation
marks equipment usable. Native spawn/repair helpers cannot fill known-empty
mounts. Older items with no installation record show **Needs setup**: remove
and reinstall them outside through the panel, preserving the actual item.
Original Campers! beds remain native. The obsolete `CamperVanUI.SolarCharger`
item remains loadable for save recovery only; its recipe and power output were
removed. Real solar status shows charging, full/no batteries, darkness or shelter.

Microwave inventory transfers require the camper microwave to be off. The
transfer compatibility hook bypasses vanilla's world-stove-only activation
check for our vehicle container during transfer startup, then restores its
microwave type immediately. Native inventory transactions and cooking remain
in use; ordinary world microwaves keep their normal behavior.

## Rain collection and older saves

Rain collection represents fixed roof gutters and a tank inlet. Exterior meshes,
sprites and pulling a collector out are not part of the feature. Existing
`CamperVanUI.RainCollector` items, recipe IDs and `CVUIRain` mounts are retained;
only their displayed name changes to Rain Collection Kit. Installed items keep
their condition, metadata, weight and cargo reservation.

The server migrates the old `deployed` flag once into the versioned
`CamperVanUIRain` part data. A previously deployed, recognized kit stays opted in;
a stowed kit stays disabled. Removing/reinstalling the kit clears opt-in.
Collection uses the vehicle square's native outdoor flag. Rain contamination of
clean tank water has been checked in-game; roofs/overhangs and multiplayer
synchronization still require native checks.

The isolated Mac test installation is PZ Testing (Build 42.21.0), with its own
UserData and copied mod payloads. Runtime checks there must use that dedicated
installation rather than the normal Mac game or gameplay saves.
