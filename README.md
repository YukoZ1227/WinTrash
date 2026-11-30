# WinTrash-CN

> **⚠️ 本项目 fork 自 [hasoftware/WinTrash](https://github.com/hasoftware/WinTrash)（MIT License），是在其基础上的二次创作，不是原创项目。**
> 上游版权与许可完整保留于 [LICENSE](LICENSE)；衍生声明见 [NOTICE.md](NOTICE.md)；本 fork 变更记录见 [CHANGELOG-CN.md](CHANGELOG-CN.md)。

Windows 应用残留清理工具箱 —— 保持上游「扫描只读 → 逐项勾选 → 确认 → 备份后清理」的安全哲学，面向中国用户增强。

## 与上游的差异

| 方向 | 内容 | 状态 |
|---|---|---|
| 中国软件适配 | 数据驱动的中国厂商残留规则包（微信/QQ/钉钉/飞书/WPS/360/迅雷/网盘…15 家） | 已完成（v1.5.0+cn.4） |
| 中文增强 | zh 文案全面审查、术语统一、HTML 报告中文化、发现条目全面汉化 | 已完成（v1.5.0+cn.3） |
| BrowserExt 模块 | 浏览器扩展残留（Chrome/Edge/Brave/Vivaldi/Opera 孤儿扩展目录与关联数据） | 已完成（v1.5.0+cn.4） |
| 模块化重构 | 源码拆分为 `src/` 模块树，`build/merge.ps1` 合并回单文件（零行为变更） | ✅ |
| 自更新 | 禁用上游更新通道，防止覆盖 fork 修改 | ✅ |
| 法律提示 | 授权检查的法律说明按语种本地化（中文版引用中国法律） | ✅（v1.5.0+cn.5）|

## 新增模块说明（v1.5.0+cn.4）

- **CnVendor**（国内软件残留）：内置 15 家规则（微信 / QQ·TIM / 钉钉 / 飞书 / WPS·金山 / 迅雷 / 百度网盘 / 阿里云盘 / 123 云盘 / ToDesk / 向日葵 / 豆包 / 雷电 / MuMu / 360）。仅当应用确认已卸载（卸载表 + 安装目录双重判定）才报告，在装软件的数据不会误报。扩展规则：把改好的 JSON 放到脚本同目录 `wintrash.cn-rules.json` 即整体覆盖内置规则，不用改代码。
- **BrowserExt**（浏览器扩展残留）：Chrome / Edge / Brave / Vivaldi / Opera 四类发现——浏览器已卸载的整目录、孤儿扩展目录（有目录无登记）、扩展关联数据（IndexedDB / Local Extension Settings）、旧版本堆积；幽灵登记（有登记无目录）仅对用户自商店安装的扩展报告，**永不改写 Preferences**（HMAC 校验，误写会重置浏览器配置）。正在运行的浏览器 Profile 自动跳过。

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
