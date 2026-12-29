# Gyre

Gyre is helix's retained engine. An application is a set of scenes, each with its layers, each a tree of nodes and the camera it is
drawn through, and a tree of UI nodes drawn over them, played by a loop that the engine owns. Gyre is a sibling of helix-raylib. It is built on helix's libraries (math, geometry, services, tweens),
not on helix-raylib.

Its doc comments are its spec, and the parts below are built. [examples/](examples/) has small applications that use them.

## What exists

| Part | Types |
| --- | --- |
| The application | `Application`, `ApplicationOptions`, `Pointer`, `Scene`, `SceneLayer`, `SceneLayer3d`, `SceneLayer2d`, `SceneTransition`, `Resources`, `ResourceHandle`, `TextData`, `AnimationData`, `SpriteSheet` |
| Nodes | `Node`, `Node3d`, `Model3d`, `Mesh3d`, `Sprite3d`, `ParticleEmitter3d`, `Trail3d`, `Camera3d` |
| 2D | `SceneLayer2d`, `Node2d`, `Camera2d`, `Sprite2d`, `SpriteBatch2d`, `AnimatedSprite2d`, `SpriteSheet`, `Text2d`, `Rectangle2d`, `Circle2d`, `Line2d`, `Polygon2d`, `ParticleEmitter2d`, `TileMap2d`, `TileLayer2d`, `ObjectLayer2d`, `ImageLayer2d` |
| 2D collision | `Collider2d`, `Body2d`, `ColliderShape2d` (`CircleShape`, `RectangleShape`), `ColliderHit2d`, `TileLayer2d.solid`, `SceneLayer2d.findColliders`, `SceneLayer2d.castRay` |
| 3D collision | `Collider3d`, `Body3d`, `ColliderShape3d` and `BodyShape3d` (`SphereShape`, `BoxShape`, `CapsuleShape3d`), `MeshShape3d`, `ColliderHit3d`, `SceneLayer3d.findColliders`, `SceneLayer3d.castRay`, `Model3d.createBoneColliders`, `Model3d.createMeshColliders`, `Animator3d.posesInSteps` |
| Paths | `NavigationMesh3d`, `NavigationAgent3d`, with helix-recast's `NavigationMesh3dOptions` and `NavigationPath3d` |
| Lights | `Light3d` (`DirectionalLight3d`, `PointLight3d`, `SpotLight3d`), `HemisphereLight` |
| Surfaces | `Material3d`, `BlendMode`, `Decal3d` |
| Animation | `AnimationLayer3d`, `PlayState`, `ProcessMode` |
| Sound | `AudioPlayer` |
| UI | `UiNode`, `UiAnchor`, `UiStretch`, `UiPanel`, `UiSkin`, `UiLabel`, `UiImage`, `UiImageBatch`, `UiModel3d`, `UiBar`, `UiButton`, `UiSlider`, `UiStick` |

