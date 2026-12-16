# helix-render

Drawing over [helix-platform](../platform/README.md)'s graphics and [helix-services](../services/README.md)' shaders: 2D and 3D
batches, draw lists, text, unlit and lit materials, lights, shadows, environment maps, points, views for stereo and post-processing.
It is set aside (see Set aside below): an application draws with helix-raylib or Gyre, and an engine isn't built on helix-render.

| Package | What |
|---|---|
| `helix.render` | `Renderer`: textures, render targets, cube textures, meshes, models and fonts on the GPU, and the frame, recorded pass by pass and drawn at its end. `Batch2d` and `DrawList2d`: sprites, shapes and text in a camera's units or the viewport's pixels, batched into as few GPU draws as their order allows. `Batch3d` and `DrawList3d`: meshes and models with their `Material3d`s, instanced and skinned, and lines, points, triangles, billboards, sprites, shapes and text, through a camera or several `View3d`s at once. `GpuFont` and `TextLayout`: text measured, wrapped and aligned. Lights, `Environment3d`, `Fog3d`. |
| `helix.render.effects` | `PostProcess`: a linear frame presented on the screen by the renderer's exposure and tone mapping, with bloom, grading, FXAA or an application's own pass between. |

It depends on helix-services (images, fonts, models and shaders), helix-platform, helix-formats, helix-geometry, helix-math and
helix-log.

## Using it

```
-lib helix-render
-D helix-company=<company>
-D helix-product=<product>
```

The two names are required. They specify where the application's saves and cache are stored, so two applications remain separate, and
natively they name the application to the system. Each is one directory's name. A build without them fails, stating so.

Until it is on haxelib, install it and the libraries it depends on from GitHub:

```
haxelib git helix-math https://github.com/whirlinggizmo/helix main libs/math
haxelib git helix-formats https://github.com/whirlinggizmo/helix main libs/formats
haxelib git helix-platform https://github.com/whirlinggizmo/helix main libs/platform
haxelib git helix-geometry https://github.com/whirlinggizmo/helix main libs/geometry
haxelib git helix-log https://github.com/whirlinggizmo/helix main libs/log
haxelib git helix-services https://github.com/whirlinggizmo/helix main libs/services
haxelib git helix-render https://github.com/whirlinggizmo/helix main libs/render
```

## Set aside

helix-render was built in stages from its agreed API (docs/DECISIONS.md, 34) through stage 3, and is set aside there (DECISIONS 53):
engines don't draw on it, since helix-raylib's rebuild on it failed its size and speed gates, and its later stages wait for an engine
that requires them. It remains on main with its examples, tests and checks. Every member of a later stage throws, naming its stage.

1. **Done:** the renderer and its recorded frame (target passes, copy on write, clears in order, viewport and scissor), textures,
   render targets and cube textures, `Batch2d` and `DrawList2d` (sprites, shapes, text, draw lists, culling), fonts and text layout,
   and `Batch3d`'s unlit work: views, the batch draws (lines, points, triangles, billboards, sprites, shapes and text in a plane),
   unlit meshes and models (tints, `MeshState3d`, instancing, skinning by a bone texture, polygon modes), `DrawList3d`, and the
   compile macros for an application's own shaders.
2. **Done:** lit materials and lights: `Lambert`, `Phong` and `MetallicRoughness` (with clearcoat, sheen, specular and ior) shaded by
   `DirectionalLight3d`, `PointLight3d`, `SpotLight3d` and `HemisphereLight` in three.js's units and formulas, each draw by the 8 lights
   reaching its box most, and by the ambient light; normal, metallic-roughness, occlusion, emissive and light maps; flat shading;
   `lighting.glsl` and `material.glsl` for an application's own lit shader; and a mesh drawn as points larger than a pixel. An
   application that doesn't provide a light doesn't link any of it (`Light3d` states what links it), and a lit material there is drawn
   black.
3. **Done:** shadows: a directional light's map or up to 4 cascades, a spot light's map and a point light's six, cast by lights with
   `castsShadow` set, from the meshes drawn with `Batch3d.castShadows` on and onto those drawn with `receiveShadows` on, with bias in
   texels, a normal offset, softness and darkness (`LightShadow3d`).
4. Environment maps and the background.
5. Post-processing.
6. Fog.
7. Morph targets.

