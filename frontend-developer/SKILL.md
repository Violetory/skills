---
name: frontend-developer
description: Use, integrate, or maintain the current `toming-ui` component library, and build federated subapp pages that follow the workspace runtime, Tailwind, bridge, layout, request, and component-composition contracts. Use for `toming-ui` API selection, imports, wrapped-component behavior, business-page composition, or new component-library exports. Verify against the checked-out library source; do not invent APIs.
---

# Frontend Developer

Use the checked-out `toming-ui` implementation as the source of truth. The current reference version is `0.1.68`.

Read [overview.md](./overview.md) only when you need a section index. For ordinary work, read the relevant section below and inspect the files named in **Source of truth**.

## Source of truth

Before changing imports, props, examples, or wrapper behavior, inspect:

- `package.json`: package version, dependencies, and public subpath exports.
- `src/index.ts`: root exports.
- `src/components/<name>/index.tsx` or `index.ts`: actual component API and defaults.
- `src/message/*`, `src/provider/*`, and `src/chart/*` for those dedicated modules.
- `preview/main.tsx`: maintained usage examples and interaction expectations.

For subapp work, also inspect the target app's `package.json`, `vite.config.ts`, `src/main.tsx`, `src/mount.tsx`, `src/shell.ts`, `src/App.tsx`, and `src/index.css`, plus the host's Tailwind entry. Local source wins over examples in this skill.

## Decision order

Before writing UI code:

1. Reuse a current `toming-ui` component or composition.
2. Reuse a workspace-shared utility or hook.
3. Use Tailwind utilities for page layout, spacing, typography, and responsiveness.
4. Add the minimum local code or scoped CSS only when the first three do not cover the requirement.

Do not import a duplicate from `@heroui/*`, `recharts`, `@gravity-ui/icons`, `lucide-react`, `@number-flow/react`, `react-window`, or `swiper` when `toming-ui` already exposes the required behavior.

## Imports and providers

The root entry exports message, provider, and every component under `src/components`. Prefer one root import for ordinary UI:

```tsx
import "toming-ui/styles.css";
import {
  Button,
  DataTable,
  EmptyState,
  FilterBar,
  HeroUIProvider,
  Message,
  MessageProvider,
  OverviewCardGroup,
  PageShell,
} from "toming-ui";
```

`toming-ui/chart` is the required dedicated import for charts. Component subpaths such as `toming-ui/data-table` remain valid for focused imports. Import `toming-ui/styles.css` once at application startup, especially when the application only uses subpath imports.

```tsx
import "toming-ui/styles.css";
import { HeroUIProvider, MessageProvider } from "toming-ui";

export function AppProviders({ children }: { children: React.ReactNode }) {
  return (
    <HeroUIProvider>
      <MessageProvider>{children}</MessageProvider>
    </HeroUIProvider>
  );
}
```

`HeroUIProvider` defaults to `locale="zh-CN"`; `TomingProvider` is an alias. Mount one `MessageProvider` in the host. In a federated remote, connect `bridge.message` with `setMessageAdapter` in `src/mount.tsx`; page code calls `Message.alert`, `Message.confirm`, and `Message.toast` without depending on `bridge.message` directly.

## Current custom and opinionated components

These are not plain HeroUI passthroughs. Inspect their source before changing usage:

