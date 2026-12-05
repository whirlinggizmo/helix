# Gyre

Gyre is helix's retained engine. An application is a set of scenes, each a tree of 3D nodes and a tree of UI nodes, played by a
loop that the engine owns. Gyre is a sibling of helix-raylib. It is built on helix's libraries (math, geometry, services, tweens),
not on helix-raylib.

_Note that this is a draft API: types and doc comments, without an implementation. It is agreed before any of it is built._

## What exists

| Part | Types |
| --- | --- |
| The application | `Application`, `ApplicationOptions`, `Scene`, `SceneTransition`, `Resources`, `TextResource` |
| Nodes | `Node`, `Node3d`, `Model3dInstance`, `Model3dPart`, `Mesh3dInstance`, `SpriteNode3d`, `ParticleEmitter3d`, `CameraNode3d` |
| Lights | `DirectionalLight3d`, `HemisphereLight` |
| Surfaces | `Material3d`, `BlendMode` |
| Animation | `Skeleton3dInstance`, `AnimationLayer3d`, `PlayState` |
| UI | `UiNode`, `UiAnchor`, `UiPanel`, `UiSkin`, `UiLabel`, `UiImage`, `UiBar`, `UiButton`, `UiSlider`, `UiStick` |

Used unchanged, from helix's libraries: `Actions` (input), `Audio`, `Sound`, `Group`, `Saves`, `Screen`, `Config`, `Time`, `Tweens`,
`Random`, `Model3d`, `Skeleton3d`, `Image`, `Font2d`, `Mesh3d`, `Aabb2d`, `Aabb3d`, `Shader`, and the math types.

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
- **A surface shader, as Godot's.** An application's shader is one GLSL function, `surface(inout Surface s)`, that changes the
  surface's albedo, alpha, normal, metallic, roughness and emissive before the engine lights it. An optional `vertex` function changes
  a vertex after the skinning. The engine's skinning, instancing, lighting and output are retained (`Material3d.compileSurface`).
- **Assets, resources and objects.** An asset is a file the application ships. A resource is the shared data loaded from an asset,
  one for each path: a mesh, a texture, a skeleton, a clip, a decoded sound. An object is the application's own, and uses resources.
  A resource is requested at any time from `Resources`, and is usable while it loads. It is released once a current scene hasn't
  requested it and an object doesn't use it.
- **A node is the object.** `Node` contains what every node shares, without a transform. `Node3d` and `UiNode` each add their own.
  A kind is a class on one of them with its own data alone.
- **A resource is loaded, and instances of it are created.** A resource has its plain name, and an instance is that name with
  `Instance` after it: `resources.loadModel3d(path)` returns a `Model3d`, and `new Model3dInstance(model)` places one. The same holds
  for `Mesh3d` and `Mesh3dInstance`, and for `Skeleton3d` and `Skeleton3dInstance`. The services' `Sound` and `Voice` are the same
  pair under older names. An instance owns its list of parts, each a mesh with a material, so a part is replaced on one instance
  without a change to the others.
- **A call that returns a value object or an array accepts an optional out, last.** A value read back often is a property set in
  place (`transform`, `followOffset`).
- **It is an application, not a game.** The engine is also suited to a viewer, a tool or an editor. "Game" is used only when the
  application is an actual game.

## Open points

1. **The resource registry.** `Resources` is the application's view of the registry that helix's ROADMAP plans in the services: one
   resource for each path, counted, usable while it loads, replaced in place. The registry doesn't exist yet. The services'
   `Model3d`, `Sound`, `Image` and `Font2d` would have to permit a placeholder state.
2. **What Gyre draws through.** helix-raylib draws through the platform directly, and parts of that code would be shared by Gyre's
   renderer. They are extracted into a library once Gyre requires them, not designed ahead.
3. **Collision.** Wardens is played without physics: walls clamp, and enemies are pushed apart by the application's own code. The
   physics interface over arcade bodies, Box2d and Jolt is a later slice.
4. **2D.** Sprites, sprite clips, Tiled maps and a 2D camera are the second slice.
5. **Suspendable voices and tweens.** A `suspendable` flag is required on the services' `Voice` and on the tweens' `Tween`, which is
   a change to those libraries.
6. **Orientation.** For the application to be suspended while a phone is held against its orientation, the orientation has to be
   declared. That is deferred until the phone slice.
7. **The camera's, the sprite's and the UI's names.** `CameraNode3d` and `SpriteNode3d` aren't instances of a resource, and helix-geometry
   already has a `Camera3d`. The UI's types are 2D and don't end in their kind.
8. **`Mesh3dInstance` beside `Model3dInstance`.** A model with one part and a mesh instance draw the same thing. One may be removed.
9. **A bare `Bool` for `loop`.** `AnimationLayer3d.play` accepts `loop:Bool`, as the services' `Audio.play` does. An enum is
   preferred elsewhere, and both would change together.
10. **Code hot reload.** It is provided by hotreload-hx for now. A changed asset's resource is replaced in place by `Resources`.
