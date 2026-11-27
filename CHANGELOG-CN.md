# Changelog（WinTrash-CN fork）

版本号方案：`<上游版本>+cn.<n>`。上游变更见上游原文 `CHANGELOG.md`。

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
