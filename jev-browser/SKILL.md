---
name: jev-browser
description: Run natural-language browser tasks through the local Jev Ultrafast agent. Use when the user explicitly asks for Jev Browser or wants Jev to operate a website from a starting URL; do not use for ordinary web search or page summarization.
---

# Jev Browser

Use the existing Jev Ultrafast checkout at `/Users/violet/jev-ultrafast`.

## Inputs

Obtain these from the request:

- One starting URL.
- One narrow natural-language goal with a clear stopping condition.

Ask for the missing value only when it cannot be inferred safely.

## Run

Before starting, confirm `/Users/violet/jev-ultrafast/.env` exists without printing its contents. If the goal requires typing and `TEXT_MODEL_API_KEY` is unset, stop and explain that the text-model key is required.

Run from any directory:

```bash
uv run \
  --project /Users/violet/jev-ultrafast \
  --env-file /Users/violet/jev-ultrafast/.env \
  python /Users/violet/jev-ultrafast/examples/run.py \
  --url "<starting-url>" \
  --goal "<goal>"
```

Pass only the user's goal. Do not invent site-specific plans, selectors, executable code, or hardcoded field values. Browser actions may affect the user's existing Chrome profile; stay within the user's authorized scope and do not repeat a run that may already have performed a mutation.

Report the final status and URL. Treat Jev's `DONE` status as a claim, not independent proof; state when the requested outcome could not be verified from observable output.
