# Gyre's yardstick: an action RPG

Gyre is judged by one game: a 3D action RPG in the style of Path of Exile 2, seen from above, with a hero fighting crowds of
monsters through dark dungeons. This spec states that game as seven playable milestones. Each one is an example that can be run, with a
bar it passes or fails. An example is never a recreation of that game: its levels, characters and art are its own.

Each milestone's new API is written as members and doc comments and agreed before its code, as the renderer's was (RENDERER.md). A
change to the renderer or the platform is written as a proposal first.

## 1. The targets

The game ships on two targets, and every milestone passes on both:

- **Native:** the desktop build.
- **Web:** a page in Chrome, or a browser built on Chromium as Chrome is (Edge, Brave). Other browsers aren't a target yet.

Each target is checked on two machines:

- **The desk machine:** 60 frames a second, every frame.
- **A mid laptop with an integrated GPU:** the milestone's stated budget. This is the player the web build is for.

The aim is 60 frames a second everywhere. The web may drop to 30 when a milestone's measurements show 60 can't be held there, decided
per milestone from its numbers. At 30 the frame's budget doubles to 33.3 ms, and the fixed steps stay at 60 a second, two in each
frame. Phones aren't a target yet. When they are, 30 frames a second is the bar.

A frame's budget is 16.7 ms at 60 frames a second. The game's share is split roughly as follows, read from `Application.performance`:

| Part | Budget at 60 frames a second |
| --- | --- |
| Physics (`physicsTime`) | 4 ms |
| Animation and skins (`animationTime`, `skinningTime`) | 3 ms |
| Drawing on the CPU (`drawTime`) | 4 ms |
| The game's own code (`updateTime`) | 2 ms |
| Spare, for the browser and the GPU's wait | 3.7 ms |

A milestone passes when its example holds the budget over a timed run (tools/run_crowd.py's way: warm up, then time 600 frames, and
report the mean and the 95th percentile). A run that only holds the mean doesn't pass.

## 2. The milestones

### M1. One room, one hero

The hero moves through a small room of walls, steps and ramps. The player moves it two ways, as the target game does:

- **Click to move:** the hero walks to the place clicked, around the room's walls.
- **WASD with the cursor aimed:** the keys move the hero relative to the camera, and the hero faces the cursor's place on the ground. It
  strafes and walks backwards when the cursor is to its side or behind it. Attacks are aimed at the cursor and play on the upper body
  while the legs keep walking.

The camera follows from above. The hero has idle, walk (forward, back, left and right), run, attack and hit clips.

What Gyre has: the level's mesh collision, `Body3d` with steps and slopes, `Layer3d.pickRay` for the cursor's place, the camera, and
animation layers with bone masks and crossfades (`AnimationLayer3d`).

What Gyre needs:

- A 2D blend space: the walk clips blended by the angle between moving and facing, and by speed.
- Animation events: a named time in a clip (a footstep, the moment an attack hits).
- A character with directional walk clips.

Passes when: the hero never sticks on a wall or a step, the feet don't visibly slide while strafing or walking backwards, an attack hits
at its event's time, and the example's size and frame time are recorded.

### M2. A pack fight

A pack of 50 monsters finds the hero through the room, surrounds it, fights and dies. A death leaves a burst of particles.

What Gyre needs:

- A nav mesh built from the level, and paths found on it.
- Steering: monsters follow their paths and keep apart, without walking through walls or each other.
- Hits: an attack's shape (a swing's arc, a projectile) finding the monsters it touches, as `Layer3d.findColliders` does.
- Root motion, for attacks and lunges that move a monster as the clip does.
- An animation state machine, so a monster's idle, walk, attack, hit and death follow from its state.

Passes when: 50 monsters hold 60 frames a second on the desk machine's page, none walks through a wall, and paths go around other
monsters rather than into them.

### M3. The horde

300 to 600 monsters on the screen at once, the target game's big fights.

What Gyre needs: the physics, the animation and the skins fast enough for the count. Moving the physics to a worker or thread is decided by
measurement, written as a proposal first.

Passes when: 300 monsters keep physics, animation and skins within their budgets on the desk machine's page, and 600 hold 60 frames a
second on the desk machine natively. The laptop's figure at 300 is recorded and given a bar.

### M4. It looks like a dungeon

Torches along the walls, spell lights that move, blood and scorch marks on the floor, and a glow on the bright things.

What Gyre needs:

- Many lights: clustered forward lighting, each pixel lit by the lights near it rather than each draw by its 8 strongest. A scene's
  light budget, and a quality setting.
- Normal maps.
- Decals: a texture projected onto the level.
- Post effects: bloom and color grading.
- Richer particles: textured and animated particles, and trails.

Passes when: 64 lights in view, 4 of them casting shadows, hold the budget on the laptop.

### M5. Loot and UI

Monsters drop items, each labelled on the ground. The player picks them up into an inventory grid. The screen has health and mana
globes and a skill bar.

What Gyre needs: labels placed at a 3D place on the screen, and kept apart so they don't overlap. An inventory grid with drag and drop.
The globes and the skill bar from the UI's existing parts.

Passes when: 200 labels on the screen cost no frame over budget, and every text is readable at every size the UI scales to.

### M6. A level, not a room

Areas joined into a level, loaded while the player walks, and a save that restores the hero, the inventory and the area.

What Gyre needs: areas loaded in the background, nav tiles joined as they load, and a save's data written and read.

Passes when: walking between areas never costs a frame over budget, and a saved game restores as it was.

### M7. Two players

Two players fight through the same level together, each in their own browser.

What Gyre needs: networking, as its own library. The fixed steps and the collision stay deterministic across targets, as they are
now.

Passes when: two clients stay in step at an agreed latency, and a client on a page and one running natively agree.

## 3. The order

The milestones are built in their order. Animation and the nav mesh come before the lighting, because M1 and M2 can't be played
without them. M3's measuring continues alongside M1 and M2, as the crowd's numbers are already being reduced.

## 4. Questions

1. The character: a model with directional walk clips, made or sourced, whose licence allows it in the repository.
2. The laptop: which machine, and its budget for M3 and M4.
3. The phone: whether it becomes a target before M7.
