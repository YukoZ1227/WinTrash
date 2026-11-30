# WinTrash-CN

> **⚠️ 本项目 fork 自 [hasoftware/WinTrash](https://github.com/hasoftware/WinTrash)（MIT License），是在其基础上的二次创作，不是原创项目。**
> 上游版权与许可完整保留于 [LICENSE](LICENSE)；衍生声明见 [NOTICE.md](NOTICE.md)；本 fork 变更记录见 [CHANGELOG-CN.md](CHANGELOG-CN.md)。

Windows 应用残留清理工具箱 —— 保持上游「扫描只读 → 逐项勾选 → 确认 → 备份后清理」的安全哲学，面向中国用户增强。

## 与上游的差异

| 方向 | 内容 | 状态 |
|---|---|---|
| 中国软件适配 | 数据驱动的中国厂商残留规则包（微信/QQ/钉钉/飞书/WPS/360/迅雷/网盘…15 家） | 已完成（v1.5.0+cn.4） |
| 中文增强 | zh 文案全面审查、术语统一、HTML 报告中文化 | 进行中 |
| BrowserExt 模块 | 浏览器扩展残留（Chrome/Edge/Brave/Vivaldi/Opera 孤儿扩展目录与关联数据） | 已完成（v1.5.0+cn.4） |
| 模块化重构 | 源码拆分为 `src/` 模块树，`build/merge.ps1` 合并回单文件（零行为变更） | ✅ |
| 自更新 | 禁用上游更新通道，防止覆盖 fork 修改 | ✅ |

## 使用

```powershell
Unblock-File .\WinTrash.ps1
.\WinTrash.ps1 -Language zh -Action scan
```

交互方式与上游一致（↑↓ 移动、Space 勾选、A 全选、N 全不选、F 过滤、Enter 确认、Esc 取消）；详细说明见上游原版 README：`reference/README-upstream.md`。

## 构建

```powershell
powershell -NoProfile -File build/merge.ps1
```

产物：仓库根目录 `WinTrash.ps1`（由 `src/` 模块树按序合并生成）。

## 开发

- 设计文档：[docs/需求设计文档-v0.1.md](docs/需求设计文档-v0.1.md)
- 测试：Pester 5 —— `Invoke-Pester -Path tests\`
- 上游基线快照：`reference/`（仅本机对照用，不入库）

## License

MIT —— 上游 © HASOFTWARE (hoanganhdev)；fork 修改部分 © WinTrash-CN contributors。
