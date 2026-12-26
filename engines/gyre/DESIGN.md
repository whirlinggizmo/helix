# The choices Gyre makes

What each choice is, and why. [FEATURES.md](FEATURES.md) states what each part does.

## Applications and scenes

- **It is an application, not a game.** The engine is also suited to a viewer, a tool or an editor. "Game" is used only when the
  application is an actual game.
- **The loop is owned by the engine.** A scene's `preload`, `enter`, `fixedUpdate`, `update` and `exit` are called by it.
- **The application's state resides in the scene's fields, not in nodes.** The nodes are what's drawn.
- **A scene contains layers.** A layer is one tree and the camera it is drawn through, such as a `SceneLayer3d`'s `root` and `camera`.
  The layers are drawn first to last, the depth cleared before each, and the UI over them all. A layer's lights and shadows are its
  own tree's. A 2D backdrop behind a 3D scene, parallax and a minimap are each one more layer, and an application without a 3D layer
  doesn't link the 3D walk (DECISIONS 103).
- **The scene is paused, a thing has a `processMode`, and its own `pause()` is its own state.** `Scene.paused` stops the fixed
  steps, the timers, `Scene.tweens`, and the animations, emitters and audio players whose `processMode` is `Pausable`. A node's mode is
  `Inherit` by default and a layer's `root` runs as its layer's `processMode`, `Pausable` by default, so a tree stops as a whole. A node or a player set to `Always` continues,
  such as a pause menu's 3D preview or the music, and so do the UI and `Scene.uiTweens`. The game's clock (the seconds played) stops
  while the scene is paused, and the time paused is discarded, not executed later. The scene is also paused while its window is
  hidden, when every player's voices are stopped. A thing's own `pause()` sets its `PlayState.Paused`, which the scene's pause doesn't
  change.
