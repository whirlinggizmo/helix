# Gyre

Gyre is helix's retained engine. An application is a set of scenes, each with its layers, each a tree of nodes and the camera it is
drawn through, and a tree of UI nodes drawn over them, played by a loop that the engine owns. Gyre is a sibling of helix-raylib. It is built on helix's libraries (math, geometry, services, tweens),
not on helix-raylib.

_Gyre is built, and its doc comments are its spec. The resource registry (`Resources`,
`ResourceHandle`, `AnimationData`, `TextData`) is built, and so is the loop (`Application`, `ApplicationOptions`, `Scene`) with
the scene's layers (`SceneLayer`, `SceneLayer3d`, `SceneLayer2d`), the trees of `Node`, `Node3d`, `Camera3d`, `Node2d`, `Camera2d` and `UiNode`, and `AudioPlayer`. The renderer's ten steps ([RENDERER.md](RENDERER.md))
are built: each frame the view is cleared to the scene's background, the scene's layers are drawn first to last, the depth cleared
before each, and the UI is drawn over them (`UiPanel` filled with a color or drawn
with a nine-slice `UiSkin`, `UiImage`, `UiImageBatch` for many quads of one image, `UiBar`, `UiLabel` in the built-in font or a baked,
TrueType or distance-field font, `UiButton`, `UiSlider` and `UiStick` with the focus and their actions), with `UiNode.computeRectangle` and `hovered`, then the `Fade` transition and,
when the application sets `failedLoadsDisplayed`, the failed-load screen over everything. A node's world transform and its place drawn
between its last two fixed steps (`computeWorldPosition` and `computeDrawnPosition`), and the camera's `follow`, `project`,
`computeRay` and `isInView` are built too, and so are the models and the lights: `Model3d` (from a file's data or `fromMesh`),
`Mesh3d` and `Material3d`, culled by the camera and drawn as one instanced draw for each mesh and material, a lit material through
the metallic-roughness BRDF, with a file's or the application's metallic-roughness texture, normal map and occlusion, under `DirectionalLight3d`, `PointLight3d`, `SpotLight3d` and `HemisphereLight` (a surface by every light of its layer
that reaches it, or the default sun and a dim ambient in a layer without a light), tone mapped, and an unlit one at its color. A
material's `blend` of `Alpha` draws its surfaces after the opaque ones, back to front with the `Sprite3d` nodes, and `Add` draws
them last. A skinned model is posed by its `AnimationLayer3d`s (`base`, `createAnimationLayer`), plays its file's animations and those added
from another (`addAnimations`), follows another model's skeleton (`bindSkeleton`), is merged from a character's pieces (`Model3d.fromModels`), and has nodes on its bones (`createBoneNode`,
`computeBoneWorld`). An animation's track is still when each value of its keys is within a ten-thousandth of the track's largest value from its first
key's: the model retains its first key's value, and evaluates only the tracks that move. The models of one file share that preparation of its
animations. While one layer plays alone at full weight, without a mask or a blend, its animation's pose is the model's, and only the
bones that animation moves are placed again each frame. Up to 16 lights of a layer with `castsShadows` set cast shadows of the layer's opaque surfaces onto its lit ones: a directional light
in a square `shadowDistance` wide around the camera's target, a spot light within its cone and a point light every way, out to their
`range`. A `ParticleEmitter3d` emits soft round dots facing the camera, at its `rate` or in a `burst`, moved by their velocity and
`gravity` on the GPU from their records, and fading to `endColor`, one draw an emitter, blended by alpha, added or opaque. A
`Trail3d` leaves a ribbon behind a moving edge, a blade's, for its `lifetime`. A material
is shaded by the application's own GLSL through a surface shader (`Material3d.compileSurface`, `Resources.createShader`), its uniforms
set by the material's values and its instance uniforms by each model's (`setShaderValue`, `setShaderColor`), on static and skinned models, lit or unlit,
blended, and in the shadows, and a `Sprite3d` is drawn with a material by its `materialHandle`. A `SceneLayer2d`'s `Sprite2d` nodes are
drawn through its `Camera2d` in design pixels at a zoom of 1, in the tree's order, by `y` under a node that sorts its children, and by
`zIndex`, sprites of one image and blend in one draw through the UI's quad batch, between their last two fixed steps, and the camera
follows a node through a dead zone and bounds, fits a box and shakes. A `SpriteBatch2d` draws many quads of one image as one node of a
2D layer, placed by the node's world transform through the camera at its place in the layer's order, and moving the node or the
camera doesn't write its quads again. An `AnimatedSprite2d` plays the clips of a `SpriteSheet`, of equal cells cut from an image
(`Resources.createSpriteSheet`) or read from Aseprite's JSON (`Resources.loadSpriteSheet`), each frame for its own time. A `Text2d`
draws text laid out as a `UiLabel`'s, and `Rectangle2d`, `Circle2d`, `Line2d` and `Polygon2d` draw shapes of a color, filled or
outlined, through the same quad batch, turned and scaled by their nodes, so a 2D game can be drawn without an image. `SceneLayer2d.pick`
returns the topmost node drawn at a place in design pixels, each kind hit where it is drawn, in the layer's order and through the camera
as drawn, and `Node2d.pickable` set false excludes a node and the nodes under it. `SceneLayer3d.pick` returns the nearest model or sprite
drawn at a place, each model hit on its triangles where they are drawn, in its pose, and `SceneLayer3d.pickRay` the nearest a ray hits. A `ParticleEmitter2d` emits
particles in the layer at its `rate` or in a `burst`, with `ParticleEmitter3d`'s members in the layer's units, each a soft round dot or the emitter's image, moved on
the CPU and drawn through the same quad batch at the emitter's place in the layer's order. A `TileMap2d` draws a map created in Tiled
(`Resources.loadTileMapData`, read by helix-formats and loaded by helix-services as `TileMapData`): a node for each of its layers, the
cells in the camera's view written each frame through the same quad batch, flipped and animated, cells read and set, and objects read
(SCENE2D.md steps 2 to 8). A `Body2d` moves by its velocity in the fixed steps, with gravity when it is set, and slides along solid
`Collider2d` nodes and a tile layer's solid tiles (`TileLayer2d.solid`): it walks on slopes up to its `maxSlope`, rides on the solids
and the tile layers the application moves or is pushed by them, lands on a one-way one, and calls back as it touches a trigger, a solid or another body.
`SceneLayer2d.findColliders` and `castRay` find what is at a place and along a line (SCENE2D.md step 9). A `Body3d` does the same in a
3D layer among `Collider3d` nodes (spheres, boxes and capsules, a box turned and a capsule tilted with its node, and a mesh's triangles,
such as a level's), and climbs steps up to its `stepHeight`. A shape is the geometry alone (`BoxShape`, `MeshShape3d`), and a collider
places it in the layer, with the rules of what it stops: one shape may be shared by many colliders, as a mesh is by many models. A
model's meshes become colliders of their triangles (`Model3d.createMeshColliders`), all of them or those a glTF file names `-col` or
`-colonly`, as Godot's import does. A skinned model's bones carry colliders (`Model3d.createBoneColliders`), and a model posed in the fixed steps
(`Animator3d.posesInSteps`) has them where its pose is as the bodies move, whatever the frame rate. `SceneLayer3d.findColliders` and `castRay`
find the colliders at a place and along a ray._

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
| Surfaces | `Material3d`, `BlendMode` |
| Animation | `AnimationLayer3d`, `PlayState`, `ProcessMode` |
| Sound | `AudioPlayer` |
| UI | `UiNode`, `UiAnchor`, `UiStretch`, `UiPanel`, `UiSkin`, `UiLabel`, `UiImage`, `UiImageBatch`, `UiBar`, `UiButton`, `UiSlider`, `UiStick` |

Used unchanged, from helix's libraries: `Actions` (input), `AudioData`, `AudioStream`, `AudioGroup`, `Saves`, `Window`, `Config`, `Time`, `Tweens`,
`Random`, `ModelData`, `TileMapData` (and helix-formats' `TiledMap`, `TiledObject` and `TiledTile` it contains), `Skeleton3d`, `Animation3d`, `ImageData`, `FontData`, `MeshData`, `Aabb2d`, `Aabb3d`, `Shader`, and the math types
(`Transform2d` and `Matrix3` for the 2D nodes).

[llms.txt](llms.txt) is a one-page summary for agents: the rules that name things, an application, and each type's members.

## The choices Gyre makes

- **A node for each thing, batched by the engine, and one node for very many.** Nodes with the same model or mesh are instanced,
  skeletons are posed in flat arrays, and particles of one kind are one emitter. Where there are too many things to make each a node
  (bullets, a crowd, a bunnymark's bunnies), a `UiImageBatch` draws many quads of one image as one node, and the application writes
  their positions, sizes, turns, regions and tints into the batch's own arrays by index (DECISIONS 102). The arrays mark their writes,
  and the batch writes its quads to the GPU only after a change (DECISIONS 104). A `SpriteBatch2d` is the same in a 2D layer, its
  quads in local units.
- **Resources are referred to by handles, nodes are Haxe objects.** `Resources` retains every resource, loaded or created in code,
  and returns a typed `ResourceHandle<T>` (`ResourceHandle<ImageData>`), an integer that is valid at once and refers to the current data.
  `ResourceHandle.none` doesn't refer to any resource, and a handle isn't null (DECISIONS 96). An application works with handles: an
  object is assigned one (`imageHandle`, `fontHandle`, `modelHandle`, `materialHandle`) and has the properties the application
  reads. A node is an object, released with `dispose`.
- **The application's state resides in the scene's fields, not in nodes.** The nodes are what's drawn.
- **A scene contains layers.** A layer is one tree and the camera it is drawn through, such as a `SceneLayer3d`'s `root` and `camera`.
  The layers are drawn first to last, the depth cleared before each, and the UI over them all. A layer's lights and shadows are its
  own tree's. A 2D backdrop behind a 3D scene, parallax and a minimap are each one more layer, and an application without a 3D layer
  doesn't link the 3D walk (DECISIONS 103).
- **The loop is owned by the engine.** A scene's `preload`, `enter`, `fixedUpdate`, `update` and `exit` are called by it.
- **The scene is paused, a thing has a `processMode`, and its own `pause()` is its own state.** `Scene.paused` stops the fixed
  steps, the timers, `Scene.tweens`, and the animations, emitters and audio players whose `processMode` is `Pausable`. A node's mode is
  `Inherit` by default and a layer's `root` runs as its layer's `processMode`, `Pausable` by default, so a tree stops as a whole. A node or a player set to `Always` continues,
  such as a pause menu's 3D preview or the music, and so do the UI and `Scene.uiTweens`. The game's clock (the seconds played) stops
  while the scene is paused, and the time paused is discarded, not executed later. The scene is also paused while its window is
  hidden, when every player's voices are stopped. A thing's own `pause()` sets its `PlayState.Paused`, which the scene's pause doesn't
  change.
- **Input is read through actions, and a place through the pointer.** The same actions are set by keys, gamepads and the on-screen
  stick (`UiStick`). `Application.pointer` is the mouse or the first finger down that a stick doesn't claim, one press at a time, in
  design pixels, as passed to `SceneLayer2d.pick` and `SceneLayer3d.pick`. Its `overUi` states that a press is the UI's, so the game ignores it.
- **The UI is a tree of retained nodes,** anchored to the window's edges, with nine-slice skins. A button's press is delivered to its `onPress`.
- **A surface shader, as Godot's.** An application's shader is one GLSL function, `surface(inout Surface s)`, that changes the
  surface's albedo, alpha, normal, metallic, roughness, occlusion and emissive before the engine lights it. An optional `vertex` function changes
  a vertex after the skinning. The engine's skinning, instancing, lighting and output are retained (`Material3d.compileSurface`, then
  `Resources.createShader`). See "Writing a surface shader" below.
- **Assets, resources and objects.** An asset is a file the application ships. A resource is reusable data, loaded or created in
  code, shared through a handle and counted by its users (DECISIONS 98): a mesh, a texture, a skeleton, an animation, a decoded sound,
  a material, a surface shader. A loaded one is one for each path. An object is the application's own, and uses resources. A resource
  is requested or created at any time through `Resources`, and its handle is usable while it loads. The scene whose code requests or
  creates it retains it, and so does each object assigned it, a material included for its textures and its shader. It is
  released with its last use, with its copy on the GPU. `Resources.release` ends a scene's use of one created in code early.
- **A node is the object.** `Node` contains what every node shares, without a transform. `Node3d`, `Node2d` and `UiNode` each add
  their own. A kind is a class on one of them with its own data alone.
- **An asset, its resources, and objects.** A glTF file is an asset. The meshes, materials, textures, skeleton and animations read from
  it are resources, shared and counted (`resources.loadModelData(path)`). A `Model3d` is an object, constructed with that data: its
  meshes refer to the shared meshes' data and materials, and the file is read once. `Resources` returns resources alone, and an object is
  constructed. A mesh's data or material is replaced on one model alone, a copy of a file's material created with
  `Resources.cloneMaterial3d`. A generated mesh is placed with `Model3d.fromMesh`, and several models are merged into one with `Model3d.fromModels`, drawn with fewer draws. A skinned model is posed by its animator (`Model3d.animator`), and a model from another file of the same skeleton is bound to it.
- **A sound is played by an object.** An `AudioPlayer` is assigned a sound's handle and has the group, volume, pitch, pan and loop,
  as a sprite has its image's handle and its size. Every sound is played by a player, and a player belongs to its scene as its nodes
  do: it is disposed with the scene, and each scene plays its own music. The groups are `Application.masterAudio` and those of
  `Application.createAudioGroup`. A player in the world, heard from where it is, is a later `AudioPlayer3d`.
- **An application includes only the parts it uses.** A service on `Application` is installed when it is first read, and each
  `Resources` load installs what reads its kind (`loadModelData` alone includes the model readers, and `loadFontData` alone the font
  rasterizer, which a font baked into a BMFont, read by `loadBmFontData`, doesn't require), so the loop names a part only
  through a hook its installation adds. The saves, touch and the pointer, read from the application's start, are installed as it starts when the
  application reads them anywhere. A scene requests its resources with the typed loads in its `preload`.
- **A property that refers to a resource states that it is a handle:** `imageHandle`, `fontHandle`, `meshHandle`, `textureHandle`,
  `modelHandle`, `materialHandle`, `shaderHandle`. The name is the resource's, with `Handle` after it.
- **An object is named for its kind** (`Model3d`, `Sprite3d`, `Camera3d`, `DirectionalLight3d`), and a resource for what it contains
  (`MeshData`, `ImageData`, `Skeleton3d`). A material created in code is `Material3d`, not `MaterialData`: `Data` names what a
  services loader decodes from a file (the stage rule). The directional, point and spot lights share `Light3d`.
- **A node's world and drawn places are two computations.** `computeWorldPosition` and `computeWorldDirection` return what the
  simulation set, the same in `fixedUpdate` and `update`. `computeDrawnPosition` and `computeDrawnDirection` return where the node is
  drawn this frame, between its last two fixed steps, for a camera, a UI marker or an effect placed in `update` (DECISIONS 101).
- **A call that returns a value object or an array accepts an optional out, last.** A value read back often is a property set in
  place (`transform`, `followOffset`).
- **A 2D layer's unit is a design pixel at a zoom of 1,** `x` to the right and `y` downward as in the UI, turns clockwise on the screen,
  and its camera's position is the view's middle, a new layer's camera displaying the layer's origin at the window's top left. A 2D
  layer is drawn at its place among the scene's layers, without the depth, and its nodes in the tree's order, by `y` where a node
  sorts its children, and over every node of a smaller `zIndex` sum (DECISIONS 105).
- **`Camera3d` and `Camera2d` are Gyre's nodes,** and helix-geometry's projections are also `Camera3d` and `Camera2d`. A Gyre
  application imports Gyre's. If both are imported, the compiler refuses the ambiguous name.
- **The UI's types keep the `Ui` prefix without `2d`,** as "Ui" states their kind.
- **`loop` is a `Bool`** on `AnimationLayer3d.play`, as on the services' `Audio.play`. An enum would replace both together.
- **It is an application, not a game.** The engine is also suited to a viewer, a tool or an editor. "Game" is used only when the
  application is an actual game.

## Writing a surface shader

A surface shader is one GLSL file with `void surface(inout Surface s)`, compiled into the engine's programs while the application
builds, so the surface is still skinned, instanced, lit and shadowed. It changes `s.albedo` and `s.alpha` (linear light), `s.normal`
(world space, normalized), `s.metallic`, `s.roughness`, `s.occlusion` (how much of the surrounding light reaches it) and `s.emissive`
(linear, added after the lights). The material's textures are read into them already. It reads `s.worldPosition`,
`s.modelPosition` (model space before the skinning and `vertex`, so a pattern stays on a moving surface), `s.uv`, `s.cameraPosition` and
`gyre_time()` (the seconds played). An optional `void vertex(inout vec3 position, inout vec3 normal)` moves each vertex in model
space after the skinning, and the shadow follows. A `discard` in `surface` cuts the shadow too, unless it is executed
only where `gyre_in_shadow_pass()` is false, so a wall opened on the screen casts its whole shadow. Its own uniforms are loose `float`,
`vec3` or `vec4`. A `uniform` is the material's, set on the material for every model using it. An `instance uniform` is each model's,
set on a model for that model alone (`Model3d.setShaderValue`), and models with different values are still one instanced draw. A model bound
to another's skeleton uses the other's value, and a model that doesn't set it uses the material's. A shader's instance uniforms contain
four floats in all (a `float` and a `vec3`, or one `vec4`): more stop the build, naming the file and the line. A uniform that isn't set
is 0. The file doesn't declare a texture or a block of its own: the build stops, naming it. engines/gyre/examples/surfaces has a
dissolve, painted bands and wind.

```glsl
instance uniform float amount;

void surface(inout Surface s) {
    if (fract(sin(dot(floor(s.modelPosition * 4.0), vec3(12.9, 78.2, 37.7))) * 43758.5) < amount)
        discard;
}
```

```haxe
var dissolve = resources.createShader(Material3d.compileSurface("shaders/dissolve.glsl"));
var material = resources.createMaterial3d(dissolve);
material.resource.setShaderValue("amount", .35); // every model that doesn't set its own
model.setShaderValue("amount", .8); // this model alone, still one draw with the others
```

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
   bones), the shadows (up to 4 casting lights a layer, layers of one shadow map, the casters' depth passes and the lit programs' shadowed
   twins), and the particles (each emitter's births on the CPU, written once into a data texture of records, and one instanced draw an
   emitter computing each particle from its age), and the surface shaders (an application's file compiled into eight programs while it
   builds, the material's values written into each draw and the models' instance values into each record, a sprite with a material drawn as a square of the models'
   pass, and the programs replaced in place in a development build), and the picking (`SceneLayer3d.pick` and `pickRay`, the parts the pass draws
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
