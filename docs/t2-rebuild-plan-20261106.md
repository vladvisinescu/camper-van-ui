# T2 model rebuild plan

6 November 2026. **Current direction: refine the approved old model.** After the
first scratch review, the user clarified that the old model was good and wanted
its body/plating inconsistencies corrected while retaining its forms and detailed
equipment. See the [current original-model refinement](t2-original-refinement-20261106.md).
The [scratch render record](t2-rebuild-render-20261106.md) remains a preserved study.
Native integration and game testing have not started for either replacement;
the user required stopping at Blender renders.

Latest requested finish: outer window-barricade perimeters are thicker while
inner horizontal bars keep their current thickness and spacing; both rear vent
panels are a subtle warm grey against the ivory band. See the separately saved
[current window-bar and vent review](t2-window-bars-vents-20261106.md).

Refine the current survival T2 using the actual approved source geometry. Preserve
its body shape, wheels, equipment, darker beige roof, short rack, cargo arrangement
and retractable awning. Restore the pale warm-ivory window band and the original
heavy rounded guards. Remove the hovering overlay plates and use the original
curved body skin for the panel construction, with fitted fasteners, aligned rust
and subtly faded, slightly lighter petrol paint.

Use Blender as the authoritative model, rig and game-export workspace, with
Artcraft tools for materials, painting, markings and selected mechanical parts.
The goal is a cleaner, lighter, easier-to-edit vehicle with sharper readable
surfaces and dependable native behavior. A fresh model needs new acceptance;
the existing vehicle's successful tests remain evidence for that vehicle.

## Preserve the design and game contracts

- Keep the silhouette, panel layout, connected window and lamp guards,
  2.0 m rack, fitted roof feet, taupe chest, straps, generator, LPG bottle,
  jerrycan, medical/electrical details, antenna and water filler. Keep the shovel
  absent. Use the latest petrol/beige and repacked runtime views as the starting
  color reference, then lighten the petrol blue slightly so lit shaded bodywork
  remains recognizably blue. Earlier white-roof renders are construction references
  only.
- Build the former plating as the vehicle's outer skin within each fixed or
  moving body assembly. Do not retain a duplicate original body surface beneath
  it or solve the gap by moving a second layer closer. Preserve intentional
  panel seams, edge returns and thickness, with door/hatch panels remaining
  separate moving assemblies. Inner structure remains only where it has a visible
  or structural modeling purpose.
- Preserve the compact cassette, flashing, gasket, folding arms, cloth and moving
  rail. Roof cargo and exterior equipment retain their present decorative
  roles. The integrated panel construction grants no new protection
  mechanic, facilities, fuel or extra storage.
- Keep `CamperVanUI_T2Preview`, `Base.CVUIVWT2`, existing native part IDs and
  passenger order: driver 0, front passenger 1, fixed rear position 2. Preserve
  cargo, item ownership, recovery-only facilities and the zero-capacity marker.
- Retain four wheels, four moving leaves and eight independent panes. Bars remain
  with the solid leaf/hardware when glass is removed. Keep the current twenty
  runtime models initially; optimize grouping only with a demonstrated reason.
- Retain the separate `previews/VWT2` package. The rebuild adds no mapped interior,
  walkable cells or teleportation. A modest visible cab and closed enclosure are
  part of the exterior asset.

The approved masters, current READY, runtime package and prior reports form a
frozen comparison baseline. Rebuilding does not require editing those files.

## What the previous work changes this time

