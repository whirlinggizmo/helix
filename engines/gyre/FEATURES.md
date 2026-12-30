# What each part of Gyre does

The parts that are built, and how each behaves. Each type's page in [api/](api/README.md) is its spec, and [DESIGN.md](DESIGN.md) states
why the parts are shaped as they are.

## Drawing a frame

- The view is cleared to the scene's background. The scene's layers are drawn first to last, the depth cleared before each, and the UI is
  drawn over them. The `Fade` transition is drawn next, then the failed-load screen, when the application sets `failedLoadsDisplayed`.
- A node is drawn between its last two fixed steps. `computeWorldPosition` returns where the simulation set it, and
  `computeDrawnPosition` where it is drawn.

## The UI

- `UiPanel` is filled with a color or drawn with a nine-slice `UiSkin`. `UiImage` draws an image, `UiImageBatch` many quads of one image,
  and `UiBar` a bar.
- `UiModel3d` shows a 3D model with a light and a camera of its own: an item in a bag, drawn once and as cheap as an icon from then on, or with
  `live` a hero who moves. It is drawn at the node's size on the screen, so it is sharp at every size of the UI.
- `UiLabel` draws text in the built-in font or in a baked, TrueType or distance-field font, at a `size`.
- A TrueType or OpenType font (`Resources.loadFontData`) is sharp at any size, in a window of any size and under a 2D camera's zoom: its
  glyphs are rasterized at the size they are drawn at, as they are first drawn. One is loaded for each typeface.
- `Application.defaultFontHandle` is the font of text that isn't assigned one.
- `UiButton`, `UiSlider` and `UiStick` are the controls, with the focus and their actions.
- `UiNode.computeRectangle` returns where a node is, and `hovered` whether the pointer is over it.

## Cameras

`Camera3d` has `follow`, `project`, `computeRay` and `isInView`. `Camera2d` is at a zoom of 1 in design pixels: it follows a node through a dead
zone and bounds, fits a box and shakes.

## Models and materials

- A `Model3d` is created from a file's data or with `fromMesh`. Models outside the camera's view aren't drawn, and each mesh and material
  is one instanced draw.
- A lit material is shaded by the metallic-roughness BRDF, with a metallic-roughness texture, a normal map, an occlusion texture and an emissive one, from
  the file or the application, and tone mapped. An unlit one is drawn at its color.
- A material whose `blend` is `Alpha` is drawn after the opaque ones, back to front with the `Sprite3d` nodes, and one whose `blend` is `Add`
  last.
- A `Sprite3d` is drawn with a material by its `materialHandle`.
- A material is shaded by the application's own GLSL through a surface shader ([SHADERS.md](SHADERS.md)).

## Lights and shadows

- `DirectionalLight3d`, `PointLight3d`, `SpotLight3d` and `HemisphereLight` light their layer. A surface is lit by every light that
  reaches it. `GraphicsSettings.maxLightsPerPixel` limits its point and spot lights to the brightest. A layer without a light has a
  default sun and a dim ambient light.
- `Scene.compileShaders` compiles what a scene's nodes are drawn with behind a loading screen, hidden ones too, so the game doesn't stop for a
  shader later. A page compiles several at once and goes on meanwhile, and `Scene.shaderProgress` fills a loading bar.
- A `LightVolume3d` lights a box with the lights in it that are `baked`: `bake` computes their light into cells over a few frames, blocked by the
  models that cast shadows, and hundreds of them then cost about what one does. They light surfaces and lit particles without reflections.
- Up to 16 lights of a layer with `castsShadows` set cast shadows of the layer's opaque surfaces onto its lit ones. A directional light casts in a
  square `shadowDistance` wide around the camera's target, a spot light within its cone and a point light every way, out to their `range`.

## Bloom and grading

- A lit surface's light is tone mapped with Khronos PBR Neutral, or cut at white with a `SceneLayer3d.toneMapping` of `None`.
- A `SceneLayer3d` has an `exposure`, a bloom (`bloomStrength`, `bloomThreshold`, `bloomRadius`), a `contrast`, a `saturation` and a
  `colorFilter`. Each changes the picture of its layer and those under it, and the UI is drawn over it as it is.
- What is brighter than `bloomThreshold` glows: a surface close to a lamp, or one that emits more than white (`Material3d.emissiveIntensity`, or a surface
  shader). A surface blended by
  alpha, a particle and a trail count as white at most.
- `GraphicsSettings.bloomEnabled` is a player's switch for it.
- A layer whose values are the defaults is drawn as it was, without an image or a pass more.

## Outlines

- A `Model3d` with an `outlineColor` has a line around its shape, `outlineWidth` design pixels wide, near the camera or far from it.
- What is in front hides the line, so a model behind a wall isn't outlined, and one is through a hole that a surface shader cuts.
- The line is drawn over the layer's picture, so its color stays as it was set, whatever the bloom and the grading are.

## Decals

- A `Decal3d` lays a picture on the surfaces inside its box, down its y axis: blood on a floor, a crack in a wall, the marker of a spell.
- `GraphicsSettings.decalQuality` chooses how. At `Full`, the picture is part of the surface before the lights reach it, with a roughness and a
  normal map of its own, on animated models too. At `Simple`, it darkens the color already drawn, which costs a GPU far less. At `None`,
  decals aren't drawn.
