#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
SOURCE="${ROOT}/addons/VanSeats"
PZ_ROOT="/home/deck/.local/share/Steam/steamapps/compatdata/108600/pfx/drive_c/users/steamuser/Zomboid"
DEST="${PZ_ROOT}/mods/CamperVanUI_VanSeats"
grep -qx 'id=CamperVanUI_VanSeats' "${SOURCE}/42/mod.info"
test -d "${SOURCE}/common"
ssh -o BatchMode=yes -o ConnectTimeout=8 steamdeck "set -eu
 test -f /home/deck/.local/share/Steam/steamapps/appmanifest_108600.acf
 test -d '${PZ_ROOT}'
 test -f '${PZ_ROOT}/mods/CamperVanUI/42/mod.info'
 test ! -L '${DEST}'
 test ! -L '${DEST}/common'
 test ! -L '${DEST}/42'
 if pgrep -f '[P]rojectZomboid64|[z]ombie.gameStates.MainScreenState' >/dev/null; then
   echo 'Game running: defer VanSeats synchronization'; exit 1
 fi
 mkdir -p '${DEST}/common' '${DEST}/42'"
for payload in common 42; do
    rsync -a --delete --exclude=.DS_Store "${SOURCE}/${payload}/" "steamdeck:${DEST}/${payload}/"
    differences=$(rsync -acni --delete --exclude=.DS_Store "${SOURCE}/${payload}/" "steamdeck:${DEST}/${payload}/")
    test -z "${differences}" || { printf '%s\n' "${differences}" >&2; exit 1; }
    printf '[VanSeats deploy] Verified %s/ checksum parity\n' "${payload}"
done
echo '[VanSeats deploy] Optional addon delivered; enabled lists and saves unchanged. Game not launched.'
