# T2 half-body collision overlap — 2026-11-03

## Finding

The user reported being able to drive one T2 approximately halfway into another
without cheats. Offline inspection confirms a collider inheritance bug in the
T2 integration, unrelated to the UV repack.

`CVUIT2VanBase` copied the vanilla van's `template = VanCollision`. In this B42
build, `template_van_collision.txt` sets `useChassisPhysicsCollision = false` and
adds three compound physics boxes. Their coordinates assume the vanilla model's
**1.82** scale; the T2 deliberately uses **1.0**. Consequently the T2's declared
full-size `physicsChassisShape` was disabled while the undersized compound boxes
were active. The actual installed `VehicleScript.Load` reproduces this state:

| Resolved property | Before | Corrected |
| --- | --- | --- |
| Vehicle model scale | 1.0 | 1.0 |
| Main chassis collider enabled | false | true |
| Inherited compound boxes | 3 | 0 |
| Base collision dimensions, width × height × length | 0.8956 × 0.4451 × 2.2857 m | 1.85 × 1.50 × 4.40 m |

The old base box has about 48% of the intended width and 52% of the intended
length. The other inherited boxes cover the upper van body at similarly small
scale. This explains substantial visible overlap before physical contact.

The installed `VehicleScript.toBullet()` bytecode confirms that chassis geometry
is included only when both the chassis exists and `useChassisPhysicsCollision`
is true. It also appends every custom physics shape; merely enabling the chassis
would retain the three unwanted boxes.

## Correction

- `build-preview.py` removes exactly one `VanCollision` template reference from
  the private copied vanilla baseline, alongside the existing skin cleanup. It
  rejects a changed reference baseline requiring re-audit. Vanilla files remain
  read-only; native engine, parts and maintenance templates are preserved.
- `vehicle.txt.in` explicitly enables the existing full-size T2 chassis.
- The optional preview was regenerated from the same repacked READY, atlas and
  AO. Only `common/media/scripts/vehicles/CVUIVWT2.txt` changed in the payload.
  All models, textures, animations and runtime Lua are byte-identical.
- `CheckNativeScripts.java` now verifies the effective chassis flag, absence of
  inherited shapes, full dimensions and centered placement using the real loader.
  `check-native.py` rejects disabled chassis, undersized chassis and inherited
  van compound-collider corruptions in addition to the preceding seven controls.

## Evidence and limits

- [Before-loader output](evidence/t2-collision-20261103/before-loader.log) records
  disabled chassis and all three undersized boxes.
- [Original-script rejection](evidence/t2-collision-20261103/original-rejected.log)
  confirms the newly added guard catches the actual preceding delivered script.
- [Collision report](evidence/t2-collision-20261103/collision.json) pins the game
  JAR and before/after values.
- [File validation](evidence/t2-collision-20261103/native-validation.json): all 20
  FBXs and the actual VehicleScript loader pass, with ten corruption controls.
- [Payload preservation](evidence/t2-collision-20261103/payload-preservation.json):
  only the vehicle script changed; all art and Lua are preserved.
- `./scripts/validate.sh`, Python syntax and `git diff --check` pass. Local logs
  and bytecode inspection are under `.local/t2-collision-20261103/`.

The user subsequently reported that this behavior had not occurred during their
earlier T2 use. Preserve that observation: the offline evidence proves the bug in
the immediately preceding delivered script, but does not establish which earlier
runtime/build differed or why previous driving did not expose it.

## Authorized Deck delivery

The user confirmed the Deck was on after being asked to close PZ for delivery.
The deployment script's game-closed preflight passed, and the correction was
synced with checksum parity for both `common/` and `42/`. The preview was already
globally enabled. Saves and mod lists were preserved; no helper, fixture or game
launch was delivered. See [delivery receipt](evidence/t2-collision-20261103/deck-delivery.json).
The earlier collision/preservation reports describe the offline preparation
stage before this separately authorized sync.