| Component | Current implementation contract |
| --- | --- |
| `Button` | Uses HeroUI Button and supplies a spinning `LoaderCircle` when `spinner` is not provided. |
| `Breadcrumbs` | Uses `items: RouteCrumb[]`, optional back behavior, and optional `renderLink`; it is not HeroUI's native Breadcrumbs API. |
| `CopyButton` | (Since `0.1.91`; replaces the removed workspace `frontend-shared` CopyButton.) Icon-only copy button: pass `value` and it copies (Clipboard API with `execCommand` fallback), switches the icon to `check` for 2s, and toasts `复制失败，请重试` on failure. `tooltip` defaults to `复制`; `size` / `variant` default to `sm` / `light`; other Button props pass through except `children` / `isIconOnly`. No Tooltip when `isDisabled`. |
| `DataTable` | Config-driven table with native Table prop passthrough, row actions, optional fixed action column, multi-selection, sorting metadata, cell renderers, and action badges. |
| `Drawer` / `DrawerBody` | Defaults to `size="2xl"`, adjusts mobile/close-button layout, supports a default-close callback, internal scrolling, and `VirtualList` integration. |
| `EmptyState` | Replaces the removed `EmptyPlaceHolder`; has mutually exclusive normal and `message` modes. Page empty states may use normal mode; component internals, non-page components, and Sections must use `message` mode. |
| `FilterBar` | Owns search, responsive filter layout, create/action areas, active-filter highlighting, an optional caller-owned `onClear` button, and collapsing when more than two filters are supplied. |
| `Icon` | Resolves Gravity first, then Lucide; accepts `name` and compatibility alias `icon`; unknown names render nothing. |
| `ListCard` | Business list card with status, description, member/time text, footer information, press behavior, and an optional action node. |
| `LoadingState` | Standard centered loading surface; `fullHeight` defaults to `true`, and `message` is optional. |
| `Modal` / `ModalBody` / `ModalFooter` | Defaults to centered placement and a `90vh` maximum; body scrolling and footer vertical padding are already built in. |
| `NumberFlow` | Wraps `@number-flow/react` and adds tabular numerals. |
| `OverviewCardGroup` | Item `value` accepts a number or `readonly [number, number]`; single numbers retain the original NumberFlow style, pairs use two NumberFlows separated by `/`. Item `fallback` renders a supplied element only when `value` is null/undefined (0 remains numeric). Item `operation` accepts `{ label, onPress }` for a small primary button with a right arrow, or a custom element. Description accepts a single ReactNode or an array: each entry has its own single-line truncation and Tooltip, with gap-1 between entries; omitted/empty arrays hide the description area. Operations align with the bottom description line. Item `colSpan` accepts 1–12 grid units; unconfigured items share the remainder of their row, and full rows wrap in order. Without colSpan, retain 3/6 columns at sm/md. Cards stretch to equal height per row, including fallback elements. Omitted icon/description render no placeholder or icon background. Below sm, Swiper ignores colSpan and slides share a common card height. |
| `PageShell` | Provides the full-height, min-width-safe scroll container and the standard `p-6` / `gap-6` content layout. |
| `Section` | (Since `0.1.88`; replaces the removed workspace `frontend-shared` Section — import it from `toming-ui`.) Form/detail group with `title` (also the region `aria-label`), optional `isRequired`, `count`, `action`, and `size` (`sm` default: `gap-3` + `text-sm` heading; `md`: `gap-6` + `text-base`, and a `Button` action is cloned to `size="md"`). `count > 0` renders a primary solid Chip, otherwise default flat. `sticky` (default `false`) is supported only directly inside `DrawerBody` / `ModalBody`: the header sticks flush to the scroll-area top (`-top-2 -mx-6` offset their `py-2 px-6`), is covered white above, and moves the container's top shadow below itself via `--scroll-shadow-top-offset`. |
| `ScrollShadow` | Defaults `offset` to `1`. Since `0.1.88`, renders `data-scroll-shadow` on its root so descendants such as `Section` can locate the scroll container. Since `0.1.87`, the vertical top shadow honors the CSS variable `--scroll-shadow-top-offset` (default `0px`, identical to HeroUI): the region above the offset stays fully opaque and the top fade starts at the offset. It inherits from any ancestor, so it also applies to the internal ScrollShadow of `DrawerBody` / `ModalBody`. |
| `Table` | Defaults `isStriped` to `true` and makes the base shrink safely in grid/flex layouts. |
| `Textarea` | Adds vertical scroll-shadow behavior while retaining the HeroUI Textarea API. |
| `ToastProvider` | Defaults to `top-center` from `md` upward and a `16px` offset. |
| `Tooltip` | Defaults `delay` to `800ms`. |
| `VirtualList` | Supports fixed or measured dynamic row heights and optional end-reached loading. Empty, non-loading lists render `null`. |
| `ChartContainer` and chart primitives | Add `toming-ui` chart tokens and defaults on top of Recharts while preserving Recharts structure. |

