# Universal GA Weather Gauge v0.1 – Community Edition

A standalone read-only weather instrument for X-Plane 12 and FlyWithLua NG+.
Initial **public test build**. Static and mocked validation completed; simulator validation pending.

## Install

1. Install a current X-Plane 12-compatible version of FlyWithLua NG+ that supports floating windows.
2. Extract the distribution (or choose **Code → Download ZIP** on GitHub).
3. Copy **only** `Universal_GA_Weather_Gauge_v0.1.lua` into:
   `X-Plane 12/Resources/plugins/FlyWithLua/Scripts/`.
4. Start X-Plane or use Plugins → FlyWithLua → Reload all Lua script files.
5. The instrument opens on first run. If hidden, use Plugins → FlyWithLua → FlyWithLua Macros → **GA Weather: Show / hide**.

No executable, extra Lua module, telemetry bridge, internet request, API key or modification to aircraft files is required. FlyWithLua's bundled graphics and ImGui are used. Supports normal 2D in-simulator windows; VR and OS pop-out windows are not implemented.

## Use

- A fixed true-north compass rose; magenta bug = actual true aircraft heading (not selected autopilot heading).
- Cyan wind arrow enters the compass from the wind's source direction, pointing inward to show airflow. The readout uses degrees true and knots. Calm wind below 0.5 kt suppresses the arrow.
- QNH in hPa is taken from local simulator weather, independent of your altimeter setting. This is not station pressure or a separate airport METAR feed.
- OAT is local ambient temperature at flight altitude, rounded to whole degrees Celsius and Fahrenheit.
- Drag anywhere within the gauge to move. Drag its lower-right grip to resize. All gauge markings, text and symbols scale together without distorting the compass. Aspect ratio preserved with background-filled margins.
- **GA Weather: Settings** opens separate RGB and opacity sliders; initial background opacity is 95%. Settings and window geometry are saved automatically to `Universal_GA_Weather_Gauge.ini` beside the Lua script.
- Assign keyboard or joystick buttons to `universal_ga/weather/toggle` and `universal_ga/weather/settings` if desired.
- If the window is off-screen, use **GA Weather: Reset position**. To reset every preference, close X-Plane and delete only this gauge's .ini, .ini.bak and .ini.tmp if present.
- Uninstall: remove the gauge's Lua file and its own preference files, then reload scripts.

## Data sources and units

| Display | X-Plane 12 scalar dataref | Conversion |
|---|---|---|
| Actual heading | `sim/flightmodel/position/true_psi` | degrees true, normalized to 0–359.999… |
| Wind direction | `sim/weather/aircraft/wind_now_direction_degt` | degrees true, from; north displayed as 360 |
| Wind speed | `sim/weather/aircraft/wind_now_speed_msc` | m/s × 1.94384449244 |
| OAT | `sim/weather/aircraft/temperature_ambient_deg_c` | °F = °C × 9/5 + 32 |
| QNH | `sim/weather/aircraft/qnh_pas` | Pa ÷ 100 = hPa |

Uses aircraft-local weather rather than regional layer arrays. Values are read on every gauge redraw. Manual weather works as well as X-Plane real weather. No simulator state is written. Invalid readings are shown as dashes, and missing heading/wind arrows are omitted. There is no independent weather quality or stale-data flag provided by the five selected datarefs.

## Validation

- Checked dataref names and units against [Laminar Research's XP12 weather documentation](https://developer.x-plane.com/article/weather-datarefs-in-x-plane-12/) and [XP12 aircraft dataref catalogue](https://xp-docs.xppython3.org/about-dataref/sim/weather/aircraft/?status=all).
- Native window callbacks, geometry, mouse states, graphics module and ImGui sliders checked against the [FlyWithLua source and supplied examples](https://github.com/X-Friese/FlyWithLua), specifically `FLWIntegration.cpp`, `floating_wnd_new_XPLM_methods.lua`, `floating_wnd_reference_test.lua`, `graphics.lua` and `imgui_demo.lua`.
- Lua syntax checked using TeX Live's Lua 5.3 compiler; source intentionally uses Lua 5.1-compatible syntax (FlyWithLua uses LuaJIT).
- Mock tests exercise the binding contract, conversion maths, render callbacks, move/resize, four aspect ratios and extremes, calm/invalid values, settings, save/reload and toggling. Mocking does not validate native X-Plane mouse capture, actual alpha blending or visual appearance.
- **Not yet run inside X-Plane.** Do not treat the tool as flight-critical avionics, and check `Log.txt` for errors or quarantined scripts. See TESTING.md.

## Feedback

Please open a GitHub issue with X-Plane and FlyWithLua versions, OS, aircraft, a screenshot and relevant FlyWithLua or X-Plane log excerpts. Remove private paths or personal data. Suggestions and test results are welcome; pull requests are encouraged subject to the repository's licence.

No third-party code, images or assets redistributed. X-Plane and FlyWithLua are separate projects.
