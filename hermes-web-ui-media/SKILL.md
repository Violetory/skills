---
name: hermes-web-ui-media
description: "Generate images, edit images, and animate image-to-video via Hermes Web UI media endpoints (apikey.fun, xAI Grok)."
version: 1.0.0
metadata:
  hermes:
    tags: [image-generation, image-editing, video-generation, media, web-ui, apikey.fun, xAI, Grok]
---

# Hermes Web UI Media Generation

Generate and edit images, or animate images to video, through Hermes Web UI's media endpoints. All modes share the same authentication, URL resolution, and profile selection.

## When to Use

- User wants to generate an image (text-to-image or from reference)
- User wants to edit an existing image
- User wants to animate an image into a short video

**Do not** use any built-in image/video generation tool as a fallback. If the Web UI endpoint returns an error, stop and report it to the user.

## Shared Configuration

### Base URL Resolution

Resolve in order:
1. `HERMES_WEB_UI_URL` environment variable
2. `http://127.0.0.1:${PORT}` if `PORT` is set
3. `http://127.0.0.1:8648` (local dev default)
4. Docker Compose default: `http://127.0.0.1:6060`

### Authentication

Send the Hermes Web UI bearer token. Resolve in order:
1. `AUTH_TOKEN` environment variable
2. `${HERMES_WEB_UI_HOME}/.token`
3. `${HERMES_WEBUI_STATE_DIR}/.token`
4. `~/.hermes-web-ui/.token`

### Profile Selection Header

If run instructions include `[Current Hermes profile: <name>]`, send:
```
-H "X-Hermes-Profile: <name>"
```
Otherwise omit the header (server defaults to active profile).

### Shared Curl Boilerplate

```bash
TOKEN="${AUTH_TOKEN:-}"
if [ -z "$TOKEN" ] && [ -n "${HERMES_WEB_UI_HOME:-}" ] && [ -f "$HERMES_WEB_UI_HOME/.token" ]; then
  TOKEN="$(cat "$HERMES_WEB_UI_HOME/.token")"
fi
if [ -z "$TOKEN" ] && [ -n "${HERMES_WEBUI_STATE_DIR:-}" ] && [ -f "$HERMES_WEBUI_STATE_DIR/.token" ]; then
  TOKEN="$(cat "$HERMES_WEBUI_STATE_DIR/.token")"
fi
if [ -z "$TOKEN" ] && [ -f "$HOME/.hermes-web-ui/.token" ]; then
  TOKEN="$(cat "$HOME/.hermes-web-ui/.token")"
fi
if [ -z "$TOKEN" ]; then
  echo "Missing Hermes Web UI token." >&2; exit 1
fi

BASE_URL="${HERMES_WEB_UI_URL:-http://127.0.0.1:${PORT:-8648}}"
BASE_URL="${BASE_URL%/}"
```

---

## Mode 1: Image Generation & Editing (apikey.fun)

Endpoint: `POST $BASE_URL/api/hermes/media/apikey-image-generate`

Requires `fun-codex` custom provider in the profile's `config.yaml`. If missing, tell the user to configure it.

### Sub-modes

| Mode | Description | Backend Call |
|------|-------------|--------------|
| `text` | Text-to-image from prompt | `POST /v1/images/generations` |
| `image` | Image-to-image from reference | `POST /v1/responses` |
| `edit` | Edit existing image preserving parts | `POST /v1/images/edits` |

### Request Fields

- `mode`: `text`, `image`, or `edit` (required)
- `prompt`: text description (required)
- `image_path`: local png/jpeg/webp (required for `image` and `edit` modes)
- `image_url` / `image_base64`: alternative image inputs
- `n`: number of images (default: 1)
- `size`: default `1024x1024`. Options: `1024x1024`, `1536x1024`, `1024x1536`, `2048x2048`, `3840x2160`, `2160x3840`, `auto`
- `quality`: default `auto`
- `model`: text/edit default `gpt-image-2`; image mode uses `fun-codex` config model
- `image_model`: optional image tool model for image mode
- `output_path`: absolute path. If omitted, saves to `${HERMES_WEB_UI_HOME:-~/.hermes-web-ui}/media/*.png`
- `timeout_ms`: default 600000

### Example

```json
{
  "mode": "text",
  "prompt": "A cinematic 4K photo of a silver robot holding a glowing cube",
  "size": "3840x2160",
  "output_path": "/absolute/path/to/output.png"
}
```

### Error: `missing_fun_codex_provider`

Tell the user to add `fun-codex` to their profile's `config.yaml`:
```yaml
custom_providers:
  - name: fun-codex
    base_url: https://api.apikey.fun/v1
    api_key: ...
    model: gpt-5.5
    api_mode: codex_responses
```

---

## Mode 2: Image-to-Video Animation (xAI Grok)

Endpoint: `POST $BASE_URL/api/hermes/media/grok-image-to-video`

Animates a local image into a short mp4 using xAI Grok Imagine.

### Request Fields

- `image_path`: local png/jpeg/webp (required)
- `prompt`: motion and style instructions (required)
- `duration`: seconds, 1-15 (default: 8)
- `output_path`: local save path. If omitted, saves to `${HERMES_WEB_UI_HOME:-~/.hermes-web-ui}/media/<request_id>.mp4`
- `timeout_ms`: default 600000

### Example

```json
{
  "image_path": "/absolute/path/to/input.png",
  "prompt": "Animate with slow cinematic push-in and subtle natural motion.",
  "duration": 8,
  "output_path": "/absolute/path/to/output.mp4"
}
```

### Error: `missing_xai_token`

Tell the user to set `XAI_API_KEY` or complete xAI OAuth login in Hermes Web UI.

---

## Pitfalls

1. **Never fall back to built-in tools** — if Web UI endpoint fails, report the error
2. **Always use absolute paths** for `output_path` and `image_path`
3. **Token resolution** — check all four locations in order; don't assume AUTH_TOKEN is set
4. **Profile header** — only send `X-Hermes-Profile` when a profile name is explicitly known
5. **Image size limits** — large images (>20MB) may timeout; increase `timeout_ms`