Use the detailed examples below only for the component relevant to the task.

### PageShell, overview, and filters

Do not recreate the old page shell or overview/filter grid locally:

```tsx
import {
  Button,
  FilterBar,
  OverviewCardGroup,
  PageShell,
  Select,
  SelectItem,
} from "toming-ui";

export function OrdersPage() {
  return (
    <PageShell>
      <OverviewCardGroup
        items={[
          { key: "all", label: "全部", value: 128, icon: "chart-line-arrow-up" },
          { key: "pending", label: "待处理", value: 12, color: "warning" },
        ]}
      />

      <FilterBar
        keyword=""
        searchPlaceholder="搜索订单"
        onSearch={(keyword) => console.log(keyword)}
        actions={<Button variant="flat">导出</Button>}
        createLabel="新增订单"
        onCreate={() => console.log("create")}
      >
        <Select aria-label="状态">
          <SelectItem key="pending">待处理</SelectItem>
        </Select>
      </FilterBar>
    </PageShell>
  );
}
```

`PageShell` already supplies `p-6`, `gap-6`, scrolling, and flex/min-width guards. Do not add a second page padding wrapper. `FilterBar` renders its search input only when `onSearch` exists; Enter submits and clearing submits an empty string. Use `searchResetKey` when the parent must force input resynchronization. `lgFilterSpans` accepts only `3` or `6` per filter. `onClear` renders a clear icon button after the funnel toggle only when `hasActiveFilters` is true and more than two filters are collapsed; FilterBar resets no state itself, so the parent clears whichever fields it wants (including the search box: reset `keyword` and bump `searchResetKey`).

### DataTable

```tsx
import {
  Chip,
  DataTable,
  type DataTableAction,
  type DataTableColumn,
  type DataTableRow,
} from "toming-ui";

type OrderRow = DataTableRow & {
  orderNo: string;
  status: "paid" | "pending";
};

const columns: DataTableColumn<OrderRow>[] = [
  { key: "orderNo", label: "订单号", sortable: true },
  {
    key: "status",
    label: "状态",
    render: (row) => (
      <Chip color={row.status === "paid" ? "success" : "warning"} variant="flat">
        {row.status === "paid" ? "已支付" : "待处理"}
      </Chip>
    ),
  },
];

const actions: DataTableAction<OrderRow>[] = [
  {
    key: "view",
    label: "查看详情",
    icon: "eye",
    badgeProps: (row) => row.status === "pending" ? { color: "danger", content: 1 } : undefined,
    onPress: (row) => console.log(row),
  },
];

export function OrdersTable({ rows }: { rows: OrderRow[] }) {
  return (
    <DataTable
      aria-label="订单列表"
      rows={rows}
      columns={columns}
      actions={actions}
      actionsLabel="操作"
      ActionFixed
      removeWrapper
    />
  );
}
```

Rules:

- Every row needs a stable `key`.
- Pass native Table props such as `classNames`, `removeWrapper`, `fullWidth`, and `selectionMode` directly. Keep `tableProps` only for compatibility with existing code.
- `multiple` forces multiple selection; the exact fixed-column prop is `ActionFixed`.
- Column keys must be string keys of the row. Use `render` only for composed cells; use `sortable`, `headerClassName`, and `cellClassName` as needed.
- Actions require `key`, `label`, `icon`, and `onPress`. `label`, `icon`, `color`, `variant`, `isDisabled`, `isHidden`, and `badgeProps` may be row-based functions.
- `badgeProps` without `content` renders a dot; numeric content, including `0`, is supported.
- Do not pass arbitrary action nodes or rebuild the table with raw HeroUI components unless the required layout cannot be expressed by `DataTable`.

