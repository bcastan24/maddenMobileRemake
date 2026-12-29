# Build Log — Gridiron Classic Mobile (v3 Godot 4 Real 3D Engine + Bitmap MM16 UI)

Date: 2026-12-29
Engine: **Godot 4.4 Mobile/Metal (`godot/GridironClassic/`)** -> exported to Xcode on `macos-latest` via `.github/workflows/ios-ipa.yml` -> `GridironClassic-unsigned.ipa` for Sideloadly.
Data layer: **100% On-Device Persistence** (`user://gridiron_save_v2.json` via `GameStore.gd`) seeded from `data/seed_catalog.json` (32 NFL franchises, 160 multi-era players).

## Bundled Art, Audio & 3D Assets (`godot/GridironClassic/assets/`)
- **MM16 Bitmap UI & Maps (`assets/ui/`):** `splash_hero_bg.png`, `map_usa_events.png`, `map_usa_h2h.png`, `stadium_backdrop_bg.png`, `chrome_top_hud.png`, `chrome_modal_light.png`, `btn_metallic.png`, `btn_green.png`, `btn_blue.png`, `btn_red.png`, `yardage_ruler.png`.
- **Cropped Metallic Card Frames (`assets/cards/`):** `frame_bronze.png`, `frame_silver.png`, `frame_gold.png`, `frame_elite.png`, `frame_master.png`.
- **Embossed Pack Foils (`assets/packs/`):** `pack_pro_foil.png`, `pack_allpro_foil.png`, `pack_freeze_foil.png`, `pack_legends_foil.png`, `pack_welcome_foil.png`.
- **Offline Player Cutouts & 32 NFL Team Logos (`assets/players/`, `assets/teams/`):** 32 NFL franchise PNG logos, 32 3D-shaded team helmets, 70 real athlete transparent PNG cutouts + 90 uniformed bust cutouts (`160/160` players have bundled offline PNG artwork).
- **Condensed Sports Fonts (`assets/fonts/`):** `BebasNeue.ttf`, `Oswald.ttf`.
- **Synthesized Stadium & UI WAV Audio (`assets/audio/`):** 9 WAV files (`ui_click.wav`, `whistle.wav`, `snap_hut.wav`, `pad_hit.wav`, `kick_boom.wav`, `crowd_cheer.wav`, `crowd_loop.wav`, `pack_rip.wav`, `elite_pull.wav`).
- **Rigged 3D `.glb` Models & 2K Turf (`assets/models/`, `assets/textures/`):**
  - `player_rigged.glb` (11-bone humanoid football player mesh + helmet/pads/sleeves/cleats + 7 skeletal animations: `Idle`, `PreSnap`, `Run`, `QB_Throw`, `Catch`, `Tackle`, `Kick`).
  - `stadium_bowl.glb` (2-tier crowd stands, floodlight towers, yellow NFL goalposts, Jumbotron) + `field_turf_2k.png` + `stadium_crowd.png`.

## Windows Visual & Engine Verification (Godot 4.4)
- Executed `Godot_v4.4-stable_win64_console.exe --headless --import --quit` and live OpenGL 3.3 boot walkthrough (`--verify-shots`) with **0 script/runtime errors**.
- Visually inspected rendered screenshots (`01_splash.png`..`06_3d_gameplay.png`), catching and fixing the `recompute_ovr` unit key mismatch, `PanelContainer` HUD stripe overlay, analog stick knob sizing, card nameplate padding, and 3D stadium crowd bleacher textures.
- **v3.1 MM16 Visual Replica & Past-Player Portrait Pass:**
  - Normalized all `160/160` offline athlete PNG portraits (`tools/fetch_all_player_photos.py` + `.NET System.Drawing` PNG pass), adding real photos for Ultimate Legends, Flashbacks, Campus Heroes, and 2015–16 Classics alongside current stars.
  - Rebuilt `ThemeFactory.gd` cards to match `S07b`/`S12` (thin metallic borders, translucent team crest watermark, top-center `FLEX` tab, outlined OVR/POS, lower nameplate with tier pips) and updated `LineupBinderView.gd` to the `S07b` offensive formation grid.
  - Expanded `tools/build_godot_data_and_media.py` to **34 plays** across `Run` (8), `Short Pass` (8), `Long Pass` (8), `Play Action` (6), and `Special Teams` (4), and rebuilt `GameplayOverlay.gd` + `FootballField3D.gd` to match `S21` (`PLAYCALL` chalkboard + arrowheads + yardage ruler + `OFFENSE PERSONNEL`), `S21b` (`Play Type` stencil cards), and `S22` (lower broadcast camera, yellow goalposts, 50-yard `NFL` midfield logo, player turf shadows, floating last names, and translucent glass passing icons).
  - Re-verified locally with `Godot_v4.4-stable_win64_console.exe --headless --import --quit` and `--rendering-driver opengl3 -- --verify-shots` (exit code `0`, 0 errors), inspecting `01_splash.png`..`08_playcall_types.png`.
- **macOS CI Note:** Final iOS `.xcodeproj` export and `xcodebuild archive` -> `.ipa` packaging run on `macos-latest` in `.github/workflows/ios-ipa.yml`.
