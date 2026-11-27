# ════════════════════════ 18 MODULE QUÉT ════════════════════════

function Invoke-ScanPath {
    foreach ($scope in 'Machine', 'User') {
        $subKey = if ($scope -eq 'Machine') { 'SYSTEM\CurrentControlSet\Control\Session Manager\Environment' } else { 'Environment' }
        $hive = if ($scope -eq 'Machine') { 'HKLM' } else { 'HKCU' }
        $rawPath = Get-RawRegValue -Hive $hive -SubKey $subKey -ValueName 'Path'
        if ([string]::IsNullOrEmpty($rawPath)) { continue }
        $seen = @{}
        $pos = 0
        foreach ($entry in ($rawPath -split ';')) {
            $pos++
            $rd = @{ Scope = $scope; Position = $pos }
            if ([string]::IsNullOrWhiteSpace($entry)) {
                Add-Finding -Category 'Path' -Name "$scope #$pos" -Target '<rỗng>' -Detail 'Mục rỗng (thừa dấu ;)' -RemoveKind 'PathEntry' -RemoveData $rd
                continue
            }
            $expanded = [Environment]::ExpandEnvironmentVariables($entry.Trim().Trim('"'))
            $norm = $expanded.TrimEnd('\', '/').ToLowerInvariant()
            if ($seen.ContainsKey($norm)) {
                Add-Finding -Category 'Path' -Name "$scope #$pos" -Target $entry.Trim() -Detail "Trùng lặp với mục #$($seen[$norm])" -RemoveKind 'PathEntry' -RemoveData $rd
            } else { $seen[$norm] = $pos }
            if (-not (Test-Path -LiteralPath $expanded)) {
                Add-Finding -Category 'Path' -Name "$scope #$pos" -Target $entry.Trim() -Detail 'Thư mục không tồn tại' -RemoveKind 'PathEntry' -RemoveData $rd
            }
        }
    }
}

