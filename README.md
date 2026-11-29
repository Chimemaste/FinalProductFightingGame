# FinalProductFightingGame

A 2D fighting game built with **Godot 4**.

**▶ [Watch the gameplay recording](FinalProductFightingGame.mp4)**

## Run the game

The playable Windows build is attached to the
[latest release](https://github.com/Chimemaste/FinalProductFightingGame/releases/latest).
Download `2DFightingGame.exe` and run it — no installation needed.

## Open the source

1. Install [Godot 4.x](https://godotengine.org/download).
2. Import `project.godot` via *Project → Import*.
3. Press **F5** to run. The main scene is `scenes/main/main_menu.tscn`.

## Project layout

| Path | Contents |
| --- | --- |
| `scenes/` | Godot scenes, starting at `main/main_menu.tscn` |
| `scripts/` | GDScript — game logic, fighter behaviour, autoloads |
| `fighters/` | Fighter definitions |
| `assets/` | Sprites, spritesheets, music |
| `addons/` | Godot editor plugins |
| `export_presets.cfg` | Windows Desktop export configuration |
| `FinalProductFightingGame.mp4` | Gameplay recording |

## Building

Exported binaries (`*.exe`, `*.pck`) are gitignored — they're published as release
assets instead. To build, use *Project → Export → Windows Desktop*.

## Credit

Built with [Godot Engine](https://godotengine.org/) 4.x.
