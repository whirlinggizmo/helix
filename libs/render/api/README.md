# helix.render

Generated from the doc comments by `tools/gen_apidoc.py`.

## Packages

- `helix.render`
  - [Batch2d](Batch2d.md):  Provides 2D drawing: sprites, shapes and text, in a camera's world units or the viewport's pixels, through as few GPU draws as their order allows.
  - [Batch3d](Batch3d.md):  Provides 3D drawing through a camera or through views: meshes and models with their materials, lit, shadowed and fogged, skinned, morphed and instanced; the environment's background; and the batch draws, for what doesn't have a mesh: lines, debug shapes, billboards, points, triangles, and sprites, shapes and text in a plane.
  - [ColorSpace](ColorSpace.md): Specifies how a texture's texels are read by helix-render's own shaders: as sRGB colors, decoded to linear light, or as linear values.
  - [CubeTexture](CubeTexture.md):  Represents a cube of six square images on the GPU, sampled by direction: a skybox an application's shader draws, or a reflection it reads (`samplerCube`).
  - [DirectionalLight3d](DirectionalLight3d.md):  Represents the sun: light from one direction, reaching everything alike, wherever it is.
  - [DrawList2d](DrawList2d.md):  Represents 2D drawing recorded once and replayed by a `Batch2d` as often as required (`Batch2d.drawList`), under a transform: a HUD panel, a level's static decoration, a shape built of many calls.
  - [DrawList3d](DrawList3d.md):  Represents 3D drawing recorded once and replayed by a `Batch3d` as often as required (`Batch3d.drawList`), under a transform: a debug grid, a path, gizmos, a group of props placed together.
  - [Environment3d](Environment3d.md): Represents a place's light apart from its lights: the ambient light reaching every surface evenly, an environment map lighting and reflecting the lit materials, and the background behind everything.
  - [EnvironmentBake3d](EnvironmentBake3d.md):  Represents the preparing of an environment map on the CPU, a step at a time, so that it spreads over frames: from a picture of all around, its light for image-based lighting and its background.
  - [EnvironmentMap3d](EnvironmentMap3d.md): Represents an environment map on the GPU: the irradiance, prefiltered cube and background cube a finished `EnvironmentBake3d` produced.
  - [Fog3d](Fog3d.md): Represents fog: what is drawn fades toward a color with its distance from the camera.
  - [FogMode3d](FogMode3d.md): Specifies how fog thickens with distance from the camera.
  - [GpuFont](GpuFont.md):  Represents a font ready to draw: helix-services' `FontData` with its atlas on the GPU.
  - [GpuMesh3d](GpuMesh3d.md):  Represents a mesh on the GPU: its vertices and indices, uploaded once and drawn as often as required (`Batch3d.drawMesh`).
  - [GpuModel](GpuModel.md):  Represents a model on the GPU: its meshes uploaded, its images converted to textures, its materials converted to `Material3d`s over them.
  - [HemisphereLight](HemisphereLight.md):  Represents light from the sky above and the ground below: a surface facing up receives the sky's color, one facing down the ground's, one between a blend, not from any one direction.
  - [Light3d](Light3d.md): Represents a light that a `Batch3d` lights its lit materials with: a `DirectionalLight3d`, a `PointLight3d`, a `SpotLight3d` or a `HemisphereLight`.
  - [LightShadow3d](LightShadow3d.md):  Represents how a light's shadows are produced: its shadow map's size and reach, its bias against a surface shadowing itself, and how soft and dark its shadows are.
  - [Material3d](Material3d.md):  Represents how a mesh's surface is drawn: its shading and the colors, textures and values it uses, how it is blended, culled and depth-tested, and the application's own shader when it has one.
  - [MeshState3d](MeshState3d.md):  Represents state a mesh draw uses in place of its material's: its blend, depth test, depth write, cull and color channels, each null for the material's own.
  - [PointLight3d](PointLight3d.md):  Represents a light from a point, in every direction, falling off with the square of the distance and, with a range, to zero at it.
  - [PolygonMode3d](PolygonMode3d.md): Specifies how a `Batch3d` draws the triangles of a mesh or of `drawTriangles`: filled, as their edges, or as their corners.
  - [RenderTarget2d](RenderTarget2d.md):  Represents a texture that draws are rendered into: a pass between `Renderer.beginTarget` and `Renderer.endTarget` draws into it, and it is then drawn or sampled like any texture.
  - [Renderer](Renderer.md):  Provides drawing over the platform's graphics: the textures, meshes and fonts an application draws with, and the frame they are drawn in, pass by pass.
  - [Shading3d](Shading3d.md): Specifies how a `Material3d` is shaded by the batch's lights.
  - [SpotLight3d](SpotLight3d.md):  Represents a point light shining in a cone: full inside its inner cone, fading to zero at its outer, falling off with distance as a `PointLight3d` does.
  - [TargetDepth](TargetDepth.md): Specifies the depth a render target has; its multisampling is chosen apart (`Renderer.createRenderTarget`'s `msaaSampleCount`).
  - [TextAlign](TextAlign.md): Specifies where each line of a `TextLayout` is positioned across its box.
  - [TextLayout](TextLayout.md): Represents text laid out in lines: broken at line breaks and, with a width, wrapped between words, each line aligned in its box.
  - [Texture2d](Texture2d.md):  Represents an image on the GPU, drawn as a sprite, read by a material, or bound to a shader.
  - [TextureRegion2d](TextureRegion2d.md): Represents a rectangle of a texture drawn as a sprite: a frame of a sprite sheet, an image on an atlas, or the whole texture, with the point it is placed and turned by.
  - [ToneMapping](ToneMapping.md): Specifies how linear light, which can exceed 1, is mapped into the 0 to 1 an sRGB target stores, after the exposure.
  - [View3d](View3d.md):  Represents one view a `Batch3d` draws through: where the eye is and how it projects, as matrices, and the rectangle of the pass it covers.
- `helix.render.effects`
  - [BloomEffect](BloomEffect.md): Represents bloom: light past a threshold spread around it, as a bright light glows in a lens or an eye.
  - [ColorGradeEffect](ColorGradeEffect.md): Represents color grading on encoded colors, after the resolve: brightness, contrast and saturation, then a look-up table.
  - [FxaaEffect](FxaaEffect.md): Represents FXAA: edges smoothed by their contrast in the encoded frame, an antialiasing for a frame drawn without multisampling.
  - [PostProcess](PostProcess.md): Provides post-processing: a frame drawn into a texture, passed through a chain of screen effects and resolved into the current pass.
  - [ScreenEffect](ScreenEffect.md):  Represents an effect over a whole frame in a `PostProcess` chain: `BloomEffect`, `ColorGradeEffect`, `FxaaEffect`, a `ShaderEffect`, or an application's own.
  - [ScreenFrame](ScreenFrame.md):  Represents what a screen effect draws from in a `PostProcess` chain, this frame: the frame it changes, its size, the time, and the intermediate targets it requested.
  - [ShaderEffect](ShaderEffect.md):  Represents a screen effect of one pass through an application's own shader, drawn over the whole frame: a fragment stage reading `sourceTexture`, `sourceSize` and `time` (filled by the chain), and its own values.
