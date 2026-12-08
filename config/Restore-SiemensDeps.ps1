<#
.SYNOPSIS
  从 nuget.org 下载 Siemens.Collaboration.Net.* 程序集，放进 runtime\v20 和 runtime\v21。
  这 6 个 DLL 适用 Siemens 免版税软件条款，本包不分发，需由使用者自行获取。
.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File .\config\Restore-SiemensDeps.ps1
#>
param(
  [string[]]$Runtimes = @('v20', 'v21')
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'   # Windows PowerShell 5.1 downloads are very slow with the progress bar on
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$installDir = Split-Path -Parent $PSScriptRoot

# 包名、版本、包内 DLL 名（与上游 TIA_MCP_Delivery 3.3.0 一致）
$packages = @(
  @{ Id = 'Siemens.Collaboration.Net';                            Version = '3.0.1725521661' },
  @{ Id = 'Siemens.Collaboration.Net.CoreExtensions';             Version = '3.0.1725521661' },
  @{ Id = 'Siemens.Collaboration.Net.Logging';                    Version = '3.0.1725521661' },
  @{ Id = 'Siemens.Collaboration.Net.OperatingSystem.Windows';    Version = '3.0.1725521661' },
  @{ Id = 'Siemens.Collaboration.Net.Windows.Authentication';     Version = '3.0.1725521661' },
  @{ Id = 'Siemens.Collaboration.Net.TiaPortal.Openness.Resolver'; Version = '1.1.1725480302' }
)
# 与上游交付包逐字节一致的 SHA-256（用于校验）
$expected = @{}
$sumFile = Join-Path $PSScriptRoot 'siemens-deps.sha256'
if (Test-Path $sumFile) {
  foreach ($line in Get-Content $sumFile) { if ($line -match '^([0-9a-f]{64})\s+(\S+)$') { $expected[$Matches[2]] = $Matches[1] } }
}

$tmp = Join-Path $env:TEMP ("tia-mcp-nuget-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force $tmp | Out-Null
try {
  Add-Type -AssemblyName System.IO.Compression.FileSystem
  foreach ($p in $packages) {
    $id = $p.Id.ToLower(); $v = $p.Version
    $nupkg = Join-Path $tmp "$id.$v.nupkg"
    Invoke-WebRequest "https://api.nuget.org/v3-flatcontainer/$id/$v/$id.$v.nupkg" -OutFile $nupkg -UseBasicParsing
    $dir = Join-Path $tmp "$id.$v"
    [IO.Compression.ZipFile]::ExtractToDirectory($nupkg, $dir)
    $dllName = "$($p.Id).dll"
    # 引擎是 .NET Framework 4.8：优先 net48/net472/net462，再退到 netstandard2.0
    $dll = $null
    foreach ($tfm in 'net48', 'net481', 'net472', 'net471', 'net47', 'net462', 'net461', 'netstandard2.0') {
      $c = Join-Path $dir "lib\$tfm\$dllName"
      if (Test-Path $c) { $dll = $c; break }
    }
    if (-not $dll) { throw "$($p.Id) $v 包里找不到适用于 .NET Framework 的 $dllName" }
    $hash = (Get-FileHash $dll -Algorithm SHA256).Hash.ToLower()
    if ($expected.ContainsKey($dllName) -and $expected[$dllName] -ne $hash) {
      throw "$dllName 校验失败：期望 $($expected[$dllName])，实际 $hash"
    }
    foreach ($rt in $Runtimes) {
      $dst = Join-Path $installDir "runtime\$rt"
      if (-not (Test-Path $dst)) { throw "找不到 $dst" }
      Copy-Item $dll $dst -Force
    }
    "OK  $dllName  ($($dll.Substring($dir.Length + 1)))  $hash"
  }
  'Restored to: ' + ($Runtimes -join ', ')
} finally {
  Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
