function Invoke-ScanProtocols {
    $classesRoot = [Microsoft.Win32.Registry]::ClassesRoot
    foreach ($name in $classesRoot.GetSubKeyNames()) {
        if ($name.StartsWith('.')) { continue }
        $key = $classesRoot.OpenSubKey($name)
        if ($null -eq $key) { continue }
        try {
            if ($null -eq $key.GetValue('URL Protocol', $null)) { continue }
            $cmdKey = $key.OpenSubKey('shell\open\command')
            if ($null -eq $cmdKey) { continue }
            try {
                $command = [string]$cmdKey.GetValue('')
                if ([string]::IsNullOrWhiteSpace($command)) { continue }
                $exe = Resolve-CommandPath -CommandLine $command
                if ($exe -and $exe -match '^[A-Za-z]:\\' -and (Test-ExeMissing -ExePath $exe)) {
                    # HKCR là VIEW GỘP của HKCU+HKLM Classes - phải xóa ở hive thật,
                    # xóa qua HKCR sẽ vỡ giữa chừng ("subkey does not exist")
                    Add-Finding -Category 'Protocols' -Name "$name`://" -Target $exe `
                        -Detail 'Protocol handler trỏ exe đã mất' `
                        -RemoveKind 'ProtocolKey' -RemoveData @{ Name = $name }
                }
            } finally { $cmdKey.Close() }
        } finally { $key.Close() }
    }
}

