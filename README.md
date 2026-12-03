# Wind Pass

A downhill longboard game on a mountain pass at sunset. Real physics, handbrake slides and drifts, a 2.4 km road with hairpin turns.

No downloaded assets: the road, terrain, trees, rider and board are all generated from code (Blender Python), and the game runs in Godot 4.7.

![Wind Pass](video/anh_bia.png)

## Play

- **In the browser:** https://tachmade.github.io/windpass/
- **On Windows:** install Godot 4.7, then double-click `CHOI_GAME.bat`.

| Key | Action |
|---|---|
| `A`/`D` or `←`/`→` | Carve |
| `W`, `↑` or `Shift` | Tuck (faster, harder to turn; pushes when slow) |
| `Space` going straight | Handbrake slide |
| `Space` + turn | Drift |
| `S` or `↓` | Stand up to slow down |
| `R` | Back to last checkpoint |
| `Esc` | Pause |

## Project layout

- `blender/` – Python scripts that build the map, trees, character and sounds (`LAM_LAI_TAI_NGUYEN.bat` rebuilds everything).
- `godot/` – the Godot project (scripts, shaders, exported assets).

Built with Blender · Godot · Claude.
