# ════════════════════════ SHARED HELPERS ════════════════════════

function Test-IsAdmin {
    $p = [Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent())
    return $p.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Remove-Diacritics {
    param([string]$Text)
    $normalized = $Text.Normalize([System.Text.NormalizationForm]::FormD)
    $sb = [System.Text.StringBuilder]::new()
    foreach ($c in $normalized.ToCharArray()) {
        if ([System.Globalization.CharUnicodeInfo]::GetUnicodeCategory($c) -ne [System.Globalization.UnicodeCategory]::NonSpacingMark) {
            [void]$sb.Append($c)
        }
    }
    return $sb.ToString().Replace([char]0x0111, 'd').Replace([char]0x0110, 'D')
}

function Get-NameTokens {
    param([string]$Text)
    if ([string]::IsNullOrWhiteSpace($Text)) { return @() }
    $Text = Remove-Diacritics -Text $Text
    $tokens = [regex]::Matches($Text.ToLowerInvariant(), '[a-z0-9]{3,}') | ForEach-Object { $_.Value }
    $stopWords = @('the', 'for', 'and', 'inc', 'llc', 'ltd', 'corp', 'corporation',
                   'company', 'software', 'technologies', 'version', 'bit', 'x64', 'x86',
                   'win', 'windows', 'app', 'application', 'setup', 'edition', 'update')
    return @($tokens | Where-Object { $stopWords -notcontains $_ })
}

function Resolve-CommandPath {
    param([string]$CommandLine)
    if ([string]::IsNullOrWhiteSpace($CommandLine)) { return $null }
    $cmd = [Environment]::ExpandEnvironmentVariables($CommandLine.Trim())
    if ($cmd.StartsWith('"')) {
        $m = [regex]::Match($cmd, '^"([^"]+)"')
        if ($m.Success) { return $m.Groups[1].Value }
        return $null
    }
    $tokens = $cmd -split ' '
    $invalidChars = [System.IO.Path]::GetInvalidPathChars() + @([char]'"', [char]'<', [char]'>', [char]'|', [char]'*', [char]'?')
    $candidate = ''
    foreach ($tok in $tokens) {
        $candidate = if ($candidate) { "$candidate $tok" } else { $tok }
        # Gặp ký tự không hợp lệ trong đường dẫn (vd: nháy kép giữa lệnh cmd /c "...")
        # thì dừng ghép - phần sau chắc chắn là tham số, không phải đường dẫn
        if ($candidate.IndexOfAny($invalidChars) -ge 0) { break }
        if (Test-Path -LiteralPath $candidate -PathType Leaf -ErrorAction SilentlyContinue) { return $candidate }
        if (Test-Path -LiteralPath "$candidate.exe" -PathType Leaf -ErrorAction SilentlyContinue) { return "$candidate.exe" }
    }
    $m = [regex]::Match($cmd, '^([A-Za-z]:\\.+?\.(exe|bat|cmd|com))(\s|$)', 'IgnoreCase')
    if ($m.Success) { return $m.Groups[1].Value }
    $first = $tokens[0]
    if ($first -match '^[A-Za-z]:\\' -and $first.IndexOfAny($invalidChars) -lt 0) { return $first }
    return $null
}

function Test-ExeMissing {
    param([string]$ExePath)
    if ([string]::IsNullOrWhiteSpace($ExePath)) { return $false }
    $invalidChars = [System.IO.Path]::GetInvalidPathChars() + @([char]'"', [char]'<', [char]'>', [char]'|', [char]'*', [char]'?')
    if ($ExePath.IndexOfAny($invalidChars) -ge 0) { return $false }
    return -not ( (Test-Path -LiteralPath $ExePath -ErrorAction SilentlyContinue) -or (Test-Path -LiteralPath "$ExePath.exe" -ErrorAction SilentlyContinue) )
}

function Test-PathSafe {
    # [WinTrash-CN] Test-Path 遇到无权限目录会抛 "Access is denied" 并在控制台打印红色报错，
    # -ErrorAction 无效（是 cmdlet 的 terminate 路径）。返回：
    #   Exists = $true/$false   PathDenied = $true 表示"访问被拒"，不能据此判断路径不存在
    param([string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return @{ Exists = $false; Denied = $false } }
    try {
        return @{ Exists = (Test-Path -LiteralPath $Path -ErrorAction Stop); Denied = $false }
    } catch {
        return @{ Exists = $false; Denied = $true }
    }
}

function Get-RawRegValue {
    param([string]$Hive, [string]$SubKey, [string]$ValueName)
    $root = if ($Hive -eq 'HKLM') { [Microsoft.Win32.Registry]::LocalMachine } else { [Microsoft.Win32.Registry]::CurrentUser }
    $key = $root.OpenSubKey($SubKey)
    if ($null -eq $key) { return $null }
    try { return $key.GetValue($ValueName, $null, [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames) }
    finally { $key.Close() }
}

function Get-DirSizeMB {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return -1 }
    $sum = (Get-ChildItem -LiteralPath $Path -Recurse -File -Force -ErrorAction SilentlyContinue |
        Measure-Object Length -Sum).Sum
    if ($null -eq $sum) { return 0 }
    return [math]::Round($sum / 1MB, 0)
}

function ConvertTo-RegExePath {
    # 'HKLM:\SOFTWARE\X' hoặc 'Registry::HKEY_LOCAL_MACHINE\...' -> dạng reg.exe hiểu được
    param([string]$PSPath)
    $p = $PSPath -replace '^Microsoft\.PowerShell\.Core\\Registry::', '' -replace '^Registry::', ''
    $p = $p -replace '^HKLM:\\', 'HKEY_LOCAL_MACHINE\' -replace '^HKCU:\\', 'HKEY_CURRENT_USER\'
    return $p
}

$script:appFingerprint = $null
function Get-AppFingerprint {
    if ($script:appFingerprint) { return $script:appFingerprint }
    $uninstallPaths = @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
    )
    $installedApps = Get-ItemProperty $uninstallPaths -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName }
    $knownTokens = New-Object 'System.Collections.Generic.HashSet[string]'
    $knownLocations = [System.Collections.Generic.List[string]]::new()
    foreach ($app in $installedApps) {
        foreach ($t in (Get-NameTokens -Text $app.DisplayName)) { [void]$knownTokens.Add($t) }
        if ($app.Publisher) { foreach ($t in (Get-NameTokens -Text $app.Publisher)) { [void]$knownTokens.Add($t) } }
        if ($app.InstallLocation -and $app.InstallLocation.Trim()) {
            $knownLocations.Add($app.InstallLocation.Trim().TrimEnd('\').ToLowerInvariant())
        }
        foreach ($field in @($app.UninstallString, $app.DisplayIcon)) {
            if ([string]::IsNullOrWhiteSpace($field)) { continue }
            $pathPart = $field.Trim()
            if ($pathPart.StartsWith('"')) {
                $m = [regex]::Match($pathPart, '^"([^"]+)"')
                if ($m.Success) { $pathPart = $m.Groups[1].Value }
            } else { $pathPart = ($pathPart -split ',')[0].Trim() }
            if ($pathPart -match '^[A-Za-z]:\\') {
                $parent = Split-Path $pathPart -Parent -ErrorAction SilentlyContinue
                if ($parent) { $knownLocations.Add($parent.TrimEnd('\').ToLowerInvariant()) }
            }
        }
    }
    foreach ($proc in (Get-Process -ErrorAction SilentlyContinue)) {
        foreach ($t in (Get-NameTokens -Text $proc.Name)) { [void]$knownTokens.Add($t) }
        try {
            if ($proc.Path) {
                $procDir = Split-Path $proc.Path -Parent
                if ($procDir) { $knownLocations.Add($procDir.TrimEnd('\').ToLowerInvariant()) }
            }
        } catch {}
    }
    $script:appFingerprint = @{ Tokens = $knownTokens; Locations = $knownLocations }
    return $script:appFingerprint
}

function Test-NameMatchesInstalledApp {
    param([string]$Name)
    $fp = Get-AppFingerprint
    foreach ($ft in @(Get-NameTokens -Text $Name)) {
        if ($fp.Tokens.Contains($ft)) { return $true }
        foreach ($kt in $fp.Tokens) {
            if ($ft.StartsWith($kt) -or ($kt.Length -ge 4 -and $ft.Contains($kt))) { return $true }
            if ($kt.StartsWith($ft) -or ($ft.Length -ge 4 -and $kt.Contains($ft))) { return $true }
        }
    }
    return $false
}

