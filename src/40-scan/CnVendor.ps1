# ════════════════════════ CN VENDOR（中国软件残留规则包） ════════════════════════
# 数据驱动：内置规则 JSON 见下方 $script:CnVendorRulesJson；可选外部覆盖文件 wintrash.cn-rules.json（脚本同目录）。
# 判定：先查应用是否仍安装（卸载表 DisplayName 正则 + exe/目录存在性），appAbsent 才上报；
# 上报即候选，仍走人工勾选 + 备份删除管线。新增厂商只需改数据，不改代码。

$script:CnVendorRulesJson = @'
{
  "schema": 1,
  "vendors": [
    {"vendor":"WeChat","display":"微信","presence":{"namePatterns":["微信","WeChat","Weixin"],"folders":["%ProgramFiles%\\Tencent\\WeChat","%ProgramFiles(x86)%\\Tencent\\WeChat"]},"rules":[
      {"type":"folder","path":"%APPDATA%\\Tencent\\WeChat","severity":"High"},
      {"type":"folder","path":"%LOCALAPPDATA%\\Tencent\\WeChat","severity":"High"},
      {"type":"folder","path":"%APPDATA%\\Tencent\\WeChatAppEx","severity":"High"},
      {"type":"registryKey","hive":"HKCU","path":"Software\\Tencent\\WeChat","severity":"High"}]},
    {"vendor":"QQ","display":"QQ / TIM","presence":{"namePatterns":["QQ(?!浏览器)","TIM","QQNT"],"folders":["%ProgramFiles%\\Tencent\\QQNT","%ProgramFiles(x86)%\\Tencent\\QQNT"]},"rules":[
      {"type":"folder","path":"%APPDATA%\\Tencent\\QQ","severity":"High"},
      {"type":"folder","path":"%APPDATA%\\Tencent\\QQNT","severity":"High"},
      {"type":"folder","path":"%LOCALAPPDATA%\\Tencent\\QQ","severity":"High"},
      {"type":"registryKey","hive":"HKCU","path":"Software\\Tencent\\QQ","severity":"High"},
      {"type":"registryKey","hive":"HKCU","path":"Software\\Tencent\\QQNT","severity":"High"}]},
    {"vendor":"DingTalk","display":"钉钉","presence":{"namePatterns":["钉钉","DingTalk"],"folders":["%LOCALAPPDATA%\\DingTalk"]},"rules":[
      {"type":"folder","path":"%APPDATA%\\DingTalk","severity":"High"},
      {"type":"folder","path":"%LOCALAPPDATA%\\DingTalk","severity":"High"}]},
    {"vendor":"Feishu","display":"飞书","presence":{"namePatterns":["飞书","Feishu","Lark"],"folders":["%LOCALAPPDATA%\\Feishu","%LOCALAPPDATA%\\Lark"]},"rules":[
      {"type":"folder","path":"%APPDATA%\\Feishu","severity":"High"},
      {"type":"folder","path":"%LOCALAPPDATA%\\Feishu","severity":"High"},
      {"type":"folder","path":"%LOCALAPPDATA%\\Lark","severity":"High"}]},
    {"vendor":"WPS","display":"WPS / 金山","presence":{"namePatterns":["WPS","Kingsoft","金山"],"folders":["%ProgramFiles%\\Kingsoft","%ProgramFiles(x86)%\\Kingsoft","%LOCALAPPDATA%\\Kingsoft"]},"rules":[
      {"type":"folder","path":"%LOCALAPPDATA%\\Kingsoft","severity":"High","note":"含 WPS 配置与云文档缓存"},
      {"type":"folder","path":"%APPDATA%\\Kingsoft","severity":"High"},
      {"type":"folder","path":"%ProgramData%\\Kingsoft","severity":"Medium"},
      {"type":"registryKey","hive":"HKCU","path":"Software\\Kingsoft","severity":"High"},
      {"type":"registryKey","hive":"HKLM","path":"Software\\Kingsoft","severity":"Medium"}]},
    {"vendor":"Thunder","display":"迅雷","presence":{"namePatterns":["迅雷","Thunder","XLDownload"],"folders":["%ProgramFiles%\\Thunder Network","%ProgramFiles(x86)%\\Thunder Network"]},"rules":[
      {"type":"folder","path":"%APPDATA%\\Thunder Network","severity":"High"},
      {"type":"folder","path":"%LOCALAPPDATA%\\Thunder Network","severity":"High"},
      {"type":"folder","path":"%ProgramData%\\Thunder Network","severity":"Medium"},
      {"type":"registryKey","hive":"HKCU","path":"Software\\Thunder Network","severity":"High"}]},
    {"vendor":"BaiduNetdisk","display":"百度网盘","presence":{"namePatterns":["百度网盘","BaiduNetdisk"],"folders":["%ProgramFiles%\\Baidu\\BaiduNetdisk","%ProgramFiles(x86)%\\Baidu\\BaiduNetdisk"]},"rules":[
      {"type":"folder","path":"%APPDATA%\\baidu\\BaiduNetdisk","severity":"High"},
      {"type":"folder","path":"%LOCALAPPDATA%\\baidu\\BaiduNetdisk","severity":"High"}]},
    {"vendor":"AliyunDrive","display":"阿里云盘","presence":{"namePatterns":["阿里云盘","aDrive"],"folders":["%LOCALAPPDATA%\\aDrive"]},"rules":[
      {"type":"folder","path":"%APPDATA%\\aDrive","severity":"High"},
      {"type":"folder","path":"%LOCALAPPDATA%\\aDrive","severity":"High"}]},
    {"vendor":"123pan","display":"123 云盘","presence":{"namePatterns":["123云盘","123pan"],"folders":["%LOCALAPPDATA%\\123pan"]},"rules":[
      {"type":"folder","path":"%APPDATA%\\123pan","severity":"High"},
      {"type":"folder","path":"%LOCALAPPDATA%\\123pan","severity":"High"}]},
    {"vendor":"ToDesk","display":"ToDesk","presence":{"namePatterns":["ToDesk"],"folders":["%ProgramFiles%\\ToDesk","%ProgramFiles(x86)%\\ToDesk"]},"rules":[
      {"type":"folder","path":"%APPDATA%\\ToDesk","severity":"High"},
      {"type":"service","name":"ToDesk_Service","severity":"High"}]},
    {"vendor":"Sunlogin","display":"向日葵","presence":{"namePatterns":["向日葵","Sunlogin","Oray"],"folders":["%ProgramFiles%\\Oray\\SunLogin","%ProgramFiles(x86)%\\Oray\\SunLogin"]},"rules":[
      {"type":"folder","path":"%ProgramData%\\Oray","severity":"Medium"},
      {"type":"service","name":"SunloginService","severity":"High"}]},
    {"vendor":"Doubao","display":"豆包","presence":{"namePatterns":["豆包","Doubao"],"folders":["%LOCALAPPDATA%\\Doubao"]},"rules":[
      {"type":"folder","path":"%APPDATA%\\Doubao","severity":"High"},
      {"type":"folder","path":"%LOCALAPPDATA%\\Doubao","severity":"High"},
      {"type":"registryKey","hive":"HKCU","path":"Software\\Doubao","severity":"Medium"},
      {"type":"protocol","name":"doubao","severity":"Medium"}]},
    {"vendor":"LDPlayer","display":"雷电模拟器","presence":{"namePatterns":["雷电","LDPlayer","leidian"],"folders":["%ProgramFiles%\\LDPlayer","%ProgramFiles(x86)%\\LDPlayer"]},"rules":[
      {"type":"folder","path":"%LOCALAPPDATA%\\leidian","severity":"High"},
      {"type":"folder","path":"%APPDATA%\\leidian","severity":"High"},
      {"type":"registryKey","hive":"HKCU","path":"Software\\leidian","severity":"High"}]},
    {"vendor":"MuMu","display":"MuMu 模拟器","presence":{"namePatterns":["MuMu","Nemu"],"folders":["%ProgramFiles%\\Netease\\MuMuPlayer-12.0"]},"rules":[
      {"type":"registryKey","hive":"HKCU","path":"Software\\Nemu","severity":"High"}]},
    {"vendor":"360","display":"360 全家桶","presence":{"namePatterns":["360安全","360杀毒","360压缩","360浏览器","360软件管家","360驱动"],"folders":["%ProgramFiles%\\360","%ProgramFiles(x86)%\\360"]},"rules":[
      {"type":"registryKey","hive":"HKCU","path":"Software\\360Safe","severity":"Medium"},
      {"type":"registryKey","hive":"HKCU","path":"Software\\360zip","severity":"Medium"},
      {"type":"folder","path":"%APPDATA%\\360safe","severity":"Medium"}]}
  ]
}
'@