Waiting on the libraries below (docs/ROADMAP.md): `TargetDepth.Texture` until the platform samples depth; the second texture
coordinates (`occlusionTexture` and `lightTexture` read the first set until helix-geometry's `MeshData` contains a second).

## A frame

```haxe
var renderer = new Renderer(graphics);
var batch = new Batch2d(renderer);
var ship = renderer.createTexture(shipImage);
// each frame:
renderer.beginFrame(window.framebufferWidth, window.framebufferHeight, 0xff101820);
batch.begin();
batch.drawTexture(ship, 100, 80);
batch.end();
renderer.endFrame();
graphics.present();
```

A frame is recorded as it is drawn and reaches the GPU at `endFrame`: the shaders built, then each render target's pass in the order
begun, then the screen's. A draw that reads a render target reads it as it was at that point of the frame; a target drawn into again
after something read it is copied on write.

## Shaders

An application's own shader is helix-services' (`Shader`, `ShaderValues`), compiled while the application builds by the type that owns
its vertex stage: `Batch2d.compileShader` and `compileShaderStages` for sprites, shapes and text, `Batch3d`'s for the batch draws,
`Material3d`'s for meshes, `ScreenEffect`'s for a screen pass, and `Batch3d.makeShaderExpr` for a layer's own macro. Each type's doc
comment lists the names it populates; a shader reads what it declares. The includes helix-render provides:

| Include | What |
|---|---|
| `<helix/render/shaders/view.glsl>` | The `View` block: a view's matrices, its viewport, the target's kind, exposure, tone mapping and fog (`View3d`). |
| `<helix/render/shaders/clip.glsl>` | The clip planes, `clipPlanes` and `clipPlaneCount` (`Batch3d.clipPlanes`), for an application's own stage that reads them; not declared anywhere else. |
| `<helix/render/shaders/color.glsl>` | `decodeSrgb`, `encodeSrgb`, `applyToneMapping`, `applyFog`, `encodeColor`, `writeColor` (`View3d`). |
| `<helix/render/shaders/batch.glsl>` | A batch draw's attributes, uniforms and outputs, and `placeBatchVertex` (`Batch3d`). |
| `<helix/render/shaders/mesh.glsl>` | A mesh's attributes, the per-draw uniforms and outputs, and `placeVertex`: skinned and instanced (`Material3d`). |
| `<helix/render/shaders/lighting.glsl>` | The `Lighting` block, the draw's lights and the shadings (`Batch3d`). |
| `<helix/render/shaders/material.glsl>` | A material's names, `readMaterialSurface`, `shadeMaterial`, `writeMaterialColor` (`Material3d`). |

## Colors

What a target contains is its format's: RGBA8 and the screen contain sRGB, RGBA16F contains linear light. 2D draws as stored into sRGB
and decodes into linear. 3D works in linear light and encodes for the target; the batch draws and an `Unlit` material with `colorSpace`
Srgb multiply as stored, as raylib does, so its colors pass through.

## Examples

Each example in `examples/` demonstrates one thing, and builds from the hxml files beside it, as the platform's do (`-D sdl_gpu` and
`build-native-gpu.hxml` draw with SDL_GPU):

- `sprites`: sprites split from a sheet and flipped, shapes from a white texel on the same sheet in one GPU draw with them, a wrapped
  text panel recorded once as a `DrawList2d`, and a measured label, under a following camera.
- `targets`: a render target drawn into, read, and drawn into again in one frame (copy on write), with a clear recorded mid-batch, a
  viewport and a scissor.
- `unlit`: `Batch3d`'s unlit work: an instanced mesh with per-copy colors, a model drawn with a tint and a `MeshState3d`, lines,
  points of one pixel and large ones, a grid recorded as a `DrawList3d`, and text in a plane.
- `lit`: lit materials and lights: spheres shaded Lambert, Phong and MetallicRoughness (metallic, and with a clear coat) under a sun, a
  hemisphere light, a point light and a spot light, and a cube lit only by its emissive light.
- `shadows`: a turning box and a still pillar over a plane, under a sun casting through two cascades and a spot light casting its
  own, softer and tinted blue.

Its tests are in `tests/`: the CPU-side work (layout, culling, batching, copy on write) on every target (`helix.py test`), and pixel
checks drawn on each graphics adapter (`tools/test_render.py`).

The API reference is [api/](api/README.md), one page per package. [llms.txt](llms.txt) is a one-page summary for agents: what an
application draws with instead, and the library's own calls.
