# Project 61 visual prototype 0.2.3

This is a small, playable Godot test of the rules in [Core Game Design & First Demo](https://docs.google.com/document/d/1SRqZuSBEgppGd8ECWRZg39sLp8Skvqvn3fe9dnYujzU/edit). Version 0.2.3 replaces the protagonist, clerk, street material, building, and tapestry art using the supplied visual references. The collision and time-travel fixes from 0.2.2 remain in place. This is an art playtest build, with no developed storyline.

## Download the playable prototype

| Platform | Playable build |
| --- | --- |
| Windows (x86-64) | **[Download ZIP](https://github.com/mudia-OE/project-61-prototype/releases/download/v0.2.3/Project61-Windows-v0.2.3.zip)** |
| macOS (10.15+) | **[Download ZIP](https://github.com/mudia-OE/project-61-prototype/releases/download/v0.2.3/Project61-macOS-v0.2.3.zip)** |

[Release notes](https://github.com/mudia-OE/project-61-prototype/releases/tag/v0.2.3)

**Windows:** Extract the whole ZIP, then run `Project61.exe`. Keep `Project61.pck` beside it. Godot is not required. The build is unsigned, so Windows may show a publisher warning.

**macOS:** Download the ZIP again if you have an earlier 0.2.3 copy, unzip it, then open `Project61-v0.2.3.app`. Godot is not required. The app has a valid ad hoc signature but is not Apple notarized. If macOS blocks it, try opening it once, then go to **System Settings → Privacy & Security** and choose **Open Anyway** for Project61. If you still see “damaged,” delete the old extracted app and unzip the new download before trying again.

Both downloads are available from this public repository without GitHub sign-in.

## Setup

To run or edit the source, use **Godot 4.7.2 stable** (`.godot-version`). Open `project.godot` and press F6 or F5. The project targets desktop and uses the Compatibility renderer. No external assets or plugins are required.

The new character atlases display as 32 × 48 protagonist frames. The street uses 32 × 32 tiles sampled from past and present material atlases, with integer viewport scaling and nearest texture filtering. See [the art pass notes](docs/art-v0.2.3.md) for the new assets and their current limits. The older generated PNGs and `tools/generate_art.py` remain as the 0.2 baseline; the 0.2.3 atlases are separate checked-in assets.

## Play

- WASD or arrows: move. E: inspect or talk. J: journal. Esc: pause.
- F5: save. F9: load. R twice within three seconds: restart.
- Walk into the genuine purple emblem to switch bodies. The similar emblem is an inert replica. No button is required.
- In the past, talk to the clerk by the central building and press 1 to preserve the register. Return through the artifact to see the altered present. You can also ignore the clerk until the 90-minute deadline.
- Inspect the central building in the present. The journal records what you learned, without explaining the causal link for you.

The clock advances one game minute per real second, beginning at 08:00. Each body keeps its own position and inventory. While one body is controlled, the other follows an independent waypoint routine in its own era, moving around the street's walls. Returning places the player at that body's current location. Saves are versioned JSON in Godot's `user://` directory; 0.2 saves migrate on load.

## Checks

Run `godot --headless --path . -s res://tests/test_registry_collision.gd` for the registry and clerk collision checks. Run `godot --headless --path . -s res://tests/test_time_travel_021.gd` for the eight autonomy and time-travel regression checks. Run `godot --headless --path . -s res://tests/test_prototype.gd` for existing transition, consequence, knowledge, art-loading, and save checks. See [the 0.2.1 regression report](docs/regression-v0.2.1.md).

## Repository

The source tree excludes `.godot/` caches, intermediate files, and build exports. The `main` branch should stay runnable. Collaborator access and the two-person task split remain team setup decisions.
