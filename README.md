# Camper Van UI

Development preview for Project Zomboid 42.20, using NeatUI_Framework. Living
facilities remain on the actual world vehicle: no interior map or teleportation.
Only NeatUI is required. Install whichever supported vehicle packs you want;
Campers!, Arcadia and VFluid are references, not dependencies or bundled code.

## Modular room prototype — COD-183

The wide panel now keeps a graphical camper scene beside the existing facility
details and action dock. Installed equipment uses original code-drawn graphics;
missing equipment is a dashed mounting slot. Select a room object to inspect
its facility tab. Inspection never installs equipment, starts cooking or sleeps;
those remain deliberate actions through the existing validated controls.

On Overview, Up/Down selects room slots and Enter/A inspects. Left/Right changes
tabs as before; Tab/X selects dock actions. Narrow/split-screen panels retain the
original full-width facility controls. The layout is a **concept schematic**,
not a claim of exact factory geometry for every supported vehicle.

Room definitions live in `common/media/lua/client/CamperVanUI/Room/`: `Layouts`
sets mounting coordinates, `Modules` defines local appliance art, `Character`
defines the schematic occupant, `Scene` binds snapshots to drawing primitives,
and `Panel` renders and hit-tests those primitives. There is no new persistence
or public registration API. Reversed layout fixtures reuse all facility art.

The occupant is drawn only for actual sleep in a usable installed camper-bed
position. It is a schematic figure, not the player's native clothed 3D avatar.
Sleep closes the controls before vanilla confirmation. A passive `SleepView`
observes the result, shows the room beside the native sleep clock while asleep,
and restores the facility tab on cancel/wake. It does not own sleep input or
replace vanilla callbacks. This flow was observed on the isolated Mac K20
fixture at 1280×800; controller, multiplayer and other profiles remain pending.

The live mod has no fridge facility. The tool-only fridge artwork is a labelled
design study and never becomes installed equipment or refrigeration gameplay.

See [prototype scope and validation](docs/modular-room-20261028.md). Render five
offline previews with a Python environment containing Pillow:

```sh
python3 tools/room-preview/render.py /absolute/private/output/folder
```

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
solar/rain to top cabinets. The Overview shows general vehicle condition and a discreet list of installed
components with their condition. A discreet remaining-storage total
stays visible on every tab.
Facility tabs use equipment tiles with status and progress bars. Missing parts
are greyed out; click one to install while outside beside the parked vehicle.
Power puts the generator and two batteries on the first row. Up/Down selects
tiles, Enter/A activates, and Tab/X selects dock actions. Action buttons stay
below the scrolling content; only relevant outside installation controls appear.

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
