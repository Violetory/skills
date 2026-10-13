#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./common.sh
source "${SCRIPT_DIR}/common.sh"

label=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --label)
      label="${2:-}"
      shift 2
      ;;
    *)
      printf 'Unknown argument: %s\n' "$1" >&2
      exit 1
      ;;
  esac
done

CODEX_HOME="$(provider_sync_codex_home)"
SNAPSHOT_ROOT="$(provider_sync_chat_snapshot_root)"
TIMESTAMP="$(provider_sync_timestamp)"
SNAPSHOT_NAME="${TIMESTAMP}"

if [[ -n "${label}" ]]; then
  SNAPSHOT_NAME="${SNAPSHOT_NAME}-$(provider_sync_slugify "${label}")"
fi

SNAPSHOT_DIR="${SNAPSHOT_ROOT}/${SNAPSHOT_NAME}"
provider_sync_require_path "${CODEX_HOME}" "Codex home"

mkdir -p "${SNAPSHOT_DIR}"

for relative_path in \
  "history.jsonl" \
  "session_index.jsonl" \
  "sessions" \
  "archived_sessions" \
  ".codex-global-state.json" \
  ".codex-global-state.json.bak" \
  "state_5.sqlite" \
  "state_5.sqlite-shm" \
  "state_5.sqlite-wal" \
  "logs_2.sqlite" \
  "logs_2.sqlite-shm" \
  "logs_2.sqlite-wal"
do
  provider_sync_copy_if_present "${CODEX_HOME}/${relative_path}" "${SNAPSHOT_DIR}/${relative_path}"
done

cat > "${SNAPSHOT_DIR}/manifest.txt" <<EOF
created_at=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
source_codex_home=${CODEX_HOME}
snapshot_mode=chat-only
label=${label}
default_restore_behavior=restore chat files then sync to current provider
EOF

ln -sfn "${SNAPSHOT_DIR}" "${SNAPSHOT_ROOT}/latest"

printf 'Created chat snapshot: %s\n' "${SNAPSHOT_DIR}"
