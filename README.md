# BlackEngine-SDK-Steam

可选的 Wang 桌面客户端库，使用 [Steamworks Flat API](https://partner.steamgames.com/doc/sdk/api) 初始化客户端、核对当前游戏的 App ID、查询 Overlay、泵送回调和退出，并提供成就、整型统计、云文件、Rich Presence 与 Overlay 打开能力。引擎本体无需依赖这个包。代码不分发 Valve 二进制，也不以离线模型冒充真实 Steam 连接。

**验证状态（2026-12-31，本地 Wang 1.1.0 源码 63a5c2382，非官方标签构建）**

- 解释器：`wang test tests/Client.test.wang --strict` → 7/7 通过（含 `MockFeatures`）。
- 原生：`$env:CWANG='1'; wang test tests/Client.test.wang --strict --native` → 7/7 通过。
- 原生契约：`wang build-bin tests/Contract.wang --backend native --no-plugins -o build/contract` → 运行输出 `Steam client contract passed (6 recorder scenarios, 1 desktop guard, 1 mock simulation)`。
- 真实 Steam 客户端连通**未验证**（本机无授权 `steam_api64.dll` 与登录环境）；Windows/macOS/Linux FFI 访问器名按 Steamworks Flat API 命名，首次实连需对照所用 SDK 头文件确认 `SteamUtils_v010`、`SteamUserStats_v012`、`SteamRemoteStorage_v016`、`SteamFriends_v017`。

## 接入游戏

```toml
[dependencies]
Steam = { path = "../BlackEngine-SDK-Steam" }
```

游戏进程只持有一个 Client，由主线程管理。真实游戏应在启动时按需初始化，每帧调用 `RunCallbacks()`，退出前 `Shutdown()`。默认不在启动时初始化 Steam。

```wang
import Steam;

@Version("1")

fn Probe(expectedAppId: int64) -> string {
    const client = Steam.NewClient();
    const status = client.Initialize(expectedAppId);
    if (status != "ok") { return status; }
    client.UnlockAchievement("ACH_FIRST_COIN");
    client.SetStatInt("typed_keys", 1);
    client.StoreStats();
    client.WriteCloudFile("save.txt", "coins=1");
    client.SetRichPresence("status", "idle");
    client.RunCallbacks();
    const overlay = client.OverlayStatus();
    client.Shutdown();
    return overlay;
}
```

完整工程见 [examples/Probe](examples/Probe/Main.wang)。启动条件与限制见 [Valve 文档](https://partner.steamgames.com/doc/api/steam_api)。

### 本机前提

使用自己获授权的 SDK 和游戏 App ID。仅开发时按 Valve 指引在运行目录提供 `steam_appid.txt`，发布时移除。库按宿主选择加载名称：

| 平台 | 动态库 |
| --- | --- |
| Windows x64 | `steam_api64.dll` |
| macOS | `libsteam_api.dylib` |
| Linux x64 | `libsteam_api.so` |

缺库或缺少必需导出会由 Wang FFI 报错；游戏宿主必须隔离该异常并回退到本地模式（见游戏内 `SDKHelper233`）。

## API

| 接口 | 结果 |
| --- | --- |
| `Steam.NewClient()` | 按当前平台选择真实适配器，构造时不加载 SDK；非桌面平台 Panic |
| `Steam.NewMockClient(expectedAppId)` | 确定性内存模拟客户端，不加载任何 DLL、不访问网络 |
| `Initialize(expectedAppId)` | 校验 1..4294967295，调用 `SteamAPI_InitFlat` 并用 `GetAppID` 核对。成功 `ok`；其它：`already_initialized` `invalid_app_id` `init_failed` `utils_unavailable` `app_id_mismatch` |
| `IsReady()` / `appId` / `initResult` | 仅核对成功后 `IsReady` 为 true；`initResult` 原始值 -1 未调用、0 成功、1 失败、2 无客户端、3 版本不匹配 |
| `RunCallbacks()` | 已调用 `SteamAPI_RunCallbacks` 返回 true；未就绪为 false |
| `OverlayStatus()` | `enabled` `disabled` `not_initialized` `utils_unavailable` |
| `Shutdown()` | 仅关闭就绪会话时返回 true，之后可重新 Initialize |
| `UnlockAchievement(apiName)` | 写成就并 `StoreStats`，两步都成功才 true |
| `IsAchievementUnlocked(apiName)` | 查询成就是否达成 |
| `SetStatInt(name, value)` / `GetStatInt(name)` / `StoreStats()` | 32 位整型统计，越界返回 false 且不更改旧值；浮点统计暂未提供 |
| `WriteCloudFile(name, data)` / `ReadCloudFile(name)` / `CloudFileExists(name)` / `DeleteCloudFile(name)` | 云文件（UTF-8 文本，经 `ISteamRemoteStorage`） |
| `SetRichPresence(key, value)` / `ClearRichPresence()` | 富状态 |
| `OpenOverlay(dialog)` / `OpenOverlayUrl(url)` | 打开 Overlay 页面（如 `achievements`） |
| `shutdown` 后 | 所有功能调用变为安全 no-op / 空串 / false / 0 |

`invalid_app_id` 不触发 FFI；`already_initialized` 保留已有会话；初始化后发现 `utils_unavailable` 或 `app_id_mismatch` 时自动关闭会话，可修复后重试。

### 模拟验证（推荐）

```wang
import "../src/Lib.wang" as Desktop;

const mock = Desktop.NewMockClient(480);
const status = mock.Initialize(480);        // "ok"
mock.UnlockAchievement("ACH_FIRST_COIN");   // 模拟成就 + 持久化统计调用
mock.WriteCloudFile("save.txt", "coins=7");
mock.RunCallbacks();
mock.Shutdown();
```

`src/Mock.wang` 的 `Mock` 实现完整 `Client.Driver` 契约：未初始化时全部 no-op；`RunCallbacks` 计数、`StoreStats` 计数、成就/统计/云文件/富状态/Overlay 日志都可在测试中检查；`Shutdown` 后失活且重新 `Initialize` 后数据为空状态（重新模拟新会话）。

## 本地验证

在仓库根目录（`wang` 为 Wang 1.1.0）：

```powershell
$wang = 'path\to\wang.exe'
& $wang test tests/Client.test.wang --strict
$env:CWANG = '1'
& $wang test tests/Client.test.wang --strict --native
& $wang build-bin tests/Contract.wang --backend native --no-plugins -o build/contract
& .\build\contract\blackengine-sdk-steam.exe
```

真实 Steam 连通仅在本机具备授权库与登录环境时执行；把 `BE_EXPECTED_APP_ID` 设为游戏十进制 AppID 后跑 `examples/Probe`。未执行前不要把真实接入标为已验证。

离线 FFI 绑定验证（无需 Valve 二进制）：游戏仓库 `be.ps1 -Action SteamNative` 会用 `BlackEngine/Tests/fake-steam-api.c` 现场编一个测试替身 `steam_api64.dll`（仅构建输出），再本机 AOT 编译并运行本仓库 `examples/Probe/Main.wang`（`$env:CWANG='1'`、DLL 放到探针 exe 同目录），期望输出 `appId=480 overlay=enabled` 且退出码 0。

## 商店资料 Skill

`skills/steam-store/SKILL.md` 封装 Steam 商店全套资料工作流：资产尺寸清单、文案/系统需求/标签模板、成就与云配置、截图/胶囊图审计、以及游戏仓库内的 `SteamStore/` 目录约定。

## 已知限制

- 不支持回调订阅/事件（Steam callbacks 仅泵送）、排行榜、UGC/Workshop、远程存储配额查询、浮点统计。
- 访问器版本号随 Steamworks SDK 版本变化，实连失败时先对照 `steam_api_flat.h`。
- `NewClient()` 在真实适配器上首次调用 FFI 才加载动态库；缺库可能抛错，调用方需 `try` 隔离。