- **An application includes only the parts it uses.** A service on `Application` is installed when it is first read, and each
  `Resources` load installs what reads its kind (`loadModelData` alone includes the model readers, and `loadFontData` alone the font
  rasterizer, which a font baked into a BMFont, read by `loadBmFontData`, doesn't require), so the loop names a part only
  through a hook its installation adds. The saves, touch and the pointer, read from the application's start, are installed as it starts when the
  application reads them anywhere. A scene requests its resources with the typed loads in its `preload`.

## Nodes

- **A node is the object.** `Node` contains what every node shares, without a transform. `Node3d`, `Node2d` and `UiNode` each add
  their own. A kind is a class on one of them with its own data alone.
- **A node for each thing, batched by the engine, and one node for very many.** Nodes with the same model or mesh are instanced,
  skeletons are posed in flat arrays, and particles of one kind are one emitter. Where there are too many things to make each a node
  (bullets, a crowd, a bunnymark's bunnies), a `UiImageBatch` draws many quads of one image as one node, and the application writes
  their positions, sizes, turns, regions and tints into the batch's own arrays by index (DECISIONS 102). The arrays mark their writes,
  and the batch writes its quads to the GPU only after a change (DECISIONS 104). A `SpriteBatch2d` is the same in a 2D layer, its
  quads in local units.
- **A node's world and drawn places are two computations.** `computeWorldPosition` and `computeWorldDirection` return what the
  simulation set, the same in `fixedUpdate` and `update`. `computeDrawnPosition` and `computeDrawnDirection` return where the node is
  drawn this frame, between its last two fixed steps, for a camera, a UI marker or an effect placed in `update` (DECISIONS 101).
- **A 2D layer's unit is a design pixel at a zoom of 1,** `x` to the right and `y` downward as in the UI, turns clockwise on the screen,
  and its camera's position is the view's middle, a new layer's camera displaying the layer's origin at the window's top left. A 2D
  layer is drawn at its place among the scene's layers, without the depth, and its nodes in the tree's order, by `y` where a node
  sorts its children, and over every node of a smaller `zIndex` sum (DECISIONS 105).

## Resources

- **Assets, resources and objects.** An asset is a file the application ships. A resource is reusable data, loaded or created in
  code, shared through a handle and counted by its users (DECISIONS 98): a mesh, a texture, a skeleton, an animation, a decoded sound,
  a material, a surface shader. A loaded one is one for each path. An object is the application's own, and uses resources. A resource
  is requested or created at any time through `Resources`, and its handle is usable while it loads. The scene whose code requests or
  creates it retains it, and so does each object assigned it, a material included for its textures and its shader. It is
  released with its last use, with its copy on the GPU. `Resources.release` ends a scene's use of one created in code early.
- **An asset, its resources, and objects.** A glTF file is an asset. The meshes, materials, textures, skeleton and animations read from
  it are resources, shared and counted (`resources.loadModelData(path)`). A `Model3d` is an object, constructed with that data: its
  meshes refer to the shared meshes' data and materials, and the file is read once. `Resources` returns resources alone, and an object is
  constructed. A mesh's data or material is replaced on one model alone, a copy of a file's material created with
  `Resources.cloneMaterial3d`. A generated mesh is placed with `Model3d.fromMesh`, and several models are merged into one with `Model3d.fromModels`, drawn with fewer draws. A skinned model is posed by its animator (`Model3d.animator`), and a model from another file of the same skeleton is bound to it.
- **Resources are referred to by handles, nodes are Haxe objects.** `Resources` retains every resource, loaded or created in code,
  and returns a typed `ResourceHandle<T>` (`ResourceHandle<ImageData>`), an integer that is valid at once and refers to the current data.
  `ResourceHandle.none` doesn't refer to any resource, and a handle isn't null (DECISIONS 96). An application works with handles: an
  object is assigned one (`imageHandle`, `fontHandle`, `modelHandle`, `materialHandle`) and has the properties the application
  reads. A node is an object, released with `dispose`.

## Input, UI, sound and shaders

- **Input is read through actions, and a place through the pointer.** The same actions are set by keys, gamepads and the on-screen
  stick (`UiStick`). `Application.pointer` is the mouse or the first finger down that a stick doesn't claim, one press at a time, in
  design pixels, as passed to `SceneLayer2d.pick` and `SceneLayer3d.pick`. Its `overUi` states that a press is the UI's, so the game ignores it.
- **The UI is a tree of retained nodes,** anchored to the window's edges, with nine-slice skins. A button's press is delivered to its `onPress`.
- **A sound is played by an object.** An `AudioPlayer` is assigned a sound's handle and has the group, volume, pitch, pan and loop,
  as a sprite has its image's handle and its size. Every sound is played by a player, and a player belongs to its scene as its nodes
  do: it is disposed with the scene, and each scene plays its own music. The groups are `Application.masterAudio` and those of
  `Application.createAudioGroup`. A player in the world, heard from where it is, is a later `AudioPlayer3d`.
- **A surface shader, as Godot's.** An application's shader is one GLSL function, `surface(inout Surface s)`, that changes the
  surface's albedo, alpha, normal, metallic, roughness, occlusion and emissive before the engine lights it. An optional `vertex` function changes
  a vertex after the skinning. The engine's skinning, instancing, lighting and output are retained (`Material3d.compileSurface`, then
  `Resources.createShader`). See [SHADERS.md](SHADERS.md).

## Names and members

- **A property that refers to a resource states that it is a handle:** `imageHandle`, `fontHandle`, `meshHandle`, `textureHandle`,
  `modelHandle`, `materialHandle`, `shaderHandle`. The name is the resource's, with `Handle` after it.
- **An object is named for its kind** (`Model3d`, `Sprite3d`, `Camera3d`, `DirectionalLight3d`), and a resource for what it contains
  (`MeshData`, `ImageData`, `Skeleton3d`). A material created in code is `Material3d`, not `MaterialData`: `Data` names what a
  services loader decodes from a file (the stage rule). The directional, point and spot lights share `Light3d`.
- **`Camera3d` and `Camera2d` are Gyre's nodes,** and helix-geometry's projections are also `Camera3d` and `Camera2d`. A Gyre
  application imports Gyre's. If both are imported, the compiler refuses the ambiguous name.
- **The UI's types keep the `Ui` prefix without `2d`,** as "Ui" states their kind.
- **`loop` is a `Bool`** on `AnimationLayer3d.play`, as on the services' `Audio.play`. An enum would replace both together.
- **A call that returns a value object or an array accepts an optional out, last.** A value read back often is a property set in
  place (`transform`, `followOffset`).
