# T2 native smoke test and Deck delivery — 29 October 2026

**Ready for an experimental Deck test; full acceptance remains open.** The user
authorized the pending native pass and conditional sync, then explicitly chose
the quick route to a worthwhile Deck test. The broader checklist was shortened
to loading/rendering, driver entry, engine start, short movement/braking, native
awning state/drive lock, stow and save/reload. No other session was messaged.

## Start the Deck test

In Project Zomboid, choose **Load → Sandbox → CVUIT2_DeckSmoke_20261029**.
The T2 is already spawned beside the test character. This separate disposable
save enables CamperVanUI_T2Preview together with the main mod and the existing
K20 fixture dependencies; those Workshop dependencies were verified installed.
Do not use Continue to select this new test: its previous target was preserved.
The main mod remains globally enabled; the optional T2 was not globally enabled.
No existing Deck save or enabled-mod list was edited. The game was not launched
on Deck. This is a cheat-enabled disposable fixture, not a gameplay save.

The engine has fuel and a healthy starter battery, the awning is stowed, and all
camper equipment mounts remain empty (160 cargo units, zero reservation). Roof
props grant no free facilities. Installation/cooking/sleep still need testing.

## Observed native evidence

The established private noSteam application used the separate cloned world
`CVUIT2_20261029_Run1`, not normal Mac data or shared testing saves. Native
loading, all twenty render parts, driver seat 0 via vanilla entry dispatch,
engine start, short keyboard movement and braking were observed. The journal
records positive speed followed by zero, and the same persisted vehicle was
loaded across cold restarts. This is not a full driving/collision acceptance.

Awning deployment changed actual native door state and `isOperational()` became
false. After correcting the animation take name, an extended endpoint visibly
restored after reload; stow retracted the canopy and released the native drive
lock. The fixed fixture called the actual authority function; V-menu selection
and physical controller behavior are not claimed by that command-driven check.

The first native pass exposed and corrected:

- A vanilla skin inherited from the mechanical template, which displaced the
  T2 atlas at skin index zero. The private baseline now strips that skin.
- Opposite vertical texture origin in the actual GPU path. Only derived PNGs
  are vertically converted; upstream READY, master and textures remain intact.
- Native model rebuilds discarding early visibility callbacks. A bounded loop
  reasserts the public idempotent model setter for nineteen submodels. The
  private Java `getModelInfoForPart` method cannot be called from Lua.
- The awning's imported take is `Native awning export`, not its FBX filename.
  Its native animation binding now uses the actual take name.

A temporary 180-degree render-transform experiment was rejected and removed.
Delivery retains the original export axis convention; wheel handedness, exact
facing/alignment and the visual side of all entry paths still require review.
The final diagnostic save was repaired/refuelled before copying. Rear entry was
attempted but did not complete in the short pass; it is explicitly pending.

The current render remains too harsh in contrast, and glazing/material behavior
needs visual tuning. This delivery is useful for inspection and interaction
feedback, not a claim of polished rendering or release readiness.

## Verification and boundaries

All 20 host Lua specs pass. The actual bundled B42 importer and VehicleScript
loader accept twenty FBXs, three ordered passengers and four wheels; the awning
has 55 bones. Five negative controls reject bad seat count, inherited skin,
incorrect awning take, detached sliding glass and the original over-budget rig.
These file tests remain separate from the native observations above.

Both main common/42 and optional T2 common/42 were synced to the active Proton
prefix and checksum-verified. Only those exact payload directories permit
rsync deletion. The new test save was copied to a previously absent destination
without deletion and checksum-verified. Global default.txt and latestSave.ini
hashes match before/after. Previous main payloads were backed up on Deck under
`CamperVanUI-backups/T2Smoke-*`. The optional deploy script also backs up an
existing optional payload before replacement and refuses a running game.

The Mac game is closed. Its original settings, default mod list, latest-save
selection and main mod payload were restored; the temporary helper was removed.
The new private disposable world and evidence remain for follow-up. Live Blender
was released to another session and was not used during this pass.

Pending: front passenger/rear entry and all exits; normal V-menu actions; full
steering/reverse/collision and wheel alignment; lighting/glass destruction;
cargo/equipment installation and cooking/sleep; towing; physical Deck/controller;
performance and independent multiplayer. COD-196 without-NeatUI fresh-boot
acceptance is not established by this pass (NeatUI was enabled in this fixture).

## Evidence

- [Native awning endpoint screenshot](evidence/vw-t2-native-20261029/awning-restored.png)
  is an actual game capture from the selected unrotated definition, not Blender.
- [Native journal](evidence/vw-t2-native-20261029/CVUIT2-evidence.txt), including
  failed/diagnostic attempts; only the bounded successes above are claimed.
- [File checks](evidence/vw-t2-native-20261029/native-validation.json) and
  [host checks](evidence/vw-t2-native-20261029/host-validation.log).
- [Deck delivery log](evidence/vw-t2-native-20261029/deck-delivery.log) and
  [configuration parity](evidence/vw-t2-native-20261029/config-parity.json).

## Actual latest save duplicate requested afterward

The user then requested their actual latest save duplicated with the T2 near the
character, and closed the Deck game for preparation. Source
`2026-10-28_00-59-23` was cloned as
`2026-10-28_00-59-23_T2_Test_20261029`. All 469 source files and global settings
were checksum-verified unchanged; the initial clone matched exactly, and only
the copy's mods.txt was then changed. All existing enabled mods were preserved.
A full source/copy SHA-256 manifest was saved on Deck under
`CamperVanUI-backups/actual-save-T2-copy-20261029.json`.

A separate temporary mod, `CVUIT2_ActualSaveFixture_20261029`, is enabled only in
that copy. Its world-name guard refuses any other world; the source is retained
in `tests/native/t2_actual_save_fixture.lua`, outside deployed runtime roots.
After OnGameStart, it chooses a loaded outdoor clear 5x7 tile footprint within
24 tiles, avoiding other vehicles. It uses the native vehicle factory, grants
one matching key, fills/repairs the new car and leaves camper equipment empty.
It does not change the character's position, cheats, clock or other vehicles.
A durable world/vehicle marker prevents repeated spawns across reloads; blocked
terrain causes bounded refusal rather than a forced placement. Host checks
covered original-world isolation, one spawn/key, completed-state idempotency
and blocked-terrain refusal. Runtime placement is verified separately below.

### Paused at the user's request

The user launched the copied-save test but reported that Deck loading was taking
forever, then explicitly asked to resume tomorrow because they were sleepy.
Stop active testing/monitoring; do not schedule a follow-up or control the game.
At the last bounded read there was no placement result, no current-world loading
line and no serialized T2 row in the copied vehicles.db. Placement is therefore
**prepared, not verified complete**. The one-time helper remains installed and
enabled only in the copy; it may execute if that copy finishes loading. On resume,
first inspect its result file/log and copy database before doing anything that
could spawn another car. The original 469-file checksum manifest and unchanged
global settings were already verified during preparation. No push was made.
Current actual-copy helper/doc follow-up changes are uncommitted.

### User follow-up on 2026-10-29

The user subsequently confirmed the van spawned correctly on the Deck, but
reported glitching bodywork. This is user-observed placement, not an independent
readback of the Deck result file/database. They authorized a fresh isolated Mac
retest and then fixing the reproduced visual problem. No further spawn was
requested or performed in the Deck copy.
