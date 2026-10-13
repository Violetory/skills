---
name: release-private
description: Use when the user wants Codex to use a repository's `release:private` script to submit current code, push to the remote, and publish a component library or private package. Trigger this skill for requests like "使用 release-private 脚本推送代码至远程并发布组件库", "按脚本发布", "用 release-private 发布", or when the user wants a Chinese commit message derived from the current batch of changes before publishing.
---

# Release Private

Use the repository's existing `release:private` workflow instead of manually recreating release steps.

## Workflow

1. Inspect the repository state first.
   Use `git status --short`, `git branch --show-current`, and a compact diff summary such as `git diff --stat` or `git diff --cached --stat`.

2. Derive a Chinese commit message from the current batch of changes.
   Keep it short, concrete, and scoped to the actual modifications.
   Do not use a generic message if the diff clearly points to a specific feature or fix.

3. If the working tree has uncommitted changes, stage and commit them before release.
   Prefer committing the current release-related changes as one commit unless the user explicitly asks for a split.

4. Push the working branch as needed so the repository is in the state expected by the script.
   If the repository convention is `master`, push to `origin/master` unless the user asks otherwise.

5. Run the repository script `pnpm run release:private`.
   Treat this script as the source of truth for version bumping, build, publish, and any release commit generation.

6. Report the outcome clearly.
   Include:
   - the user-facing Chinese commit message
   - the business commit hash if a business commit was created
   - the release commit hash if the script created one
   - the final published version
   - whether the branch is now synced with remote

## Guardrails

- Do not bypass `release:private` with manual `npm publish` or ad hoc version bumps unless the user explicitly asks.
- Do not invent a commit message before inspecting the actual diff.
- Do not amend or rewrite commits unless the user explicitly asks.
- Respect existing repository scripts and release conventions.
- If the script reports that there is nothing to release, surface that result instead of forcing a publish.
- If the script fails because it requires a clean tree or unpushed commits, resolve that by following the repository's expected flow rather than improvising a different release path.

## Output Style

Keep the final response compact and operational.
State what was committed, what was published, and the resulting version.
