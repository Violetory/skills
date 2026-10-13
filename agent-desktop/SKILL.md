---
name: agent-desktop
description: 操作 macOS 桌面应用，默认绑定 Jev 决策与 Agent Desktop CLI 执行；Jev 不可用时由当前 agent 接管并继续使用 CLI 完成任务。用户提到 Agent Desktop、agent-desktop 或要求操作桌面应用时使用。
---

# Agent Desktop

默认执行链固定为：用户目标 → CLI 观察 → Jev 决策 → CLI 执行 → 重新观察，直到完成。Jev 不可用时切换为：当前 agent 决策 → CLI 执行 → 重新观察。

这是用户指定的绑定关系，调用 skill 后自动采用，不需要用户另选模式。正常情况下，当前 agent 负责传递目标、提供输入内容、监督和验证，由 Jev 选择操作与目标控件。不得因为 CLI 帮助中没有 Jev 入口而跳过 Jev：决策适配随本 skill 安装，CLI 负责执行。预检、必要的应用启动与结果验证可以直接调用 CLI。

## 首次使用与文档

先运行 `agent-desktop version` 和 `agent-desktop permissions`。无障碍权限用于桌面操作，屏幕录制权限用于截图。需要权限时按 CLI 返回的建议处理。

读取安装版本自带的指南，避免使用与二进制不一致的参数：

```sh
agent-desktop skills get desktop
```

按任务需要加载一份参考：

```sh
agent-desktop skills get desktop commands-observation
agent-desktop skills get desktop commands-interaction
agent-desktop skills get desktop commands-system
agent-desktop skills get desktop workflows
agent-desktop skills get desktop macos
```

## 默认：Jev 决策并调用 CLI

运行时已封装在本 skill 的 [scripts/jev/run.mjs](scripts/jev/run.mjs) 和 [scripts/jev/act.mjs](scripts/jev/act.mjs)，仅依赖 Node 22+ 与 PATH 中全局安装的 `agent-desktop`。它们自动从 `~/.config/agent-desktop/jev.env` 加载凭据，不需要手工 export 或传入 `--env-file`，也不读取项目源码、构建产物或 Jev 浏览器目录。

使用 `run.mjs` 执行用户授权的自然语言目标。它内部已实现 CLI 观察、Jev 决策和 CLI 执行的循环：

```sh
node /Users/violet/.codex/skills/agent-desktop/scripts/jev/run.mjs \
  --app Finder "打开 Applications 文件夹"
```

需要逐步监督时仍由 Jev 决策：调用 `act.mjs --execute` 自动执行它选定的操作。不加 `--execute` 仅用于查看决策，不表示已经完成动作：

```sh
node /Users/violet/.codex/skills/agent-desktop/scripts/jev/act.mjs \
  --app TextEdit --execute \
  --text "用户提供的文字" "将这段文字输入正文区域"
```

Jev 桌面脚本需要 `TYPESAFE_API_KEY`，输入内容通过 `--text` 提供，多项内容按顺序重复传入。当前不会调用 DeepSeek 生成文字；当前 agent 根据用户请求准备内容，Jev 决定输入位置和操作。屏幕结构会发送到 TypeSafe；需要隐藏字段值时，`run.mjs` 支持 `--no-values`。

读取脚本的逐步输出和最终停止原因。`DONE` 后用 CLI 独立验证用户目标；未完成时继续处理实际剩余任务。若出现执行失败或交付状态不确定，先让当前运行停止，再观察实际结果，不同时运行两套决策循环。

## Jev 不可用时：当前 agent 接管

以下情况触发自动接管：缺少凭据或脚本、Node 无法运行、TypeSafe 连接或认证失败、限流重试后仍失败、服务错误或无效决策响应。不要只报告 Jev 错误并结束，也不要要求用户确认是否接管；本 skill 已授权当前 agent 在同一目标范围内继续使用 CLI。

若 Jev 返回 `BLOCKED`、停滞或预算耗尽，先观察并判断是否还有可由 CLI 完成的剩余步骤；有则接管。低置信度的 `confirm` / `abstain` 不是服务故障：重新观察并独立确认目标，不能照搬未通过阈值的候选动作。缺少必要的用户信息或 CLI 本身不可用时，说明具体阻塞；接管不能绕过权限或扩大用户授权。

接管前确认 Jev 进程已退出或停止，保留已执行步骤，重新读取当前界面，使用新 ref 从剩余任务继续。一次后续模型请求失败并不代表此前没有动作执行；即使错误含有 `nothing ran`，也不能从头重跑整个目标。

已知目标角色和名称时先用 `find`；复杂应用先读取浅层结构，再进入目标区域：

```sh
agent-desktop snapshot --skeleton --app "应用名称" -i --compact
agent-desktop snapshot --root @实际快照ID:e3 -i --compact
agent-desktop click @实际快照ID:e5
agent-desktop type @实际快照ID:e2 "用户要求的文字"
```

只使用实际返回的 qualified ref。每次改变界面后重新观察并验证目标状态。菜单、对话框和弹窗使用对应 `--surface`。Ref 操作默认走无障碍语义路径；需要物理输入时使用明确的 `--headed` 操作。

解析 JSON 的 `ok`、`error.code` 和 `disposition`。只有 `disposition.retry` 为 `safe` 时才重试；可能已经执行的点击、输入或提交先重新观察结果。会话中的 ref 必须继续使用同一个 `--session` 或 `AGENT_DESKTOP_SESSION`。

接管后由当前 agent 完成本次任务，不反复重启 Jev；下一个任务重新优先尝试 Jev。最终报告实际结果，发生接管时简短说明原因。

## 本地模型配置

凭据仅保存在 `~/.config/agent-desktop/jev.env`，目录权限为 `0700`，文件权限为 `0600`。本 skill 的适配脚本自动加载配置后调用全局 CLI；CLI 本身不提供模型凭据设置或 Jev 入口。不要将密钥打印、写进 skill 指令或提交到仓库。删除原项目不影响本 skill 的运行。

- TypeSafe：`TYPESAFE_API_KEY`，模型 `jev-latest`。
- 文本模型：`TEXT_MODEL_API_KEY`，端点 `https://api.deepseek.com`，模型 `deepseek-flash`。

桌面脚本当前只使用 TypeSafe。文本模型配置保留供需要文本生成的实现使用，不代表桌面脚本已经具备文字生成能力。
