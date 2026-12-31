# Steamworks go-live checklist

## Account & product
- [ ] Steamworks partner account, tax, bank and identity verification
- [ ] Real AppID created (mock simulations use 480 Spacewar test app)
- [ ] NDA / distribution agreement signed
- [ ] `steam_appid.txt` only in dev folders, never committed or packaged

## Store page
- [ ] Name (<= 45 chars), short description (<= 300 chars), long description EN/ZH
- [ ] Feature checkboxes: only real features (Single-player, Steam Achievements, Steam Cloud, Steam Overlay after backend setup)
- [ ] Genres and up to 20 tags
- [ ] System requirements (minimum/recommended)
- [ ] Content / age survey, brand rights, generative AI disclosure, privacy review
- [ ] Price & regional pricing (or Free to Play)
- [ ] Support email, website and community links
- [ ] Store page review approved

## Art assets
- [ ] Main capsule 1232×706
- [ ] Header capsule 920×430
- [ ] Small capsule 462×174
- [ ] Vertical capsule 748×896
- [ ] Library capsule 600×900
- [ ] Library header 920×430; no captions or marketing copy on screenshots
- [ ] Library hero 3840×1240
- [ ] Library logo 1280×720 transparent PNG
- [ ] Community icon 184×184
- [ ] Client icon 256×256 source
- [ ] At least 5 screenshots 1920×1080 (real gameplay)
- [ ] Optional trailer 1920×1080
- [ ] Optional seasonal/dynamic capsules

## Steam features
- [ ] Steam Cloud strategy verified: choose Remote Storage or Auto-Cloud per file, verify conflicts and offline restore
- [ ] Achievements created in Steamworks (API names match `achievements.json`)
- [ ] Stats created (`INT` only)
- [ ] Achievement icons uploaded (256×256 color + gray)
- [ ] Rich presence localization keys defined if used
- [ ] Gameplay events wired to SDK calls when Steam is enabled
- [ ] Real Steam client acceptance: overlay, achievements, cloud, shutdown, fallback

## Build & upload
- [ ] Self-contained Windows x64 build (or declare .NET runtime requirement)
- [ ] SteamPipe depot upload and default/beta branches
- [ ] Launch options verify `-Steam` opt-in only; default local

## Honesty
- Never mark real Steam connectivity as verified until tested with an authorized AppID and DLL.
- Accessor version suffixes may change between Steamworks SDK releases; confirm with `steam_api_flat.h`.
