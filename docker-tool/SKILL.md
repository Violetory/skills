---
name: docker-tool
description: Use when the user wants help starting Docker for a project, rebuilding images, restarting containers, making recent code changes take effect inside containers, resetting a Dockerized local environment, cleaning local Docker resources, or troubleshooting a failed container startup. This skill first inspects the current repository's Docker configuration, detects the active Docker runtime/context and available Compose command, then uses a scenario number already supplied by the user or presents the applicable scenario menu and waits for a selection before changing Docker state.
---

# Docker Tool

## Overview

This skill is a generic Docker workflow for repository-local development environments.
It is designed to prevent premature or destructive Docker actions by inspecting the repo first,
using the user's explicit scenario number or offering the applicable menu, and then executing the selected path.
It must work with Docker-compatible runtimes such as OrbStack and Docker Desktop by probing the
active Docker context and available Compose command instead of assuming a specific app or CLI form.

All user-facing prompts, numbered menus, warnings, and execution summaries must be written in Chinese.
Internal instructions, file names, and shell commands may remain in English.

## Required Workflow

When this skill is invoked, do not immediately start, stop, rebuild, or remove anything.

Always follow this sequence:

1. Inspect the current repository for Docker configuration.
2. Determine whether the project is driven by Compose, plain `docker build` / `docker run`, or helper commands in files like `Makefile`.
3. Detect the active Docker runtime/context and whether the Docker engine is reachable.
4. If a Compose file exists, detect the available Compose command and set `<compose_cmd>`.
5. Check current Docker state if Docker is available.
6. Check whether the user already supplied an explicit scenario number, including in the same message as the skill invocation (for example, `$docker-tool 2`). Accept it without requiring a separate reply after a menu.
7. If no repository Docker configuration exists but the Docker engine is reachable, say so clearly; only Scenario 6 is available.
8. If the supplied number is clear, valid, and available, proceed without presenting the menu again. Otherwise, present the applicable menu (all six scenarios when repository configuration and required commands are available; Scenario 6 only without repository configuration) and wait for a valid selection.
9. Execute only the selected scenario.

For destructive operations, add an explicit warning before running them.

## Repository Inspection

Look for configuration in this order:

- `docker-compose.yml`
- `docker-compose.yaml`
- `compose.yml`
- `compose.yaml`
- `Dockerfile`
- `Dockerfile.*`
- `Makefile`
- `.env`
- `.env.*`

Useful discovery commands:

```bash
rg --files -g 'docker-compose*' -g 'compose*.yml' -g 'compose*.yaml' -g 'Dockerfile*' -g 'Makefile' -g '.env*'
docker context show
docker context ls
docker info
docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Image}}'
```

Rules:

- Treat OrbStack, Docker Desktop, and other Docker-compatible contexts as valid Docker runtimes.
- Do not hardcode a Docker context. Use the active context unless the user explicitly asks to switch.
- If `docker info` fails, report that the Docker engine is unreachable and include the active context when known.
- Do not guess image names, service names, container names, ports, or health endpoints.
- Read them from the repository configuration before acting.
- If the repo has only a `Dockerfile` and no runnable command definition, inspect nearby docs or scripts before asking the user.

## Compose Command Detection

When a Compose file exists, detect the Compose command before running any Compose operation:

```bash
docker compose version
docker-compose version
```

Rules:

- If `docker compose version` succeeds, set `<compose_cmd>` to `docker compose`.
- If `docker compose version` fails but `docker-compose version` succeeds, set `<compose_cmd>` to `docker-compose`.
- If both fail, say clearly in Chinese that no usable Compose command was found and stop before presenting Compose execution steps.
- Do not describe `docker-compose` as unavailable, obsolete, or incorrect when it is the detected working command.
- In all Compose examples and execution summaries, replace `<compose_cmd>` with the detected command.

## User Choice Step

After inspection and command detection, use an explicit scenario number already supplied for this request, whether alongside the skill invocation or in a later reply. Do not require the user to repeat it after a menu.
If the number is missing, ambiguous, invalid, or unavailable, explain any selection issue, present the applicable menu in Chinese, and wait. Do not interpret unrelated numbers as scenario selections.
When a menu is needed and repository Docker configuration exists, use this menu:

