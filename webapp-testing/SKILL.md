---
name: webapp-testing
description: Toolkit for interacting with and testing local web applications using Playwright. Supports verifying frontend functionality, debugging UI behavior, capturing browser screenshots, and viewing browser logs.
license: Complete terms in LICENSE.txt
---

# Web Application Testing

Use this skill for two complementary workflows:

- **Fast verification mode**: write small native Python Playwright scripts to inspect, debug, verify, screenshot, and collect browser logs from local web apps.
- **Repo-integrated E2E mode**: when the project already uses `@playwright/test`, or the user asks for durable checked-in tests, extend the existing suite instead of replacing it with ad hoc scripts.

Treat these as additive capabilities. Do not weaken the skill's general-purpose local testing ability just because an internal project has a fuller test stack, and do not force a formal Playwright Test harness when the task is only one-off verification.

## First Step: Choose the Right Mode

```text
User task -> One-off verification, debugging, screenshot capture, DOM inspection, or log collection?
    ├─ Yes -> Use Fast Verification Mode
    └─ No -> Does the repo already use Playwright Test?
            ├─ Yes -> Use Repo-Integrated E2E Mode
            └─ No -> Did the user ask for reusable checked-in tests or CI coverage?
                    ├─ Yes -> Add a minimal Playwright Test setup that fits the repo
                    └─ No -> Use Fast Verification Mode
```

## Documentation-First Rule

Before clarifying the test goal in **any** testing mode, read the relevant development or architecture documents under `docs/`.

- If `docs/` is missing or incomplete, fall back to the nearest authoritative project documents such as `README`, ADRs, feature specs, design notes, or ticket context.
- Base the test goal, expected behavior, data assumptions, and verification boundaries on those project documents rather than only on the current UI state.
- This rule applies to fast verification, repo-integrated E2E, and any lighter or custom testing flow built from this skill.

## Fast Verification Mode

To test local web applications quickly, write native Python Playwright scripts.

Apply the documentation-first rule before deciding what the script should verify.

**Helper scripts, if present**:
- `scripts/with_server.py` - manages server lifecycle and can support multiple servers

**Always run helper scripts with `--help` first** to see usage. Do not read their source until you try the helper as a black box first and find that a custom solution is actually necessary. These helpers can be large and pollute the context window.

If the skill bundle or the target repo does **not** contain `scripts/with_server.py` or example files, continue directly with a small Playwright script. Missing helpers are not a blocker.

## Decision Tree: Fast Verification

```text
User task -> Is it static HTML?
    ├─ Yes -> Read the HTML file directly to identify selectors
    │         ├─ Success -> Write a Playwright script using those selectors
    │         └─ Fails or incomplete -> Treat as dynamic
    │
    └─ No (dynamic webapp) -> Is the app server already running?
        ├─ No -> If `scripts/with_server.py` exists, run `python scripts/with_server.py --help`
        │        Then use the helper and keep the Playwright script focused on browser logic
        │        Otherwise, start the app with the repo's normal dev/test command
        │
        └─ Yes -> Use reconnaissance-then-action:
            1. Navigate and wait for `networkidle`
            2. Capture a screenshot or inspect rendered DOM
            3. Identify selectors from rendered state
            4. Execute actions with the discovered selectors
```

## Example: Using `with_server.py` When Present

Run `--help` first, then use the helper:

**Single server**
```bash
python scripts/with_server.py --server "npm run dev" --port 5173 -- python your_automation.py
```

**Multiple servers (for example backend + frontend)**
```bash
python scripts/with_server.py \
  --server "cd backend && python server.py" --port 3000 \
  --server "cd frontend && npm run dev" --port 5173 \
  -- python your_automation.py
```

The automation script should contain only Playwright logic because the server lifecycle is already handled:

```python
from playwright.sync_api import sync_playwright

with sync_playwright() as p:
    browser = p.chromium.launch(headless=True)
    page = browser.new_page()
    page.goto("http://localhost:5173")
    page.wait_for_load_state("networkidle")
    # ... automation logic ...
    browser.close()
```

## Reconnaissance-Then-Action Pattern

1. Navigate to the page and wait for `networkidle` on dynamic apps.
2. Capture rendered state before acting:
   ```python
   page.screenshot(path="/tmp/inspect.png", full_page=True)
   content = page.content()
   buttons = page.locator("button").all()
   ```
3. If logs matter, attach console listeners before the action under test:
   ```python
   page.on("console", lambda msg: print(f"[{msg.type}] {msg.text}"))
   ```
4. Identify selectors from the rendered DOM, not from assumptions about source markup.
5. Execute the smallest set of actions needed to verify the behavior.
6. Save failure artifacts when debugging: screenshots, rendered HTML, console output, and URLs.

