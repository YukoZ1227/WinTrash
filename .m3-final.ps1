$errs = $null
[void][System.Management.Automation.Language.Parser]::ParseInput([System.IO.File]::ReadAllText("F:/dsh/dsh-ai/WinTrash-CN/WinTrash.ps1"), [ref]$null, [ref]$errs)
Write-Output ("parse errors=" + @($errs).Count)
$env:WINTRASH_TEST = "1"
. "F:/dsh/dsh-ai/WinTrash-CN/WinTrash.ps1"
Write-Output ("modules=" + @($scanModules).Count)