# Changelog（WinTrash-CN fork）

版本号方案：`<上游版本>+cn.<n>`。上游变更见上游原文 `CHANGELOG.md`。

## [1.5.0+cn.3] - 2026-11-27

### 修改
- **扫描发现条目全面汉化（M2b）**：19 个扫描模块 + 开发环境扫描（`40-scan`、`45-dev`、`70-extras/license`、`50-remove`）共 39 处发现条目的 Name/Detail 文案由越南语硬编码改为中文，覆盖 Path / Tasks / WSL / Docker / Certs / Defender / Firewall / Folders / IFEO / NativeMsg / EnvVars / Protocols / Services / Shortcuts / Startup / Uninstall / VendorReg / AppPaths / devscan / license 等模块；报告详情列与控制台明细均已中文化。
- 错误与提示文案汉化：移除流程 throw 消息、reg import 失败提示、自更新校验消息、非交互用法说明。
- 四语言包 `NoteVi` 提示更新为「发现条目的技术详情已汉化为中文」。

### 说明
- 文案保留英文术语与命令/路径原文（WSL distro、docker system prune 等），面向中国用户的直读体验。
- 上一版（`1.5.0+cn.2`）已知限制已全部处理完毕。

## [1.5.0+cn.2] - 2026-11-27

### 修改
- HTML 报告框架中英双语化（`Export-HtmlReport`）：页面语言 `zh-CN`，标题、副标题、汇总/详情表头、严重度徽章改为中英双语（类别 Category / 高危 High / …）。报告文件名与数据结构不变。
- 扫描进度行文案 i18n 化：原「phát hiện」为越南语硬编码，新增语言包 key `Found`（vi/en/zh/ru 四包同步添加），控制台扫描进度随所选语言显示。
- 四语言包 `NoteVi` 提示文案更新：报告框架已双语，发现条目的技术详情仍为越南语（来自上游扫描模块）。

### 已知限制（下一提交处理）
- 18 个扫描模块的发现条目 Name/Detail 文案仍为越南语硬编码（上游内容），在报告详情列与控制台明细中可见；计划在 `1.5.0+cn.3` 逐模块汉化。

## [1.5.0+cn.1] - 2026-11-27

### 新增
- 合规文件：NOTICE.md（衍生声明）、本文件（fork 变更记录）；README 首屏 fork 署名。
- 设计文档 `docs/需求设计文档-v0.1.md`：三大方向（中国适配 / 模块化 / BrowserExt）设计与验收标准。

### 修改
- **禁用上游自更新通道**（设计文档 §6.1）：`$script:UpdateRawBase` 置空；`Test-UpdatePrompt` 在基址为空时直接跳过并提示「fork 版暂无更新通道」。原因：上游更新会用上游单文件覆盖本仓库根目录脚本，导致 fork 修改丢失。fork 建立自己的发布通道后将基址指向 fork raw 地址即可恢复。

### 重构（零行为变更）
- 源码按功能切分为 `src/` 模块树（00-header / 10-i18n / 20-ui / 30-core / 40-scan / 45-dev / 50-remove / 60-flows / 70-extras / 80-main），`build/merge.ps1` 按显式清单合并为根目录 `WinTrash.ps1`。
- 切分与合并经字节级一致性验证：合并产物 = 上游源码 + fork 头部横幅（自更新补丁区域除外）。
- 保留上游 Pester 用例原样并通过；根目录产物沿用上游文件名 `WinTrash.ps1` 以保持 tests/ 与 CI 路径兼容。