Used unchanged, from helix's libraries: `Actions` (input), `AudioData`, `AudioStream`, `AudioGroup`, `Saves`, `Window`, `Config`, `Time`, `Tweens`,
`Random`, `ModelData`, `TileMapData` (and helix-formats' `TiledMap`, `TiledObject` and `TiledTile` it contains), `Skeleton3d`, `Animation3d`, `ImageData`, `FontData`, `MeshData`, `Aabb2d`, `Aabb3d`, `Shader`, and the math types
(`Transform2d` and `Matrix3` for the 2D nodes).

[llms.txt](llms.txt) is a one-page summary for agents: the rules that name things, an application, and each type's members.

## Guides

- [FEATURES.md](FEATURES.md): what each part does.
- [DESIGN.md](DESIGN.md): the choices Gyre makes, and why.
- [SHADERS.md](SHADERS.md): writing a surface shader.
- [ANIMATION.md](ANIMATION.md): blend spaces and animation events.
- [SCENE2D.md](SCENE2D.md): the design of the 2D layers.
- [RENDERER.md](RENDERER.md): how a frame is drawn, step by step.
- [THREADS.md](THREADS.md): a proposal, not built, for spreading a frame over several cores.

## Open points

1. **The resource registry.** `Resources` is Gyre's own registry, and is built: one resource for each path (a font's for each path
   and size, a stream's for each request), counted by the scenes whose code requests or creates it and the objects that use it, its
   handle usable while it loads, and its data replaced in place at a frame's start when the assets are notified that its file changed.
   The services' types are used unchanged, as a handle doesn't refer to any data until they are loaded. Meshes, images, sounds and
   surface shaders are created in code. The images' copies on the GPU are created, replaced and released by the renderer through the
   registry's internal listeners, and so are the fonts' atlases. A `UiImage`, a `UiLabel` and a node's skin count their uses through the
   registry's internal calls, and so do a `Model3d`, its meshes and a `Material3d`. A material is created (`createMaterial3d`) and
   copied (`cloneMaterial3d`), and a file's meshes and materials are registered with its model's data, each a resource the data
   retains, replaced in place under their handles when the file changes. A material retains its surface shader, and a `Sprite3d` its
   material.
2. **The loop.** `Application` and `Scene` are built: the window and the services, the fixed steps with their accumulator and the frame
   capped at a quarter of a second, the scene changes in their order (the next scene's preload and its requests, then the current
   scene's exit, its nodes, audio players, timers and tweens, then the next scene's enter), the saves, the configuration, the random
   seed, the UI's actions and the scene's pause. A `Fade` covers the view, and the scene changes once it does and the next scene's
   resources are ready. A scene whose load failed isn't entered, and its failures are logged. An application that sets
   `failedLoadsDisplayed` also lists them on the screen until the next `changeScene`. An `AudioPlayer`
   belongs to the scene whose code created it and is disposed with it, and a player doesn't continue from one scene to the next: each
   scene plays its own music (DECISIONS 95).
3. **What Gyre draws through.** Gyre draws on helix-platform's graphics directly, as helix-raylib does, not on helix-raylib or
   helix-render (DECISIONS 97). [RENDERER.md](RENDERER.md) proposes the renderer, in `helix.gyre.renderer`: its frame, its GPU copies,
   its shaders, what it cribs, its measures and its order of building. Its questions are decided, and its ten steps are built:
   the frame, the images' and fonts' GPU copies through the registry's listeners, the quad batch, the UI's layout pass, its rectangles,
   text, skins and controls, the overlays, the scene's layers, and the 3D layers' walk and camera without the GPU (world matrices, interpolation between fixed
   steps, `follow`, `project`, `computeRay` and `isInView`), the models (the meshes' GPU copies, culling, the opaque sort and its
   instanced runs, the materials), and the lights (the lit program, the light table and its lists by cell, the hemisphere
   lights' sum, the default sun and its ambient, tone mapping), the blended pass (the surfaces blended by alpha and the sprites
   back to front by a radix sort of their depths, then the surfaces added), and the skinning (the layers and their blends, the bone
   palette, the skinned programs, a skinned part culled by its bones' boxes, a rigid skinned part drawn by its joint, a posed model's box
   culling its skinned parts at once, a model bound to another's skeleton, the nodes on
   bones), the shadows (up to 16 casting lights a layer, layers of one shadow map, the casters' depth passes and the lit programs' shadowed
   twins), and the particles (each emitter's births on the CPU, written once into a data texture of records, and one instanced draw an
   emitter computing each particle from its age), and the surface shaders (an application's file compiled into twelve programs, and four more for the light volumes, while it
   builds, the material's values written into each draw and the models' instance values into each record, a sprite with a material drawn as a square of the models'
   pass, and the programs replaced in place in a development build), the decals (laid on a surface in its program, or cut from
   its triangles and multiplied over it), the bloom and the grading (read from a layer's image and drawn with it), and the picking (`SceneLayer3d.pick` and `pickRay`, the parts the pass draws
   tested on the CPU). For the fonts, the built-in font is
   helix-raylib's bitmap sheet at 20 design pixels, a font baked ahead by helix-services' `FontBaker.bake` is read without a rasterizer
   (`Resources.loadBmFontData`), and a TrueType font stays available behind its own load (`loadFontData`). A part both engines contain
   moves into a shared library once the two copies agree.
4. **Collision.** Arcade collision is built in 2D (`Collider2d`, `Body2d`) and in 3D (`Collider3d`, `Body3d`), with colliders on an
   animated model's bones and on a level's triangles. engines/gyre/examples/collision2d is a small platformer, and engines/gyre/examples/collision3d a walled
   room with a ramp, stairs, a moving platform and a punching robot. Rigid bodies (Box2d and Jolt) are a later slice.
5. **2D.** The second slice ([SCENE2D.md](SCENE2D.md)). Its 2D layers, nodes, camera, sprites, sprite batches, sprite sheets,
   animated sprites, texts, shapes, picking, particles, Tiled maps and collision are built.
6. **Orientation.** For the scene to be paused while a phone is held against its orientation, the orientation has to be
   declared. That is deferred until the phone slice.
7. **Code hot reload.** It is provided by hotreload-hx for now. A changed asset's resource is replaced in place by `Resources`.
8. **Behaviors, a later slice.** A `Behavior` class added to a node, any number on one node, its parameters its typed fields, called
   by the engine each step and each frame, and following its node's `processMode`. The modes `WhenPaused` (runs only while the scene
   is paused) and `Disabled` are added to `ProcessMode` when something requires them.