| Finding | Rebuild decision |
| --- | --- |
| The user observes the current plating hovering over the original body | Replace the affected body surfaces with the panel design itself. Check section views and grazing angles for duplicate skins, unexplained gaps and protruding panel stacks. |
| The user reports that the current petrol blue reads as black under some lighting | Slightly lighten the body base color and review it in daylight, overcast light and lit shade, using the actual packaged texture and game shader. |
| Current package has 189,099 triangles and a largest imported mesh of 59,390 vertices | Budget each assembly before detailing. Count imported seam-split vertices separately from Blender vertices. |
| Paint improved from about 92 to 191 pixels/metre through the 2K repack | Allocate UV space intentionally from the beginning. Preserve 2K delivery initially. |
| The atlas has 10,778 islands, including thousands for small props and hardware | Use coherent unwraps and simpler geometry. Give repeated tiny hardware a deliberate allocation rather than fragmenting the atlas automatically. |
| Detailed PBR source renders differ substantially from the stock game shader | Review the actual packaged albedo in diffuse lighting at gameplay size throughout production. |
| A pale metal bake, stale UV handle and lost procedural edge field each broke appearance | Keep semantic material roles explicit, reacquire Blender data layers after mode changes and bake stable control maps before destructive operations. |
| Eight windows exceed the native six-window mask slots | Preserve independent pane models and neutral window masks. |
| The original 62-bone awning exceeded the stock 60-bone palette | Build a native-compatible rig from the outset, with headroom. |
| Vanilla inherited collision produced half-size contact volumes | Retain the explicit enabled chassis and verify effective loaded collision, not just mesh bounds. |
| A floor/blackout patch was needed after export | Author the enclosure and door returns deliberately in the new model. |
| The TextureCraft study showed color drift through import/export | Qualify the installed tool version on a calibration asset before adopting its full-vehicle output. |

These measurements and failures are recorded in the [UV repack](t2-uv-repack-20261103.md),
[material and roof](t2-metal-roof-20261102.md), [petrol/beige](t2-petrol-beige-20261103.md),
[TextureCraft](t2-texturecraft-20261103.md) and [collision](t2-collision-20261103.md)
records. Exact code contracts and source pointers are in the
[contract research](t2-rebuild-contract-research-20261106.md).

## Tool responsibilities

Installed versions inspected on this Mac: Blender 5.1.2, TextureCraft 0.3.2,
MaterialCraft 0.1.2, PhotoCraft 0.20.2, VectorCraft 0.21.1, CADCraft 0.17.1 and
SolidCraft 0.30.1. Pin the versions actually used in the build manifest.

| Tool | Planned role and handoff |
| --- | --- |
| Blender | Body and kit geometry, surface fitting, UVs, bake cages, rigs, animation, final assembly, native FBX exports and reproducible review cameras. The master scene owns final placement. |
| TextureCraft | Editable layers for chips, rust, handling marks, road dirt and cloth variation. Import a tagged painting copy with the approved UVs; return maps without regenerating UVs or changing the production rig. |
| MaterialCraft | Reusable petrol enamel, charcoal steel, zinc, taupe enamel, rubber and cloth materials. Portable `.mcmat` materials can feed TextureCraft; validate this with a small trial on the installed versions. |
| PhotoCraft and VectorCraft | Layered reference sheets, clean texture corrections, license plates, labels and markings. Export raster artwork through the controlled atlas pipeline. |
| CADCraft | Optional dimensioned profiles and mounting drawings. Use drawings to clarify fit; keep final game topology in Blender. |
| SolidCraft | Optional parametric brackets, cassette end fittings or rack mounts. Trial one part through OBJ/glTF before relying on exchange. Retopologize CAD tessellation where necessary. |