$script:cnInstalledNames = $null
function Get-CnInstalledNames {
    if ($null -ne $script:cnInstalledNames) { return $script:cnInstalledNames }
    $names = [System.Collections.Generic.List[string]]::new()
    foreach ($p in @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*')) {
        foreach ($app in (Get-ItemProperty $p -ErrorAction SilentlyContinue)) {
            if ($app.DisplayName) { $names.Add([string]$app.DisplayName) }
        }
    }
    $script:cnInstalledNames = $names.ToArray()
    return $script:cnInstalledNames
}

function Test-CnVendorPresent {
    param($Vendor)
    foreach ($pat in @($Vendor.presence.namePatterns)) {
        if (-not $pat) { continue }
        foreach ($n in (Get-CnInstalledNames)) { if ($n -match $pat) { return $true } }
    }
    foreach ($f in @($Vendor.presence.folders)) {
        if ($f -and (Test-Path -LiteralPath ([Environment]::ExpandEnvironmentVariables([string]$f)))) { return $true }
    }
    return $false
}

function ConvertTo-ComparePath {
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return '' }
    $p = $Path.Trim().TrimEnd('\')
    if ($p -match '^(HKCU|HKLM)\\(.+)$') { $p = ('{0}:\{1}' -f $Matches[1], $Matches[2]) }
    return $p.ToLowerInvariant()
}

