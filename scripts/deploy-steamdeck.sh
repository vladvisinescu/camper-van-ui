#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "${SCRIPT_DIR}/.." && pwd)"
DECK_HOST="steamdeck"
STEAM_ROOT="/home/deck/.local/share/Steam"
PZ_ROOT="${STEAM_ROOT}/steamapps/compatdata/108600/pfx/drive_c/users/steamuser/Zomboid"
MOD_ROOT="${PZ_ROOT}/mods/CamperVanUI"

# Validate the source before creating or synchronizing any remote directory.
test -d "${REPO_ROOT}/common"
test -f "${REPO_ROOT}/42/mod.info"
grep -qx 'id=CamperVanUI' "${REPO_ROOT}/42/mod.info"

REMOTE_CHECK=$(cat <<EOF
set -eu
test -f '${STEAM_ROOT}/steamapps/libraryfolders.vdf'
test -f '${STEAM_ROOT}/steamapps/appmanifest_108600.acf'
test -d '${PZ_ROOT}'
test -f '${PZ_ROOT}/mods/default.txt'
test ! -L '${MOD_ROOT}'
test ! -L '${MOD_ROOT}/common'
test ! -L '${MOD_ROOT}/42'
if pgrep -f '[P]rojectZomboid64|[z]ombie.gameStates.MainScreenState' >/dev/null; then
    echo '[CamperVanUI deploy] Game running: defer synchronization' >&2
    exit 1
fi
mkdir -p '${MOD_ROOT}/common' '${MOD_ROOT}/42'
if grep -Eq '^[[:space:]]*mod = CamperVanUI,' '${PZ_ROOT}/mods/default.txt'; then
    echo '[CamperVanUI deploy] Mod enabled in default.txt.'
else
    echo '[CamperVanUI deploy] Enable Camper Van UI in the game before testing.'
fi
EOF
)

echo "[CamperVanUI deploy] Validating ${DECK_HOST}:${PZ_ROOT}"
ssh -o BatchMode=yes -o ConnectTimeout=8 "${DECK_HOST}" "${REMOTE_CHECK}"

sync_payload() {
    local payload="$1"
    local source_path="${REPO_ROOT}/${payload}/"
    local destination="${DECK_HOST}:${MOD_ROOT}/${payload}/"
    echo "[CamperVanUI deploy] Syncing ${payload}/"
    rsync -a --delete --exclude=.DS_Store "${source_path}" "${destination}"
    local differences
    differences=$(rsync -acni --delete --exclude=.DS_Store "${source_path}" "${destination}")
    if [[ -n "${differences}" ]]; then
        printf '%s\n' "${differences}" >&2
        echo "[CamperVanUI deploy] ERROR: ${payload}/ checksum parity failed" >&2
        return 1
    fi
    echo "[CamperVanUI deploy] Verified ${payload}/"
}

sync_payload common
sync_payload 42
echo '[CamperVanUI deploy] Preview is byte-for-byte current. Game was not launched.'
