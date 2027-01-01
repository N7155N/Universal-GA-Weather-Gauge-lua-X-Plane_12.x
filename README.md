# Universal GA Weather Gauge v0.5.1 – Community Edition

A standalone read-only weather instrument for X-Plane 12 and FlyWithLua NG+.
**Community Edition v0.5.1** — released 1 January 2027. Static and mock checks passed; maintainer confirmed v0.5.1 works perfectly in X-Plane on 1 January 2027. Cross-aircraft and endurance checks remain recommended. See LAB_INSTALL_AND_ROLLBACK.md.

## Install

1. Install a current X-Plane 12-compatible version of FlyWithLua NG+ that supports floating windows.
2. If upgrading, remove or move the previous Weather Gauge Lua script (including v0.4.1) out of Scripts first (do not load both versions). Keep the existing .ini preferences.
3. Extract the distribution (or choose **Code → Download ZIP** on GitHub).
4. Copy **only** `Universal_GA_Weather_Gauge_v0.5.1.lua` into:
   `X-Plane 12/Resources/plugins/FlyWithLua/Scripts/`.
5. Start X-Plane or use Plugins → FlyWithLua → Reload all Lua script files.
6. The instrument opens on first run. If hidden, use Plugins → FlyWithLua → FlyWithLua Macros → **GA Weather: Show / hide**.

No executable, extra Lua module, telemetry bridge, internet request, API key or modification to aircraft files is required. FlyWithLua's bundled graphics and ImGui are used. Supports normal 2D in-simulator windows; VR and OS pop-out windows are not implemented.

## Use

- Click **TN / HDG** to toggle between a fixed true-north rose and heading-up (true heading at the top). In TN mode the central aircraft rotates; in HDG mode the aircraft stays upright. The header explicitly shows NORTH TRUE or HDG TRUE (TN FALLBACK if heading is unavailable). All bearings remain true-referenced and the wind pointer rotates with the rose. The magenta bug always indicates actual true heading. Click **AP HDG / CRS** to choose the amber outlined selected AP heading or amber arrow for pilot HSI selected OBS/course. Missing native inputs hide the selected marker. If actual heading is unavailable, the rose falls back to TN and heading markers are omitted. Both display choices persist.
- A long filled cyan triangular wind pointer enters the compass from the wind's source direction, pointing inward to show airflow. The rose uses degrees true in either orientation. Cyan total wind speed in knots is shown beside the triangle, upright and positioned to avoid the compass labels and aircraft symbol. Calm wind below 0.5 kt suppresses the arrow and shows 0 KT and zero components.
- Aircraft-relative headwind or tailwind and crosswind components are displayed in knots. XWIND L/R means wind **from** the aircraft's left/right, not drift direction. Components are based on actual true heading and effective wind, not track or a selected autopilot heading.
- QNH (selectable hPa or inHg in Settings) is taken from local simulator weather, independent of your altimeter setting. This is not station pressure or a separate airport METAR feed.
- OAT is local ambient temperature at flight altitude, rounded to whole degrees Celsius and Fahrenheit; Settings cycles both, Celsius only, or Fahrenheit only.
- Drag outside the two mode buttons to move. Drag its lower-right grip to resize. All gauge markings, text and symbols scale together without distorting the compass. The simulator-proven v0.3 vector line glyph rendering is restored after the v0.4 filled-stroke text regression. Font height, spacing and requested line width scale proportionally; actual stroke thickness still depends on the graphics driver. Very small windows still have physical legibility limits. Aspect ratio preserved with background-filled margins.
- **GA Weather: Settings** opens separate RGB and opacity sliders; default background opacity is 48%. The frosted-glass appearance is simulated with a translucent gradient and fine rim, without scenery blur. Old 95% defaults automatically migrate to 48%; other saved opacity values are kept. Pressure and temperature choices, colour, opacity and window geometry are saved automatically to `Universal_GA_Weather_Gauge.ini` beside the Lua script.
- Assign keyboard or joystick buttons to `universal_ga/weather/toggle` and `universal_ga/weather/settings` if desired.
- If the window is off-screen, use **GA Weather: Reset position**. To reset every preference, close X-Plane and delete only this gauge's .ini, .ini.bak and .ini.tmp if present.
- Uninstall: remove the gauge's Lua file and its own preference files, then reload scripts.

