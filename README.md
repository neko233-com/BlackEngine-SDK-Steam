# BlackEngine-SDK-Steam

可选的 Wang 桌面客户端库，使用 [Steamworks Flat API](https://partner.steamgames.com/doc/sdk/api) 初始化客户端、核对当前游戏的 App ID、查询 Overlay 能力、泵送回调和退出。引擎本体无需依赖这个包。代码不分发 Valve 二进制，不使用离线模型兜底。

**验证状态**　macOS 已跑过 6 个契约场景、独立消费工程编译和缺库失败。未用已授权游戏连通 Steam，Windows、Linux 未上机。当前未实现回调订阅、成就写入、排行榜、云存档、服务器和自动重启。

## 接入游戏

在同目录下的游戏工程 `wang.toml` 声明本地依赖。此仓库尚无发布标签。

```toml
[dependencies]
steam = { path = "../BlackEngine-SDK-Steam" }
```

游戏进程只持有一个 Client，由主线程管理。每个实例只防范自身的重复初始化。不要直接改写字段或调用底层 driver。保持 Steam 调用在渲染或宿主循环，避免 Steam 状态影响固定 tick 模拟。

```wang
import steam;

@Version("1")

fn Probe(expectedAppId: int64) -> string {
    let client = steam.NewClient();
    let status = client.Initialize(expectedAppId);
    if (status != "ok") { return status; }
    client.RunCallbacks();
    let overlay = client.OverlayStatus();
    client.Shutdown();
    return overlay;
}
```

完整工程见 [examples/Probe](examples/Probe/Main.wang)。真实游戏应在启动时初始化，每帧调用 `RunCallbacks()`，退出前调用一次 `Shutdown()`。客户端的生命周期和启动条件见 [Valve 文档](https://partner.steamgames.com/doc/api/steam_api)。

### 本机前提

使用自己获授权的 SDK 和游戏 App ID。检查本地 SDK 头文件是否具备 `SteamAPI_InitFlat` 和 [ISteamUtils v010 导出](https://github.com/ValveSoftware/source-sdk-2013/blob/master/src/public/steam/steam_api_flat.h)。客户端与游戏使用相同系统用户，Steam 登录账号应拥有游戏。仅在开发时按 Valve 指引在游戏运行目录提供 `steam_appid.txt`。发布时移除该文件。

| 桌面平台 | 宿主加载名称 |
| --- | --- |
| Windows x64 | `steam_api64.dll` |
| macOS | `libsteam_api.dylib` |
| Linux x64 | `libsteam_api.so` |

将架构匹配的库置于游戏宿主受信的动态库搜索路径。仅在可信目录运行。缺库或缺少必需导出会由 Wang FFI 报错终止进程。可选模块应在构建或启动配置中显式启用，禁用时跳过初始化。

## API 契约

| 接口 | 结果 |
| --- | --- |
| `steam.NewClient()` | 根据当前宿主选择适配器。非桌面系统显式报错。构造时不加载 SDK |
| `Initialize(expectedAppId)` | 校验非零 uint32 范围 1 至 4294967295，调用 `SteamAPI_InitFlat`，使用 [GetAppID](https://partner.steamgames.com/doc/api/ISteamUtils#GetAppID) 核对实际 ID。成功返回 `ok` |
| `IsReady()` 和 `appId` | 仅核对成功后就绪，未就绪时 ID 为 0 |
| `initResult` | 最近一次初始化的原始结果，未调用为 -1。0 成功、1 通用失败、2 无客户端、3 版本不匹配，详见 [初始化声明](https://github.com/rlabrecque/Steamworks.NET/blob/master/CodeGen/steam/steam_api.h) |
| `RunCallbacks()` | 已调用 `SteamAPI_RunCallbacks` 返回 true。未就绪返回 false |
| `OverlayStatus()` | `enabled`、`disabled`、`not_initialized`、`utils_unavailable`。查询的是功能可用性，无法判断窗口是否可见 |
| `Shutdown()` | 仅首次关闭就绪会话时返回 true。后续调用返回 false，允许重新初始化 |

`invalid_app_id` 不触发 FFI。`already_initialized` 保留已有会话。`init_failed` 应读取 `initResult`。初始化后发现 `utils_unavailable` 或 `app_id_mismatch` 时已自动关闭会话，可在修复配置后重试。传入 ID 仅用于验证，库不会替游戏设置或切换 Steam App ID。

## 本地验证

在此仓库运行。假定同级有 BlackEngine 与 wang。测试驱动只在 tests 目录内，五个场景验证状态机和调用次序，第六个场景验证真实桌面入口拒绝无效 App ID。

```powershell
. ../BlackEngine/scripts/guard.ps1
$w = Get-Wang
Invoke-BeProcess $w @('test','tests/Client.test.wang','--strict') 60
Invoke-BeProcess $w @('test','tests/Client.test.wang','--strict','--native') 60
Invoke-BeProcess $w @('build-bin','tests/Contract.wang','--backend','native','--no-plugins','-o','build/contract') 90
$name = if ($IsWindows) { 'blackengine-sdk-steam.exe' } else { 'blackengine-sdk-steam' }
Invoke-BeProcess (Resolve-Path "build/contract/$name").Path @() 20
Invoke-BeProcess $w @('check','examples/Probe') 30
Invoke-BeProcess $w @('build-bin','examples/Probe','--backend','native','--no-plugins','-o','build/probe') 90
```

有授权库和本机开发环境后，沿用变量执行下列实连命令。先把环境变量 `BE_EXPECTED_APP_ID` 配置为该游戏的十进制 ID。成功应打印同一 App ID 和 Overlay 状态并返回 0。缺库、错配、初始化失败或参数错误应非零退出。

```powershell
$name = if ($IsWindows) { 'steam-probe.exe' } else { 'steam-probe' }
Invoke-BeProcess (Resolve-Path "build/probe/$name").Path @($env:BE_EXPECTED_APP_ID) 30
```
