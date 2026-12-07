# Visual Prototype 0.2

The 7 December 2026 design direction is a grounded, atmospheric 2D top-down pixel-art street block. The past is warmer and earthier; the present is cooler and darker. The protagonist remains 32 × 48 pixels at both ages. The genuine artifact is a tapestry with a purple Caste I emblem. The replica carries the same recognizable motif but has no trigger.

## Art test set

| Area | Assets |
| --- | --- |
| Protagonist | Young and old 32 × 48 sprite sheets; four directions, one idle and two walk frames each |
| NPC | Clerk placeholder sprite with ledger and distinct green outfit |
| Environment | Nine 32 × 32 tile types per era: pavement, road, grass, wall, roof, window, door, soil, trim |
| Props | Bench, lamp, sign, crate, plant, desk in both era palettes |
| Identity | Genuine tapestry and inert replica with the purple diamond emblem |

The same street geometry, clock tower, junction, and registry stand appear in both eras. Materials, signage, wear, vegetation, light color, and the historical decision's altered archive make the change readable. Props are visual only and preserve the prototype's collision routes. The artifact has no glow, prompt, or map marker.

## Integration

- `tools/generate_art.py` produces every PNG in `assets/` from original pixel shapes. No reference image is copied into the game.
- Godot loads the PNGs directly. The root canvas and character sprites use nearest filtering; the viewport uses integer scaling.
- The time jump uses a restrained purple overlay that fades in under half a second. It does not change transition rules.
- UI frames provide a clear clock, control hint, dialogue message, and journal observations.

## Verification

Run `godot --headless --path . -s res://tests/test_prototype.gd`. This checks automatic travel, arrival at the other body, no repeated overlap jump, re-entry, the inert replica, the historical consequence, artifact relocation, knowledge retention, era-specific inventory, missed-deadline baseline, and save/reload. The macOS export was also launched in headless mode. Visual readability should be judged in a local window on the team's display before expanding this test kit.

## Provenance

All PNGs in this repository are generated specifically for this prototype by the included script. The game contains no copied reference art, third-party fonts, or sound. Godot is distributed under the MIT license; see its official license information for engine attribution requirements when distributing builds.
