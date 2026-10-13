#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./common.sh
source "${SCRIPT_DIR}/common.sh"

snapshot_dir=""
deep_restore="0"
run_sync="1"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --snapshot)
      snapshot_dir="${2:-}"
      shift 2
      ;;
    --latest)
      snapshot_dir="$(provider_sync_chat_snapshot_root)/latest"
      shift
      ;;
    --deep)
      deep_restore="1"
      shift
      ;;
    --no-sync)
      run_sync="0"
      shift
      ;;
    *)
      printf 'Unknown argument: %s\n' "$1" >&2
      exit 1
      ;;
  esac
done

if [[ -z "${snapshot_dir}" ]]; then
  snapshot_dir="$(provider_sync_chat_snapshot_root)/latest"
fi

CODEX_HOME="$(provider_sync_codex_home)"
BACKUP_SCRIPT="${SCRIPT_DIR}/backup-chat-state.sh"
CODEx_PROVIDER_SCRIPT="${SCRIPT_DIR}/codex-provider.sh"

provider_sync_require_path "${CODEX_HOME}" "Codex home"
provider_sync_require_path "${BACKUP_SCRIPT}" "backup script"
provider_sync_require_path "${CODEx_PROVIDER_SCRIPT}" "provider sync wrapper"
provider_sync_require_path "${snapshot_dir}" "chat snapshot"

# Resolve the requested snapshot before creating the rollback snapshot so
# `--latest` keeps pointing at the intended restore source.
SNAPSHOT_DIR="$(cd "${snapshot_dir}" && pwd -P)"

ROLLBACK_OUTPUT="$("${BACKUP_SCRIPT}" --label pre-restore)"
printf '%s\n' "${ROLLBACK_OUTPUT}"

for relative_path in \
  "history.jsonl" \
  "session_index.jsonl" \
  "sessions" \
  "archived_sessions" \
  ".codex-global-state.json" \
  ".codex-global-state.json.bak"
do
  provider_sync_restore_path "${SNAPSHOT_DIR}/${relative_path}" "${CODEX_HOME}/${relative_path}"
done

if [[ "${deep_restore}" == "1" ]]; then
  for relative_path in \
    "state_5.sqlite" \
    "state_5.sqlite-shm" \
    "state_5.sqlite-wal" \
    "logs_2.sqlite" \
    "logs_2.sqlite-shm" \
    "logs_2.sqlite-wal"
  do
    provider_sync_restore_path "${SNAPSHOT_DIR}/${relative_path}" "${CODEX_HOME}/${relative_path}"
  done
fi

printf 'Restored chat snapshot: %s\n' "${SNAPSHOT_DIR}"

if [[ "${run_sync}" == "1" ]]; then
  "${CODEx_PROVIDER_SCRIPT}" sync
fi
