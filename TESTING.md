# Simulator acceptance checklist — v0.5.2

Static Lua 5.3 syntax validation PASS; original mock regression PASS, including 1,440 representative wind-label geometry cases. New orientation/source rendering regression PASS (1,440 complete draw cases). Maintainer confirmed successful simulator operation of v0.5.2 on 1 January 2027. The detailed checklist remains available for independent, aircraft-specific and cross-platform testing.

1. Launch X-Plane 12 in a default aircraft with current FlyWithLua NG+; verify the gauge loads and no Lua quarantine or relevant errors appear.
2. Set manual wind from 090° true, 19 kt. Compare local wind to DataRefTool if installed (the simulated effective wind may differ from the manually selected regional wind). Cyan tail must lie at E and point toward the centre. With 090° heading, expect 19 kt headwind; 270° heading, 19 kt tailwind; 000° heading, 19 kt crosswind R; 180° heading, 19 kt crosswind L (allow for effective wind variations).
   - Verify cyan total speed in knots is shown beside the pointer, stays upright, and avoids the rose labels and aircraft symbol as wind direction changes. Compare with native X-Plane atmosphere output.
3. Turn aircraft north, east, south and west. Compare magenta heading bug to actual true heading. Verify the header reads NORTH TRUE in TN mode, HDG TRUE in HDG mode, and TN FALLBACK if heading is unavailable in HDG mode. In TN mode the aircraft and magenta bug rotate, fixed rose. In HDG mode the aircraft and magenta bug stay upright and the rose/wind turn relative to actual heading. Check 359° → 000° and back. Switch AP HDG and CRS: only amber marker should follow selected heading or pilot HSI OBS. Compare DataRefTool outputs and true/magnetic conversion, including NAV1/NAV2/GPS source changes. Test coincident markers, missing refs, both modes at all window sizes and after restart. Check wind speed upright and clear.
4. Set a known pressure, e.g. 1013.2 hPa; verify the gauge matches the local qnh_pas dataref divided by 100. Turn the cockpit BARO control; QNH must not change merely because the altimeter setting changes.
5. Compare OAT to the dataref at two altitudes. Verify Celsius and Fahrenheit conversion. Test a calm or near-calm wind.
6. Drag the gauge, then resize using the bottom-right grip, including narrow and wide aspect ratios. It should maintain circular geometry and consistent, legible proportional text thickness; extreme sizes will necessarily limit legibility. Confirm that all text renders, including the total wind label, at small and large sizes. The v0.3 line renderer is restored after v0.4 failed to display text on the simulator.
7. Change opacity and RGB; test 48% default, 20% and 95% against cockpit background. The native driver must show actual alpha compositing; the background is translucent rather than optically blurred. Test real weather as well as manual weather.
8. Reload all scripts; confirm settings and last visible geometry were preserved. Test hide/show macro, command and reset position. Toggle and adjust repeatedly.
9. Check with another GA aircraft and, if possible, Windows, macOS and Linux. Report any FPS impact, errors or interaction problems. VR/OS pop-out is outside v0.5.2 scope.
10. Switch QNH between hPa and inHg (1013.25 hPa = 29.92 inHg); cycle OAT both/C/F; reload and confirm persistence.
11. Verify icing symbols: dry/non-icing temperature, cold conditions, carburetted vs injected aircraft, and actual wing/tail or carb ice accumulation if simulated. Check unavailable ref handling. Amber is only a temperature advisory.
12. Verify existing EHSI/telemetry scripts and aircraft systems are unaffected.

## Repeat mock validation

From repository root, with Lua 5.3 or compatible Lua installed:

```sh
TMP=$(mktemp -d)
UGWX_TEST_DIR="$TMP" lua tests/mock_test.lua .
rm -rf "$TMP"
```

The mocks do not reproduce X-Plane's plugin execution, rendering or mouse handling. In a TeX Live environment, `texlua` works in place of `lua`.


## v0.5.2 hidden title tribute

Triple-click the GA WEATHER title within roughly two seconds; the temporary aurora inscription replaces the title for approximately five seconds. Verify all other markings remain unchanged. Drag the title, click other controls, resize, hide/show and verify these never trigger the inscription. Check both dark and light tints and both orientation modes.