```text
请选择 Docker 场景编号：
1. 当前项目的 Docker 还没启动，帮我启动
2. Docker 正在运行，但我需要把最新代码变更重新构建进容器
3. Docker 正在运行，但我只想重启现有容器，不重新构建
4. 我想做一次更彻底的重启，但保留数据卷
5. 我想做一次完全重置，包括删除数据卷
6. 我想检查并清理本机 Docker 资源，整理保留项后重启当前服务
```

Skip the menu when the user has already supplied a clear, valid, available scenario number. This does not bypass inspection, command detection, or any scenario-specific warnings and confirmations.
If no repository Docker configuration exists but Docker is reachable, do not offer scenarios 1-5; say that only Scenario 6 is available.
If the Docker engine is unreachable, or a Compose project has no usable Compose command, report the issue and stop even when a scenario number was supplied.
Do not combine multiple scenarios unless the user explicitly asks to.

## Scenario 1

Goal: Start the project's Docker environment when it is not already running.

Preferred execution:

- Compose project:
```bash
<compose_cmd> up --build -d
```

- Plain Docker project:
  Inspect the repo for the build and run commands, then execute them.

Verification:

- Compose project:
```bash
<compose_cmd> ps
```

- All projects:
```bash
docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Image}}'
```

If a health endpoint or documented local URL is obvious from the repo, check it after startup.

## Scenario 2

Goal: Rebuild images and recreate containers so the latest source changes are active inside Docker.

Important rule:

- Do not use only `restart` for code changes baked into images.
- Rebuild is required if source changes need to enter the container image.

Preferred execution:

- Compose project:
```bash
<compose_cmd> up --build -d
```

- Plain Docker project:
  Rebuild the image, then recreate the relevant container or containers.

Verification:

- Check container state
- Check image freshness if needed
- Check health endpoint if available

## Scenario 3

Goal: Restart existing containers without rebuilding images.

Use this only when the user does not need new code baked into the image.

Preferred execution:

- Compose project:
```bash
<compose_cmd> restart
```

- If the repo or user clearly targets a single service:
```bash
<compose_cmd> restart <service>
```

- Plain Docker project:
```bash
docker restart <container_name>
```

Verification:

- Compose project:
```bash
<compose_cmd> ps
```

- All projects:
```bash
docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Image}}'
```

## Scenario 4

Goal: Do a stronger restart while preserving data volumes.

Preferred execution:

- Compose project:
```bash
<compose_cmd> down
<compose_cmd> up --build -d
```

- Plain Docker project:
  Stop and remove the relevant containers, keep volumes intact, then rebuild and recreate.

Use this when a simple restart is not enough but persistent local data should remain.

Verification:

- Check container state
- Check health endpoint if available

## Scenario 5

Goal: Fully reset the project's Docker environment, including data volumes.

This is destructive.
Before executing, clearly warn the user that local database, cache, or other persisted data may be lost.

Preferred execution after confirmation:

- Compose project:
```bash
<compose_cmd> down -v
<compose_cmd> up --build -d
```

- Plain Docker project:
  Remove the relevant containers and volumes, then rebuild and recreate.

Verification:

- Check container state
- Check health endpoint if available

## Scenario 6

Goal: Inspect local Docker containers, images, and volumes, let the user choose which resources to remove with multi-select, then organize the remaining resources into a clear inventory and restart services that were running or paused before cleanup.

This scenario can affect resources outside the current repository.
Before removing anything, clearly warn the user that selected containers, images, and volumes may be deleted and local persisted data may be lost.

Inspection:

```bash
docker ps -a --format 'table {{.ID}}\t{{.Names}}\t{{.Status}}\t{{.Image}}\t{{.Labels}}'
docker image ls --format 'table {{.ID}}\t{{.Repository}}:{{.Tag}}\t{{.CreatedSince}}\t{{.Size}}'
docker volume ls --format 'table {{.Name}}\t{{.Driver}}\t{{.Scope}}'
```

