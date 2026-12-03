# The Last Light

Playable Godot 4 prototype built from `The_Last_Light_Game_Plan_and_Godot_Blueprint.pdf`.

Open this folder as a Godot 4 project and run `main.tscn` (or press F6/F5). The project uses procedural geometry and materials, so it does not need an external asset pack.

Controls:

- `WASD` move, mouse look (arrow keys also move the camera)
- `E` interact / pick up / inspect
- `F` flashlight
- `Shift` run, `Ctrl` crouch
- `Tab` inventory, `Esc` pause

Playtest route:

1. Level 1: collect the Storage key, read the records, enter `2413`, activate switches `2-1-3`, collect Memory 1, then use the ward exit.
2. Level 2: solve generator `1-3-2`, set valves A/B/C to `2/3/1`, collect both fuses, enter control code `8174`, collect Memory 2, then use the elevator.
3. Level 3: solve the archive sequence `3-1-4-2`, camera code `5312`, specimen sequence `2-4-1`, collect Memory 3, then use the final machine.
4. Collect all five documents to reveal the secret ending choice. Otherwise choose the escape or loop ending.

The save file is written by the autoload `SaveManager` to `user://the_last_light_save.cfg` at major puzzle, collectible, pause-save, and level-transition checkpoints.
