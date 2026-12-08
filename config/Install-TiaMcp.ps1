<#
.SYNOPSIS
  生成 tia-mcp 的 MCP 客户端配置片段（不修改任何现有配置文件）。
.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File .\config\Install-TiaMcp.ps1 -TiaVersion 21
  powershell -NoProfile -ExecutionPolicy Bypass -File .\config\Install-TiaMcp.ps1 -TiaVersion 17 -OutFile .\my-mcp.json
#>
param(
  [Parameter(Mandatory = $true)]
  [ValidateSet('14sp1', '15.1', '16', '17', '18', '19', '20', '21')]
  [string]$TiaVersion,
  [string]$OutFile = ''
)
$ErrorActionPreference = 'Stop'
$installDir = Split-Path -Parent $PSScriptRoot
$runtime = "v$TiaVersion"
$exe = Join-Path $installDir "runtime\$runtime\TiaMcpServer.exe"
if (-not (Test-Path $exe)) { throw "找不到 $exe，请保持压缩包解压后的目录结构不变。" }
$major = ($TiaVersion -replace 'sp1', '') -replace '\.1', ''
# V20/V21 为完整引擎，用 --tia-major-version；V14 SP1~V19 为基础引擎，用 --release-key（上游 runtime/README.md）
if ([int]$major -ge 20) { $argList = @('--tia-major-version', $major) } else { $argList = @('--release-key', $TiaVersion) }

$cfg = [ordered]@{
  mcpServers = [ordered]@{
    'tia-portal' = [ordered]@{
      command     = $exe
      args        = $argList
      disabled    = $false
      autoApprove = @('Bootstrap', 'FindTools', 'GetToolUsage', 'GetState', 'GetProjectTree')
    }
  }
}
$json = $cfg | ConvertTo-Json -Depth 5
if ($OutFile) {
  [IO.File]::WriteAllText($OutFile, $json, (New-Object System.Text.UTF8Encoding($false)))
  "已写入 $OutFile"
} else {
  $json
}

# 运行环境提示
if ([int]$major -ge 20) {
  "提示：V$major 引擎基于 .NET Framework 4.8（Windows 自带或单独安装）。"
} else {
  "提示：V$major 引擎基于 .NET 10，需要先安装 Microsoft .NET 10 运行时和 ASP.NET Core 10 运行时（x64）。"
}
