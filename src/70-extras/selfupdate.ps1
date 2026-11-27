# ════════════════════════ SELF-UPDATE ════════════════════════

function Get-RemoteVersion {
    # Đọc file VERSION trên GitHub - lỗi mạng thì trả null (bỏ qua êm)
    try {
        $resp = Invoke-WebRequest -Uri ($script:UpdateRawBase + '/VERSION') -UseBasicParsing -TimeoutSec 5 -ErrorAction Stop
        return [version](([string]$resp.Content).Trim())
    } catch { return $null }
}

function Get-RemoteChangelog {
    # Đọc CHANGELOG.md trên GitHub - lỗi mạng thì trả null (bỏ qua êm, vẫn hỏi update)
    try {
        $resp = Invoke-WebRequest -Uri ($script:UpdateRawBase + '/CHANGELOG.md') -UseBasicParsing -TimeoutSec 5 -ErrorAction Stop
        return [string]$resp.Content
    } catch { return $null }
}

function ConvertTo-PaddedVersion {
    # Chuẩn hóa [version] đủ 4 thành phần (1.4 == 1.4.0 == 1.4.0.0) - so sánh System.Version
    # thô coi 1.4.0 > 1.4 (build 0 > build -1), làm rơi entry changelog khi VERSION và
    # header lệch số thành phần
    param([version]$V)
    return [version]::new($V.Major, [Math]::Max(0, $V.Minor), [Math]::Max(0, $V.Build), [Math]::Max(0, $V.Revision))
}

function Get-ChangelogForUpdate {
    # Trích từ CHANGELOG.md các mục có phiên bản NẰM TRONG (Current, Remote] - người dùng
    # thấy đúng những gì mình sắp nhận, kể cả khi nhảy cóc nhiều bản. Hàm thuần túy để
    # test không cần mạng; markdown rỗng/hỏng -> danh sách rỗng.
    param([string]$Markdown, [version]$Current, [version]$Remote)
    $out = [System.Collections.Generic.List[string]]::new()
    if ([string]::IsNullOrWhiteSpace($Markdown)) { return $out }
    $curN = ConvertTo-PaddedVersion $Current
    $remN = ConvertTo-PaddedVersion $Remote
    $include = $false
    foreach ($line in ($Markdown -split "`r?`n")) {
        $m = [regex]::Match($line, '^##\s*\[(\d+(?:\.\d+){1,3})\]\s*(.*)$')
        if ($m.Success) {
            $v = $null
            $include = [version]::TryParse($m.Groups[1].Value, [ref]$v)
            if ($include) {
                $vN = ConvertTo-PaddedVersion $v
                $include = ($vN -gt $curN) -and ($vN -le $remN)
            }
            if ($include) { $out.Add(('[{0}] {1}' -f $m.Groups[1].Value, $m.Groups[2].Value).TrimEnd()) }
            continue
        }
        # Header h2 KHÁC ([Unreleased], ghi chú tự do...) là ranh giới section mới ->
        # ngắt gom, nếu không nội dung của nó lọt nhầm vào bản phía trên
        if ($line -match '^##($|[^#])') { $include = $false; continue }
        if (-not $include) { continue }
        $clean = ($line -replace '\*\*', '').TrimEnd()
        if ($clean -match '^#{3,}\s*(.*)$') { if ($Matches[1]) { $out.Add($Matches[1].Trim() + ':') }; continue }
        if ($clean -match '^\[[^\]]+\]:') { continue }   # dòng link-reference kiểu keep-a-changelog
        if ($clean.Trim()) { $out.Add($clean) }
    }
    return $out
}

function Invoke-SelfUpdate {
    param([hashtable]$L)
    try {
        $tmp = Join-Path $env:TEMP 'WinTrash.new.ps1'
        Invoke-WebRequest -Uri ($script:UpdateRawBase + '/WinTrash.ps1') -OutFile $tmp -UseBasicParsing -TimeoutSec 60 -ErrorAction Stop
        # Kiểm tra file tải về: phải parse được và đúng là WinTrash
        $errs = $null
        [void][System.Management.Automation.Language.Parser]::ParseFile($tmp, [ref]$null, [ref]$errs)
        if ($errs.Count -gt 0) { throw 'file tải về bị lỗi cú pháp' }
        if ((Get-Content -LiteralPath $tmp -Raw) -notmatch 'WinTrashVersion') { throw 'file tải về không hợp lệ' }
        # Backup bản hiện tại rồi thay thế
        Copy-Item -LiteralPath $PSCommandPath -Destination ($PSCommandPath + '.bak') -Force
        Copy-Item -LiteralPath $tmp -Destination $PSCommandPath -Force
        return $true
    } catch {
        Write-Host ($L.UpdateFail -f $_.Exception.Message) -ForegroundColor Yellow
        return $false
    }
}

function Test-UpdatePrompt {
    # Gọi sau khi chọn ngôn ngữ: có bản mới -> hiện "có gì mới" rồi hỏi update/skip.
    # Trả $true nếu đã update (cần restart).
    param([hashtable]$L)
    # [WinTrash-CN fork] 上游更新通道已禁用：基址为空则跳过更新检查，防止上游单文件覆盖 fork 修改。
    # fork 建立自己的发布通道后，把 $script:UpdateRawBase 指向 fork raw 地址即可恢复检查。
    if ([string]::IsNullOrEmpty($script:UpdateRawBase)) {
        Write-C '[WinTrash-CN] fork 版暂无更新通道，已跳过上游更新检查。' -Color DarkGray
        return $false
    }
    Write-C $L.UpdateCheck -Color DarkGray
    Write-Host ''
    $remote = Get-RemoteVersion
    if (-not $remote -or $remote -le $script:WinTrashVersion) { return $false }
    # Có gì mới giữa bản đang dùng và bản mới - tải/parse lỗi thì bỏ qua êm, vẫn hỏi update
    $notes = @(Get-ChangelogForUpdate -Markdown (Get-RemoteChangelog) -Current $script:WinTrashVersion -Remote $remote)
    if ($notes.Count -gt 0) {
        Write-C ($L.UpdateWhatsNew -f $remote) -Color Cyan
        foreach ($line in ($notes | Select-Object -First 30)) {
            # Bullet trong CHANGELOG có thể dài 500-700 ký tự - cắt bớt để 30 dòng logic
            # không tràn thành hàng trăm dòng vật lý trên console hẹp
            if ($line.Length -gt 160) { $line = $line.Substring(0, 159) + '…' }
            $color = if ($line -match '^\[') { 'Yellow' } elseif ($line -match '^- ') { 'Gray' } else { 'DarkCyan' }
            Write-Host ('  ' + $line) -ForegroundColor $color
        }
        if ($notes.Count -gt 30) { Write-Host ('  ' + ($L.UpdateMoreNotes -f ($notes.Count - 30))) -ForegroundColor DarkGray }
        Write-Host ''
    }
    $answer = Read-Host ($L.UpdateFound -f $remote, $script:WinTrashVersion)
    if ($answer -notmatch '^[yY]') { return $false }
    if (-not (Invoke-SelfUpdate -L $L)) { return $false }
    Write-Host $L.UpdateDone -ForegroundColor Green
    Start-Sleep -Milliseconds 800
    return $true
}

