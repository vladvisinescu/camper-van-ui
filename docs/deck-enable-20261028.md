# Steam Deck preview and enablement — 2026-10-28

Tracking: COD-194 / COD-183. The user explicitly requested syncing the verified
preview and enabling it globally and in the latest save. This supersedes earlier
Deck-disable/Mac-only scope for this implementation.

- Source payload: `c69d866` (microwave countdown, native label and approved diorama).
- Active user-data root: `/home/deck/.local/share/Steam/steamapps/compatdata/108600/pfx/drive_c/users/steamuser/Zomboid`.
- Latest-save pointer: `Sandbox/2026-10-28_00-59-23`, verified before modification.
- Enabled in `mods/default.txt` and `Saves/Sandbox/2026-10-28_00-59-23/mods.txt`.
- Both files contain exactly one `mod = CamperVanUI,` entry. Removing that new
  line reproduces each original file exactly; other mods/maps/order are unchanged.
- NeatUI_Framework was already enabled in both lists. Its Workshop metadata is
  installed at `3508537032/mods/NeatUI_Framework/42/mod.info`.

The existing `scripts/deploy-steamdeck.sh` was invoked through Bash (it is not
executable in this checkout). Only CamperVanUI/common/ and CamperVanUI/42/ were
synchronized. Checksum-mode dry runs confirmed both directories match source.
The resulting payload contains 49 production files and no temporary native helper.

Before synchronization, backed up the previous mod payload, both mod lists and
latestSave.ini under the active user-data root:
`Backups/CamperVanUI-enable-20261028T235346/`.
The backup contains before/after hashes and the exact selected-save path.
Configuration writes used same-directory temporary files and atomic replacement,
with guards against changed settings or a running game and rollback on failure.
The latest-save pointer was not changed.

Final global/latest-save mod-list SHA-256 (both files):
`179b05276805b4cab67cc38f7236f48b57903d0178c57b79570986f37232095f`.

The game was not running and was not launched. Deployment parity and configuration
enablement are verified; physical Deck/controller/runtime acceptance is pending.
No other chat was notified. Local evidence is in the originating chat's
`deck-camper-enable-evidence/backup.json` and `enabled.json`.
