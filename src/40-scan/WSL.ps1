function Invoke-ScanWSL {
    # Tàn dư WSL: đăng ký distro trỏ thư mục đã mất, dữ liệu distro (ext4.vhdx - có thể
    # nhiều GB) không còn đăng ký, thư mục lxss legacy (WSL1 trước 1709). Distro đăng ký
    # hợp lệ KHÔNG bị đụng tới. Distro docker-desktop* nhường module Docker xử lý.
    $lxss = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Lxss'
    $registered = [System.Collections.Generic.List[string]]::new()
    if (Test-Path $lxss) {
        foreach ($key in (Get-ChildItem -Path $lxss -ErrorAction SilentlyContinue)) {
            if ($key.PSChildName -notmatch '^\{[0-9A-Fa-f-]+\}$') { continue }   # distro luôn là subkey GUID
            $props = Get-ItemProperty -Path $key.PSPath -ErrorAction SilentlyContinue
            $name = [string]$props.DistributionName
            if ($name -match '^docker-desktop') { continue }
            $base = [string]$props.BasePath
            # Chuẩn hóa prefix đường dẫn dài: \\?\C:\... -> C:\..., \\?\UNC\srv\share -> \\srv\share
            if ($base -match '^\\\\\?\\UNC\\') { $base = '\\' + $base.Substring(8) }
            elseif ($base -match '^\\\\\?\\') { $base = $base.Substring(4) }
            if ([string]::IsNullOrWhiteSpace($base)) { continue }
            if (Test-Path -LiteralPath $base) {
                $registered.Add($base.TrimEnd('\').ToLowerInvariant())
            } else {
                # Cả Ổ ĐĨA không thấy (USB/ổ ngoài chưa cắm, BitLocker chưa mở khóa, share
                # mất mạng - hay gặp với distro wsl --import chuyển khỏi ổ C) thì distro có
                # thể vẫn sống -> KHÔNG kết luận mồ côi, chỉ báo Info không cho xóa
                $driveRoot = $null
                try { $driveRoot = [System.IO.Path]::GetPathRoot($base) } catch {}
                if ($driveRoot -and -not (Test-Path -LiteralPath $driveRoot)) {
                    Add-Finding -Category 'WSL' -Name ("Distro trên ổ không truy cập được: {0}" -f $name) -Target $base `
                        -Detail 'Ổ đĩa chứa distro hiện không thấy (chưa cắm? BitLocker khóa?) - không kết luận gì, không xóa' `
                        -Severity 'Info'
                } else {
                    Add-Finding -Category 'WSL' -Name ("Distro mồ côi: {0}" -f $name) -Target $base `
                        -Detail 'Đăng ký trong Lxss nhưng thư mục dữ liệu đã mất (ổ đĩa vẫn truy cập được) - distro hỏng, wsl không khởi động được nó nữa' `
                        -RemoveKind 'RegKey' -RemoveData @{ PSPath = ($lxss + '\' + $key.PSChildName) }
                }
            }
        }
        # Con trỏ distro mặc định trỏ GUID không còn đăng ký -> lệnh `wsl` trần sẽ lỗi
        # cho tới khi người dùng tự đặt lại (chỉ báo, không tự sửa)
        $defaultGuid = [string](Get-ItemProperty -Path $lxss -ErrorAction SilentlyContinue).DefaultDistribution
        if ($defaultGuid -and -not (Test-Path ($lxss + '\' + $defaultGuid))) {
            Add-Finding -Category 'WSL' -Name 'DefaultDistribution trỏ distro không tồn tại' -Target ($lxss + '\DefaultDistribution') `
                -Detail ("Con trỏ default = {0} nhưng không còn đăng ký nào như vậy - đặt lại bằng: wsl --set-default <tên distro>" -f $defaultGuid) `
                -Severity 'Info'
        }
    }
    # Dữ liệu distro trên đĩa mà WSL không còn đăng ký (unregister/gỡ sót lại vhdx)
    $candidates = [System.Collections.Generic.List[object]]::new()
    $wslRoot = Join-Path $env:LOCALAPPDATA 'wsl'
    if (Test-Path -LiteralPath $wslRoot) {
        foreach ($dir in (Get-ChildItem -LiteralPath $wslRoot -Directory -ErrorAction SilentlyContinue)) {
            if (-not (Test-Path -LiteralPath (Join-Path $dir.FullName 'ext4.vhdx'))) { continue }
            if ($registered -contains $dir.FullName.TrimEnd('\').ToLowerInvariant()) { continue }
            $candidates.Add(@{ Remove = $dir.FullName; Pkg = $null })
        }
    }
    $pkgRoot = Join-Path $env:LOCALAPPDATA 'Packages'
    if (Test-Path -LiteralPath $pkgRoot) {
        foreach ($pkg in (Get-ChildItem -LiteralPath $pkgRoot -Directory -ErrorAction SilentlyContinue)) {
            $state = Join-Path $pkg.FullName 'LocalState'
            if (-not (Test-Path -LiteralPath (Join-Path $state 'ext4.vhdx'))) { continue }
            if ($registered -contains $state.TrimEnd('\').ToLowerInvariant()) { continue }
            # Gói Store đã gỡ mà còn dữ liệu -> cả thư mục gói là tàn dư
            $candidates.Add(@{ Remove = $pkg.FullName; Pkg = $pkg.Name })
        }
    }
    if ($candidates.Count -gt 0) {
        # Gói Store còn cài thì KHÔNG coi là tàn dư (app còn đó, chạy lại sẽ dùng tiếp);
        # Get-AppxPackage lỗi (thiếu module Appx trên pwsh, chính sách chặn WinPSCompat...)
        # -> không xác định được -> bỏ qua nhóm gói cho an toàn NHƯNG báo Info để kết quả
        # quét giữa 2 engine không lệch nhau âm thầm
        $families = $null
        $pkgCandidates = @($candidates | Where-Object { $_.Pkg })
        if ($pkgCandidates.Count -gt 0) {
            try { $families = @((Get-AppxPackage -ErrorAction Stop).PackageFamilyName) } catch { $families = $null }
            if ($null -eq $families) {
                Add-Finding -Category 'WSL' -Name 'Không xác định được trạng thái gói Store' `
                    -Target ("{0} thư mục có ext4.vhdx trong Packages" -f $pkgCandidates.Count) `
                    -Detail 'Get-AppxPackage lỗi - bỏ qua nhóm này cho an toàn; quét lại bằng Windows PowerShell 5.1 để kiểm tra đầy đủ' `
                    -Severity 'Info'
            }
        }
        foreach ($c in $candidates) {
            if ($c.Pkg) {
                if ($null -eq $families) { continue }
                if ($families -contains $c.Pkg) { continue }
            }
            Add-Finding -Category 'WSL' -Name 'Dữ liệu distro không còn đăng ký' -Target $c.Remove `
                -SizeMB (Get-DirSizeMB -Path $c.Remove) `
                -Detail 'Có ext4.vhdx nhưng WSL không đăng ký distro nào ở đây (unregister/gỡ sót) - xem kỹ trước khi xóa' `
                -Severity 'Medium' -RemoveKind 'RecycleDir' -RemoveData @{ Path = $c.Remove }
        }
    }
    # Thư mục WSL1 legacy (%LOCALAPPDATA%\lxss - kiến trúc cũ trước Windows 1709)
    $legacy = Join-Path $env:LOCALAPPDATA 'lxss'
    if ((Test-Path -LiteralPath $legacy) -and ($registered -notcontains $legacy.TrimEnd('\').ToLowerInvariant())) {
        Add-Finding -Category 'WSL' -Name 'Thư mục WSL1 legacy (lxss)' -Target $legacy -SizeMB (Get-DirSizeMB -Path $legacy) `
            -Detail 'Kiến trúc WSL1 cũ (trước Windows 1709) - WSL hiện tại không dùng; xem kỹ trước khi xóa' `
            -Severity 'Medium' -RemoveKind 'RecycleDir' -RemoveData @{ Path = $legacy }
    }
}

