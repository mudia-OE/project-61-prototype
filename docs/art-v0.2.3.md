# Visual prototype 0.2.3 art pass

The four supplied images were used as visual references. The three character sheets established the younger protagonist, older protagonist, and registry clerk. The split street image established the shared street's warm historical materials and cool institutional present. The reference files were not added to the repository.

## Integrated assets

- `assets/characters/young_atlas_v03.png`: transparent 4 × 4 directional and walk-pose atlas.
- `assets/characters/old_atlas_v03.png`: matching older protagonist atlas with gray hair, stooped silhouette, and cane.
- `assets/characters/clerk_atlas_v03.png`: registry clerk with glasses, bun, vest, and ledger.
- `assets/tiles/past_atlas_v03.png`: stone, cobbles, grass, timber and limestone walls, terracotta roof, arched window and door, soil, and trim.
- `assets/tiles/present_atlas_v03.png`: cracked concrete, wet cobbles, weeds, institutional walls, slate roof, barred window, metal door, gravel, and trim in the same tile order.
- `assets/props/caste_i_tapestry_atlas_v03.png`: genuine and replica cloth tapestries with the purple emblem.

These bitmaps were produced with the built-in image generation tool from the corresponding reference image. The character prompts requested the same identity and costume, a strict 4 × 4 grid (down, left, right, up; idle plus three walking poses), genuine transparent background, and crisp pixel edges. The environment prompts requested a matching strict 3 × 3 atlas for each era in the order above, using the warm left and cool right reference halves. The tapestry prompt requested a two-panel genuine and faded replica atlas with transparent surroundings and no artificial glow.

Godot samples the character regions into 32 × 48 display frames and the environment regions into 32 × 32 map tiles. The map layout and collision geometry remain the same.

## Playtest limits

The old street props remain in use. Generated replacement prop sheets retained pale backgrounds, so they were not integrated. The UI is also unchanged. The new art should be judged in a local gameplay window for character readability, sprite cropping, tile repetition, tapestry visibility, and both eras before visual acceptance.
