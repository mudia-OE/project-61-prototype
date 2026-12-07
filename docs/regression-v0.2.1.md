# Version 0.2.1 time-travel regression

Automated with Godot 4.7.2 on macOS using `tests/test_time_travel_021.gd`.

| Acceptance check | Result |
| --- | --- |
| Inactive body continues moving | Pass |
| Younger and older bodies use independent waypoint routines | Pass |
| Extended return arrives at receiving body's updated location | Pass |
| Immediate return does not bounce; leaving and re-entering works | Pass |
| Autonomous route avoids and navigates around a wall | Pass |
| Pause stops autonomous movement and clock | Pass |
| Save/reload preserves positions and waypoint progress | Pass |
| Historical decision still alters the present and survives reload | Pass |

The original prototype integration test also passes after updating its arrival assertions for autonomous movement. It covers genuine and replica artifacts, inventory separation, knowledge, historical consequence and artifact relocation, deadline baseline, and save/reload.

These are automated mechanics checks. The 0.2 visual playtest findings about gait, proportions, environment detail, interface, and era contrast still need a separate visual acceptance pass.