Images and volumes do not have running or paused states. Mark them as active when they are referenced by containers that are running or paused.

If a Compose project is involved, also inspect project and service labels:

```bash
docker inspect <container_id_or_name>
```

Resource grouping rules:

- Group containers by `com.docker.compose.project` and `com.docker.compose.service` when those labels exist.
- Group non-Compose containers by explicit project metadata from the repo, then by container name prefix or image name.
- Show containers with status, image, compose project, compose service, attached volumes, and whether they were running or paused before cleanup.
- Show images with repository, tag, image ID, size, and whether a kept container still references them.
- Show volumes with name, driver, and whether a kept container still mounts them.
- Treat duplicate groups as an inventory problem first: same Compose project/service or same inferred service should be shown as one group with multiple container instances.
- If a duplicate group has multiple containers for the same service, recommend which stale containers could be removed, but require the user to choose them.

User selection:

- Present resources with stable short IDs and ask the user to choose what to remove using multi-select.
- Accept selections grouped by type, for example `C:1,3 I:2 V:cache`.
- Do not remove resources that the user did not select.
- If a selected image or volume is still used by a container that is not selected for removal, stop and ask the user to also select the dependent container or keep the image/volume.
- If a selected container is running or paused, ask for explicit confirmation before stopping/removing it.
- If a selected or restarted container is paused, unpause it before stop, remove, or restart when Docker requires it.

Removal:

```bash
docker unpause <container_name_or_id>
docker stop <container_name_or_id>
docker rm <container_name_or_id>
docker image rm <image_id_or_name>
docker volume rm <volume_name>
```

Use `docker rm -f` only after the user explicitly confirms forced removal.
Do not use broad commands like `docker system prune`, `docker image prune`, or `docker volume prune` unless the user explicitly chooses that exact broad cleanup.

Organization after cleanup:

- Re-scan containers, images, and volumes after removal.
- Present the remaining resources grouped by Compose project/service or inferred project/service.
- If two groups represent the same service, merge them in the report into one clear group rather than listing them as unrelated resources.
- Do not rename Docker resources or move volumes manually just to make names look cleaner.
- For the current repository's Compose project, use Compose recreation to make the runtime state match the cleaned inventory:
```bash
<compose_cmd> up -d
```
- Use `--remove-orphans` only after showing the orphan containers and getting explicit user confirmation, because it can remove containers not selected by ID:
```bash
<compose_cmd> up -d --remove-orphans
```
- For Compose-labeled projects outside the current repository, do not run Compose commands unless the compose file or project directory is known; restart kept containers directly instead.

Restart:

- Record which containers or Compose services were running or paused before cleanup.
- After organization, restart only the remaining services that were running or paused before cleanup.
- Compose project:
```bash
<compose_cmd> restart <service>
```
- Plain Docker project:
```bash
docker unpause <container_name>
docker restart <container_name>
```
- Do not restart resources the user selected for removal.

Verification:

- Show the final grouped inventory.
- Check container state.
- Check health endpoint if available.

## Failure Handling

If startup, rebuild, or restart fails, inspect logs before making assumptions.

Useful commands:

- Compose project:
```bash
<compose_cmd> ps
<compose_cmd> logs --tail 200
```

- Plain Docker project:
```bash
docker logs <container_name> --tail 200
```

Common failure classes:

- Docker engine not running
- Invalid or missing environment variables
- Port conflicts
- Database migration failures
- Health check failures
- Images rebuilt successfully but app process exits immediately

When reporting a failure:

- State whether the problem is Docker-level, image-level, container-level, or application-level
- Quote the most relevant short error lines
- Avoid proposing a reset unless the simpler paths are exhausted or the user asked for it

## Behavior Constraints

- Inspect first, act second
- Accept an explicit scenario number supplied with the skill invocation; present the applicable menu and wait only when no clear, valid, available selection exists
- Do not guess runtime parameters
- Do not use a destructive reset by default
- If no Docker configuration exists in the repo, offer only Scenario 6 when Docker is reachable
- If the Docker engine is unreachable, or a required Compose command is unavailable for a Compose project, say so clearly and stop
