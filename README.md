# December Game Jam

A 2D horror game set in a school at midnight. A student sneaks in to steal tomorrow's exam papers and has to find a way out while Kuchisake-onna hunts her. The two-day jam theme is **LATE**. See [story.txt](story.txt) for the current story in order.

## Run the prototype

1. Install Godot 4.7.2 and import `project.godot`.
2. Press **F5** to start. Use **WASD** or the **arrow keys** to move.
3. Move close to a marked door and press **E** to open it, then step through to see the illustrated room. **Files** and **Inventory** each open six equal slots. **Pause** and **Resume** control the game, and **Back to Floor** returns you to the same hallway.
4. Walk onto the stairs at either upper end of the U. Take the right lane to go up and the left lane to go down. You arrive on the opposite side of the stairs on the destination floor.

The prototype includes three connected hallway floors, a trailing camera, collision walls, and animated room doors. Both characters have four-direction animations and sort front to back. Konna follows more slowly and goes around the courtyard. The story sequence, item effects, and minigames are planned. The test HUD shows placeholder stats and empty slots. The teacher's lounge shares the teacher's office image for now.

## Map and view requirements

- **Opening** starts at the main gate and shows the locker hall as an illustrated scene before handing control to the player in the ground-floor hallway.
- **Hallway mode** uses top-down, gravity-free movement in the U-shaped corridors. Use the floor plans for walls, stairs, and door placement. Stairs at the upper ends of the U connect the ground and first floors. Keep the player and ghost colliding with hallway walls.
- **Room mode** uses illustrated stills, clickable hotspots, narration, and alternate angles where the room needs them. Exiting a room returns the player to its hallway door.
- **Ground floor** includes the locker hall by the main gate, the principal's office on the left, the library on the right, and two classrooms.
- **First floor** includes the teacher's office, infirmary, two classrooms, and the teacher's lounge, storage room, and bathroom along the bottom side above the locker hall.
- **Rooftop** has an edge where the ladder from first-floor storage can be placed.
- Original map sketches are named `grnd.png`, `first.png`, and `roof.png` under `Assets/Floor plans`. The layout now uses the former common room for storage.

## Gameplay requirements

- **Story progression.** The teacher's office starts locked. The principal's office holds the keys. Taking them leads to the scripted hallway stab, the library breathing tutorial and prayer beads, and the infirmary bandages. The keypad sequence is found in the teacher's lounge. Record the exam papers in Files after opening the vault.
- **Ghost.** Kuchisake-onna pursues the player through the hallways and deals damage on contact. In rooms, allow scripted visits and configurable triggers for sightings, noise, and time spent inside. During a visit, the player must hide and steady her breathing to avoid being found. The revised list of guaranteed room encounters is pending.
- **Health and Sanity.** Bandages restore Health and prayer beads restore Sanity. Both supplies are limited and usable only while hiding. Keep supply counts, noise chances, room timers, and difficulty in tunable data. Lower Sanity makes minigames harder.
- **Recovery and hiding.** Use timed arrow prompts for bandages and prayer beads. Correct inputs fill progress, incorrect inputs lower it, and exhausting progress wastes the item. The separate breathing minigame uses a simple rhythm and readable feedback. Failure lets the ghost find the player.
- **Gate and escapes.** After retrieving the papers, the player searches four classrooms for a paper clip. Picking the gate lock reveals the exterior bolt. The planned window exit is over the bushes in the room now used for storage. The other exit uses a ladder carried from first-floor storage to the rooftop. Give lockpicking, window breaking, and ladder placement their own keyboard minigames.
- **Endings and checkpoints.** Plan one successful ending per escape route and a final capture ending. The earlier defaults were a final bad ending for capture during escape, checkpoint recovery at zero Health outside that ending, and maximum minigame difficulty at zero Sanity. Confirm the final trigger and checkpoint locations against the revised story before implementing them.

## UI, art, and delivery

- Target a scaled **1280 × 720** layout with black-and-white dithering, rough borders, and small red accents.
- Keep the large illustrated room view on the left with narration underneath. Put the six-slot Files or Inventory panel above the right-side portrait and Health and Sanity bars. Leave the upper panel blank until a tab opens, and place Pause at the top right.
- Use GDScript and Godot 4 scene conventions. Keep rooms, props, and gameplay systems modular, and let the team swap art without rewriting behavior.
- Store scenes and gameplay scripts in `Scenes/`. Art lives in `Assets/`, including `Backgrounds/`, `Sprites/`, `Tiles/`, `Player/`, and `Reference/`. The bundled GUT and Godot MCP development tools live in `addons/`.
- Prioritize a playable route from entrance through the two escape outcomes. Deliver a Windows executable for itch.io. A web export is optional.
