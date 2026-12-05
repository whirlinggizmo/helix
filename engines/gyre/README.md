# Gyre

Gyre is helix's retained engine. An application is a set of scenes, each a tree of 3D nodes and a tree of UI nodes, played by a
loop that the engine owns. Gyre is a sibling of helix-raylib. It is built on helix's libraries (math, geometry, services, tweens),
not on helix-raylib.

_Note that this is a draft API: types and doc comments, without an implementation. It is agreed before any of it is built._

## What exists

| Part | Types |
| --- | --- |
| The application | `Application`, `ApplicationOptions`, `Scene`, `SceneTransition`, `Resources`, `TextResource` |
| 3D nodes | `Node3D`, `ModelNode3D`, `MeshNode3D`, `SpriteNode3D`, `ParticleEmitter3D`, `CameraNode3D` |
| Lights | `DirectionalLight3D`, `HemisphereLight` |
| Surfaces | `Material3D`, `BlendMode` |
| Animation | `Rig3D`, `AnimationLayer3D`, `PlayState` |
| UI | `UiNode`, `UiAnchor`, `UiPanel`, `UiSkin`, `UiLabel`, `UiImage`, `UiBar`, `UiButton`, `UiSlider`, `UiStick` |

Used unchanged, from helix's libraries: `Actions` (input), `Audio`, `Sound`, `Group`, `Saves`, `Screen`, `Config`, `Time`, `Tweens`,
`Random`, `Model3D`, `Image`, `Font2D`, `Mesh3D`, `Aabb2D`, `Aabb3D`, `Shader`, and the math types.

## The choices this draft makes

- **A node for each thing, batched by the engine.** Nodes with the same model or mesh are instanced, skeletons are posed in flat arrays,
  and particles of one kind are one emitter. Batches aren't written by the application.
- **Haxe objects, released with `dispose`.** Handles aren't used inside the engine.
- **The application's state resides in the scene's fields, not in nodes.** The nodes are what's drawn.
- **The loop is owned by the engine.** A scene's `load`, `enter`, `fixedUpdate`, `update` and `exit` are called by it.
- **The application is suspended, and a single thing is paused.** Every suspendable voice, animation, emitter, tween and timer is
  stopped at once by `Application.suspended`. The application is also suspended while its window is hidden. The time that passes
  while suspended is discarded.
- **Input is read through actions.** The same actions are set by keys, gamepads and the on-screen stick (`UiStick`).
- **The UI is a tree of retained nodes,** anchored to the window's edges, with nine-slice skins. A button's press is delivered to its `onPress`.
- **Assets, resources and objects.** An asset is a file the application ships. A resource is the shared data loaded from an asset,
  one for each path. An object, such as a node or a voice, uses resources. A resource is requested at any time from `Resources`, and
  is usable while it loads. It is released once a current scene hasn't requested it and an object doesn't use it.
- **A call that returns a value object or an array accepts an optional out, last.** A value read back often is a property set in
  place (`transform`, `followOffset`).
- **It is an application, not a game.** The engine is also suited to a viewer, a tool or an editor. "Game" is used only when the
  application is an actual game.

## Open points

1. **An application's shader.** A shader that provides a `surface` function is accepted by `Material3D`, and is lit, skinned and
   instanced by the engine. How it is written and compiled (through `helix.services.shaders`) is undecided.
2. **The resource registry.** `Resources` is the application's view of the registry that helix's ROADMAP plans in the services: one
   resource for each path, counted, usable while it loads, replaced in place. The registry doesn't exist yet. The services'
   `Model3D`, `Sound`, `Image` and `Font2D` would have to permit a placeholder state.
3. **What Gyre draws through.** helix-raylib draws through the platform directly, and parts of that code would be shared by Gyre's
   renderer. They are extracted into a library once Gyre requires them, not designed ahead.
4. **Collision.** Wardens is played without physics: walls clamp, and enemies are pushed apart by the application's own code. The
   physics interface over arcade bodies, Box2D and Jolt is a later slice.
5. **2D.** Sprites, sprite clips, Tiled maps and a 2D camera are the second slice.
6. **Suspendable voices and tweens.** A `suspendable` flag is required on the services' `Voice` and on the tweens' `Tween`, which is
   a change to those libraries.
7. **Orientation.** For the application to be suspended while a phone is held against its orientation, the orientation has to be
   declared. That is deferred until the phone slice.
8. **A bare `Bool` for `loop`.** `AnimationLayer3D.play` accepts `loop:Bool`, as the services' `Audio.play` does. An enum is
   preferred elsewhere, and both would change together.
9. **Code hot reload.** It is provided by hotreload-hx for now. A changed asset's resource is replaced in place by `Resources`.