At this delivery stage, native collision behavior was still unverified. The user
then explicitly requested Mac testing; the scoped result follows. Existing Deck
vehicles are expected to use the corrected script on reload; no save edits or
replacement spawns are proposed. That particular saved-vehicle reload behavior
remains unverified. Changes are uncommitted and unpushed.

## User-authorized native Mac test

**Passed for three low-speed T2-to-T2 contact cases on B42.21.0.** Fresh test
vehicles stopped at their body boundaries instead of reproducing the reported
half-body penetration. Real keyboard throttle/brake input was sent through CUA;
the game ran its normal native vehicle controller and Bullet physics. No vehicle
noclip or physics-position setters were used during the contact tests.

| Contact case | Peak driver speed | Maximum outline overlap |
| --- | ---: | ---: |
| Front into rear | 3.51 km/h | 6.1 mm |
| Front into front | 6.77 km/h | 5.3 mm |
| Front into side | 9.38 km/h | 13.2 mm |

The measurement helper transformed the 1.85 × 4.40 m body rectangle's corners
with the supported native `getWorldPos` API, then used the separating-axis test
on the resulting ground-plane outlines. It sampled approximately every 100 ms.
These small outline overlaps include float/contact and projection effects; they
are not exact measurements of individual Bullet manifold points. The acceptance
threshold was 50 mm; all cases remained well below it while light throttle was
held against contact. Raw samples and actual native screenshots are retained.

![Native PZ front contact](evidence/t2-collision-native-20261103/front-contact.png)

![Native PZ side contact](evidence/t2-collision-native-20261103/side-contact.png)

These are the game's own **1280 × 800 F10 screenshots**, triggered via CUA and
written inside the private test cache. They are not Blender renders. The
[rear-contact screenshot](evidence/t2-collision-native-20261103/rear-contact.png)
is also retained.

### Isolation, setup and cleanup

The installed bridge targeted a different fixture, so a separate temporary
combined startup/read connection used the existing frozen `a264039` adapter and
verified agent. It did not restart or reconfigure either installed broker.
The source was the registered, already opted-in **disposable development fixture**
`PZDevBridge_FixtureSmoke`, copied into new private caches. All 530 original source
save files still match their before-test hashes. No normal gameplay save was
imported, and no Deck or Blender operation occurred during this test.

The frozen remembered-save path loaded the successful run in 8.661 seconds and
automatically acknowledged the normal start gate. Native factories, repair, keys
and driver entry prepared the test pair. Only the disposable character received
god/ghost/invisible flags. Each new case replaced only the helper's own test
vehicles and began with separated bodies. The exact tested vehicle-script hash
matches the local corrected production preview and the checksum-delivered fix.

The normal in-game **Quit to Desktop** path recorded Saving worldgen params,
Saving GlobalModData and `GameThread exited.` All four temporary test brokers
were then stopped; their private histories and test copies remain intact.
The installed frozen release's source/JAR inventory still verifies unchanged.

Earlier setup attempts are retained under `.local/t2-collision-native-20261103/`:
a pre-JVM file-access stall, exact disposable marker validation, and two helper
telemetry errors (unexposed polygon fields and a disallowed `.csv` extension).
They supplied no collision acceptance. Automatic review initially refused the
marker correction; read-only registry/source-hash checks proved the source was
the disposable fixture, after which copying its original marker passed review.
The successful run used supported world-position calls and `.txt` telemetry and
recorded no helper Lua exceptions. No native capture ticket was dispatched.

Evidence: [native results](evidence/t2-collision-native-20261103/native-results.json),
[compressed samples](evidence/t2-collision-native-20261103/samples.csv.gz),
[events](evidence/t2-collision-native-20261103/events.txt),
[preservation](evidence/t2-collision-native-20261103/preservation.json) and
[fixed test helper](../tests/native/t2_collision_fixture.lua).

This pass covers newly spawned T2-to-T2 contact in singleplayer on the Mac.
Existing Deck save/reload, wall/high-speed collisions, towing, physical controller,
multiplayer and broad performance acceptance remain separate.
