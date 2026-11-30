function Invoke-ScanIFEO {
    $base = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey('SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options')
    if ($null -eq $base) { return }
    try {
        foreach ($subName in $base.GetSubKeyNames()) {
            # [WinTrash-CN] 无权限子键（系统/安全软件的自保护项）会让 OpenSubKey 抛
            # "Requested registry access is not allowed"，非管理员全盘扫描时刷红色报错 -> 跳过
            $sub = $null
            try { $sub = $base.OpenSubKey($subName) } catch { continue }
            if ($null -eq $sub) { continue }
            try {
                $debugger = [string]$sub.GetValue('Debugger')
                if ([string]::IsNullOrWhiteSpace($debugger)) { continue }
                $exe = Resolve-CommandPath -CommandLine $debugger
                $psPath = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\$subName"
                if ($exe -and (Test-ExeMissing -ExePath $exe)) {
                    Add-Finding -Category 'IFEO' -Name $subName -Target $debugger `
                        -Detail 'Debugger 劫持指向已丢失的 exe——残留文件或旧恶意软件痕迹' `
                        -RemoveKind 'RegValue' -RemoveData @{ PSPath = $psPath; Value = 'Debugger' }
                } else {
                    Add-Finding -Category 'IFEO' -Name $subName -Target $debugger `
                        -Detail 'Debugger 仍在挂接——请确认是有意设置（如 vsjitdebugger）' -Severity 'Info'
                }
            } finally { $sub.Close() }
        }
    } finally { $base.Close() }
}