[TextureCraft](https://github.com/storytold/texturecraft) documents mesh-map baking,
masked painting and command automation;
[MaterialCraft](https://github.com/storytold/materialcraft) documents portable
materials for TextureCraft. [CADCraft](https://github.com/storytold/cadcraft)
documents drafting and drawing exports. SolidCraft's installed
`Contents/Resources/Licenses/README.md` documents parametric parts and mesh exchange;
it is a separate Tangency Labs application. Availability alone is not a tested
interchange workflow. Keep Blender-only construction as the fallback for parts.

## Geometry and texture budgets

The user made polygon reduction optional and prioritized the approved model's
appearance. Use selective reductions with measured surface error and matched
renders; preserve body silhouette, wheels, guards and awning motion. Removing
redundant body layers is preferable to blanket decimation. The original-model
review records its actual savings on the same evaluated source-scene basis.

The earlier approximately 60k allocation belonged to the scratch reconstruction;
it is no longer a target that justifies replacing the approved detailed equipment
or reshaping the old vehicle. Neither a triangle target nor a reduction percentage
is a proven Steam Deck performance limit.

Use a per-model warning around 40k **imported** vertices; retain the existing hard
guard of fewer than 65k. Aim for an awning rig of at most 48 bones if the motion
quality allows; up to 55 remains a reasonable fallback, with the native hard
ceiling of 60. Retain normalized weights and at most four influences per vertex.

Keep the current delivery texture dimensions initially: 2K albedo, mask and
lights; 1K rust and damage maps; tiny clear overlay. Their approximately 60 MiB
RGBA8 decoded size before mipmaps is storage arithmetic, not measured VRAM.
Use 4K authoring/bake maps where helpful, then generate the matching 2K package.

## Build stages and exit gates

### 1 Freeze references and prove the pipeline

Create a fresh source root with a manifest of baseline hashes and a component
inventory. Capture front, rear, both sides, roof and awning endpoints, plus fixed
1280×800 review cameras. Record the current body envelope, wheel centers, hinges,
sliding path, seat/entry anchors and tow points in one measurement file.

Build a minimal body blockout, four simple wheels, one hinged leaf with its pane
and a small awning mechanism trial. Include an asymmetric numbered UV chart,
distinct lamp/paint roles, an opaque enclosure and neutral glass.

**Exit gate:** the actual bundled B42 importer and VehicleScript loader agree on
scale, axes, corner normals, wheel placement, rig closure and clip names. Plan
one small native render check before detailed construction to verify texture
orientation, tint and glass: file checks previously missed the GPU-origin issue.
Native execution belongs to the implementation pass and its coordinated fixture.

### 2 Build the clean base vehicle

Use the approved original body curves, wheel arches, windows, doors and wheelbase.
Separate its original painted outer surfaces into the needed panel/motion groups,
retaining original UVs and custom-normal correspondence. Remove the overlay plates
and their duplicate skin construction. Do not reconstruct the van as a new generic
body or replace its detailed wheels and equipment with simpler approximations.

Maintain an editable source and a separate game-resolution version. Use limited
bevels to catch light and enough segments for the visible silhouette. Avoid a
blanket decimation pass. Author panel thickness, door jambs, aperture returns,
floor and dark backing so open doors and missing windows reveal coherent
surfaces rather than terrain or daylight.

The panel exterior defines the body envelope. Put necessary thickness and returns
inward rather than inflating the vehicle with a second outer layer. Editable
panels can remain separate objects where useful, but the delivered surface must
read as assembled bodywork with coherent seams. Inspect cross-sections and open
apertures to verify there is no redundant original skin behind the integrated
panels; intentional inner walls, supports and cab backing remain distinct.

**Exit gate:** neutral clay and wireframe views read correctly from all sides;
door and wheel sweeps clear their surrounds; shading and normals survive native
import. Grazing-angle views show integrated panelwork without hovering edges or
duplicate body layers. Each solid component is closed where appropriate;
intentional glass and cloth boundaries are checked according to their role.

### 3 Rebuild the survival kit and seat every attachment

Refine the integrated body's panel seams and fixings while preserving the original
guards and exterior kit. Keep the approved front/rear tube thickness, rounded
joints, welds and bolted/moving identities. Correct contact or hidden geometry
where necessary; do not redesign the kit to meet the retired scratch budget.
Fit rack feet, guard brackets, conduit clips, chest restraints and cassette pads
to the actual surface they touch.

Use reusable fastener families with a defined contact plane. Every bolt, nut,
washer and mounting pad records its target assembly and anchor. Fasteners belong
to that assembly's motion group, so door hardware follows the door and body
hardware stays fixed.

**Fastener contact procedure:**

1. Cast against the evaluated mounting surface, excluding the fastener itself.
   Record the hit point and local surface normal. For a body fixing, anchor to
   the integrated outer panel itself; for a bracket fixing, use its actual support.
   Do not project through that surface onto a discarded legacy shell.
2. Align the fastener axis with that normal. Seat the washer underside against
   the support and the head against the washer. Shafts enter the support; they
   do not suspend the head above it. A countersunk fastener uses a matching seat.
3. Sample the contact footprint, not only its center. On a curved panel, use an
   appropriately small washer, fitted backing pad or modeled seat when a flat
   fitting would visibly hover. Preserve intentional bracket stand-offs while
   seating their feet and fasteners.
4. Check signed gap, unintended penetration and angular alignment automatically.
   Starting tolerances: at most 0.25 mm unintended visible gap and 2° axis error
   for nominally perpendicular fixings. Deliberately angled or recessed mounts
   need explicit metadata. These tolerances are proposed modeling gates.
5. Repeat after modifiers, export and animation, with close-up grazing-light
   renders of curved front corners, side body panels, door mounts and roof feet.
   Reject floating rims, exposed hovering shafts and coplanar flicker.

Bake tiny screw slots or threads where they do not affect the silhouette.
Represented fasteners must still have convincing contact. Produce a contact
report with target, gap and orientation for every modeled attachment; inspect
each exception instead of accepting a few representative rays as whole-model proof.

**Exit gate:** all mounting records resolve; every contact failure is fixed or
explained by intentional construction. Show one overall view and one attachment
detail before weathering makes small gaps harder to see.

### 4 Build motion around the new geometry

Place hinges at the new hinge lines; define the slider's outward clearance and
aft travel deliberately. Parent each moving pane and its guards to the correct
leaf, while keeping pane removal independent. Retain the existing single Closing
clip convention and reverse playback for opening.

Preserve the approved awning mechanism and its extension control. Convert its
constraints and cloth construction to supported bones only for a separately
authorized delivery stage; keep the original source mechanism editable.
Check the entire sweep, including cloth
folds, arm joints, cassette ends, roof clearance, door clearance and roof cargo.
Avoid recreating the old over-budget rig. Preserve current authoritative state,
driving/towing rules and the 2.2-second movement gate unless timing is deliberately
changed in both the animation and its authority contract.

**Exit gate:** sampled full motion, matching leaf/pane skeletons, endpoint recovery,
valid weights and native bone limits pass. Test open and closed states after load
in the later runtime pass, rather than relying only on an animation preview.

### 5 Unwrap and paint for the game

Give visible integrated body panels at least the current approximate 191 px/m
starting density where the pack allows, and reserve more for the license plates.
Use larger coherent UV islands, explicit semantic ownership and mip-safe padding.
Start with 8-pixel gutters at final 2K for unique islands and inspect reduced
mips; revise after packing rather than treating the number as universal.

Keep unique paint, markings, lamps and state-dependent mask regions nonoverlapping.
Share UVs only for deliberately identical small hardware with the same native
material and wear behavior. Keep source material coordinates separate from
`GameUV`; use stable tags rather than old numeric polygon/owner IDs.

Qualify the TextureCraft round trip with color chips, alpha, labels and a small
panel: compare raw exported pixels independently of viewport tone mapping.
Reconcile the previously measured color drift before painting the complete car.
Use controlled geometric edge masks when low-poly curvature spreads wear across
whole faces. Place rust, paint loss and dirt according to seams, handling and
runoff while retaining the petrol-blue character and its balance with the beige
roof and charcoal hardware.

Slightly raise the petrol-blue base-color lightness. Prepare the current color
and two modestly lighter candidates under identical exposure, camera and lighting;
select the smallest change that keeps lit shaded panels visibly petrol blue
and distinguishable from charcoal guards. Check daylight, overcast light, lit
shade and nighttime lighting with the actual packaged texture. Do not brighten
the whole scene, change lamp emission or introduce painted highlights to make
the body appear lighter. Inspect accumulated AO and broad dirt layers so they
do not erase the intended color; retain local seam/contact shading and wear.

The old Armor semantic labels describe legacy authoring regions, not a separate
physical layer in this rebuild. Assign explicit body-paint/panel tags, then map
native tint, rust and damage roles deliberately so the new construction remains
compatible with existing part and pane behavior.

Bake fresh AO for the new geometry, isolating moving parts to avoid permanent
shadows from one pose. Keep contact shading restrained and exclude studio lights
and view-dependent highlights. Preserve PBR source maps for editing; the stock
vehicle shader receives only its supported maps.

**Exit gate:** actual packaged 2K albedo, native masks, alpha and wear maps agree
with the mesh. Compare against the old vehicle under identical diffuse lighting,
then inspect whole-vehicle readability and shimmer at gameplay zoom. A glossy
TextureCraft or Cycles beauty render is an additional art view.
The body must retain visible petrol-blue identity in the tested lit shaded views,
without lifting the approved charcoal hardware or beige roof unintentionally.

### 6 Package reproducibly and validate the replacement

Use an explicit component manifest with stable part, material, motion and anchor
tags. Generate exports, corner references, UV ownership and native selectors from
the new source. Replace the old source-specific partition logic, hardcoded shell
patch and region selectors deliberately; retain the meaningful validation guards.

Never transfer the old AO, corner arrays or weathering fields onto new topology
as if it were unchanged. Give the rebuild its own versioned lock/schema. Preserve
the current tested export coordinate convention as a complete unit; simplify it
only after independent native-coordinate comparisons demonstrate equivalence.

Run syntax/regression checks, actual native import/VehicleScript checks, UV and
normal checks, attachment reports, full animation comparisons and corruption
controls. Enforce the same 60-bone ceiling in authoring and import; the old
authoring allowance of 64 must not carry into this pipeline.

**Exit gate:** a clean rebuild from the saved sources reproduces the package and
reports. Preserve identity, ordered seats, glass, lamps, cargo and recovery paths.
Retain the corrected enabled 1.85 × 1.50 × 4.40 m chassis while the body envelope
is retained, and prohibit inherited `VanCollision`. Any intended envelope change
requires a matching collider/anchor review and new contact tests.

### 7 Accept in game and on the Deck

Use a disposable Mac fixture for targeted new regressions: appearance in daylight,
overcast light, lit shade and darkness, all leaves and panes, entry/exit, lamps,
damage/rust, awning states
and reload, wheel steering/suspension, low-speed body contact and towing clearance.
Test a copy of a disposable save containing the old vehicle to verify replacement
without respawning, losing cargo, mounted recovery items, keys or pane state.

Measure old and rebuilt vehicles in the same scene, camera, settings and warmed
conditions. Include one vehicle and a small repeated group, stowed and extended,
recording frame-time distribution and memory where measurable. Lower triangle
count alone does not prove a frame-rate gain; twenty render models and shader
cost still matter. Retain the previous contact result as a baseline, with wall,
high-speed and multiplayer cases explicitly separated if still untested.

After Mac acceptance, use the scoped T2 checksum deployment workflow with PZ
closed and settings/saves preserved. Check controller operation, normal zoom at
1280×800 and existing-vehicle reload on Deck. Deployment parity and user gameplay
acceptance remain distinct results.

**Exit gate:** the new asset is accepted visually, preserves the tested gameplay
contracts, passes attachment inspection and has measured performance suitable for
the target setup. Keep a reversible previous package until acceptance is complete.

## Deliverables and source ownership

Proposed new authoring root: `.local/t2-rebuild-20261106/`, separate from all old
art and payloads. Organize references, editable master, game source, textures,
exports and review renders there. Retain `.blend`, `.tcraft`, `.mcraft` and layered
artwork plus recipes, tool versions and source inventory. Store compact manifests,
build tools and evidence in the repository's established `tools/` and `docs/`
locations when implementation starts.

Checkpoint deliverables:

1. Frozen design sheet, measurement/anchor file and minimal native-import proof.
2. Clean integrated body with clay/wireframe, cross-section and grazing-angle views.
3. Full survival kit with attachment report and close-up evidence.
4. Game-compatible animated assembly and full-sweep checks.
5. Editable materials and paint layers with matched packaged-texture comparisons,
   including the slightly lighter petrol blue under the lighting review conditions.
6. Reproducible opt-in package, regression reports and source archive.
7. Scoped Mac/Deck acceptance record and controlled performance comparison.

Because `.local/` is ignored, explicitly archive and back up editable sources;
Git alone will not recover them. Preserve existing provenance while replacing
legacy geometry. Rebuilding electrical boxes from new geometry does not by itself
settle rights in reused textures or other material inputs. Publishing remains a
separate task.

## First implementation session

Begin with stage 1 and the base-body blockout: a fresh scene, locked comparison
references, clean coordinate/anchor metadata, an integrated outer body panel with
no duplicate legacy skin, one correctly seated fastener on its curved surface,
and a door/pane/wheel/awning export trial. Show the graybox overall, a panel
cross-section and the curved-panel fastener detail before final detailing.
The planning pass changed documentation only. The user subsequently authorized
modeling through Blender rendering; that separate review is recorded above.
Runtime integration, tests and delivery remain subsequent work.

## Visual references

Latest packaged-texture appearance, **existing Blender render**. This is the
design reference; its layered plating and darker blue are the two aspects the
new construction and paint must improve:

![Current petrol and beige T2](evidence/t2-uv-repack-20261103/runtime-overall.png)

Roof and awning construction, **earlier Blender source render**. The later
shortened rack, beige roof and taupe chest take precedence for the finished design:

![Roof and awning construction reference](evidence/t2-metal-roof-20261102/roof-and-awning-detail.png)
