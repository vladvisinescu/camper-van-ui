#!/usr/bin/env bash
# Explicit opt-in T2 delivery. Never edits save/mod lists or launches the game.
set -euo pipefail
REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
SOURCE="${REPO_ROOT}/previews/VWT2"
PZ_ROOT='/home/deck/.local/share/Steam/steamapps/compatdata/108600/pfx/drive_c/users/steamuser/Zomboid'
DEST="${PZ_ROOT}/mods/CamperVanUI_T2Preview"
test -d "${SOURCE}/common"
test ! -e "${SOURCE}/common/media/lua/client/ZZ_CVUIT2Native.lua"
grep -qx 'id=CamperVanUI_T2Preview' "${SOURCE}/42/mod.info"
ssh -o BatchMode=yes -o ConnectTimeout=8 steamdeck "set -eu
 test -f /home/deck/.local/share/Steam/steamapps/appmanifest_108600.acf
 test -d '${PZ_ROOT}'
 test -f '${PZ_ROOT}/mods/CamperVanUI/42/mod.info'
 test ! -L '${DEST}'
 test ! -L '${DEST}/common'
 test ! -L '${DEST}/42'
 if pgrep -f '[P]rojectZomboid64|[z]ombie.gameStates.MainScreenState' >/dev/null; then
   echo 'Game running: defer T2 synchronization'; exit 1
 fi
 if test -d '${DEST}'; then
   backup='${PZ_ROOT}/CamperVanUI-backups/T2-'\$(date +%Y%m%d-%H%M%S)
   mkdir -p \"\${backup}\"
   cp -a '${DEST}/.' \"\${backup}/\"
 fi
 mkdir -p '${DEST}/common' '${DEST}/42'"
for payload in common 42; do
    rsync -a --delete --exclude=.DS_Store "${SOURCE}/${payload}/" "steamdeck:${DEST}/${payload}/"
    differences=$(rsync -acni --delete --exclude=.DS_Store "${SOURCE}/${payload}/" "steamdeck:${DEST}/${payload}/")
    test -z "${differences}" || { printf '%s\n' "${differences}" >&2; exit 1; }
    printf '[T2 deploy] Verified %s/ checksum parity\n' "${payload}"
done
ssh steamdeck "if grep -Eq '^[[:space:]]*mod = CamperVanUI_T2Preview,' '${PZ_ROOT}/mods/default.txt'; then
 echo '[T2 deploy] Preview already globally enabled.'
else
 echo '[T2 deploy] Enable Camper Van UI - T2 Preview in your test setup. Mod/save lists unchanged.'
fi"
echo '[T2 deploy] Payload current; no helper, fixture save or game launch delivered.'
