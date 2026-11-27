function Invoke-ScanIFEO {
    $base = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey('SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options')
    if ($null -eq $base) { return }
    try {
        foreach ($subName in $base.GetSubKeyNames()) {
            $sub = $base.OpenSubKey($subName)
            if ($null -eq $sub) { continue }
            try {
                $debugger = [string]$sub.GetValue('Debugger')
                if ([string]::IsNullOrWhiteSpace($debugger)) { continue }
                $exe = Resolve-CommandPath -CommandLine $debugger
                $psPath = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\$subName"
                if ($exe -and (Test-ExeMissing -ExePath $exe)) {
                    Add-Finding -Category 'IFEO' -Name $subName -Target $debugger `
                        -Detail 'Debugger hijack trỏ exe đã mất - tàn dư hoặc dấu vết malware cũ' `
                        -RemoveKind 'RegValue' -RemoveData @{ PSPath = $psPath; Value = 'Debugger' }
                } else {
                    Add-Finding -Category 'IFEO' -Name $subName -Target $debugger `
                        -Detail 'Debugger đang gắn - xác minh là chủ đích (vd: vsjitdebugger)' -Severity 'Info'
                }
            } finally { $sub.Close() }
        }
    } finally { $base.Close() }
}