### Empty, loading, numeric, and list states

`EmptyState` has two mutually exclusive modes (verified against `toming-ui@0.1.68`):

- **Page empty states may use normal mode.** `title: ReactNode` is required; `description`, `action`, `showCard`, `fullHeight`, and `className` are optional. Do not pass `message` in this mode.
- **Component internals, non-page components, and Sections must use `message` mode**, including a Section rendered inside a page. Pass only `message`, a non-empty string. This mode cannot coexist with `title`, `description`, `action`, `showCard`, `fullHeight`, or `className`; TypeScript enforces the mutual exclusion. Put any surrounding layout on the parent.
- Do not pass `message=""`: the implementation checks `if (message)`, so an empty string does not activate message mode and falls through to the normal layout. For optional dynamic text, provide a meaningful fallback such as `message={emptyMessage || "暂无数据"}`.
- `textOnly` is not a supported prop.

Message mode renders exactly this element, without a card, icon, description, or action area:

```tsx
<p className="py-6 text-center text-sm text-default-500">{message}</p>
```

```tsx
import { Button, EmptyState, ListCard, LoadingState, NumberFlow } from "toming-ui";

// 页面整体的空状态：可以使用普通模式。
<EmptyState
  title="暂无订单"
  description="调整筛选条件或新建订单。"
  action={<Button color="primary">新建订单</Button>}
/>;

// 组件内部或非页面组件：必须使用 message 模式。
<EmptyState message="暂无评论" />;

// Section 内的空状态：即使位于页面中，也必须使用 message 模式。
<section aria-label="相关附件">
  <EmptyState message="暂无附件" />
</section>;

<LoadingState message="正在加载" />;
<NumberFlow value={128000} format={{ style: "currency", currency: "CNY" }} />;
<ListCard title="监测任务" status={{ label: "运行中", color: "success" }} />;
```

In normal mode, `EmptyState.fullHeight` defaults to `true`, filling the remaining space in a column flex container with a `30vh` minimum height; `false` uses a fixed `30vh` surface. `showCard` defaults to `false`. These props are unavailable in message mode.

In the current `ListCard` implementation, `member` is displayed as text beside a fixed `person` icon despite its legacy icon-name type; do not treat it as a configurable icon prop.

### Drawer and VirtualList

Prefer `DrawerBody virtualList={...}` for large or incrementally loaded drawer lists. `VirtualList` requires `items`, `renderItem`, `itemKey`, and `estimatedItemHeight`. Provide `getItemHeight` only for known fixed heights; omit it to measure dynamic content. Use `isLoading`, `hasMore`, and `onEndReached` together for incremental loading.

`DrawerBody` and `ModalBody` wrap children in a `ScrollShadow` with `px-6 py-2` and `--scroll-shadow-size: 40px`; sticky content inside them must account for that padding. Because the top shadow is a `mask-image` on the scroll container, a sticky title placed inside fades with the content unless the top shadow is moved below it via `--scroll-shadow-top-offset`. For a sticky section title, use `Section`'s `sticky` prop instead of re-implementing it.

`Drawer.onCloseButtonPress` fires only for the built-in close button. It does not replace the normal open-state callback for overlays, Escape, or controlled closing. The older `page` / `pageSize` / `hasMore` / `onLoadMore` props on `DrawerBody` remain compatibility behavior; prefer `virtualList` in new code.

### Message

`Message` accepts either a string or an options object. `alert` resolves `Promise<void>`, `confirm` resolves `Promise<boolean>`, and `toast` returns `void`. `dismissable` belongs to alert/confirm options; toast supports `icon` and `timeout`.

### Icon

Use a plain exact icon name:

```tsx
import { Icon } from "toming-ui";

<Icon name="magnifier" />;
<Icon name="monitor-up" />;
<Icon name="circle-question" aria-label="帮助" />;
```

