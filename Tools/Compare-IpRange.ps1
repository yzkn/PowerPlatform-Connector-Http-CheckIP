<#
.SYNOPSIS
  調べた送信元 IP アドレスが、Azure のサービスタグの範囲に含まれるかを調べます。
.DESCRIPTION
  Result テーブルをエクスポートした CSV の IP アドレスを数え、サービスタグの JSON と照合します。
  ネットワークには接続しません。
.PARAMETER Csv
  new_ipaddress 列を含む CSV ファイル
.PARAMETER ServiceTags
  サービスタグの JSON ファイル (ServiceTags_Public_<日付>.json、または az network list-service-tags の出力)
.PARAMETER Name
  照合するサービスタグの名前。リージョン別のタグ (LogicApps.JapanEast など) も対象になります
.EXAMPLE
  ./Compare-IpRange.ps1 -Csv ../Data/new_results.csv -ServiceTags ./ServiceTags_Public.json
#>
param(
    [Parameter(Mandatory)][string]$Csv,
    [Parameter(Mandatory)][string]$ServiceTags,
    [string[]]$Name = @('LogicApps', 'PowerPlatformPlex', 'PowerPlatformInfra', 'AzureConnectors')
)
$ErrorActionPreference = 'Stop'

function Test-InRange([System.Net.IPAddress]$Address, [string]$Prefix) {
    $parts = $Prefix.Split('/')
    $a = $Address.GetAddressBytes()
    $n = [System.Net.IPAddress]::Parse($parts[0]).GetAddressBytes()
    if ($a.Length -ne $n.Length) { return $false }
    $bits = [int]$parts[1]
    for ($i = 0; $i -lt $a.Length -and $bits -gt 0; $i++) {
        $take = [Math]::Min(8, $bits)
        $mask = (0xFF -shl (8 - $take)) -band 0xFF
        if (($a[$i] -band $mask) -ne ($n[$i] -band $mask)) { return $false }
        $bits -= $take
    }
    return $true
}

$json = Get-Content -Path $ServiceTags -Raw -Encoding UTF8 | ConvertFrom-Json
$tags = @($json.values | Where-Object { $Name -contains ($_.name -split '\.')[0] })
if ($tags.Count -eq 0) { throw "サービスタグが見つかりません: $($Name -join ', ')" }

$groups = Import-Csv -Path $Csv -Encoding UTF8 |
    Where-Object { $_.new_ipaddress } |
    Group-Object { $_.new_ipaddress.Trim() } |
    Sort-Object Count -Descending

foreach ($g in $groups) {
    $ip = $null
    $hit = @()
    if ([System.Net.IPAddress]::TryParse($g.Name, [ref]$ip)) {
        foreach ($t in $tags) {
            foreach ($p in $t.properties.addressPrefixes) {
                if (Test-InRange $ip $p) { $hit += "$($t.name) ($p)" }
            }
        }
    }
    [pscustomobject]@{
        IPAddress  = $g.Name
        Count      = $g.Count
        ServiceTag = if ($hit) { $hit -join ', ' } else { '該当なし' }
    }
}
