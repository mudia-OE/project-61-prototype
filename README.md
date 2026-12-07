# Project 61 mechanics prototype

This is a small, playable Godot test of the rules in [Core Game Design & First Demo](https://docs.google.com/document/d/1SRqZuSBEgppGd8ECWRZg39sLp8Skvqvn3fe9dnYujzU/edit). It uses placeholders and one consequence, with no developed storyline.

## Setup

Use **Godot 4.7.2 stable** (`.godot-version`). Open `project.godot` and press F6 or F5. The project targets desktop and uses the Compatibility renderer. No external assets or plugins are required.

## Play

- WASD or arrows: move. E: inspect or talk. J: journal. Esc: pause.
- F5: save. F9: load. R twice within three seconds: restart.
- Walk into the genuine purple emblem to switch bodies. The similar emblem is an inert replica. No button is required.
- In the past, talk to the clerk by the central building and press 1 to preserve the register. Return through the artifact to see the altered present. You can also ignore the clerk until the 90-minute deadline.
- Inspect the central building in the present. The journal records what you learned, without explaining the causal link for you.

The clock advances one game minute per real second, beginning at 08:00. Each body keeps its own position and inventory. Saves are versioned JSON in Godot's `user://` directory.

## Checks

Run `godot --headless --path . -s res://tests/test_prototype.gd` for transition, consequence, knowledge, and save checks.

## Repository

The source tree excludes `.godot/` caches and `exports/` builds. The `main` branch should stay runnable. The GitHub repository owner, collaborator access, and two-person task split remain team setup decisions.