Gravity names are resolved first after kebab-case normalization; Lucide names are the fallback. The `lucide:` prefix is accepted for compatibility, but new code should use plain names. Use `lucideIconNames` only when runtime enumeration is genuinely needed. An icon with `aria-label` or `title` receives image semantics; otherwise it is hidden from assistive technology. Unknown names return `null`, so verify non-obvious names in the preview or source.

### Charts

Keep Recharts composition, but import everything from `toming-ui/chart`:

```tsx
import {
  CartesianGrid,
  ChartContainer,
  Line,
  LineChart,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis,
} from "toming-ui/chart";

<ChartContainer>
  <ResponsiveContainer width="100%" aspect={16 / 9}>
    <LineChart data={data}>
      <CartesianGrid />
      <XAxis dataKey="name" />
      <YAxis />
      <Tooltip />
      <Line type="monotone" dataKey="value" />
    </LineChart>
  </ResponsiveContainer>
</ChartContainer>;
```

The wrappers already provide chart tokens, grid/axis/tooltip/legend defaults, and default colors for `Area`, `Bar`, `Line`, `Pie`, `Radar`, `RadialBar`, and `Scatter`. Override `stroke`, `fill`, or styles only for an explicit business rule. Use `chartTokens` and `chartPalette` rather than duplicating theme variables.

## HeroUI-aligned passthrough components

The following remain shallow wrappers and should follow the corresponding HeroUI v2 composition and API. Search current workspace usage first, then official HeroUI documentation if no local example exists. Change only the import to the matching `toming-ui` root export or subpath.

| Components | Notes |
| --- | --- |
| `Accordion`, `Alert`, `Autocomplete`, `Avatar`, `Badge` | Preserve official items, sections, groups, hooks, and collection structure. |
| `ButtonGroup`, `Calendar`, `Card`, `Checkbox`, `CheckboxGroup`, `Chip` | `Button` itself is custom; the others here are shallow wrappers. |
| `CircularProgress`, `Code`, `DateInput`, `DatePicker`, `DateRangePicker`, `Divider` | Preserve official date value types and composition. |
| `Dropdown`, `Form`, `Image`, `Input`, `InputOtp`, `Kbd`, `Link` | Preserve official trigger/menu/item and form semantics. |
| `Listbox`, `Menu`, `Navbar`, `NumberInput`, `Pagination`, `Popover`, `Progress` | Preserve official subcomponents and hooks. |
| `RadioGroup`, `RangeCalendar`, `Select`, `Skeleton`, `Slider`, `Snippet`, `Spacer`, `Spinner`, `Switch` | Preserve official items and controlled-state APIs. |
| `Tabs`, `TimeInput`, `User` | Preserve official composition. |

Do not add undocumented props, variants, colors, slots, motion props, or composite subcomponents. Do not add styling or wrapper structure merely for decoration.

## Federated subapp workflow

### New app setup

For a brand-new subapp, create the Codeup repository before populating the official template. Do not scaffold Vite/React/federation by hand.

- API base: `https://tongtong-cn-shanghai.devops.aliyuncs.com/oapi/v1/codeup`
- Organization ID: `60de7a6852743a5162b5f957`
- Namespace: `tongtong/FE/subapps` (`1510453`)
- Repository name: exact `<subapp-name>`
- Visibility: `internal`
- SSH remote: `tongtong@tongtong-cn-shanghai.devops.aliyuncs.com:codeup/FE/subapps/<subapp-name>.git`
- Template: `tongtong@tongtong-cn-shanghai.devops.aliyuncs.com:codeup/FE/public-opinion-template.git`

Use the authenticated environment without persisting tokens. If namespace lookup, repository creation, template retrieval, dependency alignment, baseline commit, or push fails, stop and report the blocker; do not continue on a partial baseline. If authenticated Codeup tooling is unavailable, report `创建仓库失败`.

