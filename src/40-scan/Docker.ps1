function Invoke-ScanDocker {
    # Tàn dư Docker Desktop/CLI. Còn cài -> chỉ báo kho dữ liệu lớn + lệnh dọn chính chủ
    # (Info, không cho xóa - giống DevTrash); đã gỡ -> thư mục dữ liệu và đăng ký WSL
    # distro docker-desktop* là tàn dư. Service com.docker.service mất binary đã có
    # module Services bắt, không lặp lại ở đây.
    # Hai tầng phát hiện: Desktop (exe/uninstall key) riêng, engine/CLI riêng.
    # Service docker/com.docker.service với binary CÒN SỐNG = Docker Engine đang chạy
    # (kể cả không có Desktop lẫn CLI trên PATH - ProgramData\Docker khi đó chứa image
    # đang dùng, tuyệt đối không được coi là tàn dư); binary mất thì module Services
    # đã bắt service, ở đây vẫn tính là "đã gỡ" để báo thư mục sót.
    $desktopInstalled = (Test-Path -LiteralPath (Join-Path $env:ProgramFiles 'Docker\Docker\Docker Desktop.exe')) -or
                        (Test-Path -LiteralPath (Join-Path $env:LOCALAPPDATA 'Programs\Docker\Docker\Docker Desktop.exe')) -or
                        (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\Docker Desktop') -or
                        (Test-Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\Docker Desktop')
    $svcAlive = $false
    foreach ($s in @(Get-CimInstance Win32_Service -Filter "Name='docker' OR Name='com.docker.service'" -ErrorAction SilentlyContinue)) {
        $exe = Resolve-CommandPath -CommandLine $s.PathName
        if ($exe -and -not (Test-ExeMissing -ExePath $exe)) { $svcAlive = $true }
    }
    $dockerInstalled = $desktopInstalled -or $svcAlive -or ($null -ne (Get-Command docker -ErrorAction SilentlyContinue))
    # Key Lxss docker-desktop* CHỈ do Docker Desktop tạo - Desktop đã gỡ thì chắc chắn
    # là tàn dư, kể cả khi máy còn docker CLI standalone / Docker Engine khác
    if (-not $desktopInstalled) {
        $lxss = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Lxss'
        if (Test-Path $lxss) {
            foreach ($key in (Get-ChildItem -Path $lxss -ErrorAction SilentlyContinue)) {
                $name = [string](Get-ItemProperty -Path $key.PSPath -ErrorAction SilentlyContinue).DistributionName
                if ($name -notmatch '^docker-desktop') { continue }
                Add-Finding -Category 'Docker' -Name ("WSL distro: {0}" -f $name) -Target ($lxss + '\' + $key.PSChildName) `
                    -Detail ("Đăng ký WSL distro của Docker Desktop đã gỡ - xóa key gỡ đăng ký khỏi wsl (backup .reg); nếu đang là distro mặc định, đặt lại bằng: wsl --set-default <tên>") `
                    -Severity 'High' -RemoveKind 'RegKey' -RemoveData @{ PSPath = ($lxss + '\' + $key.PSChildName) }
            }
        }
    }
    $dataDirs = @(
        (Join-Path $env:APPDATA 'Docker'),
        (Join-Path $env:APPDATA 'Docker Desktop'),
        (Join-Path $env:LOCALAPPDATA 'Docker'),
        (Join-Path $env:LOCALAPPDATA 'DockerDesktop'),
        (Join-Path $env:ProgramData 'Docker'),
        (Join-Path $env:ProgramData 'DockerDesktop'),
        (Join-Path $env:USERPROFILE '.docker')
    )
    if ($dockerInstalled) {
        # Một dạng Docker vẫn hiện diện: chỉ nhắc kho >= 1 GB để dọn bằng lệnh chính chủ
        foreach ($dir in $dataDirs) {
            $size = Get-DirSizeMB -Path $dir
            if ($size -lt 1024) { continue }
            Add-Finding -Category 'Docker' -Name 'Kho dữ liệu Docker (đang cài)' -Target $dir -SizeMB $size `
                -Detail 'Docker còn cài - KHÔNG xóa tay; dọn image/cache bằng: docker system prune (thêm -a nếu muốn xóa cả image chưa dùng)' `
                -Severity 'Info'
        }
        return
    }
    foreach ($dir in $dataDirs) {
        $size = Get-DirSizeMB -Path $dir
        if ($size -lt 0) { continue }
        if ((Split-Path $dir -Leaf) -eq '.docker') {
            # Cấu hình + credential: đăng nhập registry (auths), cert/key TLS, context tới
            # engine từ xa - CLI chạy trong WSL/máy khác vẫn dùng được, không dám gọi "an toàn"
            Add-Finding -Category 'Docker' -Name '.docker (cấu hình/credential)' -Target $dir -SizeMB $size `
                -Detail 'Chứa đăng nhập registry, cert TLS, context engine từ xa - chỉ xóa nếu chắc chắn không còn dùng Docker ở bất kỳ dạng nào' `
                -Severity 'Medium' -RemoveKind 'RecycleDir' -RemoveData @{ Path = $dir }
            continue
        }
        Add-Finding -Category 'Docker' -Name (Split-Path $dir -Leaf) -Target $dir -SizeMB $size `
            -Detail 'Docker đã gỡ nhưng thư mục dữ liệu còn lại - tàn dư, xóa an toàn' -Severity 'High' `
            -RemoveKind 'RecycleDir' -RemoveData @{ Path = $dir }
    }
    # Thư mục cài đặt sót trong Program Files (exe chính đã mất nhưng folder còn)
    $installDir = Join-Path $env:ProgramFiles 'Docker'
    if (Test-Path -LiteralPath $installDir) {
        Add-Finding -Category 'Docker' -Name 'Docker (Program Files)' -Target $installDir `
            -SizeMB (Get-DirSizeMB -Path $installDir) `
            -Detail 'Thư mục cài đặt còn sót sau khi gỡ Docker Desktop' -Severity 'High' `
            -RemoveKind 'RecycleDir' -RemoveData @{ Path = $installDir }
    }
}

