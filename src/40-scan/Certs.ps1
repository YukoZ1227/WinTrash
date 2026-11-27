function Invoke-ScanCerts {
    $toolCaPatterns = @('PortSwigger', 'Burp', 'Fiddler', 'Charles', 'mitmproxy', 'Proxyman',
                        'NetFilter', 'AdGuard', 'HTTP Toolkit', 'OWASP Zed', 'ZAP')
    $publicCAs = 'Microsoft|Windows|DigiCert|GlobalSign|VeriSign|Sectigo|COMODO|Comodo|Entrust|Go Daddy|GoDaddy|Starfield|thawte|Thawte|Baltimore|USERTRUST|USERTrust|UTN-|QuoVadis|ISRG|SSL Corporation|SSL\.com|Certum|Unizeto|Buypass|IdenTrust|Actalis|SECOM|StartCom|AddTrust|AAA Certificate|Hellenic|Amazon|Digital Signature Trust|SecureTrust|Symantec|GeoTrust|Telia|Trustwave|XRamp|DST Root'
    foreach ($storePath in 'Cert:\CurrentUser\Root', 'Cert:\LocalMachine\Root') {
        foreach ($cert in (Get-ChildItem -Path $storePath -ErrorAction SilentlyContinue)) {
            $subject = [string]$cert.Subject
            $matchedTool = $null
            foreach ($pat in $toolCaPatterns) {
                if ($subject -match [regex]::Escape($pat)) { $matchedTool = $pat; break }
            }
            if ($matchedTool) {
                Add-Finding -Category 'Certs' -Name ("工具 Root CA：{0}" -f $matchedTool) `
                    -Target ("{0}（{1} 过期）" -f $subject, $cert.NotAfter.ToString('yyyy-MM-dd')) `
                    -Detail ("Store: {0} | 指纹: {1}——若已卸载该工具，请用 certmgr.msc 手动删除（不自动删除）" -f $storePath, $cert.Thumbprint) -Severity 'Medium'
            }
            elseif ($storePath -eq 'Cert:\CurrentUser\Root' -and $cert.Subject -eq $cert.Issuer -and $subject -notmatch $publicCAs) {
                Add-Finding -Category 'Certs' -Name '异常自签名 Root CA（用户 store）' `
                    -Target ("{0}（{1} 过期）" -f $subject, $cert.NotAfter.ToString('yyyy-MM-dd')) `
                    -Detail ("指纹: {0}——请确认是否有意安装（dotnet/IIS 生成的开发证书属正常）" -f $cert.Thumbprint) -Severity 'Info'
            }
        }
    }
}