function Test-FindingPathCovered {
    param([string]$Path)
    $target = ConvertTo-ComparePath $Path
    foreach ($f in $script:findings) {
        $t = ConvertTo-ComparePath ([string]$f.Target)
        if (-not $t) { continue }
        if ($target -eq $t) { return $true }
        if ($target.StartsWith($t + '\')) { return $true }
    }
    return $false
}

function Test-CnRemoveDup {
    param([string]$Kind, [string]$Name)
    foreach ($f in $script:findings) {
        if ([string]$f.RemoveKind -ne $Kind) { continue }
        if ($f.RemoveData -and [string]$f.RemoveData.Name -eq $Name) { return $true }
    }
    return $false
}

function Invoke-ScanCnVendor {
    $jsonText = $script:CnVendorRulesJson
    $rulesFile = Join-Path $PSScriptRoot 'wintrash.cn-rules.json'
    if (Test-Path -LiteralPath $rulesFile) {
        try { $jsonText = Get-Content -LiteralPath $rulesFile -Raw -Encoding UTF8 } catch {}
    }
    $cfg = $null
    try { $cfg = $jsonText | ConvertFrom-Json } catch { return }
    foreach ($v in @($cfg.vendors)) {
        if ($null -eq $v) { continue }
        if (Test-CnVendorPresent -Vendor $v) { continue }
        $label = if ($v.display) { [string]$v.display } else { [string]$v.vendor }
        foreach ($r in @($v.rules)) {
            if ($null -eq $r) { continue }
            $kind = [string]$r.type
            $sev = if ($r.severity) { [string]$r.severity } else { 'Medium' }
            $note = if ($r.note) { [string]$r.note } else { '' }
            $suffix = if ($note) { '——' + $note } else { '' }
            switch ($kind) {
                'folder' {
                    $path = [Environment]::ExpandEnvironmentVariables([string]$r.path)
                    if (-not (Test-Path -LiteralPath $path)) { continue }
                    if (Test-FindingPathCovered -Path $path) { continue }
                    Add-Finding -Category 'CnVendor' -Name ('{0}: {1}' -f $label, (Split-Path $path -Leaf)) -Target $path -Detail ('应用已卸载后的残留目录' + $suffix) -Severity $sev -SizeMB (Get-DirSizeMB -Path $path) -RemoveKind 'RecycleDir' -RemoveData @{ Path = $path }
                }
                'registryKey' {
                    $psPath = ('{0}:\{1}' -f [string]$r.hive, [string]$r.path)
                    if (-not (Test-Path -LiteralPath $psPath)) { continue }
                    if (Test-FindingPathCovered -Path $psPath) { continue }
                    Add-Finding -Category 'CnVendor' -Name ('{0}: {1}' -f $label, [string]$r.path) -Target $psPath -Detail ('应用已卸载后的残留注册表项' + $suffix) -Severity $sev -RemoveKind 'RegKey' -RemoveData @{ PSPath = $psPath }
                }
                'service' {
                    $svcName = [string]$r.name
                    if (-not $svcName) { continue }
                    if (Test-CnRemoveDup -Kind 'Service' -Name $svcName) { continue }
                    $svc = Get-CimInstance Win32_Service -Filter ("Name='" + $svcName + "'") -ErrorAction SilentlyContinue
                    if ($null -eq $svc) { continue }
                    Add-Finding -Category 'CnVendor' -Name ('{0}: 服务 {1}' -f $label, $svcName) -Target ('服务 ' + $svcName) -Detail ('应用已卸载后残留的系统服务' + $suffix) -Severity $sev -RemoveKind 'Service' -RemoveData @{ Name = $svcName }
                }
                'protocol' {
                    $proto = [string]$r.name
                    if (-not $proto) { continue }
                    if (Test-CnRemoveDup -Kind 'ProtocolKey' -Name $proto) { continue }
                    $present = (Test-Path ('HKCU:\Software\Classes\' + $proto)) -or (Test-Path ('HKLM:\Software\Classes\' + $proto))
                    if (-not $present) { continue }
                    Add-Finding -Category 'CnVendor' -Name ('{0}: 协议 {1}://' -f $label, $proto) -Target ('协议 ' + $proto) -Detail ('应用已卸载后残留的 URL 协议注册' + $suffix) -Severity $sev -RemoveKind 'ProtocolKey' -RemoveData @{ Name = $proto }
                }
            }
        }
    }
}
