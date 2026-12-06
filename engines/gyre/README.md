# Gyre

Gyre is helix's retained engine. An application is a set of scenes, each a tree of 3D nodes and a tree of UI nodes, played by a
loop that the engine owns. Gyre is a sibling of helix-raylib. It is built on helix's libraries (math, geometry, services, tweens),
not on helix-raylib.

_Note that this is a draft API: types and doc comments, without an implementation. It is agreed before any of it is built._

## What exists

| Part | Types |
| --- | --- |
| The application | `Application`, `ApplicationOptions`, `Scene`, `SceneTransition`, `Resources`, `TextData`, `AnimationData` |
| Nodes | `Node`, `Node3d`, `Model3d`, `MeshPart3d`, `Sprite3d`, `ParticleEmitter3d`, `Camera3d` |
| Lights | `DirectionalLight3d`, `HemisphereLight` |
| Surfaces | `Material3d`, `BlendMode` |
| Animation | `AnimationLayer3d`, `PlayState` |
| UI | `UiNode`, `UiAnchor`, `UiPanel`, `UiSkin`, `UiLabel`, `UiImage`, `UiBar`, `UiButton`, `UiSlider`, `UiStick` |

Used unchanged, from helix's libraries: `Actions` (input), `Audio`, `AudioData`, `AudioStream`, `Voice`, `Group`, `Saves`, `Screen`, `Config`, `Time`, `Tweens`,
`Random`, `ModelData`, `Skeleton3d`, `Animation3d`, `ImageData`, `FontData`, `Mesh3d`, `Aabb2d`, `Aabb3d`, `Shader`, and the math types.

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
  one for each path: a mesh, a texture, a skeleton, an animation, a decoded sound. An object is the application's own, and uses resources.
  A resource is requested at any time from `Resources`, and is usable while it loads. It is released once a current scene hasn't
  requested it and an object doesn't use it.
- **A node is the object.** `Node` contains what every node shares, without a transform. `Node3d` and `UiNode` each add their own.
  A kind is a class on one of them with its own data alone.
- **An asset, its resources, and objects.** A glTF file is an asset. The meshes, textures, skeleton and animations read from it are
  resources, shared and counted (`resources.loadModelData(path)`). A `Model3d` is an object, constructed with that data: its parts
  reference the shared meshes, and the file is read once. `Resources` returns resources alone, and an object is constructed. A part's mesh or material is replaced on one model alone. A generated mesh is placed with
  `Model3d.fromMesh`. A skinned model is posed by its own layers, and a model from another file of the same skeleton is bound to it.
- **An object is named for its kind** (`Model3d`, `Sprite3d`, `Camera3d`, `DirectionalLight3d`), and a resource for what it contains
  (`Mesh3d`, `ImageData`, `Skeleton3d`).
- **A call that returns a value object or an array accepts an optional out, last.** A value read back often is a property set in
  place (`transform`, `followOffset`).
- **It is an application, not a game.** The engine is also suited to a viewer, a tool or an editor. "Game" is used only when the
  application is an actual game.

## Open points

1. **The resource registry.** `Resources` is the application's view of the registry that helix's ROADMAP plans in the services: one
   resource for each path, counted, usable while it loads, replaced in place. The registry doesn't exist yet. The services'
   `ModelData`, `AudioData`, `ImageData` and `FontData` would have to permit a placeholder state.
2. **What Gyre draws through.** helix-raylib draws through the platform directly, and parts of that code would be shared by Gyre's
   renderer. They are extracted into a library once Gyre requires them, not designed ahead.
3. **Collision.** Wardens is played without physics: walls clamp, and enemies are pushed apart by the application's own code. The
   physics interface over arcade bodies, Box2d and Jolt is a later slice.
4. **2D.** Sprites, sprite clips, Tiled maps and a 2D camera are the second slice.
5. **Suspendable voices and tweens.** A `suspendable` flag is required on the services' `Voice` and on the tweens' `Tween`, which is
   a change to those libraries.
6. **Orientation.** For the application to be suspended while a phone is held against its orientation, the orientation has to be
   declared. That is deferred until the phone slice.
7. **`Camera3d` twice.** Gyre's camera is `Camera3d`, as helix-geometry's projection is. A Gyre application imports Gyre's. If both
   are imported, the compiler refuses the ambiguous name.
8. **The UI's names.** The UI's types keep the `Ui` prefix without `2d`, as "Ui" fixes their kind.
9. **A bare `Bool` for `loop`.** `AnimationLayer3d.play` accepts `loop:Bool`, as the services' `Audio.play` does. An enum is
   preferred elsewhere, and both would change together.
10. **Code hot reload.** It is provided by hotreload-hx for now. A changed asset's resource is replaced in place by `Resources`.
