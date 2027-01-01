# Universal GA Weather Gauge v0.5.2 — Community Edition

## Install (Windows, LAB ONLY)

1. Fully exit X-Plane LAB. Extract the ZIP outside the simulator, e.g. K:\Downloads.
2. Open `H:\X-Plane 12 LAB\Resources\plugins\FlyWithLua\Scripts`.
3. Create a dated backup folder **outside** FlyWithLua Scripts (e.g. K:\Downloads\WeatherGauge_Backup_20270101). Copy your installed Weather Gauge Lua script and its preferences (if present: Universal_GA_Weather_Gauge.ini, .ini.bak, .ini.tmp) into that folder. Do not delete preferences.
4. Move the existing Weather Gauge Lua script out of Scripts into the backup folder (or another directory outside Scripts). Make sure no previous Weather Gauge Lua script remains active. Do not move unrelated Lua files.
5. Copy **only** Universal_GA_Weather_Gauge_v0.5.2.lua from the extracted package root into Scripts. Do not copy the rollback or tests folders into X-Plane.
6. Launch LAB and look for "[GA Weather] v0.5.2 loaded; read-only XP12 local weather." in the log. Open Plugins > FlyWithLua > FlyWithLua Macros > GA Weather: Show / hide if needed.
7. Follow TESTING.md. Start with a familiar GA aircraft. Rotate through north/east/south/west; in TN mode the aircraft must follow the actual true heading bug without rotating the rose; in HDG mode the rose rotates and the aircraft remains upright. Test TN/HDG and AP HDG/CRS buttons. Verify selected AP heading or HSI course changes only the amber marker, wind remains correct, settings persist and resize works.

Release build; test in LAB before deploying to LIVE. Version 0.5.1 has no new dependency or settings changes relative to v0.5.0. Existing internal callback names remain unchanged; never run two versions together.

## Rollback

1. Exit X-Plane LAB completely.
2. Move Universal_GA_Weather_Gauge_v0.5.2.lua out of Scripts.
3. Restore your original installed Lua from your backup. If it was the previous v0.5.1 distribution baseline and you no longer have it, use the byte-identical Lua in rollback/ instead.
4. To restore exactly the old preferences, move the candidate's three preference files (if present) out of Scripts and restore the corresponding originals from your backup. If a file did not exist in the original installation, leave it absent. Alternatively keep your current preferences; old versions ignore the two new keys.
5. Restart LAB and verify the original rotating aircraft symbol and normal gauge function.

No automated installer, in-place file patch, aircraft modification, or LIVE change is included.