- `Decal3d.decalMask` and `Model3d.decalLayers` choose the models a decal is laid on, as `Light3d.lightMask` and `Model3d.lightLayers` do for lights.
- A decal lies until the application fades it by its `tint`, hides it or disposes it.

## Animation

- A skinned model is posed by its `AnimationLayer3d`s (`base`, `createAnimationLayer`). It plays its file's animations and those added from
  another (`addAnimations`).
- It follows another model's skeleton with `bindSkeleton`, and is merged from a character's pieces with `Model3d.fromModels`.
- It has nodes on its bones (`createBoneNode`, `computeBoneWorld`).
- A part of it is moved on its own, with a skeleton or without one: `findFileNode` finds a node of its file by name, such as a chest's lid,
  a door, or the socket for a sword in a hand.
- An animation's track is still when each value of its keys is within a ten-thousandth of the track's largest value from its first key's. The
  model retains a still track's first value, and evaluates only the tracks that move. The models of one file share that preparation.
- While one layer plays alone at full weight, without a mask or a blend, its animation's pose is the model's, and only the bones that
  animation moves are placed again each frame.

## Particles and trails

- A `ParticleEmitter3d` emits soft round dots facing the camera, at its `particlesPerSecond` or in a `burst`. The GPU moves them by their velocity,
  `gravity` and `drag`, and fades them in and to `endColor`. An emitter is one draw, blended by alpha, added or opaque.
- With an `imageHandle`, each particle is a picture of a sheet of `columnCount` and `rowCount`: it plays the emitter's range of them over its life, or
  has one at random. Emitters of different effects may share a texture, each with its own range. Particles may differ in size and angle, or be
  stretched along their motion.
- A `lit` emitter's particles have the scene's light, computed once for each particle rather than each pixel. Shadows don't fall on them.
- `advance` moves an emitter on at once, so smoke has already risen as a scene starts.
- A `Trail3d` leaves a ribbon behind a moving edge, a blade's, for its `lifetime`.
- A `ParticleEmitter2d` emits particles in its layer's units, with its own `particlesPerSecond`, `burst`, speeds, sizes and colors. Each particle is a soft round dot or the emitter's image,
  moved on the CPU and drawn at the emitter's place in the layer's order.

## 2D layers

- A `SceneLayer2d`'s nodes are drawn through its `Camera2d` in the tree's order, by `y` under a node that sorts its children, and by `zIndex`.
  Sprites of one image and blend are one draw.
- A `SpriteBatch2d` draws many quads of one image as one node. Moving the node or the camera doesn't write its quads again.
- An `AnimatedSprite2d` plays the clips of a `SpriteSheet`, of equal cells cut from an image (`Resources.createSpriteSheet`) or read from
  Aseprite's JSON (`Resources.loadSpriteSheet`), each frame for its own time.
- A `Text2d` draws text laid out as a `UiLabel`'s. `Rectangle2d`, `Circle2d`, `Line2d` and `Polygon2d` draw shapes of a color, filled or
  outlined, so a 2D game can be drawn without an image.
- A `TileMap2d` draws a map created in Tiled (`Resources.loadTileMapData`), with a node for each of its layers. The cells in the camera's view
  are written each frame, flipped and animated. Cells are read and set, and objects are read.

## Picking

- `SceneLayer2d.pick` returns the topmost node drawn at a place in design pixels, each kind hit where it is drawn. `Node2d.pickable` set
  false excludes a node and the nodes under it.
- `SceneLayer3d.pick` returns the nearest model or sprite drawn at a place, and `SceneLayer3d.pickRay` the nearest a ray hits. A model is hit on
  its triangles where they are drawn, in its pose.

## 2D collision

- A `Body2d` moves by its velocity in the fixed steps, with gravity when it is set, and slides along solid `Collider2d` nodes and a tile
  layer's solid tiles (`TileLayer2d.solid`).
- It walks on slopes up to its `maxSlope`, rides on the solids and the tile layers the application moves or is pushed by them, and lands on a
  one-way one. It calls back as it touches a trigger, a solid or another body.
- `SceneLayer2d.findColliders` and `castRay` find what is at a place and along a line.

## 3D collision

- A `Body3d` does the same in a 3D layer, and climbs steps up to its `stepHeight`. Its `Collider3d` nodes are spheres, boxes, capsules and a
  mesh's triangles, such as a level's. A box turns and a capsule tilts with its node.
- A shape is the geometry alone (`BoxShape`, `MeshShape3d`). A collider places it in the layer, with the rules of what it stops, so one shape may
  be shared by many colliders, as a mesh is by many models.
- A model's meshes become colliders of their triangles with `Model3d.createMeshColliders`: all of them, or those a glTF file names `-col`
  or `-colonly`, as Godot's import does.
- A skinned model's bones carry colliders with `Model3d.createBoneColliders`. A model posed in the fixed steps (`Animator3d.posesInSteps`)
  has them where its pose is as the bodies move, whatever the frame rate.
- `SceneLayer3d.findColliders` and `castRay` find the colliders at a place and along a ray.
