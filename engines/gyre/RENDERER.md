# Gyre's renderer: a proposal

_Note that this is a proposal for review. Each step below is agreed before it's written, and its ten steps are built. The questions in section
10 are decided._

Gyre draws on helix-platform's `IGraphics` directly, as helix-raylib does. It isn't built on helix-raylib or on helix-render. Code that
helix-raylib, helix-render or helix-legacy already contains is cribbed: copied into Gyre and refactored to Gyre's requirements, not linked. A
part moves down into a library both engines share once both engines contain it and the two copies agree (DECISIONS 53's rule). Gyre is
that rule's second engine. This direction reverses DECISIONS 53's line that a retained engine is tried on helix-raylib itself
(DECISIONS 97).

The renderer draws the agreed API: the nodes, `Model3d` and `Mesh3d`, `Sprite3d`, `ParticleEmitter3d`, `Trail3d`, `Camera3d`, the lights,
`Material3d`, `BlendMode` and the `Ui` types. The questions' answers changed the API in two places: a material and a surface shader are
resources, created through `Resources` and counted by their users (DECISIONS 98), and the directional, point and spot lights share
`Light3d`.

## 1. Where it lives

- **Package `helix.gyre.renderer`** (decided), in `engines/gyre/src/helix/gyre/renderer/`, with its GLSL in `renderer/shaders/`. Every type is
  internal (`@:noCompletion`, `@:allow(helix.gyre)`, members without `public`), so the API reference doesn't change.
- **Installed by use, as DECISIONS 95 installs the services.** The application constructs the renderer's core (the frame, the GPU copies,
  the quad batch). Each other part is installed when first required: the model pass by the first `Model3d`, the sprites by the first
  `Sprite3d`, the particles by the first `ParticleEmitter3d`, the trails by the first `Trail3d`, the shadows by the first `castsShadows = true`, the text by the first
  `UiLabel`, the lit programs by the first lit material drawn, the surface shaders by the first `Resources.createShader`, and the
  sprites drawn with a material by the first `Sprite3d.materialHandle` set. The frame names a part only through a hook its installation adds, so
  an application without models doesn't link the mesh uploads or the PBR programs.
- **From `IGraphics`:** `createTexture` (with its mip levels), `createDataTexture` and `updateTexture` (the bone palette, the particles'
  records), `createStaticBuffer` (meshes), `createBuffer` and `appendBuffer` (one stream buffer for the frame's instance records and
  quads), `createShader`, `createPipeline`, `createShadowMap` and `beginShadowPass`, `beginFrame`, `applyViewport`, `applyScissor`,
  `draw`, `endFrame` and `present`, and the `dispose` calls. `createRenderTarget` and `beginTargetPass` (the scene's images). `readPixels` is read by the tests.
- **From the libraries above the platform:** helix-services' `Shader` (the build's compile macro and the reflection) and `Shaders.watch`
  (surface shaders replaced in development, in a build that writes their files with `-D helix-asset-directory`), `ImageData.getMipmaps`, `FontData`'s atlas, `ModelData` and `Window`'s fit; helix-geometry's
  frustum, boxes, rays, `Skeleton3d` and `Animation3d`; helix-math's matrices and `Trig`. The shader service's `ShaderPrograms`,
  `ShaderVariants` and `ShaderPipeline` aren't used: Gyre's programs are few and fixed, and DECISIONS 53 measured that machinery at
  12 KB raw. A small program table of Gyre's own, cribbed from helix-raylib's `Program`, retains each program's pipelines by state.

## 2. A frame

The loop's fixed steps run first, then each layer's camera's `follow`, then `update`, as built. `update` reads the cameras of this
frame, and a node's drawn place through `Node3d.computeDrawnPosition` (DECISIONS 101). The renderer follows, in this order. A scene
contains layers (`Scene.sceneLayers`, DECISIONS 103), each a tree and its camera, and steps 2 to 9 are each visible 3D layer's own: its
walk, its camera, its lights, its shadows and its draws. The layers are drawn first to last in the screen's pass, the depth cleared
before each after the first by one triangle at the far plane, its colors masked. A layer's shadow passes precede the screen's, so
once a light casts shadows, each layer is walked before the screen's pass, last to first, and walked again in the screen's pass
unless its walk was the last. A 2D layer is drawn at its place among them through the quad batch of step 10, its sprites placed
through its camera in design pixels, without testing or writing the depth (SCENE2D.md, DECISIONS 105). A `SpriteBatch2d` ends the
sprites' run before it and draws its quads through `batch.vert` as a `UiImageBatch` does (step 10), the node's drawn world through the
camera written into the program's uniforms (`batchAxes` and `quadView`), so a moved node or camera doesn't write its records again. A
shape's and a text's quads are written as a sprite's are, their corners in the node's units through its drawn world and the camera,
in the sprites' runs. A `ParticleEmitter2d`'s particles are quads of the same runs, each written each frame at its place in the layer from
its age, through the camera.

