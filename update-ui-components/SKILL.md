---
name: update-ui-components
description: Update the private toming-ui component library to the latest version and keep the host plus all module-federated subapps aligned. Use when asked to upgrade toming-ui, refresh the private UI library from the registry, unify component-library versions across the whole micro-frontend workspace, or sync federation shared versions after a private release.
---

# Update UI Components

## Overview

Handle requests like `更新组件库，统一联邦应用组件库版本为最新` by querying the latest `toming-ui` release from the private registry, updating the workspace catalog entry in `pnpm-workspace.yaml`, keeping every consumer on the `catalog:` protocol, syncing module federation shared declarations, refreshing the workspace lockfile, verifying the result with builds, and then committing and pushing only the version-upgrade files to the remote branch.

## Workflow

1. Query the latest private package version before changing anything.

```bash
pnpm view toming-ui version dist.tarball --json --registry=http://172.28.200.153:4873/
```

2. Discover all current consumers and federation configs before editing anything.
   Do not hard-code app paths.
   Find every workspace `package.json` that declares `toming-ui`, and every `vite.config.ts` that shares `toming-ui` through module federation.

```bash
rg -l '"toming-ui"' . -g 'package.json'
rg -l "'toming-ui':" . -g 'vite.config.ts'
```

3. Update the root catalog entry in `pnpm-workspace.yaml`.
   Set the default catalog entry `catalog.toming-ui` to the latest version from the private registry.
   The catalog is the workspace source of truth for `toming-ui`.

4. Align every discovered consumer manifest.
   Ensure each discovered `package.json` declares `"toming-ui": "catalog:"`.
   Keep the dependency reference on the catalog protocol instead of a hard-coded version.

5. Sync the module federation `shared` version in every discovered `vite.config.ts` that exposes `toming-ui`.

Set:
- `requiredVersion: '^<latest>'`
- `version: '<latest>'`

6. Refresh workspace dependencies from the root so `pnpm-lock.yaml` and installed packages match the catalog version.

```bash
pnpm install
```

7. Build host and all discovered subapps after the upgrade.
   Do not stop at a partial build set just because the skill used to mention fewer apps.
   Run the root build path that covers host and every discovered remote. If a discovered consumer is outside the root build script, run its package build explicitly.

8. Commit and push the version-upgrade files after verification passes.
   Stage only files changed for the upgrade, such as `pnpm-workspace.yaml`, `pnpm-lock.yaml`, discovered consumer `package.json`, and discovered federation config files when they actually changed.
   Use the exact commit message format `更新UI组件库版本为 v<latest>`.
   Prefer invoking the `push` skill for this step. If the `push` skill is unavailable, inspect `git status`, stage only the upgrade files, create a normal commit, and push the current branch to its upstream manually.

9. Report the final `toming-ui` catalog version, which consumer manifests were aligned, which federation configs were updated, whether each build passed, and the commit hash / branch / push result.

## Command Pattern

Use this pattern after discovery:

```bash
pnpm view toming-ui version dist.tarball --json --registry=http://172.28.200.153:4873/
rg -l '"toming-ui"' . -g 'package.json'
rg -l "'toming-ui':" . -g 'vite.config.ts'
pnpm install
git status --short
```

## Guardrails

- Use the root `pnpm-workspace.yaml` catalog entry as the workspace source of truth for the `toming-ui` version.
- Keep every consumer manifest on `"toming-ui": "catalog:"`.
- Do not assume the current workspace shape is fixed; rediscover app paths and package names every time.
- Keep `pnpm-workspace.yaml`, consumer `package.json`, `pnpm-lock.yaml`, and every federation `shared` block on the same `toming-ui` version.
- Prefer component default styles. Do not add custom styling when the task is only a component-library upgrade.
- If the upgrade breaks builds, inspect the new `toming-ui` API before patching application code.
- Verify the latest version with `pnpm view`; do not assume the previous version is still current.
- Use the internal Verdaccio registry at `http://172.28.200.153:4873/`; do not query or install from the Yunxiao registry.
- After verification succeeds, treat remote submission as part of task completion unless the user explicitly says not to push.
- Commit only the files changed by the version upgrade. Do not mix unrelated local changes into the same commit.
- Use the exact commit message `更新UI组件库版本为 v<latest>`.
- Prefer the `push` skill when it exists. If it does not exist, use non-destructive manual `git add`, `git commit`, and `git push` commands.
