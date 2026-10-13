#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./common.sh
source "${SCRIPT_DIR}/common.sh"

NODE_BIN="$(provider_sync_node_bin)"
CLI_PATH="$(provider_sync_cli_path)"

provider_sync_require_path "${NODE_BIN}" "Node.js runtime"
provider_sync_require_path "${CLI_PATH}" "codex-provider-sync CLI"

export NODE_NO_WARNINGS=1
exec "${NODE_BIN}" "${CLI_PATH}" "$@"