## Common Pitfall

- Do not inspect the DOM before waiting for `networkidle` on dynamic apps.
- Do wait for `page.wait_for_load_state("networkidle")` before DOM inspection unless the app never reaches network idle, in which case wait for a concrete app-ready condition.

## Repo-Integrated E2E Mode

Use this mode when:

- the repo already contains `playwright.config.*`, `@playwright/test`, `tests/e2e`, `e2e`, `fixtures/`, `page-objects/`, or Playwright CI jobs
- the user asks for reusable checked-in tests instead of one-off debugging scripts
- the task involves CI artifacts, retries, multi-browser coverage, trace viewer, or long-lived test maintenance

### Standard E2E Execution Template

This is the default execution order for repo-integrated E2E work. Follow these steps in sequence unless the user explicitly asks for a narrower one-off check.

1. **Configure the environment**
   - Inspect `package.json` scripts, `playwright.config.*`, test directories, fixtures, helpers, auth setup, test data setup, and CI workflows.
   - Reuse the repo's existing `baseURL`, `webServer`, `storageState`, reporters, retries, browser matrix, env vars, test IDs, and helper layers.
   - Confirm which environment, browser target, and artifact settings should be used before writing or running tests.
   - Before moving to step 2, read the relevant development or architecture documents under `docs/` so the test goal is grounded in the intended system behavior, not only the current UI.
   - If `docs/` is missing or incomplete, fall back to the nearest authoritative project documents such as `README`, ADRs, feature specs, design notes, or ticket context.
2. **Clarify the test goal**
   - Base the test goal on the project documents you just reviewed, including expected flows, boundaries, constraints, and terminology.
   - Define the exact user-visible behavior being verified, its pass/fail criteria, and the intended coverage level: smoke, critical path, feature, or regression.
   - Prefer the smallest test scope that still proves the target behavior clearly.
3. **Write or update the test case**
   - Extend the existing suite rather than introducing a parallel pattern.
   - Reuse fixtures, page objects, seeded APIs, or DB helpers when the repo already has them.
   - Keep tests independent so each case prepares or receives its own clean state.
4. **Run the test case**
   - Start narrow: run the specific spec or project first, usually Chromium first unless the repo or task requires more.
   - Use trace, screenshot, video, UI mode, or debug mode when needed, but stay aligned with the repo's current harness.
5. **Localize the problem from the result**
   - Decide whether the failure comes from an application bug, a test bug, environment drift, missing test data, or flaky timing.
   - Use concrete artifacts to localize the issue: trace, screenshot, video, console output, network activity, rendered DOM, and final URL.
   - Reduce the issue to a clear suspected module, page flow, or test helper before assigning implementation work.
6. **Assign the fix to a sub-agent**
   - Only delegate after the failure is reproducible and localized well enough to give precise ownership.
   - Give the sub-agent a bounded scope, explicit file or module ownership, reproduction context, expected fix, and verification target.
   - Make clear that the sub-agent is not alone in the codebase and must not revert unrelated user or teammate changes.
   - The main agent remains responsible for orchestration, test truth, and final regression signoff.
7. **Run regression verification**
   - Re-run the original failing case first, then the nearest related suite needed to confirm the fix did not regress adjacent behavior.
   - Remove temporary debug code, `test.only`, unnecessary skips, or hardcoded waits before handing off.
   - Confirm the final result in the same environment class where the failure was reproduced.

For fast verification tasks, use the same logic in a lighter form: configure enough environment to run the page, read the relevant project docs, define the goal, run a small script, inspect the result, fix or delegate if needed, then re-run the verification path.

### Project Alignment Rules

1. **Prioritize coverage by value**
   - Start with smoke tests and critical paths, then expand to feature and regression tests.
2. **Prefer the repo's stack over reinvention**
   - If the suite already uses fixtures, page objects, seeded APIs, or DB helpers, extend those instead of introducing a second pattern.
3. **Capture useful artifacts**
   - Favor trace on first retry, screenshots on failure, and video on failure when the suite already uses them or the task benefits from them.

### Recommended Test Categories

Use Playwright mainly for the E2E layer:

- **Smoke tests**: basic availability of core entry points such as login and homepage load
- **Critical path tests**: the shortest end-to-end flow that proves the product's main value
- **Feature tests**: complete behavior for a single feature such as form submit, search, or filters
- **Regression tests**: cases that protect against previously fixed bugs

For internal projects, smoke and critical-path coverage usually deliver the fastest value first.

### Repo Structure Patterns

When a durable suite is needed, prefer the repo's existing structure. If there is no established layout yet, this is a good default:

```text
tests/
  e2e/
  fixtures/
  helpers/
  page-objects/
```

- `tests/e2e/` for end-to-end specs
- `fixtures/` for reusable auth or seeded state
- `helpers/` for API, DB, or environment setup/cleanup
- `page-objects/` only when flows are reused enough to justify the abstraction

Do not introduce page objects everywhere by default. Use them for repeated or complex flows, not for every trivial page.

### Minimal Playwright Test Example

```typescript
import { test, expect } from '@playwright/test';

test('login smoke flow', async ({ page }) => {
  await page.goto('/login');
  await page.getByLabel('Email').fill(process.env.TEST_USER_EMAIL!);
  await page.getByLabel('Password').fill(process.env.TEST_USER_PASSWORD!);
  await page.getByRole('button', { name: 'Login' }).click();
  await expect(page).toHaveURL(/dashboard/);
  await expect(page.getByRole('heading', { name: /dashboard/i })).toBeVisible();
});
```

## Selector Strategy

Prefer selectors in this order:

1. `getByRole()` with accessible name
2. `getByTestId()`
3. `getByLabel()`, `getByPlaceholder()`, or stable text
4. CSS selectors only when the semantics above are unavailable

Avoid brittle selectors such as deep descendant chains or `nth-child(...)` unless there is no stable alternative.

## Wait Strategy

- Prefer condition-based waiting over fixed sleeps.
- In Python reconnaissance scripts, `page.wait_for_load_state("networkidle")` is often the right first wait for dynamic apps.
- In Playwright Test suites, prefer `expect(...)` and waits for concrete UI conditions.
- Use `wait_for_timeout` only as a temporary debugging aid, not as a final solution.

Examples:

```typescript
await page.waitForLoadState('networkidle');
await page.waitForSelector('.data-loaded');
await expect(page.locator('.spinner')).toBeHidden();
```

## Assertion Strategy

- Prefer strong assertions over vague visibility checks.
- Assert on URL changes, exact or meaningful text, counts, disabled states, loading completion, and side effects visible to users.

Weak:
```typescript
await expect(page.locator('.message')).toBeVisible();
```

Stronger:
```typescript
await expect(page.locator('.message')).toHaveText('Operation succeeded');
await expect(page.locator('.user-count')).toHaveText('3 users');
```

## Data, State, and Environment

- Prefer API helpers, DB helpers, fixtures, or dedicated test endpoints to prepare data when the repo already supports them.
- Use environment variables for credentials and sensitive data.
- If the backend supports a test mode, use explicit headers such as `X-Test-Mode: true`.
- Do not let tests depend on execution order or on state created by previous tests.
- Clear cookies, storage, or seeded data when the suite expects cleanup.

## Flaky Test Triage

When a test is unstable:

- wait for app-ready conditions instead of adding sleeps
- reduce motion if animations interfere with timing
- raise timeouts only around known async boundaries
- inspect trace, screenshot, video, and console output before changing selectors or adding retries

Examples:

```typescript
await expect(page.locator('.result')).toBeVisible({ timeout: 10000 });
await page.emulateMedia({ reducedMotion: 'reduce' });
await page.waitForLoadState('networkidle');
```

## CI/CD Guidance

If the repo already has Playwright CI, extend it instead of replacing it. If the user asks you to add CI coverage, keep the first version minimal:

- install dependencies
- install Playwright browsers
- run the intended test command
- upload HTML report or other failure artifacts

Prefer Chromium as the minimum required browser unless the repo already runs Firefox, WebKit, or mobile projects, or the user explicitly asks for broader coverage.

## Delivery Checklist

Before handing off Playwright changes, verify:

- no accidental `test.only`
- no unnecessary `test.skip`
- no hardcoded waits left behind as the final implementation
- at least one meaningful browser path passes, usually Chromium first
- failure artifacts are available when debugging or CI support was part of the task
- test names describe user-visible behavior, not implementation details

## Best Practices

- Use bundled helper scripts as black boxes when they exist.
- Run helper scripts with `--help` before inspecting their implementation.
- Use `sync_playwright()` for small synchronous Python scripts.
- Always close the browser when done.
- Discover selectors from the rendered app state rather than guessing from source.
- Prefer user-facing selectors and strong assertions.
- In repo-integrated suites, reuse fixtures, page objects, helpers, and config that the project already owns.
- Keep one-off verification scripts small and disposable; keep checked-in test suites maintainable and project-aligned.

## Discovery Tip

Do not assume helper scripts or examples exist just because one installation of this skill referenced them. Use `rg --files` in the skill directory or target repo to discover which helpers, examples, configs, and test assets are actually available before relying on them.
