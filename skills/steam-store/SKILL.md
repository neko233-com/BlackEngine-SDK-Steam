---
name: steam-store-kit
description: Prepare and audit a complete Steam store package for a BlackEngine or Wang desktop game — capsules, library assets, screenshots, icons, listing copy, system requirements, achievements, cloud config and a manual Steamworks checklist. Also covers verifying the Steam SDK client in deterministic mock mode before a real AppID is available.
---

# Steam Store Kit (BlackEngine-SDK-Steam)

Use this skill when a game needs its Steam store materials prepared, audited, or when Steam features must be verified without a real Steam client.

## Game repository convention

Keep the store package in `<game>/SteamStore/`:

```
SteamStore/
  README.md                  status + what is still manual
  listing.json               structured metadata (source of truth)
  listing.en.md / listing.zh-CN.md   paste-ready store page copy
  achievements.json          achievements + int stats proposals
  store_checklist.md         Steamworks go-live checklist
  art/
    capsule_main_1232x706.png
    capsule_header_920x430.png
    capsule_small_462x174.png
    capsule_vertical_748x896.png
    # libraryHeader may reuse the header capsule
    library_capsule_600x900.png
    library_hero_3840x1240.png
    library_logo_1280x720.png       (transparent PNG)
    community_icon_184x184.png
    client_icon_256.png             (source PNG; Steamworks converts to ICO)
    screenshot_01..NN_1920x1080.png (>= 5, real game frames only)
    achievements/<API_NAME>.png + <API_NAME>_gray.png (256x256)
```

## Workflow

1. **Find real source art** — game logo (transparent PNG), embedded UI font, and actual rendered gameplay frames (e.g. `Builds/BE/frames/tab-*.png`). Never invent screenshots or fake gameplay UI.
2. **Export store art** — use game art and the title only on base capsules. Library hero must not contain text or a logo. Export unannotated gameplay screenshots, never promotional cards, captions or slogans. Keep captures free of personal data. Check [store rules](https://partner.steamgames.com/doc/store/assets/standard) and [library rules](https://partner.steamgames.com/doc/store/assets/libraryassets) before delivery.
3. **Write structured listing** — `listing.json` with name (<= 45 chars), short description (<= 300 chars), long description EN/ZH, genres, tags (<= 20), features (only real Steam feature checkboxes), system requirements, pricing, content survey hints, Steam Cloud notes, assets manifest, and `pendingManual`.
4. **Achievements** — ASCII `ACH_*` API names, EN + ZH display names/descriptions, INT stats only unless float support is added, color/gray 256x256 placeholders. Mark status `drafted-not-uploaded`.
5. **SDK simulation check** — call `Desktop.NewMockClient(appId)` / `NewClient().Initialize` and exercise achievements, stats, cloud files, rich presence, overlay, RunCallbacks, Shutdown. In the game host run the engine verify action and look for `PASS: Steam SDK mock simulation`.
6. **Audit** — run `pwsh -NoProfile -File scripts/audit.ps1 -Store <game>/SteamStore` from this skill folder. Add `-RequireReady` to reject unresolved pendingManual entries. Checks the kit conventions, PNG headers and duplicate screenshots, not visual quality, legal rights or partner approval. Inspect captures manually and verify the actual depot contains no credentials, test binaries or development AppID files.
7. **Report honestly** — list what is ready vs. what requires the Steamworks partner account (real AppID, tax/bank, age survey, store review, trailer, real Steam client acceptance).

## Asset dimensions

| Asset | Size |
| --- | --- |
| Main capsule | 1232×706 |
| Header capsule | 920×430 |
| Small capsule | 462×174 |
| Vertical capsule | 748×896 |
| Library capsule | 600×900 |
| Library header | 920×430 (can reuse header capsule) |
| Library hero | 3840×1240 |
| Library logo | 1280×720, transparent |
| Community icon | 184×184 |
| Client icon | 256×256 PNG source |
| Screenshot | 16:9, minimum 1920×1080, at least 5 |
| Achievement icon | 256×256 source (64×64 minimum), color + gray |

## Copy rules

- No unverified numbers (avoid "50+ outfits" unless counted from the catalog).
- Only real Steam features in the feature list; keep unimplemented ideas in notes, not in features.
- In-game purchases: if the game's shop is a local simulation, say so and set `inAppPurchases: false`.
- System requirements must match the actual runtime (.NET runtime, DPI notes etc.).

## SDK verification commands (Wang 1.1.0+)

```powershell
$wang = 'path\to\wang.exe'
& $wang test tests/Client.test.wang --strict
$env:CWANG = '1'
& $wang test tests/Client.test.wang --strict --native
& $wang build-bin tests/Contract.wang --backend native --no-plugins -o build/contract
& .\build\contract\blackengine-sdk-steam.exe
& $wang run examples/Simulate/Main.wang
```

## Real Steam activation (not available in CI / on machines without the SDK)

- Never ship Valve binaries from this repo.
- For SteamPipe, use placeholders for both IDs and Preview=1 without SetLive. Do not publish or upload assets without approval.
- Host loads `steam_api64.dll` / `libsteam_api.dylib` / `libsteam_api.so` at runtime; missing library must be isolated and fall back to local mode.
- Verify accessor versions (`SteamUtils_v010`, `SteamUserStats_v012`, `SteamRemoteStorage_v016`, `SteamFriends_v017`) against the actual `steam_api_flat.h`.
- `steam_appid.txt` is dev-only and must never enter the built package or repository.

See [references/checklist.md](references/checklist.md) for the full go-live list.
