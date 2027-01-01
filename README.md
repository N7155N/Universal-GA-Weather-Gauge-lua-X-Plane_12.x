# Universal GA Weather Gauge — Community Edition v0.5.1

**Know the wind at a glance.** See exactly where the wind is coming from, how much headwind, tailwind or crosswind your aircraft is experiencing, and how that wind relates to your actual heading, autopilot heading or selected navigation course.

Universal GA Weather Gauge is a lightweight, standalone weather instrument for **X-Plane 12**. Its scalable frosted-glass display gives you the essential local weather information in one compact, movable cockpit window — ideal for general aviation, cross-country flights and approach preparation.

No external executable, telemetry bridge, online weather account or aircraft modifications are required. The gauge reads native X-Plane datarefs and never changes aircraft systems.

## Highlights

- Switch between **true north-up (TN)** and **heading-up (HDG)** compass views.
- Compare actual aircraft heading with selected **autopilot heading (AP HDG)** or native HSI **course (CRS)**.
- Cyan wind pointer and total wind speed, plus aircraft-relative headwind, tailwind and crosswind.
- Local QNH in hPa or inHg, and outside air temperature in °C or °F.
- Carburettor and airframe icing advisory symbols.
- Fully scalable vector text and graphics, movable window and customisable colour and opacity.
- Settings and window position remembered between flights.

**What's new in v0.5.1:** the compass now explicitly identifies its reference as NORTH TRUE or HDG TRUE. This builds on the rotating aircraft symbol, heading-up display and selectable navigation marker introduced in v0.4.2–v0.5.0.

## Installation

1. Install a current X-Plane 12-compatible **FlyWithLua NG+** version with floating-window support, if you do not already have it.
2. Download the distribution from GitHub (or select **Code → Download ZIP**) and extract it outside X-Plane.
3. If upgrading, move your old Weather Gauge Lua script outside the Scripts directory. Keep the existing `Universal_GA_Weather_Gauge.ini` preferences.
4. Copy **only** `Universal_GA_Weather_Gauge_v0.5.1.lua` into:

   ```text
   X-Plane 12/Resources/plugins/FlyWithLua/Scripts/
   ```

5. Start X-Plane, or select **Plugins → FlyWithLua → Reload all Lua script files**. The gauge opens on first run.

Do not install the rollback Lua or test scripts into the simulator. For a reversible LAB installation see [LAB installation and rollback](LAB_INSTALL_AND_ROLLBACK.md).

## How to use

### 1. Choose the compass orientation

| Click the left button | What happens |
|---|---|
| **TN** — NORTH TRUE | Compass stays north-up; the central aircraft symbol rotates with actual true heading. |
| **HDG** — HDG TRUE | Aircraft symbol stays upright; the compass and wind pointer rotate relative to actual heading. |

Both modes retain a true-north directional reference. If actual heading becomes unavailable in heading-up mode, the rose falls back to north-up and displays TN FALLBACK.

### 2. Choose the navigation marker

Click the right button to switch between **AP HDG** and **CRS**.

| Marker | Meaning |
|---|---|
| Magenta filled bug | Actual aircraft true heading |
| Amber outline bug (AP HDG) | Selected pilot autopilot heading, converted to true |
| Amber arrow (CRS) | Selected pilot HSI OBS/course, converted to true |
| Cyan triangular pointer | Wind from its source direction, pointing inward with the airflow |

The selected course is not GPS desired track or bearing to the next waypoint. Missing selected-heading/course inputs cause the amber marker to be hidden. The buttons change the gauge display only; they do not set the aircraft's heading or course.

### 3. Read the weather

- **Wind speed:** total effective wind speed in knots beside the cyan arrow. Calm wind below 0.5 kt shows 0 KT and no arrow.
- **HEADWIND / TAILWIND:** wind component along the actual aircraft heading.
- **XWIND L / R:** crosswind component coming from the aircraft's left or right, not its drift direction.
- **QNH:** local simulator weather pressure, independent of your cockpit altimeter setting.
- **OAT:** ambient air temperature at the aircraft's current flight altitude.
- **Icing symbols:** upper-left carburettor Venturi and upper-right airframe snowflake. Amber is a temperature-only caution, red indicates monitored simulated ice, grey indicates no monitored indication, and slashed grey indicates missing information. These are simulator advisories, not ice forecasts or real-world flight guidance.

### 4. Move, resize and customise

Drag the gauge outside its two buttons to move it. Drag the lower-right grip to resize; the compass and all lettering scale proportionally. Choose a size suitable for your display.

Open **Plugins → FlyWithLua → FlyWithLua Macros → GA Weather: Settings** to adjust background colour and opacity (48% default), switch QNH between hPa and inHg, or cycle OAT between Celsius, Fahrenheit and both. The frosted-glass effect uses a translucent gradient rather than scenery blur.

Other macros:

- **GA Weather: Show / hide** — toggle visibility.
- **GA Weather: Reset position** — recover an off-screen gauge.

Optional joystick or keyboard commands: `universal_ga/weather/toggle` and `universal_ga/weather/settings`.

Display choices, geometry, colour, opacity and units save automatically to `Universal_GA_Weather_Gauge.ini` beside the Lua script. To reset all preferences, close X-Plane and remove only this gauge's .ini, .ini.bak and .ini.tmp files if present. To uninstall, remove its Lua script and own preference files, then reload scripts.

## Compatibility and release status

Designed for X-Plane 12 and FlyWithLua NG+ in normal 2D in-simulator windows. VR and OS pop-out windows are not implemented. Manual and real weather both use the aircraft-local simulator conditions. Aircraft with custom avionics may not mirror all heading/course selections into the native datarefs.

v0.5.1 was confirmed working in X-Plane by the maintainer on 1 January 2027. Lua syntax and 2,880 representative mock geometry/rendering cases passed. Further aircraft-specific, cross-platform and endurance testing is welcome. See [testing checklist](TESTING.md), [changelog](CHANGELOG.md) and [build validation](BUILD_VALIDATION.md).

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

Uses aircraft-local weather rather than regional layer arrays. Values are read on every gauge redraw. Manual weather works as well as X-Plane real weather. No simulator state is written. Invalid readings are shown as dashes, and missing heading/wind arrows are omitted. There is no independent weather quality or stale-data flag provided by the weather datarefs.

## Feedback

Please open a GitHub issue with X-Plane and FlyWithLua versions, OS, aircraft, a screenshot and relevant FlyWithLua or X-Plane log excerpts. Remove private paths or personal data. Suggestions and test results are welcome; pull requests are encouraged subject to the repository's licence.

No third-party code, images or assets redistributed. X-Plane and FlyWithLua are separate projects.
