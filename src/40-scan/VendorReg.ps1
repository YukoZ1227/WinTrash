function Invoke-ScanVendorReg {
    $skipKeys = @(
        'Microsoft', 'Classes', 'Policies', 'WOW6432Node', 'Clients', 'RegisteredApplications',
        'ODBC', 'OpenSSH', 'Intel', 'AMD', 'NVIDIA Corporation', 'Wow6432Node', 'GNU',
        'Windows', 'WindowsNT', 'Netscape', 'Mozilla', 'MozillaPlugins', 'mozilla.org',
        'Google', 'Chromium', 'Python', 'JavaSoft', 'Khronos', 'OEM', 'Partner', 'Realtek',
        'Synaptics', 'Waves Audio', 'DTS', 'Dolby', 'ASUS', 'Dell', 'HP', 'Lenovo', 'MSI'
    )
    foreach ($rootInfo in @(
        @{ Label = 'HKCU'; Key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('SOFTWARE') },
        @{ Label = 'HKLM'; Key = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey('SOFTWARE') })) {
        $root = $rootInfo.Key
        if ($null -eq $root) { continue }
        try {
            foreach ($name in $root.GetSubKeyNames()) {
                if ($skipKeys -contains $name) { continue }
                if (Test-NameMatchesInstalledApp -Name $name) { continue }
                $sub = $root.OpenSubKey($name)
                if ($null -eq $sub) { continue }
                try { $subCount = $sub.SubKeyCount; $valCount = $sub.ValueCount } finally { $sub.Close() }
                $sev = if ($subCount -eq 0 -and $valCount -eq 0) { 'Info' } else { 'Medium' }
                Add-Finding -Category 'VendorReg' -Name $name -Target ("{0}\Software\{1}" -f $rootInfo.Label, $name) `
                    -Detail ("Không khớp app nào đang cài ({0} subkey, {1} value)" -f $subCount, $valCount) -Severity $sev `
                    -RemoveKind 'RegKey' -RemoveData @{ PSPath = ("{0}:\SOFTWARE\{1}" -f $rootInfo.Label, $name) }
            }
        } finally { $root.Close() }
    }
}