## Data sources and units

| Display | X-Plane 12 scalar dataref | Conversion |
|---|---|---|
| Actual heading | `sim/flightmodel/position/true_psi` | degrees true, normalized to 0–359.999… |
| Actual magnetic heading | `sim/flightmodel/position/mag_psi` | True minus magnetic heading gives local conversion |
| Selected AP heading | `sim/cockpit2/autopilot/heading_dial_deg_mag_pilot` | magnetic + local conversion → true |
| Pilot HSI source | `sim/cockpit2/radios/actuators/HSI_source_select_pilot` | NAV1/NAV2/GPS1/GPS2 (0–3) |
| Pilot HSI selected course | `sim/cockpit2/radios/actuators/hsi_obs_deg_mag_pilot` | magnetic + local conversion → true |
| Wind direction | `sim/weather/aircraft/wind_now_direction_degt` | degrees true, from; shown by cyan arrow |
| Wind speed | `sim/weather/aircraft/wind_now_speed_msc` | m/s × 1.94384449244 |
| OAT | `sim/weather/aircraft/temperature_ambient_deg_c` | °F = °C × 9/5 + 32 |
| QNH | `sim/weather/aircraft/qnh_pas` | Pa ÷ 100 = hPa |

CRS uses the native pilot HSI OBS output, not GPS desired track, bearing-to-waypoint or FMC course. Add-on avionics that do not mirror their settings into native X-Plane datarefs may show a different or unavailable value.

Wind components: relative angle = wind-from true bearing − true heading; headwind = speed × cos(relative angle), tailwind is negative headwind, crosswind = speed × sin(relative angle), positive from the right. Display values are rounded to the nearest knot.

### Icing symbols

- Upper left: custom carburettor Venturi symbol. Hidden when all engines are known to be non-carburetted.
- Upper right: airframe snowflake. Both scale with the instrument.
- Red: one or more applicable native ice-accumulation ratios exceed 0.001. Carburettor: `sim/flightmodel/engine/ENGN_crbice`, indexed by carburetted engines (`sim/aircraft/prop/acf_en_type` value 0). Airframe: `sim/flightmodel/failures/frm_ice`, `frm_ice2`, `tail_ice`, `tail_ice2`.
- Amber: broad temperature-only advisory (-10 to +35°C for carburetted aircraft; -40 to +2°C for airframe). Neither moisture nor power is verified, so this is NOT a calibrated icing probability or evidence of ice.
- Grey: no indication from monitored values outside the advisory band; grey slashed means unavailable or incomplete readings. Neither grey nor absence of amber guarantees ice-free conditions.
- Simulator-only advisory: follow the aircraft manual, never use the gauge as real-world operational guidance. Optional icing refs are read-only in this script, separately from the existing weather refs.
- References: [CAA Piston Engine Icing](https://www.caa.co.uk/media/j5omfigm/ssl-14_piston-engine-icing.pdf), [X-Plane icing](https://developer.x-plane.com/article/the-x-plane-anti-and-de-ice-systems/), [X-Plane tail icing](https://xp-docs.xppython3.org/article/airframe-and-tail-anti-ice-and-de-icing-boots/).

Uses aircraft-local weather rather than regional layer arrays. Values are read on every gauge redraw. Manual weather works as well as X-Plane real weather. No simulator state is written. Invalid readings are shown as dashes, and missing heading/wind arrows are omitted. There is no independent weather quality or stale-data flag provided by the five selected datarefs.

## Feedback

Please open a GitHub issue with X-Plane and FlyWithLua versions, OS, aircraft, a screenshot and relevant FlyWithLua or X-Plane log excerpts. Remove private paths or personal data. Suggestions and test results are welcome; pull requests are encouraged subject to the repository's licence.

No third-party code, images or assets redistributed. X-Plane and FlyWithLua are separate projects.
