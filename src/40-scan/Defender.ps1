function Invoke-ScanDefender {
    try { $pref = Get-MpPreference -ErrorAction Stop } catch { return }
    foreach ($path in @($pref.ExclusionPath)) {
        if ([string]::IsNullOrWhiteSpace($path) -or $path -like 'N/A*') { continue }
        $expanded = [Environment]::ExpandEnvironmentVariables($path)
        if (-not (Test-Path -LiteralPath $expanded)) {
            Add-Finding -Category 'Defender' -Name 'ExclusionPath mồ côi' -Target $path `
                -Detail 'Exclusion trỏ đường dẫn không tồn tại - vùng mù antivirus vô nghĩa' -Severity 'Medium' `
                -RemoveKind 'DefenderPath' -RemoveData @{ Value = $path }
        }
    }
    foreach ($proc in @($pref.ExclusionProcess)) {
        if ([string]::IsNullOrWhiteSpace($proc) -or $proc -like 'N/A*') { continue }
        $expanded = [Environment]::ExpandEnvironmentVariables($proc)
        if ($expanded -match '^[A-Za-z]:\\' -and (Test-ExeMissing -ExePath $expanded)) {
            Add-Finding -Category 'Defender' -Name 'ExclusionProcess mồ côi' -Target $proc `
                -Detail 'Process exclusion cho exe không còn' -Severity 'Medium' `
                -RemoveKind 'DefenderProcess' -RemoveData @{ Value = $proc }
        }
    }
    if (@($pref.ExclusionPath) -like 'N/A*') {
        Write-Warning 'Defender ẩn exclusions với non-admin - chạy admin để quét đầy đủ.'
    }
}

