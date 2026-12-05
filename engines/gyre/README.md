# Gyre

Gyre is helix's retained engine: a game is a set of scenes, each a tree of 3D nodes and a tree of UI nodes, played by a loop the engine
owns. It is a sibling of helix-raylib, built on helix's libraries (math, geometry, services, tweens), not on helix-raylib.

_Note that this is a draft API: types and doc comments, without an implementation. It is agreed before any of it is built._

## What exists

| Part | Types |
| --- | --- |
| The game | `Game`, `GameOptions`, `Scene`, `SceneTransition`, `Loader` |
| 3D nodes | `Node3D`, `ModelNode3D`, `MeshNode3D`, `SpriteNode3D`, `ParticleEmitter3D`, `CameraNode3D` |
| Lights | `DirectionalLight3D`, `HemisphereLight3D` |
| Surfaces | `Material3D`, `BlendMode` |
| Animation | `Rig3D`, `AnimationLayer3D`, `PlayState` |
| UI | `UiNode`, `UiAnchor`, `UiPanel`, `UiSkin`, `UiLabel`, `UiImage`, `UiBar`, `UiButton`, `UiSlider`, `UiStick` |

Used as they are, from helix's libraries: `Actions` (input), `Audio`, `Sound`, `Group`, `Saves`, `Screen`, `Config`, `Time`,
`Tweens`, `Random`, `Model3D`, `Image`, `Font2D`, `Mesh3D`, `Shader`, and the math types.

## The choices this draft makes

- **A node for each thing, batched by the engine.** Nodes with the same model or mesh are instanced, skeletons are posed in flat arrays,
  and particles of one kind are one emitter. A game doesn't write batches.
- **Haxe objects, released with `dispose`.** Handles aren't used inside the engine.
- **Game state resides in the scene's fields, not in nodes.** The nodes are what's drawn.
- **The engine owns the loop.** A scene's `load`, `enter`, `fixedUpdate`, `update` and `exit` are called by it. `Game.suspended` stops
  every suspendable voice, animation, emitter, tween and timer at once, and the game is also suspended while hidden. The time that
  passes while suspended is discarded.
- **Input is read through actions.** Keys, gamepads and the on-screen stick (`UiStick`) set the same actions.
- **The UI is retained nodes,** anchored to the window's edges, with nine-slice skins. A button's press is delivered to its `onPress`.
- **Assets are loaded in place.** `Loader` returns each asset empty, and it is filled before `enter`.

## Open points

1. **A game's shader.** `Material3D` accepts a shader providing a `surface` function, lit, skinned and instanced by the engine. How it
   is written and compiled (through `helix.services.shaders`) is undecided.
2. **Assets filled in place.** `Loader` returns a services `Model3D`, `Sound`, `Image` and `Font2D` before they are loaded. Those types
   would have to permit an empty state, which is a change to the services.
3. **What Gyre draws through.** helix-raylib draws through the platform directly. Gyre's renderer would share parts of that code. They
   are extracted into a library once Gyre requires them (rule 18 of the constraints), not designed ahead.
4. **Collision.** Wardens is played without physics (walls clamp, enemies push apart in the game's own code). The physics interface
   over arcade bodies, Box2D and Jolt is a later slice.
5. **2D.** Sprites, sprite clips, Tiled maps and a 2D camera are the second slice.
6. **Suspendable voices and tweens.** `Game.suspended` requires a `suspendable` flag on the services' `Voice` and on the tweens'
   `Tween`, which is a change to those libraries.
7. **Orientation.** Suspending the game while a phone is held against the game's orientation requires the game to declare one. That
   is left until the phone slice.
8. **Code hot reload.** Left to hotreload-hx for now; `Loader` reloads assets in place.