**The scene's images.** The application's `GraphicsSettings` state the resolution scale and the samples a pixel. At a scale of 1 and one
sample the layers are drawn in the screen's pass, and the images aren't linked. Otherwise (`SceneImages`, installed by the first such setting) the layers
are drawn into render targets before the screen's pass, and the last one is drawn over the screen first in it: the layers up to the last
visible 3D one at the scale, then the 2D layers after it at the window's size, over the first image into a second one with several samples, or in
the screen's pass with one. The UI and the overlays are drawn on the screen, with one sample. Each pipeline a layer draws through names
the uniform by which the platform orients it in an image (`ClipFlip`).

1. **Replacements.** `Resources.poll` applies the changed assets, and the replace listeners replace their GPU copies.
   `Shaders.prepareFrame` replaces the changed surface shaders.
2. **The walk.** One depth-first walk of the layer's `root`. A node's world matrix is computed again only where its transform or a parent's changed
   (a change count on each transform). A node moved in fixed steps is drawn between its last two steps, by `Application.interpolation`.
   Animation layers and emitters are advanced by the game's clock before the frame, unless their effective `processMode` is paused. The
   walk collects the visible parts, sprites and emitters, and the lights.
3. **The camera.** `follow` is applied again only when `update` moved the target or the camera (smoothed the same at every frame
   rate, as helix-legacy's `CameraFollow3D`, and advanced once a frame), then the view, the
   projection for the design size's fit, and the frustum.
4. **Culling.** Each part's box in the world is tested against the frustum. A skinned part's box is grown from its bones' boxes in the
   current pose (helix-render's `GpuMesh` records a box for each joint), and a rigid skinned part's is its mesh's box placed by its
   joint. A posed model's skinned parts are covered by one box first: outside the frustum, none is drawn, and inside every plane, each
   is drawn without a test of its own. A sprite is tested by its sphere (one drawn with a material by its square's box), an emitter by the box its
   particles can reach.
5. **Runs, lights and uploads.** The parts are sorted into runs by the keys of steps 7 to 9. The layer's lights are listed by the
   cells of the view they reach (below). The bone palette is uploaded before the first pass.
   Each pass's instance records are appended to the frame's stream buffer as its runs are drawn, and an emitter's records are
   uploaded at its draw when a particle was born since.
6. **The shadow passes.** A depth pass for each directional or spot light that casts shadows, and six for each point light (below).
7. **Opaque.** Parts are sorted by their program (lit, unlit, then a failed texture's; skinned, mirrored, a surface shader's and
   those of a material with more textures than its base color's apart), material and mesh: one integer key each, the materials' and meshes' ranks retained between frames in their handles' order,
   sorted by a radix sort of the keys' bytes. A run of one mesh and one material is one instanced draw, a lone model a run of one. An
   instance record is 72 bytes: the world matrix's top three rows, the tint, the first bone, and one vec4 of the surface shader's
   instance uniforms (`Model3d.setShaderValue`), so models with different values stay in one run. A program without instance uniforms
   ignores the last 16 bytes. At `DecalQuality.Full`, a part under decals is drawn after the others, through a program that lays them on
   the surface, in runs of one set of decals, 8 at most, whose values are a uniform array. At `Simple`, the decals are drawn after the
   opaque parts: each one's triangles, cut from the parts under it on the CPU when either moves, multiply the color there.
8. **Transparent.** `Alpha` parts and the sprites, back to front by their view depth, sorted by a radix sort of the depths' bits. Depth is
   tested and not written. Consecutive items of one mesh and one material still share a draw.
9. **Additive.** `Add` parts, the emitters and the trails, last, sorted by state, as their order doesn't change the sum.
10. **The UI.** A layout pass places each node from its anchor, its stretch and the design size's fit, then `hovered` is read from the
    pointer and the touches. The nodes are drawn in tree order through the quad batch, a run of one texture one draw, each node's
    opacity multiplied down its subtree, without depth. A `UiImageBatch` is drawn in draws of its own through `batch.vert`, which
    places each quad from a 32-byte record of its position, size, turn, region and tint, the anchor a uniform. The batch writes the
    records in one loop from the arrays the application writes, 65536 quads a part, each part uploaded into a stream buffer of its own
    and drawn: in a page over ANGLE and Vulkan an upload of more than a few megabytes, or one into a buffer a draw of the frame reads,
    is far slower a byte. A write to the batch's arrays is marked on the array. A batch without a write, or a change to its count,
    its image or its opacity, since its last draw is drawn from a copy on the GPU, a static buffer a part, written at the first draw
    after a change. Records that change at consecutive draws are uploaded into the stream buffers instead (DECISIONS 102, 104).
11. **The overlays.** The Fade transition's quad and the failed-load text, over everything. The failed-load text is drawn only when
    the application sets `Application.failedLoadsDisplayed`.
12. `endFrame`, then `present`.

**Lights.** The API has `DirectionalLight3d`, `PointLight3d` and `SpotLight3d`, each a `Light3d` with its color, intensity and
`castsShadows`, as helix-raylib's Lighting extra has its directional, point and spot lights, and `HemisphereLight` beside them. The
walk collects the lights, and a surface is lit by every light that reaches it (clustered forward lighting). The first
directional light, the sun, is written in uniforms, as most scenes have one and it lights every pixel. The layer's first lit draw writes the
other lights in a light table, one data texture uploaded once a layer, which isn't read while there aren't any:

- the lights, 4 texels each: place and 1 over the range squared, color and specular intensity, direction and kind with the shadows' caster, and a spot
  light's cone. The directional lights after the sun are first and light every pixel;
- the cells of the camera's view, 24 across by 14 up by 24 deep, each with where its list starts and how long it is. The slices of the
  depth cover the depths the lights reach, each deeper than the one before by one ratio;
- the lists: a light is in each cell its sphere touches, a spot light's sphere the least one around its cone.

A pixel finds its cell from its place in the world through the camera's view and projection, skips a light past its range, and sums the
others: the shaders' inverse square, faded to zero at the light's `range`. A light's highlight is multiplied by its `specularIntensity`,
and at 0 it isn't computed. A list's spot lights, its point lights with shadows and those that leave out some light layers are first and have a loop of their own, as a compiler may
fold their branches into the work of every light in a loop. The other point lights follow, those with a specular intensity first, so
neighbouring pixels compute their highlights together.

A light's `lightMask` is in the table, and a model's `lightLayers` in its draw's uniforms: a model in other layers than the first alone is
drawn in runs apart from the others, and a light whose mask has none of its layers is skipped by its pixels. The shadows' maps contain every caster,
whichever lights light it.

The shadows' casters are in the table too, 6 texels each. A pixel's casting lights are found first, and their maps are looked up after
that, outside a loop: a shadow map looked up in a loop slowed every lit pixel of an Intel UHD 630 by half, whether or not a light cast there. A pixel's
lights aren't its neighbours', so a lookup states its gradients.

**The bloom and the grading.** A layer with either is drawn into an image that ends at that layer, as `SceneImages` draws them. The image is tone
mapped, so what is brighter than white isn't in its colors. Its alpha has it: an opaque surface writes 1 less `x / (x + 4)` for a light `x` past white
(`output.glsl`), a surface blended by alpha covers it by its own alpha, and an added one subtracts its own. So the picture is the same with the
bloom on and off, and its image is 8 bits a channel, where an image of floats is twice the memory an integrated GPU reads and writes. `bloom_extract.frag`
reads the light back, undoing the tone mapping, into the first of 6 images, 256 to 8 pixels high in every window. Each is halved into the next, then
each on the way back is mixed with the wider one by the radius. The glow, the color filter, the contrast and the saturation are drawn with the
image, over the next image or the screen (`scene_effects.frag`). What this leaves out: added particles whose sum is past white glow as white.

**Outlines.** A layer with an outlined model is drawn into an image too. Once it is, the outlined models are drawn again into a mask at the window's
size, each in its color, from the parts the models' pass drew, posed as they were. With them are drawn, clear, the parts whose boxes overlap theirs
in the view and are nearer than their farthest, which hide what is behind them. A surface shader that discards is drawn through its caster, told that it isn't in a
shadow map. The line is then drawn over the image's rectangle around the models: each pixel outside the shapes that has one within the line's
width, read around it in rings of 24.

The hemisphere lights are summed into one sky and one ground color, written once for the layer. A scene without any light is lit by a default sun
from above and behind the camera and a dim gray ambient through the hemisphere's term (a sky of 0.1 and a ground of 0.05 in linear
light), as `DirectionalLight3d`'s doc states. Lit surfaces use the metallic-roughness BRDF of helix-raylib's
`pbr.glsl`, tone mapped with Khronos PBR Neutral (or cut at white, `SceneLayer3d.toneMapping`) and encoded to sRGB in the fragment stage, drawn
straight to the screen (decided). Textures are
decoded from sRGB in the shader. An unlit material is drawn at its color: its texel, its color and the tint decoded, multiplied with
the vertex's linear color, and encoded back, so a white texel draws the color as set. A `0xAARRGGBB` color is sRGB, and a model file's
linear factors are encoded to it as the file is read. A light that isn't visible isn't collected, so the default sun and its ambient
light a layer without a visible light, and a light at intensity 0 darkens it.

**Shadows.** At most 16 lights of a layer cast shadows, of any kind: the first 16 in the layer's tree order with
`castsShadows` set. One past them is logged once and drawn without shadows, as `Light3d`'s doc states. Each casting light has a layer of one
shared shadow map, `GraphicsSettings.shadowMapSize` texels wide and 32 layers at most, every scene layer's together, and each is its own depth pass, which the
platform's `beginShadowPass` clears whole. A light's pass is added only while its `castsShadows` is set and its `shadowStrength` is above 0:

- a directional light's map covers the square around the camera's target that the API states, `shadowDistance` wide, snapped to the
  map's texels, so shadows don't crawl as the camera moves;
- a spot light's map is one perspective view of its cone, out to its `range`;
- a point light's is six views, one for each axis, out to its `range`, each in a ninth of the map, so its shadows are a third as sharp.

A light retains its layer while it casts, and the layer is drawn again only when the light, or a caster it reaches, isn't where it was: the
casters' meshes and world matrices are compared with those drawn last. A skinned caster, and one drawn by its surface shader, count as
moved each frame. A model casts what its `castShadowType` states: its meshes, one ball stretched to the box around its parts (`Blob`),
every blob in a view one instanced draw, or none.

A pixel looks up the shadows of 8 lights at most. While the layer has 8 casting lights or fewer, each one's shadow is looked up directly, as
finding those that reach the pixel costs an integrated GPU more than a lookup that ends early. With more, the pixel finds the 8 that light it
most, by their strength at its distance, so the shadows don't change at a cell's edge.

The lessons of the earlier C frameworks (AGENTS.md names them) are applied as helix-raylib's `shadows.glsl` already applies them:

- the bias is in the map's texels, not in depth units: 1 texel constant, 4 texels scaled by the slope;
- acne is prevented by a normal-offset lookup of about a texel, larger edge-on, not by pushing the depth;
- every pixel is sampled through the comparison sampler over a grid of points, 1, 3 by 3 or 5 by 5 as `GraphicsSettings.shadowFilter` states, in 1, 4 or 9 lookups, and a directional light's shadow fades over the square's
  last tenth.

The casters are the opaque parts within a map's view, drawn by depth-only programs, instanced as in the color pass. A part whose
material has a surface shader is drawn by its shader's caster, moved by its `vertex` function and cut by its `discard`s. A transparent
part doesn't cast, and neither does a sprite. The check is the earlier frameworks' pillar test: a pillar's shadow starts within 0.06 units of its foot, under a
directional light and under a spot light.

**Skinning.** An `AnimationLayer3d` samples helix-geometry's `Animation3d` onto the skeleton, the layers and their cross-fades applied in
order. One layer playing alone at full weight, without a mask or a blend, is sampled straight into the pose, and the bones its
animation doesn't move keep their places from the frame before. A posed model is placed once for each pass that draws it, its skins computed once a frame. A skinned mesh whose every vertex
follows one joint at a weight of 1 (15 of the skinning example's robot's 19 parts) is drawn as a part that isn't skinned, its world
matrix the joint's skin matrix then the model's. The other skinned parts' bone matrices, the inverse bind applied, are written into
the frame's bone palette, from the least to the most joint those parts are moved by: a data texture of three texels a bone (an
affine matrix's three rows), uploaded once before the passes. Each instance record contains its model's first bone, so 200 robots in 200 poses are still one draw for each
mesh. A model bound to another's skeleton (`bindSkeleton`) reads the owner's bones through a map of bone names computed once. A model
posed in the fixed steps (`Animator3d.posesInSteps`) keeps its pose before its last step, and is drawn between that pose and the step's:
each bone's position and scale blended and its rotation normalized after a straight blend, then its bones placed again, once a frame
after `update`. Its bones' places in the simulation remain the step's.

**Particles.** As helix-raylib's 3D emitters: births are computed on the CPU from the emitter's own random numbers through `Trig`, so a
seed produces the same particles on every target. Each birth is a record of texels in a data texture, and an emitter is one instanced
draw of a quad whose vertex stage computes each particle from its age. An `Alpha` emitter is one item of the transparent sort. A 2D
layer's emitters (`ParticleEmitter2d`) are born the same way and advanced at the same point of the frame, but their particles are quads of
the quad batch, each placed from its age on the CPU as the layer is drawn, so they are drawn at the emitter's place in the layer's order and
share a run with the sprites of their image and blend (SCENE2D.md). The two kinds' advances are installed beside each other, each by
its first emitter, so an application of one kind doesn't link the other's.

**Trails.** A `Trail3d`'s edge is recorded each frame where it is drawn, after the animations, and its records past the lifetime are
forgotten. The ribbon's triangles are computed on the CPU, a cubic curve through the records in steps of 4 degrees, and appended to a
stream buffer, one draw a trail in the transparent or the additive step.

**Text.** A `FontData`'s atlas is a GPU copy like a texture. A label is laid out when its text, font, `size` or `wrapWidth` changes, not each
frame: lines broken at line breaks and wrapped between words, aligned by `alignment`, pairs kerned, and a missing character drawn as `?`,
then as the font's .notdef (helix-render's `TextLayout` and `GpuFont`). Its glyphs are quads of the UI's batch.

**Text in a TrueType font.** A font's atlas is rasterized at the size it was loaded at, for its metrics. Its glyphs are drawn from a texture of
their own (`SharpText`), each rasterized at its line's height in the pass's pixels, on whole pixels. The height is in steps, of a pixel up to 64, then of
4, and of 16 past 128, up to 256. A texture isn't written inside a pass, so a glyph's first draw at a size is from the atlas,
stretched, and it is rasterized before the next frame, 32 a frame at most. Every font shares the texture, 512 texels square, doubled up to 2048. When it is
full at 2048, the glyphs that weren't drawn for 120 frames are removed. When all of them were, further glyphs are drawn from the atlas for
120 frames. A text whose node is stretched is drawn from the atlas.

**The Fade transition (decided).** `changeScene(next, Fade(seconds, color))` starts the fade at once. Over the first half, a quad of the color
covers the view as the current scene plays. The scene changes once the quad is opaque and the next scene's requests are ready, the color
retained while they load. Over the second half the quad's alpha returns to 0.

**The failed-load screen (decided).** A scene whose request failed isn't entered, as built, and its failures are logged. The screen is
the application's choice: when it sets `Application.failedLoadsDisplayed`, the failures are also drawn over the current scene, or over
the background before the first scene: a dark panel at the top left, a line for each asset's path and reason, in the built-in font.
They are retained until the next `changeScene`. An application that doesn't set it doesn't include the list or the built-in font it
draws in.

**Picking.** `SceneLayer3d.pick` and `pickRay` test what the models' pass would draw, on the CPU (`renderer/Pick3d.hx`), in the view or
not. The tree is walked as the frame's walk places it, without writing what that walk retains. A posed model is placed by the
skinning's own hook (`ModelPass.poseModel`), through a frustum around the ray alone, so its skins are the last frame's where that
frame computed them, computed where it didn't, and a model whose box the ray misses isn't placed further. Then each part's box is
tested, and its triangles, in the space of its matrix: from a triangle's front, as the pipelines cull, also for a mirrored part,
and to a tolerance past its edges, so a ray at two triangles' shared edge doesn't pass between them. The vertices of a part
blending its joints are skinned on the CPU once its box is hit. `helix-geometry`'s `Ray3d.intersectMesh` isn't used, as it tests
both sides and places each triangle in the world.

## 3. GPU copies of resources

- **A table for each kind, by the handle:** textures (an `ImageData` with its mipmaps), meshes (a `MeshData` as one interleaved
  static buffer and an index buffer, its bounds retained), font atlases, a surface shader's programs and pipelines, and a
  `ModelData`'s meshes and images through the same tables. A material doesn't have a GPU copy: its values are written into each
  draw's block.
- **Created at the first draw,** not at the load, as helix-raylib's `Textures` does, so a resource that isn't drawn doesn't occupy the
  GPU. A node whose resource loads isn't drawn. A UI image, a sprite or a surface whose image failed to load is drawn solid magenta
  (`0xffff00ff`). A failure then stands out, and a load arriving a frame or two later doesn't flash. A `Sprite3d` without an image is
  a white square, as its doc states.
- **Replaced** through `Resources`' replace listeners (README open point 1): the copy is disposed and created again at its next draw,
  its handle unchanged, so the nodes follow. A surface shader's program is replaced through `Shader.reloadListeners`, that program and
  its pipelines disposed and created again at its next draw, its handle unchanged.
- **Released** through `Resources`' release listeners: the buffers, the textures and a surface shader's programs are disposed.
- **Resolved once a node:** a `UiImage` retains the texture and the region it drew, and resolves them again only after its image,
  region or cell changes, or after the copies change (a replacement, a release, a lost context), so a frame doesn't look its image up
  through the registry and the table again.
- **Objects count their uses** through `Resources.beginUse` and `endUse`, as `AudioPlayer` does: a node property that refers to a
  resource begins its new handle's use and ends the old one's, and `dispose` ends each. A material is a resource (DECISIONS 98,
  question 3): the scene whose code creates it retains it, and so does each model or part it's assigned to, and it is released
  with its last use. A material retains its textures and its surface shader, and both end when it is released. A
  `Model3d.fromMesh` without a material creates one, which the model alone uses.
- **A file's images are drawn as the GPU decoded them.** A `ModelData`'s images are `EncodedImageData`s decoded for the GPU, not `ImageData`, so a
  file's image is a resource of its own, retained by the data and by each material that draws it, and its copy is created at the first
  draw, its mipmaps computed by the GPU (`createTextureFromImage`'s `mipmapped`), and disposed with the image's last use. A file's material used after the data's release still draws its image,
  and the material doesn't retain the data, which retains the material. A material's `imageHandle` is drawn with its mipmaps (`ImageData.getMipmaps`), a copy apart from the UI's.
- **A file's meshes and materials receive handles.** `Mesh3d.meshHandle` is a `ResourceHandle<MeshData>` and
  `Mesh3d.materialHandle` a `ResourceHandle<Material3d>`, so `Resources` registers each mesh and material of a `ModelData` as a
  resource of its own, used by the model's data and shared by every model created with it. A per-model copy is
  `Resources.cloneMaterial3d`.
- **A lost context in a page:** every copy is discarded and created again at its next draw from the data `Resources` retains.

## 4. Shaders

Hand-written GLSL, compiled while the application builds by helix-services' `Shader.compile` over the platform's shader compiler, in
every dialect. Each feature is a program, not a flag in the fragment stage (DECISIONS 53).

- **Surfaces:** `lit` and `unlit`, each static and skinned, and the shadow's casters, static and skinned: six programs for the
  engine's default surface, with the lit programs' shadowed twins while a light of the layer casts (`lit_shadowed.frag`), one for 1 casting light, one for 2 to
  4 and one for up to 16, as an integrated GPU runs each pixel slower for all the code a shader has, and a program
  drawing a failed texture's magenta texel. The one for 1 casting light looks its shadow up after the lights are added, where that light reaches: an
  Intel UHD 630 draws the action RPG's M4 in 21.7 ms a frame so and in 23.1 through the one for up to 4, whose shadows are looked up first. Every draw is instanced, so instancing isn't a variant.
- **Quads:** one program for the UI, the glyphs and the 2D layers' sprites, shapes and texts (`quad.vert`), a shape's quads of the
  batch's white texture, a triangle a quad whose last two corners are the same, one for the image batches, `UiImageBatch` and
  `SpriteBatch2d` (`batch.vert`), and one for `Sprite3d`,
  facing the camera (`sprite.vert`), over one fragment stage. A distance-field font's fragment stage is its own program, linked only when such a font is loaded.
- **Particles:** two programs over one vertex stage (`particles.glsl`) and one fragment stage: the particles at their own colors, and the lit
  ones, each lit at its middle in the vertex stage from the light table, linked only when an emitter is lit.
- **Decals:** `lit_decals.frag`, static and skinned, for a part under decals at `Full`: the lit stage with `decals.glsl`, always mapped and
  shadowed, so decals don't double each of the lit programs. A part without a map or a layer without shadows reads a white texel or an empty
  map. Their pictures are layers of one texture array, each level copied by a draw (`decal_picture`). `decal_cut` draws the cut triangles
  at `Simple`.
- **Trails:** one program, `trail.vert` and `trail.frag`: a ribbon's colors as they are.
- **Includes:** `surface.glsl` (the `Surface` struct and the material's reading, from helix-render's `material.glsl`, for the surface
  shaders' templates `surface.vert` and `surface.frag`), `lit_main.glsl` (the engine's lit fragment stage), `pbr.glsl`,
  `lights.glsl` (the light table: the lights of the three kinds, the cells' lists, the falloff and cones, and the hemisphere's sum), `shadows.glsl` (a
  directional or spot light's map and a point light's six faces), `skinning.glsl`, `instancing.glsl` and `color.glsl` (sRGB and tone
  mapping).
- **`Material3d.compileSurface(path)`** is a macro that compiles the application's file into the templates, its `surface` called after
  the material is read and before the lights, its optional `vertex` after the skinning. Whether the file declares `vertex` is found by
  compiling it. `Resources.createShader` retains the result as a resource, shared by the materials that use it. One surface shader
  produces the six programs, the lit programs' shadowed twins, for one casting light, for few and for more, and those with decals, fourteen, and six more that read a light volume, each created at its first draw and disposed with the
  shader's last use, each compiled with `ShaderOptions.file` so `Shaders.watch` replaces it in development. Its loose uniforms are
  gathered into `helix_uniforms` and written from the material's values, 0 for one that isn't set. Its instance uniforms (`instance
  uniform float flash;`, as Godot 4's) aren't GLSL: the file is preprocessed alone by glslang (`-E`, its `#if`s, macros and includes
  resolved), once for each stage of each program with that one's defines, the declarations read from its tokens, each written as a variable of the file's own, and the preprocessed text compiled
  in the templates, its `#line` markers naming the file's lines. The stages assign them from the record's vec4 of instance values
  before the file's functions. Each record contains the model's value of each, its skeleton's owner's, the material's, or 0. More
  than four floats, another use of `instance`, a texture or a block of its own stops the build. The instance uniforms are one record,
  so a file whose instance uniforms differ between its programs or stages stops the build too.
- **A material's other textures** (metallic and rough values, normal map, occlusion, emission: `maps.glsl`) are read by the lit programs' mapped
  twins, `lit_mapped.frag` and `lit_mapped_shadowed.frag`, so a material without any is drawn by the same program as before. One it
  doesn't have is a white texel, and the normal map's scale is then 0. A surface shader's lit programs read them all, each under a uniform that states
  whether the material has it, so its count of programs stays the same. The normal map's directions on the surface are computed in the
  fragment stage from how the position and the texture coordinate change between pixels, so a mesh doesn't need tangents, and a
  file's aren't read.

## 5. What is cribbed

| From | File | Becomes |
| --- | --- | --- |
| helix-raylib | `internal/Frame.hx`, its sprite runs (a 52-byte instanced quad record) and `shaders/sprite.vs` | the quad batch for the UI, the glyphs and `Sprite3d` |
| helix-raylib | `internal/Program.hx` | the program table, pipelines by state |
| helix-raylib | `internal/Textures.hx`, `internal/MeshGpu.hx` | the GPU copies, created at the first draw, restored after a lost context |
| helix-raylib | `internal/Skinning.hx`, `shaders/skinning.glsl` | the bone palette and its include |
| helix-raylib | `extras/Lighting.hx`, `extras/Light.hx` (the rule for which lights reach a draw, the falloff and cone) | `DirectionalLight3d`, `PointLight3d`, `SpotLight3d` |
| helix-raylib | `shaders/pbr.glsl`, `pbr.vs`, `pbr.fs`, `pbr_vertex.glsl`, `instancing.glsl`, `lights.glsl` | the lit programs, with the three kinds of light |
| helix-raylib | `internal/Shadows.hx` (a directional fit snapped to texels without cascades, a spot light's cone, a point light's six faces), `ShadowSlots.hx`, `shaders/shadows.glsl`, `shadow.fs` | the shadow passes, 4 casters |
| helix-raylib | `internal/Emitters.hx`, `internal/EmitterDraws.hx`, `shaders/particle.vs`, `particle.fs` | the particles |
| helix-raylib | `internal/LitProgram.hx`, `internal/Surfaces.hx` | tangents at the first draw, a material's values through a hook |
| helix-raylib | `internal/DefaultFont.hx` | the built-in font (question 2) |
| helix-raylib | `modules/RTextureDraws.hx` (the nine-patch) | `UiSkin`'s nine slices |
| helix-render | `TextLayout.hx`, `GpuFont.hx` | the labels' layout and the font kinds |
| helix-render | `GpuMesh.hx` (each joint's box) | the skinned parts' culling |
| helix-render | `Batch3d.hx` (instance records, the run sort), `shaders/material.glsl` | the opaque pass and `surface.glsl` |
| helix-legacy | `render3d/Renderer3D.hx` | the walk: world matrices only where changed, the sort, the records |
| helix-legacy | `render3d/CameraFollow3D.hx`, `render3d/View3D.hx` | `Camera3d.follow`, `project`, `computeRay` |
| helix-legacy | `render3d/Sprites3D.hx` | the sprites' sort by blend |
| helix-legacy | `scene/transition/Fade.hx`, `scene/LoadingScreen.hx` | the Fade quad, the failed-load screen |
| helix-legacy | `ui/Button.hx`, `ui/Slider.hx`, `ui/TouchStick2D.hx` | `UiButton`, `UiSlider`, `UiStick` |
| the earlier C renderer | `src/wgr_scene.c` (the radix sort of depths), `docs/HISTORY.md` "Shadows" | the transparent sort, the shadow checks |

Expected to move down into a shared library later, once both engines contain them and the copies agree: the bone palette, the shadow
fits of the three kinds of light with `shadows.glsl`, `pbr.glsl`, the particles' simulation and programs, the quad batch, the GPU copies' tables, and the text layout. Each moves when the second copy exists, not before.

## 6. Platform changes Gyre would request

1. **An sRGB texture format** (`Rgba8Srgb`). Pros: textures are filtered and minified in linear light, and a sample's decode is the
   GPU's; WebGL2, sokol_gfx and SDL_GPU each have one. Cons: a format in three adapters and the platform's tests, and mipmaps computed
   on the CPU must be averaged in linear light (`ImageData.getMipmaps` gains a mode); helix-raylib wouldn't use it, as raylib blends in
   sRGB. Meanwhile: decoded in the fragment stage, as helix-raylib's PBR shader does.
2. **Mipmaps computed on the GPU:** present, `createTextureFromImage`'s `mipmapped`, which a file's images are drawn with. A page would
   otherwise read each image back from the browser to resize it. Its cost: the levels differ slightly by GPU, and are averaged in stored
   values with alpha apart, where `ImageData.getMipmaps` weights them by alpha.
3. **A uniform block shared by a pass's draws.** Pros: the camera and the lights are written once a pass, not with each draw. Cons:
   SDL_GPU pushes uniforms with each draw, so it would be emulated there, and instancing reduces Gyre's draws. Recommended against
   until the game rung's draw count is measured. Meanwhile: the block's bytes are passed with each draw.

## 7. What it unblocks

`Node3d.resetInterpolation`, `computeWorld`, `computeWorldPosition` and `computeBounds`; `Camera3d.follow`, `isInView`, `computeRay`
and `project`; `UiNode.computeRectangle` and `hovered`; the `extern` types (`Model3d`, `Mesh3d`, `Sprite3d`, `ParticleEmitter3d`,
`DirectionalLight3d`, `PointLight3d`, `SpotLight3d`, `HemisphereLight`, `Material3d`, `AnimationLayer3d` and the UI kinds) become
classes; the `Fade` transition is drawn rather than displayed as a `Cut`; and a failed load is displayed on the screen, as `Scene`'s
doc states. Every member is built, and none is refused as unbuilt.

## 8. How it is measured

**Sizes.** A ladder for Gyre in `tools/gen_sizes.py`, `'gyre': (ROOT / 'engines/gyre/tests/sizes', ['-lib', 'helix-gyre'])`, a rung
added by each step: 1-window (a scene cleared), 2-ui (a panel and an image), 3-text (a label in the built-in font), 4-model (a glTF
under the default sun), 5-skinned (its animation played), 6-lit (four lights over the skinned model), 7-shadows, 8-particles,
then the audio and game rungs (a Wardens scene with its UI), in helix-raylib's ladder's order. The 2D slice's rungs follow 8-particles,
built on 2-ui rather than on the rung before it, as the tool orders a ladder by number alone: 9-2d-sprites, then 10-2d-sprite-batch
on it, 11-2d-animated-sprites (a sheet created in code) on that, 12-2d-aseprite-sheet (Aseprite's reader), then a rung for each shape
and the text, each on the one before: 13-2d-rectangle, 14-2d-circle, 15-2d-line, 16-2d-polygon and 17-2d-text, then 18-2d-pick, 19-2d-particles and 20-2d-tile-map (SCENE2D.md). 21-3d-pick is 5-skinned with `SceneLayer3d.pick`. The proposed gate: each rung with a counterpart in
helix-raylib's ladder is at most that rung plus 2 KB gzip (1-window, 3-text, 2-ui against 4-texture, 4-model against 6-model,
5-skinned against 7-skinned, 6-lit against 8-lit, 9-audio, 10-game), DECISIONS 39's bar (decided). The model and skinned rungs are allowed
the lit path besides, 3.1 KB gzip measured in the skinned rung: Gyre draws a model lit under a default sun and ambient light without
the application requesting it, where helix-raylib's two rungs draw unlit and don't contain lighting code. The skinned rung measures
100.0 KB against helix-raylib's 97.7. An application whose models are all unlit links that path too, which is left to a later pass on
size. The shadows and particles rungs
record their increment. After that, gen_sizes' tolerance applies to every rung. The scenes example measures 21.7 KB gzip today, against
helix-raylib's 1-window at 36.4.

**Speed.** A contender `tools/speed/contenders/gyre/` for `tools/gen_speed.py`: the bunnymark at 800 by 450, each bunny a `UiImage` moved
in `update` (decided), and later the robots, each a `Model3d` playing at its own time. Raylib C is the control in every run, on a quiet machine,
and native times are written from headed runs once the user approves them. The gates (decided): at 200k bunnies Gyre isn't slower than
raylib C on the same target (11.8 ms in a page and natively on GL), with its ratio to helix-raylib (4.6 and 3.9 ms) reported, a node a
bunny costing more than a call a bunny; on the robots at 400, within 10% of helix-raylib.

## 9. The order of building it

Each step adds its rung and an example, checked natively on a private display and as a headless page, with pixels read back in its
tests through a recording `IGraphics` cribbed from helix-render's tests.

1. **The core and the UI's rectangles.** The renderer installed in the frame, the GPU copies' tables with `Resources`' listeners, the
   quad batch, the layout pass, `UiPanel` (a color), `UiImage`, `UiBar`, `computeRectangle` and `hovered`.
2. **Text and the overlays.** Font atlases, `UiLabel`, the built-in font, `UiSkin`'s nine slices, `UiButton`, `UiSlider`, `UiStick`,
   the Fade transition and the failed-load screen. The bunnymark contender is added here.
3. **The walk and the camera,** without the GPU: world matrices, interpolation, `Node3d`'s computations, `Camera3d`'s view, `follow`,
   `isInView`, `computeRay` and `project`.
4. **Models, unlit.** Meshes uploaded, culling, the opaque sort and its instanced runs, `Material3d` as a resource
   (`createMaterial3d`, `cloneMaterial3d`, a file's materials and meshes registered with its data), `Model3d.fromMesh`, replacement in
   place.
5. **Light.** The PBR programs, `DirectionalLight3d`, `PointLight3d`, `SpotLight3d`, `HemisphereLight`, the light table and its lists
   by cell, the default sun and its ambient, tone mapping.
6. **Transparency and `Sprite3d`.** The back-to-front pass and the additive pass.
7. **Skinning and animation.** `AnimationLayer3d`, the bone palette, `bindSkeleton`, `createBoneNode`, `computeBoneWorld`. The robots
   contender is added here.
8. **Shadows,** the three kinds, with the pillar test.
9. **Particles.**
10. **Surface shaders:** `compileSurface` and `Resources.createShader`, the models' instance values, replacement in development.

## 10. Questions

1. **The package:** decided, `helix.gyre.renderer`.
2. **Fonts:** decided. The built-in font is helix-raylib's bitmap sheet, drawn at 20 design pixels (`UiLabel`'s doc states 20), so a
   label needs neither a rasterizer nor a font file. A font baked ahead is read without the rasterizer: helix-services' `FontBaker.bake` bakes a
   TrueType or OpenType font at given sizes into a BMFont's `.fnt` and a PNG page (or a distance-field atlas), with the native
   rasterizer's glyphs, and `Resources.loadBmFontData` reads it through the assets and the images alone. JetBrainsMono-Regular.ttf at
   20 pixels bakes into a 16.7 KB `.fnt` and an 11.3 KB page (1.8 and 11.0 KB gzip), against the TTF's 274 KB (129 KB gzip). A TrueType
   font stays available behind its own load, `Resources.loadFontData(path, size)`, whose first call installs the services' `Fonts` and
   the platform's rasterizer.
3. **A material's lifetime:** decided by the resource's definition (DECISIONS 98). A material is a resource created through
   `Resources.createMaterial3d` or `cloneMaterial3d`. The scene whose code creates it retains it, and so does each model or part it's assigned
   to, and it is released with its last use, its uses of its textures and its shader ending then. A file's materials
   are resources shared by every model created with its data.
4. **The bunnymark's bunnies as `UiImage` nodes,** the 2D path Gyre has before its 2D slice: decided. `Sprite3d` isn't timed.
5. **The gates:** decided. Each matching rung within 2 KB gzip of helix-raylib's, the model and skinned rungs with the lit path's 3.1 KB besides, the bunnymark at 200k not slower than raylib C, and
   the robots within 10% of helix-raylib.
6. **Light limits:** decided. Directional, point and spot lights, each a `Light3d`, as helix-raylib's Lighting extra has them. A
   surface is lit by every light that reaches it, listed by the cells of the camera's view. The hemisphere lights are summed. At most 16 lights of any kind cast shadows, one past them
   logged once and drawn without shadows.
7. **Drawn straight to the screen,** tone mapped in the fragment stage, without a render target until a setting of
   `GraphicsSettings` or a post effect requires one: decided.
8. **The failed-load screen** drawn over the current scene until the next `changeScene`, when the application sets
   `Application.failedLoadsDisplayed`: decided.
9. **The Fade's timing:** decided. The fade starts at `changeScene`, and the scene changes once the color covers the view and the next
   scene is ready.
10. **The platform changes:** decided. The sRGB format is proposed once step 5 measures the shader's decode. The
    shared uniform block is proposed later.
