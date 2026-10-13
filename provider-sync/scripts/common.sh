#!/usr/bin/env bash
set -euo pipefail

provider_sync_skill_dir() {
  cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd
}

provider_sync_codex_home() {
  if [[ -n "${CODEX_HOME:-}" ]]; then
    printf '%s\n' "${CODEX_HOME}"
    return
  fi
  if [[ -n "${PROVIDER_SYNC_CODEX_HOME:-}" ]]; then
    printf '%s\n' "${PROVIDER_SYNC_CODEX_HOME}"
    return
  fi
  printf '%s\n' "${HOME}/.codex"
}

provider_sync_repo_dir() {
  if [[ -n "${PROVIDER_SYNC_REPO:-}" ]]; then
    printf '%s\n' "${PROVIDER_SYNC_REPO}"
    return
  fi
  printf '%s\n' "${HOME}/.npm-global/lib/node_modules/codex-provider-sync"
}

provider_sync_node_bin() {
  if [[ -n "${PROVIDER_SYNC_NODE:-}" ]]; then
    printf '%s\n' "${PROVIDER_SYNC_NODE}"
    return
  fi
  printf '%s\n' "/Users/violet/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/bin/node"
}

provider_sync_cli_path() {
  printf '%s\n' "$(provider_sync_repo_dir)/src/cli.js"
}

provider_sync_chat_snapshot_root() {
  if [[ -n "${PROVIDER_SYNC_CHAT_SNAPSHOT_ROOT:-}" ]]; then
    printf '%s\n' "${PROVIDER_SYNC_CHAT_SNAPSHOT_ROOT}"
    return
  fi
  printf '%s\n' "$(provider_sync_codex_home)/backups_state/chat-snapshots"
}

provider_sync_timestamp() {
  date -u +"%Y%m%dT%H%M%SZ"
}

provider_sync_require_path() {
  local path="$1"
  local label="${2:-path}"
  if [[ ! -e "${path}" ]]; then
    printf 'Missing %s: %s\n' "${label}" "${path}" >&2
    exit 1
  fi
}

provider_sync_slugify() {
  local input="${1:-}"
  local lower
  lower="$(printf '%s' "${input}" | tr '[:upper:]' '[:lower:]')"
  lower="$(printf '%s' "${lower}" | sed -E 's/[^a-z0-9]+/-/g; s/^-+//; s/-+$//; s/-{2,}/-/g')"
  if [[ -z "${lower}" ]]; then
    lower="snapshot"
  fi
  printf '%s\n' "${lower}"
}

provider_sync_copy_if_present() {
  local source_path="$1"
  local destination_path="$2"
  if [[ ! -e "${source_path}" ]]; then
    return 0
  fi
  mkdir -p "$(dirname "${destination_path}")"
  cp -Rp "${source_path}" "${destination_path}"
}

provider_sync_restore_path() {
  local source_path="$1"
  local destination_path="$2"
  rm -rf "${destination_path}"
  if [[ -e "${source_path}" ]]; then
    mkdir -p "$(dirname "${destination_path}")"
    cp -Rp "${source_path}" "${destination_path}"
  fi
}
