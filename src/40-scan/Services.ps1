function Invoke-ScanServices {
    foreach ($svc in (Get-CimInstance Win32_Service -ErrorAction SilentlyContinue)) {
        if ([string]::IsNullOrWhiteSpace($svc.PathName)) { continue }
        $exe = Resolve-CommandPath -CommandLine $svc.PathName
        if ($exe -and (Test-ExeMissing -ExePath $exe)) {
            Add-Finding -Category 'Services' -Name $svc.Name -Target $exe `
                -Detail ("File service đã mất ({0} / {1})" -f $svc.StartMode, $svc.State) `
                -RemoveKind 'Service' -RemoveData @{ Name = $svc.Name }
        }
    }
}

