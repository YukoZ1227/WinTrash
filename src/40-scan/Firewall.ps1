function Invoke-ScanFirewall {
    try {
        $filters = Get-NetFirewallApplicationFilter -ErrorAction Stop |
            Where-Object { $_.Program -and $_.Program -ne 'Any' -and $_.Program -notmatch '^System$' }
        $checked = @{}
        foreach ($f in $filters) {
            $exe = [Environment]::ExpandEnvironmentVariables($f.Program)
            if ($exe -notmatch '^[A-Za-z]:\\') { continue }
            $exeKey = $exe.ToLowerInvariant()
            if ($checked.ContainsKey($exeKey)) {
                if (-not $checked[$exeKey]) { continue }
            } else {
                $checked[$exeKey] = Test-ExeMissing -ExePath $exe
                if (-not $checked[$exeKey]) { continue }
            }
            $rule = $f | Get-NetFirewallRule -ErrorAction SilentlyContinue
            $ruleName = if ($rule) { $rule.DisplayName } else { $f.InstanceID }
            $ruleId = if ($rule) { $rule.Name } else { $f.InstanceID }
            Add-Finding -Category 'Firewall' -Name $ruleName -Target $exe -Detail 'Rule cho chương trình đã mất' -Severity 'Info' `
                -RemoveKind 'Firewall' -RemoveData @{ RuleName = $ruleId }
        }
    } catch {
        Write-Warning "Không quét được firewall: $($_.Exception.Message)"
    }
}

