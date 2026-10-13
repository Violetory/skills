---
name: provider-sync
description: Use when the user needs to keep Codex chats visible after switching `model_provider`, back up current Codex chat/session files, resync historical sessions to the current provider, or restore the latest chat snapshot without rolling back `config.toml` or `auth.json`.
---

# Provider Sync

## Overview

This skill wraps the README-installed global `codex-provider-sync` package with Codex's bundled Node.js 24 runtime, then adds chat snapshot and restore scripts for `~/.codex`.

Use it before switching providers, after switching providers and losing old chat visibility, or when the user asks to back up or restore Codex conversation data without changing the current provider configuration.

## Workflow

1. Inspect current provider visibility with `scripts/codex-provider.sh status`.
2. Before switching providers, create a snapshot with `scripts/backup-chat-state.sh`.
3. After switching providers, restore the latest snapshot with `scripts/restore-chat-state.sh --latest`.
4. If chat files are already present and only metadata is wrong, run `scripts/codex-provider.sh sync`.
5. If a previous sync went wrong, use the native tool backup with `scripts/codex-provider.sh restore <backup-dir> --no-config`.

## What The Scripts Do

### `scripts/codex-provider.sh`

Runs the vendored `codex-provider-sync` CLI with Codex's bundled Node.js 24 runtime so the user does not need to upgrade the system `node`.

Use this wrapper for:

- `status`
- `sync`
- `switch <provider-id>`
- `restore <backup-dir> --no-config`
- `prune-backups --keep <n>`

### `scripts/backup-chat-state.sh`

Creates a chat-focused snapshot under `~/.codex/backups_state/chat-snapshots/<timestamp>`.

The snapshot includes:

- `history.jsonl`
- `session_index.jsonl`
- `sessions/`
- `archived_sessions/`
- `.codex-global-state.json`
- `.codex-global-state.json.bak`
- `state_5.sqlite` and its WAL/SHM files
- `logs_2.sqlite` and its WAL/SHM files

It does **not** copy `config.toml` or `auth.json`.

### `scripts/restore-chat-state.sh`

Restores a snapshot without rolling back the current provider config.

Default restore behavior:

- creates a rollback snapshot of the current chat state first
- restores chat/session files and global workspace visibility files
- leaves `config.toml` and `auth.json` untouched
- runs `scripts/codex-provider.sh sync` so restored chats become visible under the **current** provider

Optional deep restore:

- pass `--deep` only when Codex is closed and you need to restore `state_5.sqlite*` and `logs_2.sqlite*` from the snapshot as well

## Safety Notes

- Do not edit rollout files or `state_5.sqlite` manually when these scripts can do it.
- `encrypted_content` histories can become visible across providers but may still fail to continue or compact under the wrong provider/account.
- If the CLI reports that `state_5.sqlite` is busy, close Codex and retry.
- Default restore is the safe path for "switch provider, then make old chats visible again" because it reuses the current `model_provider` instead of restoring an old one.

## Recommended Commands

```bash
scripts/codex-provider.sh status
scripts/backup-chat-state.sh
scripts/restore-chat-state.sh --latest
scripts/codex-provider.sh sync
```
