# ════════════════════════ DEV TRASH (Developer) ════════════════════════

function Invoke-ScanDevTrash {
    param([switch]$AsFindings)
    $toolchains = @(
        @{ Name = 'Node.js / npm';  Command = 'npm';    Caches = @("$env:LOCALAPPDATA\npm-cache"); CleanCmd = 'npm cache clean --force' }
        @{ Name = 'pnpm';           Command = 'pnpm';   Caches = @("$env:LOCALAPPDATA\pnpm-cache", "$env:LOCALAPPDATA\pnpm\store"); CleanCmd = 'pnpm store prune' }
        @{ Name = 'Yarn';           Command = 'yarn';   Caches = @("$env:LOCALAPPDATA\Yarn\Cache"); CleanCmd = 'yarn cache clean' }
        @{ Name = 'Bun';            Command = 'bun';    Caches = @("$env:USERPROFILE\.bun\install\cache"); CleanCmd = 'bun pm cache rm' }
        @{ Name = 'Python / pip';   Command = 'pip';    Caches = @("$env:LOCALAPPDATA\pip\cache"); CleanCmd = 'pip cache purge' }
        @{ Name = '.NET / NuGet';   Command = 'dotnet'; Caches = @("$env:USERPROFILE\.nuget\packages", "$env:LOCALAPPDATA\NuGet"); CleanCmd = 'dotnet nuget locals all --clear' }
        @{ Name = 'Java / Gradle';  Command = 'gradle'; Caches = @("$env:USERPROFILE\.gradle\caches", "$env:USERPROFILE\.gradle\daemon"); CleanCmd = 'gradle --stop rồi xóa .gradle\caches' }
        @{ Name = 'Java / Maven';   Command = 'mvn';    Caches = @("$env:USERPROFILE\.m2\repository"); CleanCmd = 'mvn dependency:purge-local-repository' }
        @{ Name = 'Go';             Command = 'go';     Caches = @("$env:USERPROFILE\go\pkg\mod", "$env:LOCALAPPDATA\go-build"); CleanCmd = 'go clean -modcache; go clean -cache' }
        @{ Name = 'Rust / Cargo';   Command = 'cargo';  Caches = @("$env:USERPROFILE\.cargo\registry", "$env:USERPROFILE\.cargo\git"); CleanCmd = 'cargo cache -a' }
        @{ Name = 'Flutter / Dart'; Command = 'flutter';Caches = @("$env:LOCALAPPDATA\Pub\Cache"); CleanCmd = 'flutter pub cache clean' }
        @{ Name = 'PHP / Composer'; Command = 'composer';Caches = @("$env:LOCALAPPDATA\Composer"); CleanCmd = 'composer clear-cache' }
        @{ Name = 'Playwright';     Command = 'npx';    Caches = @("$env:LOCALAPPDATA\ms-playwright"); CleanCmd = 'npx playwright uninstall --all (cẩn thận)' }
        @{ Name = 'Chocolatey';     Command = 'choco';  Caches = @("$env:TEMP\chocolatey", "$env:ProgramData\ChocolateyHttpCache"); CleanCmd = 'choco cache remove' }
        @{ Name = 'Scoop';          Command = 'scoop';  Caches = @("$env:USERPROFILE\scoop\cache"); CleanCmd = 'scoop cache rm *' }
    )
    $installed = [System.Collections.Generic.List[object]]::new()
    $ti = 0
    foreach ($tc in $toolchains) {
        $ti++
        if ($script:scanStatus) {
            $script:scanStatus.Text = ('{0} › {1} ({2}/{3})' -f $script:scanStatus.Prefix, $tc.Name, $ti, $toolchains.Count)
        } else {
            Write-StatusLine ("  {0} DevTrash ({1}/{2}): {3}" -f (Get-SpinFrame), $ti, $toolchains.Count, $tc.Name)
        }
        $isInstalled = $null -ne (Get-Command $tc.Command -ErrorAction SilentlyContinue)
        $cacheSizeMB = 0.0
        $existing = [System.Collections.Generic.List[object]]::new()
        foreach ($cache in $tc.Caches) {
            $size = Get-DirSizeMB -Path $cache
            if ($size -ge 0) { $cacheSizeMB += $size; $existing.Add(@{ Path = $cache; SizeMB = $size }) }
        }
        if ($existing.Count -eq 0 -and -not $isInstalled) { continue }
        if ($isInstalled) {
            $installed.Add([PSCustomObject]@{ Name = $tc.Name; SizeMB = $cacheSizeMB; Caches = $existing; CleanCmd = $tc.CleanCmd })
        } elseif ($existing.Count -gt 0) {
            foreach ($c in $existing) {
                Add-Finding -Category 'DevTrash' -Name $tc.Name -Target $c.Path -SizeMB $c.SizeMB `
                    -Detail 'Cache của toolchain KHÔNG còn cài - tàn dư, xóa an toàn' -Severity 'High' `
                    -RemoveKind 'RecycleDir' -RemoveData @{ Path = $c.Path }
            }
        }
    }
    # In báo cáo qua cơ chế "nhường" của spinner nền (caller start spinner TRƯỚC khi
    # gọi hàm này, stop ở finally SAU khi return) - in thẳng sẽ bị frame spinner
    # 80ms vẽ đè lên dòng đang in -> báo cáo garbled/lệch cột (xác suất thấp nhưng thật)
    Invoke-WithSpinnerPaused -Handle $script:activeSpinner -Body {
        Write-StatusLine ("√ DevTrash: đã kiểm tra {0} toolchain" -f $toolchains.Count) -Color Green -Persist
        Write-Host ("[ĐANG CÀI] {0} toolchain - dọn bằng lệnh CHÍNH CHỦ (không tự xóa):" -f $installed.Count) -ForegroundColor Cyan
        foreach ($it in ($installed | Sort-Object SizeMB -Descending)) {
            $color = if ($it.SizeMB -gt 1024) { 'Yellow' } else { 'Gray' }
            Write-Host ("  • {0,-18} {1,8:N0} MB   → {2}" -f $it.Name, $it.SizeMB, $it.CleanCmd) -ForegroundColor $color
        }
    }
}

