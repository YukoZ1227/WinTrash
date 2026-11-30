function Invoke-ScanProtocols {
    $classesRoot = [Microsoft.Win32.Registry]::ClassesRoot
    foreach ($name in $classesRoot.GetSubKeyNames()) {
        if ($name.StartsWith('.')) { continue }
        # [WinTrash-CN] 无权限的协议注册项（安全软件/系统自保护）会让 OpenSubKey 抛异常 -> 跳过
        $key = $null
        try { $key = $classesRoot.OpenSubKey($name) } catch { continue }
        if ($null -eq $key) { continue }
        try {
            if ($null -eq $key.GetValue('URL Protocol', $null)) { continue }
            $cmdKey = $null
            try { $cmdKey = $key.OpenSubKey('shell\open\command') } catch { $cmdKey = $null }
            if ($null -eq $cmdKey) { continue }
            try {
                $command = [string]$cmdKey.GetValue('')
                if ([string]::IsNullOrWhiteSpace($command)) { continue }
                $exe = Resolve-CommandPath -CommandLine $command
                if ($exe -and $exe -match '^[A-Za-z]:\\' -and (Test-ExeMissing -ExePath $exe)) {
                    # HKCR là VIEW GỘP của HKCU+HKLM Classes - phải xóa ở hive thật,
                    # xóa qua HKCR sẽ vỡ giữa chừng ("subkey does not exist")
                    Add-Finding -Category 'Protocols' -Name "$name`://" -Target $exe `
                        -Detail '协议 handler 指向已丢失的 exe' `
                        -RemoveKind 'ProtocolKey' -RemoveData @{ Name = $name }
                }
            } finally { $cmdKey.Close() }
        } finally { $key.Close() }
    }
}