Populate `apps/<subapp-name>` from the template without retaining the template's `.git`, point the final remote at the new subapp repository, align `toming-ui` and `federation.shared.toming-ui` to the workspace-approved version, verify `.gitignore`, then commit and push the clean baseline. Never commit `node_modules`, `dist`, `.vite`, `coverage`, `.env*`, or logs.

### Runtime and bridge

Every subapp must keep:

- `pnpm run dev` for standalone development through `src/main.tsx`.
- `pnpm run federation:dev` through the exposed `src/mount.tsx` entry.
- Federation `name`, `filename`, `exposes`, and `shared` aligned with the host.
- Host communication limited to the typed `bridge` contract.

The host owns shell breadcrumbs. Set them with `bridge.setBreadcrumbs(...)` from the page entry effect and call `bridge.clearBreadcrumbs()` in cleanup. Render local `Breadcrumbs` only for a genuinely separate page-local breadcrumb surface.

Prefer workspace-shared date, number, API client, session, permission, polling, and route helpers before adding `src/utils` duplicates.

### Tailwind ownership

In this federation workspace, the host remains the only owner of application utility generation:

- Keep the sole application-level `@import "tailwindcss";` in `host/src/index.css`.
- Ensure host `@source` globs scan all subapp and shared-package templates.
- Do not add `@import "tailwindcss";` to remote `src/index.css`.
- Importing the published `toming-ui/styles.css` is still required; it is the component library stylesheet, not permission to compile another remote utility bundle.
- If responsive utilities are missing, inspect host-generated CSS and `@source` coverage before changing JSX.
- When a layout breaks only after cross-subapp navigation or logout, check for duplicate Tailwind bundles and cascade pollution first.

Federation mount roots must use a stable full-height flex baseline: container and first root element need `height: 100%`, `min-height: 0`, column flex layout, and a growing root. Preserve it across asynchronous mount or host content replacement.

## Request and filter rules

For server-backed business lists:

- Treat the backend response as the source of truth. Do not hard-filter a broad result in the browser unless the user explicitly requests a local-only view.
- Map each search/filter control directly to a request parameter.
- Empty or “全部” values omit the parameter; do not fan one “全部” selection into multiple status requests.
- Build request params from one current filter model immediately before the request.
- One user action must produce at most one effective call to the same endpoint unless the business contract explicitly requires otherwise.
- Guard in-flight duplicates and stale responses when StrictMode, rapid route changes, or concurrent mounts can retrigger loading.

## Library maintenance

When adding or modifying a library export:

- Search callers and preview usage before changing the wrapper.
- Reuse standard-library, platform, current dependency, and existing wrapper behavior before adding code or dependencies.
- For a HeroUI wrapper, use `ComponentProps<typeof BaseComponent>` and preserve the official API. Re-export official subcomponents and hooks when consumers need them.
- Add opinionated behavior only for a repeated product requirement, and document every default or API difference in the preview and this skill.
- Keep business APIs smaller than their underlying primitives; do not expose speculative configuration.
- Update `package.json` exports, `src/index.ts`, build entries, and preview coverage together when adding a public component.

## Completion checks

For library work, run:

1. `pnpm test`
2. `pnpm typecheck`
3. `pnpm build`
4. Relevant preview checks for defaults, scrolling, responsive behavior, and accessibility

For a subapp, verify build, standalone startup, federation startup/mount, bridge integration, host-owned Tailwind coverage, cross-subapp navigation, and the actual request count. Remove temporary test files before reporting completion.

## Version reference

Current library baseline from `package.json`:

- `toming-ui`: `0.1.68`
- React / React DOM peer: `19.2.4`
- HeroUI: `^2.8.10`
- Vite: `5.4.21`
- Tailwind CSS: `4.2.2`
- Recharts: `^3.8.1`
- Gravity Icons: `^2.18.0`
- Lucide React: `^1.7.0`
- Number Flow: `^0.6.0`
- react-window: `1.8.11`
- Swiper: `^12.2.0`

Treat these as a snapshot, not a constraint. Re-read the checked-out `package.json` before implementation.
