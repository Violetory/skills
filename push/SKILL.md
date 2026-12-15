---
name: push
description: Use when the user wants Codex to pull the current branch, commit current local git changes, or push a branch with type(scope) prefixes and concise Chinese summaries derived from the actual diff. Trigger this skill for requests like "提交并推送", "帮我 push", "提交到远程", "用中文 commit 后推送", or when the current batch of repository changes must be summarized and sent to the remote.
---

# Push

Pull, commit, and push the current repository changes. Commit messages must follow the format below with concise, concrete Chinese summaries.

## Commit Message Format

Every commit message must use:

```text
<type>(<scope>): <message>
```

- `type`: Choose one lowercase type from the table below based on the actual diff.
- `scope`: Use `global` for repository-wide or cross-module changes; otherwise use the actual module name established in the repository. `global` and the module name are alternatives, not a literal slash-separated value.
- `message`: Write a short, concrete summary of the change in Simplified Chinese; do not use Traditional Chinese. Use ASCII parentheses and a colon followed by one space.

| Type | Purpose |
| --- | --- |
| `feat` | A new feature. |
| `fix` | A bug fix. |
| `docs` | Documentation-only changes. |
| `style` | Code formatting changes (whitespace, formatting, or missing semicolons) and purely visual UI adjustments (component `color` or `variant`, CSS colors, spacing, typography, or borders) that do not change business logic or interaction behavior. |
| `refactor` | A code change that neither fixes a bug nor adds a feature. |
| `perf` | A code change that improves performance. |
| `test` | Adding missing tests or correcting existing tests. |
| `build` | Changes to the build system or external dependencies. |
| `ci` | Changes to CI configuration files or scripts. |
| `chore` | Other changes that do not modify source or test files. |
| `revert` | Reverting a previous commit. |

Use `style` for purely visual adjustments; use `fix` when correcting an identified bug, even if the fix only changes styling.

Examples:

```text
feat(auth): 新增手机验证码登录
fix(report): 修复报表滚动异常
style(global): 调整未选中模块按钮为浅色背景
docs(global): 补充项目启动说明
build(global): 升级 Vite 依赖版本
```

### Single-Line Only (Required)

- The entire commit message must contain exactly one non-empty line:
  `<type>(<scope>): <message>`.
- Do not add a body, detailed description, bullet list, footer, or trailers.
- Do not add `Co-Authored-By`, `Signed-off-by`, AI attribution, or tool signatures.
- Do not include actual line breaks or literal `\n` sequences in the message.
- This rule applies to the complete stored commit message, not only its subject.

## Branch Policy

1. Determine the target branch before committing.
   Prefer an explicit user request first, then the branch's upstream target, then the current branch.

2. Push the current branch by default. Do not create or switch branches unless the user explicitly requests it or the current branch has no valid remote target.

3. Never create `codex/...` branches. When a new branch is explicitly required, use lowercase ASCII words separated by hyphens and keep the name short and meaningful to the business change, such as `fix/report-scroll`.

## Platform Handling

1. Detect the remote platform from the upstream or `origin` URL.
   Keep the workflow compatible with GitLab, GitHub, and other repository hosts.

2. For GitLab, use an SSH remote for all Git transport.
   Verify the push URL is SSH (`git@host:path.git` or `ssh://...`) before pulling or pushing. Do not use HTTPS, `glab`, the REST API, or `ACCESS_TOKEN`. If no SSH remote is configured, stop and report that SSH remote configuration is required.
   Push normally over SSH without merge-request push options.

3. For non-GitLab hosts, use the configured Git remote and normal Git transport.

## Workflow

1. Inspect the repository state first.
   Use `git status --short`, `git branch --show-current`, `git remote -v`, and a compact diff summary such as `git diff --stat` plus `git diff --cached --stat` when needed.

2. Determine the target branch, source branch, and remote platform using the branch policy.

3. Before creating any new branch, staging files, or committing, pull the current branch's remote branch.
   Prefer the configured upstream. If no upstream exists but `origin/<current-branch>` exists, pull that branch.
   Use a non-history-rewriting pull such as `git pull --ff-only` when possible.
   If local uncommitted changes would block the pull, safely stash the intended changes, pull, then restore the stash and resolve any conflicts before continuing.
   If no matching remote branch exists, state that clearly and continue only when pushing a new branch is still valid.

4. Derive each commit message and any explicitly requested new branch name from the actual changes.
   Follow the Commit Message Format section for every commit.
   Prefer a direct summary such as `fix(opinion): 修复舆情模块滚动布局` when `opinion` is the actual module name, over generic messages like `chore(global): 更新代码`.

5. If the user explicitly requests a new branch, create and switch to it before staging or committing.
   The new branch must start from the current branch after the pull step succeeds or is confirmed impossible because no remote branch exists.

6. Stage the intended files carefully.
   If the work includes changes with different purposes, group them by purpose and commit each group separately. Do not blindly stage everything or mix unrelated changes into one commit.

7. Commit without rewriting history.
   Verify the type, scope, and concise Chinese summary against the staged diff.
   Use a single `git commit -m "<type>(<scope>): <message>"` argument.
   After committing, inspect the full stored message with `git log -1 --format=%B`.
   Confirm it contains only the intended single-line title, with no body or trailers.
   If a hook or tool appended extra content, stop before pushing and report it.
   Do not bypass hooks or amend, squash, rebase, or force-push unless explicitly requested.

8. Push the source branch to its remote target.
   Prefer the branch's configured upstream when available.
   If no upstream exists, push the source branch to `origin/<source-branch>` and set upstream when appropriate.

9. Report the result clearly.
   Include:
   - whether the current branch pull succeeded or why it was skipped
   - each Chinese commit message
   - each commit hash
   - the source branch that was pushed
   - the target branch
   - whether the remote push succeeded

## Guardrails

- Do not invent the commit message before checking the diff.
- Do not use a long, decorative, or vague Chinese commit message.
- Do not include unrelated changes just because they are present in the working tree.
- Do not commit before pulling the current branch's remote branch, unless no such remote branch exists.
- Do not create `codex/...` branches.
- Do not create an MR/PR unless the user explicitly asks.
- For GitLab, do not use HTTPS, `ACCESS_TOKEN`, `glab`, or any API to pull or push; use SSH only.
- Do not use destructive git commands such as `reset --hard` or `push --force` unless the user explicitly asks.
- If there is nothing to commit, state that clearly instead of creating an empty commit.

## Output Style

Keep the final response compact and operational.
State what was committed, where it was pushed, and the resulting commit hashes.
