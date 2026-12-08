# tia-mcp v1.0.0

让 AI agent 通过 MCP（Model Context Protocol）操作西门子 TIA Portal：建工程、加设备、组网、导入程序、编译、下载、组态 HMI 等。

本包是对开源项目 **TIA_MCP_Delivery 3.3.0** 的重新打包，**引擎本身未做任何修改**（文件版本仍为 3.3.0.0，上游源码提交 `889a2bd836c8f8f77506dcf885bdca20438bcd73`）。`1.0.0` 只是本打包的版本号。原项目版权与许可见 [LICENSE](LICENSE)、[NOTICE.md](NOTICE.md) 和 [licenses/](licenses/)。

## 包含内容

| 目录 | 内容 |
|---|---|
| `runtime/v20`、`runtime/v21` | 完整引擎，TIA Portal V20 / V21 |
| `runtime/v14sp1`、`v15.1`、`v16`~`v19` | 基础引擎（PLC 为主），TIA Portal V14 SP1 ~ V19 |
| `config/` | MCP 客户端配置模板 `mcp.json.template`、按版本生成配置的脚本 `Install-TiaMcp.ps1`、Siemens 程序集还原脚本 `Restore-SiemensDeps.ps1` 及其校验值 |
| `licenses/` | 第三方组件许可证 |
| `SHA256SUMS.txt` | 所有文件的 SHA-256 |

不包含：.NET 运行时、6 个 `Siemens.Collaboration.Net.*` 程序集（见安装第 2 步）、上游的桌面配置工具（Studio / Configurator）、源码和文档。除删去这 6 个 DLL 外，其余引擎文件与上游 3.3.0 完全相同。

## 运行环境

- Windows x64，已安装并授权对应版本的 **TIA Portal**，并安装 **TIA Openness**。
- 当前 Windows 用户已加入本机用户组 **Siemens TIA Openness**（加入后需注销重新登录）。
- V20 / V21 引擎：**.NET Framework 4.8**。
- V14 SP1 ~ V19 引擎：**Microsoft .NET 10 运行时 + ASP.NET Core 10 运行时（x64）**，需自行安装；各版本的 worker 进程仍需 .NET Framework 4.8。
- Siemens PublicAPI（`Siemens.Engineering*.dll`）来自本机安装的 TIA Portal，不随包分发。

## 安装

1. 解压到固定目录，例如 `C:\tools\tia-mcp-v1.0.0`。**不要单独拷贝 exe**，每个 `runtime\vXX` 目录要整体保留（含 `worker` 子目录）。
2. **V20 / V21 必须做这一步**：还原 Siemens 程序集（需要能访问 nuget.org）：
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File C:\tools\tia-mcp-v1.0.0\config\Restore-SiemensDeps.ps1
   ```
   脚本从 nuget.org 下载 6 个 `Siemens.Collaboration.Net.*` 包（版本 3.0.1725521661 / Resolver 1.1.1725480302），取出 `lib\net48` 下的 DLL 复制到 `runtime\v20`、`runtime\v21`，并按 `config\siemens-deps.sha256` 校验，和上游交付包逐字节一致。这些 DLL 适用 Siemens 免版税软件条款，本包不分发，由使用者自行获取。V14 SP1~V19 不需要这一步。
3. 生成配置片段：
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File C:\tools\tia-mcp-v1.0.0\config\Install-TiaMcp.ps1 -TiaVersion 21
   ```
   `-TiaVersion` 可选 `14sp1`、`15.1`、`16`、`17`、`18`、`19`、`20`、`21`。加 `-OutFile <路径>` 可写入文件。脚本只输出配置，不改任何已有文件。
4. 把输出的 `tia-portal` 段合并到你的 MCP 客户端配置里（见下）。

## 在各 agent 中使用

配置内容都是同一段 `mcpServers`，只是文件位置不同：

| 客户端 | 配置文件 |
|---|---|
| Kiro | `%USERPROFILE%\.kiro\settings\mcp.json`，或工作区 `.kiro\settings\mcp.json` |
| Claude Desktop | `%APPDATA%\Claude\claude_desktop_config.json` |
| Claude Code | `claude mcp add tia-portal -- <exe 路径> --tia-major-version 21` |
| Cursor | `%USERPROFILE%\.cursor\mcp.json` |
| 其他 MCP 客户端 | 以 STDIO 方式启动 `TiaMcpServer.exe` 并传对应参数 |

启动参数：V20/V21 用 `--tia-major-version 20|21`；V14 SP1~V19 用 `--release-key 14sp1|15.1|16|17|18|19`。

连上后建议 agent 第一步调用 `Bootstrap`，它会返回 TIA 版本、Openness 用户组状态和推荐的下一步。工具很多（V21 约 488 个），默认只暴露精简列表，其余通过 `FindTools` 搜索、`CallTool` 调用。

## 使用注意（实测经验）

- 会改项目、会下载到 PLC 的工具都可能让设备动作，下载前确认机械安全。
- 改 HMI、建工艺对象等操作前先 `SaveProject`；部分 Openness 调用会让 TIA 进程直接退出。TIA 崩溃后依次调用 `Disconnect` → `Connect` → `OpenProject` 可恢复。
- `AddGsdDeviceWithProbe` 用宽泛关键字时返回可达 10 万字符，尽量用完整 GSD 文件名。
- Basic/Classic 面板（如 KTP900）的按钮事件、起始画面没有接口，只能在 TIA 界面配置；Unified 面板可以用 `SetUnifiedHmiButtonEventScriptCode` 写事件脚本。
- 以上经验只在 TIA Portal V21 上验证过；V14 SP1~V20 的引擎随上游原样提供，本打包未逐一实测。

## 版本对照

| tia-mcp | 上游 TIA_MCP_Delivery | 引擎文件版本 |
|---|---|---|
| 1.0.0 | 3.3.0（2026-10-03） | 3.3.0.0 |

## 许可

本打包沿用上游的 MIT 许可（见 [LICENSE](LICENSE)），原始版权归原作者所有。第三方组件各自的许可见 [licenses/THIRD-PARTY-NOTICES.md](licenses/THIRD-PARTY-NOTICES.md)。`Siemens.Collaboration.Net.*` 程序集适用 Siemens 免版税软件条款而非 MIT（见 [licenses/Siemens.Collaboration.Net.md](licenses/Siemens.Collaboration.Net.md)），因此本包不包含它们，由使用者通过 `Restore-SiemensDeps.ps1` 从 nuget.org 自行获取。
