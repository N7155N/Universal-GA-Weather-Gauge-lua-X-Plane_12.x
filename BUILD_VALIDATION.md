# v0.5.0 Community beta — build validation
- Source: frozen v0.4.2 standalone release from this project; original Lua included in rollback/ (SHA-256 below).
- Only scope: selectable compass orientation, selected heading/course read-only inputs and display, two persisted preferences and two scalable clickable controls. Existing weather calculations, icing, typography, window geometry and pressure/temperature controls retained.
- Native XP12 inputs: true_psi, mag_psi, heading_dial_deg_mag_pilot, HSI_source_select_pilot, hsi_obs_deg_mag_pilot. Magnetic selected values become true using (selected + actual true − actual magnetic) modulo 360. No dataref writes. Pilot HSI OBS is not GPS DTK. Third-party aircraft may not expose native values correctly.
- Lua 5.3 syntax PASS; existing mock suite PASS; 1,440 wind-label cases PASS; 1,440 full heading/mode/source draw cases PASS, including actual bug, arrow, selected marker and original aircraft geometry. Scaled click tests across five sizes, missing inputs, positive/negative variation and preference reload PASS.
- Actual FlyWithLua/X-Plane runtime, rendering, source synchronization and FPS are not simulator-tested. Public beta only. LAB installation and rollback instructions included.
- Original internal callback IDs preserved, never install two versions simultaneously.
7dda4641ad4745b0b499d1155f765086834dc2da8f465f9ab34e3a99e03d1b16  rollback/Universal_GA_Weather_Gauge_v0.4.2.lua
5362172f6068f794ca39db06c1fa0f6a25a42abb3ccdfb66ab48cbcc011fcee7  Universal_GA_Weather_Gauge_v0.5.0.lua
