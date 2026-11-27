# ════════════════════════ RAM CLEANER ════════════════════════

function Initialize-RamNative {
    # Nạp P/Invoke một lần cho phiên. C# viết theo chuẩn C# 5 (compiler của PS 5.1
    # không hiểu out-var / string interpolation). TOKEN_PRIVILEGES phải Pack=4 -
    # long Luid mặc định align 8 sẽ lệch layout native (PrivilegeCount 4 byte + LUID).
    if ('WinTrash.RamNative' -as [type]) { return $true }
    $src = @'
using System;
using System.Runtime.InteropServices;

namespace WinTrash {
    public static class RamNative {
        [StructLayout(LayoutKind.Sequential, Pack = 4)]
        public struct TOKEN_PRIVILEGES {
            public uint PrivilegeCount;
            public long Luid;
            public uint Attributes;
        }

        [DllImport("psapi.dll", SetLastError = true)]
        public static extern bool EmptyWorkingSet(IntPtr hProcess);

        [DllImport("kernel32.dll", SetLastError = true)]
        public static extern IntPtr OpenProcess(uint dwDesiredAccess, bool bInheritHandle, int dwProcessId);

        [DllImport("kernel32.dll")]
        public static extern bool CloseHandle(IntPtr hObject);

        [DllImport("kernel32.dll")]
        public static extern IntPtr GetCurrentProcess();

        [DllImport("advapi32.dll", SetLastError = true)]
        public static extern bool OpenProcessToken(IntPtr ProcessHandle, uint DesiredAccess, out IntPtr TokenHandle);

        [DllImport("advapi32.dll", SetLastError = true)]
        public static extern bool LookupPrivilegeValue(string lpSystemName, string lpName, out long lpLuid);

        [DllImport("advapi32.dll", SetLastError = true)]
        public static extern bool AdjustTokenPrivileges(IntPtr TokenHandle, bool DisableAllPrivileges,
            ref TOKEN_PRIVILEGES NewState, int BufferLength, IntPtr PreviousState, IntPtr ReturnLength);

        [DllImport("ntdll.dll")]
        public static extern uint NtSetSystemInformation(int SystemInformationClass, ref int SystemInformation, int SystemInformationLength);

        // Nén working set MỘT tiến trình với quyền tối thiểu (SET_QUOTA | QUERY_INFORMATION)
        // - Process.Handle của .NET xin full access nên fail nhiều tiến trình hơn cần thiết
        public static bool TrimProcess(int pid) {
            IntPtr h = OpenProcess(0x0100u | 0x0400u, false, pid);
            if (h == IntPtr.Zero) { return false; }
            bool ok = EmptyWorkingSet(h);
            CloseHandle(h);
            return ok;
        }

        // Bật privilege trên token của chính mình (SeProfileSingleProcessPrivilege...).
        // AdjustTokenPrivileges trả true cả khi KHÔNG gán được -> phải soi GetLastWin32Error.
        public static bool EnablePrivilege(string name) {
            IntPtr tok;
            if (!OpenProcessToken(GetCurrentProcess(), 0x20u | 0x8u, out tok)) { return false; }
            long luid;
            if (!LookupPrivilegeValue(null, name, out luid)) { CloseHandle(tok); return false; }
            TOKEN_PRIVILEGES tp;
            tp.PrivilegeCount = 1;
            tp.Luid = luid;
            tp.Attributes = 2u;   // SE_PRIVILEGE_ENABLED
            bool ok = AdjustTokenPrivileges(tok, false, ref tp, 0, IntPtr.Zero, IntPtr.Zero);
            int err = Marshal.GetLastWin32Error();
            CloseHandle(tok);
            return ok && err == 0;
        }

        // SystemMemoryListInformation = 80; command: 2 = empty working sets toàn hệ thống,
        // 3 = flush modified list, 4 = purge standby, 5 = purge standby ưu tiên thấp.
        // Trả NTSTATUS (0 = thành công).
        public static uint PurgeMemoryList(int command) {
            int cmd = command;
            return NtSetSystemInformation(80, ref cmd, 4);
        }
    }
}
'@
    try { Add-Type -TypeDefinition $src -ErrorAction Stop; return $true } catch { return $false }
}