function Test-FindingNeedsAdmin {
    # Ước lượng mục này có cần Administrator để xóa không (để cảnh báo TRƯỚC khi làm)
    param($Finding)
    switch ($Finding.RemoveKind) {
        'Service'         { return $true }
        'Firewall'        { return $true }
        'DefenderPath'    { return $true }
        'DefenderProcess' { return $true }
        'Task'            { return ($Finding.RemoveData.TaskPath -eq '\') }   # task gốc thường của hệ thống
        'PathEntry'       { return ($Finding.RemoveData.Scope -eq 'Machine') }
        'RegValue'        { return ([string]$Finding.RemoveData.PSPath -match '^(HKLM:|Registry::HKEY_LOCAL_MACHINE|Registry::HKEY_USERS)') }
        'RegKey'          { return ([string]$Finding.RemoveData.PSPath -match '^(HKLM:|Registry::HKEY_LOCAL_MACHINE|Registry::HKEY_USERS)') }
        'RegKeyMulti'     { return [bool](@($Finding.RemoveData.Paths) | Where-Object { $_ -match '^(HKLM:|Registry::HKEY_LOCAL_MACHINE|Registry::HKEY_USERS)' }) }
        'ProtocolKey'     { return (Test-Path ("HKLM:\Software\Classes\{0}" -f $Finding.RemoveData.Name)) }
        'OfflineRegValue' { return $true }   # reg load/unload cần Administrator
        'RecycleDir'      {
            $p = [string]$Finding.RemoveData.Path
            return ($p -match '^[A-Za-z]:\\(ProgramData|Program Files)') -or
                   ($p -match '^[A-Za-z]:\\Users\\' -and -not $p.StartsWith($env:USERPROFILE, [System.StringComparison]::OrdinalIgnoreCase))
        }
        'RecycleFile'     {
            $p = [string]$Finding.RemoveData.Path
            return ($p -match '^[A-Za-z]:\\(ProgramData|Program Files)') -or
                   ($p -match '^[A-Za-z]:\\Users\\' -and -not $p.StartsWith($env:USERPROFILE, [System.StringComparison]::OrdinalIgnoreCase))
        }
        default           { return $false }
    }
}

