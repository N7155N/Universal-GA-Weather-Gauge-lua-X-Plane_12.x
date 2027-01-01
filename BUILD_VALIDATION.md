# v0.5.1 — Community release
Baseline: v0.5.0 published beta (f55fb7910694f1aa468a06023f2a27f54d6a9e87), preserved in rollback/.
Change: header reads NORTH TRUE when fixed north-up, HDG TRUE when heading-up, and retains TN FALLBACK when actual heading is unavailable in HDG mode. Source comparison confirms only this display line and version strings changed.
Lua 5.3 syntax and full existing regression suite passed, including 1,440 wind label cases, 1,440 heading/mode/source draw cases and settings/mouse checks. Font design width of NORTH TRUE is about 61 units within the 76-unit space between the buttons. Simulator acceptance: maintainer reported v0.5.1 works perfectly on 1 January 2027. Detailed per-check logs and cross-platform/endurance verification were not supplied.
No changes to heading/course conversions, wind acquisition, geometry, datarefs, configuration keys, callbacks or source selection. Published at the maintainer’s request; prior beta branch and rollback source retained. No LIVE installation modified.
5362172f6068f794ca39db06c1fa0f6a25a42abb3ccdfb66ab48cbcc011fcee7  rollback/Universal_GA_Weather_Gauge_v0.5.0.lua
61b5955e8d5a18a943a73d26bb08767bc234dcf14cbec9fd3f938c7455ad1d0c  Universal_GA_Weather_Gauge_v0.5.1.lua