function Get-RamStatus {
    # MB trống / tổng - lấy từ CIM (không phụ thuộc tên counter bị bản địa hóa)
    $os = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
    if (-not $os) { return @{ FreeMB = 0; TotalMB = 0 } }
    return @{
        FreeMB  = [math]::Round($os.FreePhysicalMemory / 1KB, 0)
        TotalMB = [math]::Round($os.TotalVisibleMemorySize / 1KB, 0)
    }
}

function Select-RamAppCandidates {
    # Lọc ứng dụng CÓ CỬA SỔ được phép đề nghị đóng ở chế độ bất chấp. Thuần túy để test.
    # Loại: chính mình, shell/hạ tầng Windows, host console (đóng nó là chết luôn script).
    param([object[]]$Processes, [int]$SelfId = $PID)
    $excluded = @(
        'explorer', 'dwm', 'csrss', 'winlogon', 'services', 'lsass', 'smss', 'svchost',
        'ShellExperienceHost', 'StartMenuExperienceHost', 'SearchHost', 'SearchApp',
        'TextInputHost', 'ApplicationFrameHost', 'SystemSettings', 'RuntimeBroker',
        'sihost', 'taskhostw', 'ctfmon', 'conhost', 'OpenConsole', 'WindowsTerminal',
        'cmd', 'wt', 'powershell', 'powershell_ise', 'pwsh', 'LogonUI', 'fontdrvhost', 'audiodg',
        'SecurityHealthSystray', 'MemCompression', 'Registry', 'Idle', 'System'
    )
    return @($Processes | Where-Object {
        $_.Id -ne $SelfId -and
        $_.MainWindowHandle -ne [IntPtr]::Zero -and
        $excluded -notcontains $_.ProcessName
    })
}

