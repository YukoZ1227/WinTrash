# NOTICE

本项目（WinTrash-CN）是基于 hasoftware/WinTrash 的二次创作（fork），并非原创作品。

- 上游项目：<https://github.com/hasoftware/WinTrash>
- 上游许可证：MIT（见 LICENSE 文件，第一行版权声明为上游所有）
- 上游版本基线：v1.5.0（2026-07-16）

## 本 fork 的修改范围

1. **模块化重构**：源码按功能拆分为 `src/` 模块树，`build/merge.ps1` 合并回单文件发布；重构期零行为变更。
2. **中国软件适配**：新增数据驱动的中国厂商残留规则包（`src/vendor-rules/`）。
3. **新增 BrowserExt 扫描模块**：浏览器扩展残留（Chrome/Edge 等 Chromium 系孤儿扩展目录）。
4. **禁用上游自更新通道**：防止上游单文件覆盖 fork 修改（详见 CHANGELOG-CN.md）。

## 保留的上游文件

`LICENSE`（含上游版权行）、`CHANGELOG.md`（上游原文）、`CODE_OF_CONDUCT.md`、`CONTRIBUTING.md`、`SECURITY.md`、`assets/`、`tests/`（上游 Pester 用例原样保留且必须保持全绿）。