function Invoke-FlowRamClean {
    param([hashtable]$L, [string]$Mode = '')
    $before = Get-RamStatus
    Write-Host ''
    Write-Host $L.RamTitle -ForegroundColor Cyan
    Write-C ($L.RamStatus -f $before.FreeMB, $before.TotalMB) -Color Gray
    Write-Host ''
    if (-not $Mode) {
        if (-not (Test-Interactive)) { $Mode = 'soft' }   # non-interactive: chỉ chế độ an toàn
        else {
            Write-Host ("  1. {0}" -f $L.RamModeDeep) -ForegroundColor Yellow
            Write-Host ("  2. {0}" -f $L.RamModeSoft)
            Write-Host ("  0. {0}" -f $L.Back) -ForegroundColor DarkGray
            $choice = Read-Host '>'
            if ($choice -eq '0') { return }
            $Mode = switch ($choice) { '1' { 'deep' } '2' { 'soft' } default { '' } }
            if (-not $Mode) { Write-Host $L.Invalid -ForegroundColor Red; return }
        }
    }

    # ---- Chế độ bất chấp: chọn app để đóng (checkbox + y/N, đóng lịch sự trước) ----
    if ($Mode -eq 'deep') {
        Write-Host ''
        Write-Host $L.RamKillWarn -ForegroundColor Red
        Write-Host ''
        $apps = Select-RamAppCandidates -Processes (Get-Process -ErrorAction SilentlyContinue)
        if ($apps.Count -eq 0) {
            Write-Host $L.RamNoApps -ForegroundColor Yellow
        } else {
            $apps = @($apps | Sort-Object WorkingSet64 -Descending)
            $labels = foreach ($p in $apps) {
                $title = [string]$p.MainWindowTitle
                if ($title.Length -gt 45) { $title = $title.Substring(0, 44) + '…' }
                "{0,-22} {1,8:N0} MB  {2}" -f $p.ProcessName, ($p.WorkingSet64 / 1MB), $title
            }
            $selectedIdx = Show-CheckboxMenu -Labels @($labels) -Title $L.RamPickTitle -Help $L.PickerHelp
            if ($null -eq $selectedIdx) { Write-Host $L.NoInteract -ForegroundColor Yellow }
            elseif ($selectedIdx.Count -gt 0) {
                $chosen = @($selectedIdx | ForEach-Object { $apps[$_] })
                $answer = Read-Host ($L.RamKillConfirm -f $chosen.Count)
                if ($answer -match '^[yY]') {
                    # Vòng 1: đóng lịch sự (app kịp bật hộp thoại lưu), chờ tối đa 5 giây
                    foreach ($p in $chosen) { try { [void]$p.CloseMainWindow() } catch {} }
                    $deadline = (Get-Date).AddSeconds(5)
                    do { Start-Sleep -Milliseconds 300 } while ((Get-Date) -lt $deadline -and
                        @($chosen | Where-Object { try { -not $_.HasExited } catch { $false } }).Count -gt 0)
                    $survivors = @($chosen | Where-Object { try { -not $_.HasExited } catch { $false } })
                    Write-Host ($L.RamClosed -f ($chosen.Count - $survivors.Count)) -ForegroundColor Green
                    # Vòng 2: còn sống -> hỏi RIÊNG lần nữa mới buộc dừng
                    if ($survivors.Count -gt 0) {
                        $names = ($survivors | Select-Object -First 5 | ForEach-Object { $_.ProcessName }) -join ', '
                        $force = Read-Host ($L.RamForceAsk -f $survivors.Count, $names)
                        if ($force -match '^[yY]') {
                            $killed = 0
                            foreach ($p in $survivors) { try { $p.Kill(); $killed++ } catch {} }
                            Write-Host ($L.RamForceDone -f $killed) -ForegroundColor Yellow
                        }
                    }
                }
            } else { Write-Host $L.NothingSel -ForegroundColor Yellow }
        }
    }

    # ---- Cả hai chế độ: dọn rác RAM (không đóng gì) ----
    Write-Host ''
    if (-not (Initialize-RamNative)) { Write-Host ($L.UpdateFail -f 'P/Invoke') -ForegroundColor Yellow; return }
    $spinnerHandle = Start-ScanSpinner -Text $L.RamCleaning
    $sweptOk = 0; $sweptFail = 0; $purged = $false
    try {
        $isAdmin = Test-IsAdmin
        if ($isAdmin) {
            # Đường kernel (như RAMMap/EmptyStandbyList): cần SeProfileSingleProcessPrivilege
            [void][WinTrash.RamNative]::EnablePrivilege('SeProfileSingleProcessPrivilege')
            [void][WinTrash.RamNative]::EnablePrivilege('SeIncreaseQuotaPrivilege')
            [void][WinTrash.RamNative]::EnablePrivilege('SeDebugPrivilege')
            $stEmpty   = [WinTrash.RamNative]::PurgeMemoryList(2)   # empty working sets toàn hệ thống
            $stFlush   = [WinTrash.RamNative]::PurgeMemoryList(3)   # flush modified pages
            $stStandby = [WinTrash.RamNative]::PurgeMemoryList(4)   # purge standby cache
            [void][WinTrash.RamNative]::PurgeMemoryList(5)          # standby ưu tiên thấp
            $purged = ($stFlush -eq 0 -and $stStandby -eq 0)
            if ($stEmpty -ne 0) { $isAdmin = $false }   # lệnh kernel fail -> rơi về quét từng tiến trình
        }
        if (-not $isAdmin) {
            foreach ($p in (Get-Process -ErrorAction SilentlyContinue)) {
                if ([WinTrash.RamNative]::TrimProcess($p.Id)) { $sweptOk++ } else { $sweptFail++ }
            }
        }
    } finally { Stop-ScanSpinner -Handle $spinnerHandle }
    Start-Sleep -Milliseconds 800   # cho hệ thống kịp cập nhật số liệu

    if ($purged) { Write-Host $L.RamPurged -ForegroundColor Green }
    elseif ($sweptOk -gt 0) {
        Write-Host ($L.RamSwept -f $sweptOk, $sweptFail) -ForegroundColor Green
        if (-not (Test-IsAdmin)) { Write-Host $L.RamNeedAdmin -ForegroundColor DarkGray }
    }
    $after = Get-RamStatus
    Write-Host ''
    Write-C ($L.RamDone -f $before.FreeMB, $after.FreeMB, ($after.FreeMB - $before.FreeMB)) -Color Cyan
    Write-Host ''
}

