# Batch3d

[Back to the library](README.md)

*class* in [`libs/render/src/helix/render/Batch3d.hx`](../src/helix/render/Batch3d.hx), `import helix.render.Batch3d;`
Types of other libraries it names: [`import helix.geometry.Aabb3d;`](../../geometry/api/Aabb3d.md), [`import helix.geometry.Camera3d;`](../../geometry/api/Camera3d.md), [`import helix.math.Matrix4;`](../../math/api/Matrix4.md), [`import helix.platform.Blend;`](../../platform/api/Blend.md), [`import helix.platform.ColorChannels;`](../../platform/api/ColorChannels.md), [`import helix.platform.CullFace;`](../../platform/api/CullFace.md), [`import helix.platform.DepthTest;`](../../platform/api/DepthTest.md), [`import helix.services.shaders.Shader;`](../../services/api/Shader.md), [`import helix.services.shaders.ShaderOptions;`](../../services/api/ShaderOptions.md), [`import helix.services.shaders.ShaderValues;`](../../services/api/ShaderValues.md).


Provides 3D drawing through a camera or through views: meshes and models with their materials, lit, shadowed and fogged, skinned, morphed and instanced; the environment's background; and the batch draws, for what doesn't have a mesh: lines, debug shapes, billboards, points, triangles, and sprites, shapes and text in a plane.

An application constructs one over its `Renderer`, and between `Renderer.beginFrame` and `endFrame` draws between `begin` (or `beginViews`) and `end`. Units are world units, right-handed with +y up; colors are 0xAARRGGBB, sRGB.

**What `begin` reads.** The camera or views, `lights`, `environment`, `fog`, and the renderer's `exposure` and `toneMapping` are read at `begin` and remain in effect until `end`.

**Draw state.** `blend`, `depthTest`, `depthWrite`, `cull`, `colorWrite`, `polygonMode`, `pointSize`, `pointSizeAttenuated`, `shaderValues`, `customData`, `castShadows`, `receiveShadows`, `clipPlanes`, `fogged` and `toneMapped` are read at each draw, as `culling` and `shapeRegion` are. They are retained across `begin`s, `beginViews` and frames, as raylib's rlgl state is: a value set remains in effect until the application sets another. `resetState` restores the draw state to its defaults.

**Views.** `begin(camera)` draws through one view, the camera's, covering the renderer's viewport. `beginViews` draws through several at once, each with its own matrices and rectangle: every draw is drawn once in each view, in the order provided, so the two eyes of a headset or two split screens observe one scene drawn once by the application. Lights are chosen, shadows fitted and draws culled for all the views together: a draw is skipped only when it is out of every view.

**Light.** A material is shaded as its `shading` specifies by the lights in `lights` (any number; each draw by the 8 that reach it most: each light's brightness through its falloff at the nearest point of the draw's box, and a spot's cone toward the box, widened by how far the box reaches from its center), the ambient light and environment map of `environment`, and its own maps, in linear light. A batch draw whose application's shader reads the lights is lit by the 8 that reach the first view's eye most.

**Shadows.** At most 4 lights cast, on every target: each of the first 4 lights in `lights` that casts (`Light3d.castsShadow`) has its map drawn before the pass the batch draws in, at `Renderer.endFrame`, from the meshes this batch drew casting that its volume contains, and is read by those drawn receiving (`LightShadow3d` describes how). A mesh casts when both the batch's `castShadows` and its material's are on, and receives when both `receiveShadows` are. A caster is drawn as it is drawn in color: skinned, morphed, instanced, cut by `alphaCutoff`. The batch draws don't cast or receive. The shadow code is compiled into the lit stage (`shadows.glsl`), a few kilobytes of text that compress to very little; an application that never casts may build with `-D helix_render_no_shadows` to omit it, and a light set to cast in such a build stops the application, naming the define.

**Targets.** What a target contains is its format's. Into an RGBA8 target or the screen, which store sRGB, lit color and a material with `toneMapped` on are exposed and tone mapped by the renderer's `exposure` and `toneMapping`, everything is encoded, and the GPU blends the encoded values, so a blended surface mixes as sRGB colors do. Into an RGBA16F target, which stores linear light, everything is written linear, not exposed, tone mapped or encoded, and blends linearly: `PostProcess.draw` resolves it by the same pair.

**The batch draws' colors are multiplied as stored.** A batch draw's vertex color, tint and texel are multiplied as the 0xAARRGGBB values and the texture store them, without a decode, as raylib and `Batch2d` multiply them: a 0x80 tint on a 0x80 texel produces 0x40. Into an sRGB target the product is written as it is, unless fog reaches it (`fogged`) or it is tone mapped (`toneMapped`): then it is decoded once, fogged, exposed and tone mapped as they specify, and encoded. Into an RGBA16F target it is decoded once and written linear.

**Points.** A point of `pointSize` 1, not attenuated, is the one pixel its position falls in, on every graphics adapter, shaded as its vertex; a larger one is a square facing the screen, generated in the vertex stage, with its texture across it. A mesh's larger points (`polygonMode` Points) are each vertex's square, its records read one a GPU instance, so an instanced mesh's are a GPU draw for each copy; an application's own vertex stage that doesn't read `vertexCorner` draws them as one-pixel points.

**Sprites, shapes and text in a plane** (`drawSprite`, `drawTextureRegion`, the shapes from `fillTriangle` to `strokePolygon`, `drawText`, `drawTextLayout`) are what a layer drawing all its 2D through this batch requires, as raylib's rlgl does: wire and point modes and views (stereo) then reach its 2D too. Each is drawn in the plane z 0 of its transform, x across and y down the texture, as `Batch2d` draws it, so under an orthographic view whose y runs down (`View3d.setFromScreen`, raylib's 2D) it is upright in pixels; in a world whose y runs up, a transform scaled by -1 in y stands it up. They generate their corners on the CPU as `Batch2d` does, and join one GPU draw with the batch draws around them that share their texture; shapes are drawn from `shapeRegion`. Lines, outlines and curves are constructed from triangles, as many as maintain a curve's edge within a quarter of a unit of the plane (a pixel under `View3d.setFromScreen`); a thickness is in the plane's units, centered on the edge or the line. An application drawing only 2D uses `Batch2d`.

**An application's shader** for the batch draws (`shaderValues`) is compiled by `compileShader` (a fragment stage over the batch's vertex stage) or `compileShaderStages`; a mesh's is its material's (`Material3d`). The batch populates, by name, what it declares; both batches populate the same names, so one shader serves both (`makeShaderExpr`). For a batch draw, the attributes:

| Name | Type | What | |---|---|---| | `vertexPosition` | vec3 | The vertex, in world units, moved by the draw's transform. | | `vertexTexCoord` | vec2 | The texture coordinates, 0 to 1 across the texture, v down. | | `vertexNormal` | vec3 | `drawTriangles`' normal; 0, 0, 1 for the others. | | `vertexColor` | vec4 | The vertex's color times the tint, 0 to 1, as stored. | | `vertexCustomData` | vec4 | `customData` as the draw was issued. | | `vertexCorner` | vec2 | A wide line's or a large point's corner, -1 to 1 (a line's x along it, start to end; y across it); 0, 0 for a vertex drawn where it is. | | `vertexLineEnd` | vec3 | The other end of a wide line's segment, in world units. |

And the uniforms:

| Name | Type | What | |---|---|---| | `baseColorTexture` | sampler2D | The draw's texture, the region's, the font's atlas, `shapeRegion`'s, or white. | | `fontKind` | int | As `Batch2d` populates it. | | `model`, `normalMatrix` | mat4 | Identity: the batch moves the vertices itself. | | `modelViewProjection` | mat4 | The view's `viewProjection`. | | `baseColor` | vec4 | White: a batch draw doesn't have a material. | | `lineWidth` | float | The draw's line width, in framebuffer pixels. | | `pointSize`, `pointSizeAttenuated` | float, int | The draw state's. | | `clipPlanes`, `clipPlaneCount` | vec4[4], int | The draw state's planes. | | `fogged`, `toneMapped` | int | The draw state's, 1 for true. |

With them the view's names (`View3d`). A name the application writes on its values is overwritten by the batch's.

**Names mapped by `Shader.withNames`** are populated exactly as names declared in the GLSL: a shader written for raylib's names, its `mvp`, `matView`, `colDiffuse` and `texture0` mapped to `modelViewProjection`, `viewMatrix`, `baseColor` and `baseColorTexture`, is populated as one declaring those names, a loose `viewMatrix` written per draw as `View3d` specifies. The batch shares the blocks itself: each draw reads the view's `View` block and the batch's `Lighting` (the `ShaderScene` written at `begin`) wherever the shader declares them, so the application doesn't set a `ShaderValues.scene` or share a block, and a scene it sets on its values is not read for them.

**The batch's vertex stage** passes, read by name in a fragment stage: `texCoord` (vec2), `color` (vec4, as stored), `customData` (vec4), `normal` (vec3) and `worldPosition` (vec3, what the clip planes cut by).

**An application's own vertex stage** (`compileShaderStages`, `makeShaderExpr`) may place its vertices itself, declaring the attributes, uniforms and outputs it uses, as raylib's GLSL 330 vertex stages do (`gl_Position = mvp * vec4(vertexPosition, 1.0)`). It then loses what the batch's stage generates from `vertexCorner`: wide lines are drawn as one-pixel lines and large points as one-pixel points, their middles, as the build detects that the stage doesn't call `placeBatchVertex`; and the planes cut it only where it writes `worldPosition`. Or it includes `batch.glsl` (`#include <helix/render/shaders/batch.glsl>`), which includes `view.glsl` and declares the attributes and uniforms above and the five outputs, so the stage doesn't declare any of them, and provides one function:

```glsl
// Places a batch draw's vertex as the batch's own stage does, from a position and a wide line's other end the stage may have moved
// (passing vertexPosition and vertexLineEnd doesn't change anything): a wide line's or a large point's corner pushed out across the
// screen by vertexCorner, lineWidth and pointSize. Returns the clip position, and writes the five outputs: worldPosition from the
// provided position, the others from their attributes. The stage may write any of them again after the call.
vec4 placeBatchVertex(vec3 position, vec3 lineEnd);
```

A fragment stage is cut by `clipPlanes` before it executes, whichever compiled it: the macros wrap its `main`.

**The lighting include.** `#include <helix/render/shaders/lighting.glsl>` (fragment stage) declares everything a lit shader reads, so the shader doesn't declare any of it: the shared block `Lighting`, written at each `begin` and shared with every draw; its shared textures; and the draw's own lights as loose uniforms (`lightCount`, `lightPositions`, `lightDirections`, `lightColors`, `lightCones` and `receiveShadows`, which `Material3d` lists), in the shader's own loose block. It includes `view.glsl` and `color.glsl`. A material's shader includes `material.glsl` instead, which includes this and reads the material's surface (`Material3d`).

| Name | Type | What | |---|---|---| | `ambientLight` | vec4 | `environment`'s ambient light, linear radiance. | | `environmentIrradiance` | vec4[9] | Its map's spherical-harmonic irradiance. | | `environmentParams` | vec4 | Its intensity, last mip, rotation, and 1 when it has a map. | | `shadowMatrices` | mat4[24] | Each casting light's maps' matrices: a cascade or a cube face each. | | `shadowParams`, `shadowColors` | vec4[4] | Each casting light's first matrix, map count, bias and filter radius; its strength and color. | | `shadowCascadeSplits` | vec4 | Where the directional cascades end, in world units from the eye. | | `environmentTexture`, `brdfTexture`, `shadowTexture` | samplerCube, sampler2D, sampler2DArrayShadow | The prefiltered cube, the split-sum table, the shadow maps: shared textures. |

Its functions are helix-render's own shaders' shading, so an application's material shades as the built-in ones do. Every vector is in world space. The three shadings apply each of the draw's lights through its falloff, cone and shadow (when the draw receives), the ambient light, `bakedLight`, and the environment map's diffuse and reflected light, and return linear light toward the eye. They omit what a material adds after shading: its emissive light (`emissive`), fog (`applyFog`), the alpha cutoff (a `discard`), and exposure, tone mapping and encoding (`writeColor`); `material.glsl`'s `readMaterialSurface` and `writeMaterialColor` perform all four.

```glsl
struct Surface {
	vec3 position;             // world units
	vec3 normal;               // world space, unit length, turned toward the viewer: a back face's normal flipped
	vec3 baseColor;            // linear
	float alpha;               // 0 to 1: what blend mixes by; the shadings ignore it
	float metallic;            // 0 to 1
	float roughness;           // 0 to 1, treated as at least 0.03
	float occlusion;           // 1 when there isn't any occlusion: scales the ambient, baked and environment light
	vec3 specularColor;        // linear: MetallicRoughness's specular color times its intensity, Phong's specular color
	float ior;
	float shininess;           // Phong's exponent
	float clearcoat;
	float clearcoatRoughness;
	vec3 clearcoatNormal;      // world space, unit length, turned as normal is
	vec3 sheenColor;           // linear
	float sheenRoughness;
	float environmentIntensity;
	vec3 bakedLight;           // linear irradiance from a light map, added as the ambient light is; 0 when there isn't a light map
	vec3 emissive;             // linear light it emits; the shadings omit it
};
// A surface at a point with a normal and a base color: alpha 1, bakedLight and emissive 0, its other fields Material3d's defaults.
// The normal is used as provided: the shader turns it toward the viewer (gl_FrontFacing ? n : -n) for a face drawn from behind.
Surface makeSurface(vec3 position, vec3 normal, vec3 baseColor);
vec3 shadeMetallicRoughness(Surface surface);
vec3 shadePhong(Surface surface);
vec3 shadeLambert(Surface surface);
// One of the draw's lights (0 to lightCount - 1) arriving at a point: its radiance through its falloff, cone and shadow, and the
// unit direction toward it; for a shader shading by its own model. A hemisphere light arrives along the normal, its sky and ground
// blended by how far the normal faces up: diffuse light alone, which the built-in shadings add as they add the ambient light.
vec3 computeLightRadiance(int lightIndex, vec3 position, vec3 normal, out vec3 toLight);
// A casting light's shadow at a point (its index is lightCones[i].z): 1 where lit, toward its color by its strength where shadowed.
vec3 computeShadow(int shadowIndex, vec3 position, vec3 normal);
// The ambient light and the environment map's irradiance reaching a surface facing a direction.
vec3 computeAmbientLight(vec3 normal);
// The environment map's prefiltered light from a direction, blurred by a roughness.
vec3 computeEnvironmentLight(vec3 direction, float roughness);
```

**Order and batching.** Draws are drawn in the order they are called; the draws aren't sorted, so the application draws what is opaque first and what is blended after, farthest first. Each mesh is a GPU draw of its own a view, an instanced one one for all its copies. The batch draws join one GPU draw while they share a texture, the draw state and the shader values without a write to them between, and while they aren't separated by any other draw; a transform passed to one, and `customData`, don't split anything, as they are applied to the vertices as each draw is issued. `Renderer.clearTarget` may be called with the batch open, and is recorded where it is called.

**Culling.** With `culling` on, a draw whose box is out of every view's frustum (`View3d.isInView`) is skipped: a mesh's bounds moved by its transform, each instanced copy apart, a model mesh by mesh, a billboard by the sphere it can turn in, points, lines, shapes, sprites and text by the box around them, a draw list by its box. A skinned mesh's box is its joints': each joint's box of the vertices it moves, recorded at `Renderer.createMesh`, moved by the joint's skinning matrix, all joined; a morphed mesh's grows by its targets' reach. That box can be larger than the posed mesh; `GpuMesh3d.computeBounds` returns the exact one. A shadow pass culls its casters against the light's volume, not the views'.

```haxe
var batch = new Batch3d(renderer);
var sun = new DirectionalLight3d();
sun.direction.set(-1, -2, -1);
sun.castsShadow = true;
batch.lights.push(sun);
batch.environment.setAmbient(0xff8090a0, .3);
// each frame, between Renderer.beginFrame and endFrame:
batch.begin(camera);
batch.drawBackground();
batch.drawModel(level, Matrix4.fromTranslation(0, 0, 0, placement));
batch.end();
```

```haxe
function new(renderer:Renderer)
static macro function compileShader(fragment:String, ?options:haxe.macro.Expr.ExprOf<ShaderOptions>):haxe.macro.Expr.ExprOf<Shader>
static macro function compileShaderStages(vertex:String, fragment:String, ?options:haxe.macro.Expr.ExprOf<ShaderOptions>):haxe.macro.Expr.ExprOf<Shader>
var blend(default, set):Blend
var depthTest(default, set):DepthTest
var depthWrite(default, set):Bool
var cull(default, set):CullFace
var colorWrite(default, set):ColorChannels
var polygonMode(default, set):PolygonMode3d
var pointSize(default, set):Float
var pointSizeAttenuated(default, set):Bool
var shaderValues(default, set):Null<ShaderValues>
var customData:Int
var castShadows:Bool
var receiveShadows:Bool
final clipPlanes:Array<Float>
var fogged:Bool
var toneMapped(default, set):Bool
var shapeRegion(default, set):Null<TextureRegion2d>
final lights:Array<Light3d>
var environment:Environment3d
var fog:Null<Fog3d>
var culling:Bool
var open(default, null):Bool
function resetState():Void
function begin(camera:Camera3d):Void
function beginViews(views:Array<View3d>):Void
function end():Void
function drawBackground():Void
function drawMesh(mesh:GpuMesh3d, material:Material3d, transform:Matrix4, ?skinning:Array<Matrix4>, ?morphWeights:Array<Float>, ?tint:Int, ?state:MeshState3d):Void
function drawMeshInstanced(mesh:GpuMesh3d, material:Material3d, transforms:Array<Matrix4>, ?colors:Array<Int>, ?transform:Matrix4, ?firstInstanceIndex:Int = 0, ?instanceCount:Int):Void
function drawModel(model:GpuModel, transform:Matrix4, ?boneMatrices:Array<Matrix4>, ?tint:Int, ?state:MeshState3d):Void
function drawLine(x0:Float, y0:Float, z0:Float, x1:Float, y1:Float, z1:Float, color:Int):Void
function drawLines(positions:Array<Float>, color:Int, ?colors:Array<Int>, ?width:Float = 1., ?strip:Bool = false, ?transform:Matrix4):Void
function strokeBox(bounds:Aabb3d, color:Int):Void
function strokeSphere(x:Float, y:Float, z:Float, radius:Float, color:Int):Void
function drawGrid(lineCount:Int, spacing:Float, color:Int):Void
function drawAxes(transform:Matrix4, length:Float):Void
function drawBillboard(region:TextureRegion2d, x:Float, y:Float, z:Float, width:Float, height:Float, ?tint:Int = 0xffffffff, ?rotation:Float = 0.):Void
function drawPoints(positions:Array<Float>, color:Int, ?colors:Array<Int>, ?texture:Texture2d, ?transform:Matrix4):Void
function drawTriangles(texture:Null<Texture2d>, positions:Array<Float>, ?texCoords:Array<Float>, ?colors:Array<Int>, ?indices:Array<Int>, ?normals:Array<Float>, ?transform:Matrix4):Void
function drawPolyline(points:Array<Float>, thickness:Float, color:Int, ?transform:Matrix4):Void
function fillTriangle(x0:Float, y0:Float, x1:Float, y1:Float, x2:Float, y2:Float, color:Int, ?transform:Matrix4):Void
function fillRectangle(x:Float, y:Float, width:Float, height:Float, color:Int, ?transform:Matrix4):Void
function strokeRectangle(x:Float, y:Float, width:Float, height:Float, thickness:Float, color:Int, ?transform:Matrix4):Void
function fillRoundedRectangle(x:Float, y:Float, width:Float, height:Float, radius:Float, color:Int, ?transform:Matrix4):Void
function strokeRoundedRectangle(x:Float, y:Float, width:Float, height:Float, radius:Float, thickness:Float, color:Int, ?transform:Matrix4):Void
function fillCircle(x:Float, y:Float, radius:Float, color:Int, ?transform:Matrix4):Void
function strokeCircle(x:Float, y:Float, radius:Float, thickness:Float, color:Int, ?transform:Matrix4):Void
function fillEllipse(x:Float, y:Float, radiusX:Float, radiusY:Float, color:Int, ?transform:Matrix4):Void
function strokeEllipse(x:Float, y:Float, radiusX:Float, radiusY:Float, thickness:Float, color:Int, ?transform:Matrix4):Void
function fillPolygon(points:Array<Float>, color:Int, ?transform:Matrix4):Bool
function strokePolygon(points:Array<Float>, thickness:Float, color:Int, ?transform:Matrix4):Void
function drawSprite(region:TextureRegion2d, x:Float, y:Float, ?rotation:Float = 0., ?scaleX:Float = 1., ?scaleY:Float = 1., ?tint:Int = 0xffffffff, ?flipX:Bool = false, ?flipY:Bool = false, ?originX:Float, ?originY:Float, ?transform:Matrix4):Void
function drawTextureRegion(texture:Texture2d, regionX:Float, regionY:Float, regionWidth:Float, regionHeight:Float, x:Float, y:Float, width:Float, height:Float, ?rotation:Float = 0., ?originX:Float = 0., ?originY:Float = 0., ?tint:Int = 0xffffffff, ?transform:Matrix4):Void
function drawText(font:GpuFont, text:String, x:Float, y:Float, ?color:Int = 0xffffffff, ?size:Float, ?letterSpacing:Float = 0., ?kerned:Bool = true, ?transform:Matrix4):Void
function drawTextLayout(layout:TextLayout, x:Float, y:Float, ?color:Int = 0xffffffff, ?transform:Matrix4):Void
function drawList(list:DrawList3d, transform:Matrix4):Void
```

- `new`: Creates a batch over a renderer, with its default shaders: every shading (skinned, morphed and instanced too), the shadow casters, the background, and the batch draws' (lines, points, triangles, shapes, sprites and text). An application includes the shaders of the draws it calls: the meshes' with `drawMesh` or `drawModel`, the wide lines' and large points' with `drawLines` or `drawPoints`, the tone-mapped batch draws' once `toneMapped` is set.
  - `renderer`: The renderer it records into.
- `compileShader`: Compiles a fragment stage over the batch's vertex stage, for a `Batch3d`'s batch draws (`shaderValues`).
  - `fragment`: The fragment stage's file, relative to the file containing the call.
  - `options`: Optional. Defines, includes and a file to watch, as `Shader.compile` accepts them.
  - returns: The shader, for a `ShaderValues` over it.

  It compiles while the application builds, as helix-services' `Shader.compile` compiles one, and returns it as a value in the application: its vertex stage drawn the right way up into a render target whatever it writes (`ShaderOptions.clipScale`) and able to draw one-pixel points (`ShaderOptions.points`), helix-render's includes located (`#include <helix/render/shaders/color.glsl>`). A name the class lists declared with another type stops the build at the call. The fragment stage is GLSL as helix-services' `Shader.compile` accepts it: `#version 300 es` or 330 to 440 (GL's form), or `#version 450` (Vulkan's), the batch's vertex stage provided in the same form; GLSL ES 100 (raylib's) is not accepted, and a layer adapts it first. The vertex stage passes `texCoord` (vec2), `color` (vec4), `customData` (vec4), `normal` (vec3) and `worldPosition` (vec3), read by name; the fragment stage is cut by `clipPlanes` before its `main` runs.
- `compileShaderStages`: Compiles a vertex and a fragment stage, both the application's, for a `Batch3d`'s batch draws (`shaderValues`).
  - `vertex`: The vertex stage's file, relative to the file containing the call.
  - `fragment`: The fragment stage's file, relative to the file containing the call.
  - `options`: Optional. Defines, includes and a file to watch.
  - returns: The shader, for a `ShaderValues` over it.

  It compiles while the application builds, as helix-services' `Shader.compile` compiles one, and returns it as a value in the application: its vertex stage drawn the right way up into a render target whatever it writes (`ShaderOptions.clipScale`) and able to draw one-pixel points (`ShaderOptions.points`), helix-render's includes located (`#include <helix/render/shaders/color.glsl>`). A name the class lists declared with another type stops the build at the call. Both stages are GLSL in one form, as helix-services' `Shader.compile` accepts it: `#version 300 es` or 330 to 440, or `#version 450`. The vertex stage may place its vertices itself, declaring what it reads; wide lines and large points are then drawn as their one-pixel middles. Placed by `placeBatchVertex(position, lineEnd)` (`#include <helix/render/shaders/batch.glsl>`), they are drawn wide and large, as the class describes.
- `blend`: Gets or sets how the following batch draws are combined with what is under them: Alpha (`Blend.ALPHA`) until set; any factors and operations the platform's `Blend` accepts. A mesh is blended as its material specifies, or as its draw's `MeshState3d` specifies.
- `depthTest`: Gets or sets the following batch draws' depth test: LessEqual until set; Off draws them over everything drawn before. A mesh is tested as its material specifies, or as its draw's `MeshState3d` specifies.
- `depthWrite`: Gets or sets a value indicating whether the following batch draws write depth: true until set. A mesh writes depth as its material specifies, or as its draw's `MeshState3d` specifies.
- `cull`: Gets or sets which faces of the following batch draws' triangles aren't drawn: None until set, so both sides are. A mesh is culled as its material specifies, or as its draw's `MeshState3d` specifies.
- `colorWrite`: Gets or sets the color channels the following batch draws write: all four until set. A mesh writes what its material's `colorWrite` specifies, or what its draw's `MeshState3d` specifies.
- `polygonMode`: Gets or sets how the following meshes' and batch draws' faces are drawn: filled, as their edges, or as their corners. Fill until set.
- `pointSize`: Gets or sets the size of the following points (`drawPoints`, `PolygonMode3d.Points`), in framebuffer pixels: 1 until set. Below 0 is clamped to 0.
  With `pointSizeAttenuated` on, under a perspective projection, a point is `pointSize × (viewportHeight / 2) / -z` framebuffer pixels across, where `viewportHeight` is its view's rectangle's height in framebuffer pixels and `-z` its distance in front of the eye along the view's axis: three.js's `size` with `sizeAttenuation`, so a three.js layer passes a material's `size` as it is (and, not attenuated, `size` times the device pixel ratio, as three.js does). A point so drawn is `pointSize` world units across only where the projection's vertical field of view is 90°. Under an orthographic projection it is not attenuated.
- `pointSizeAttenuated`: Gets or sets a value indicating whether the following points shrink with distance, with the formula `pointSize` states: false until set.
- `shaderValues`: Gets or sets the application's own shader the following batch draws are drawn with, as values over it containing its own uniforms and textures, or null for the batch's: null until set. A mesh is drawn with its material's.
  Its shader is compiled by `compileShader` or `compileShaderStages`, and reads the names the class lists. Its values are read as each draw is issued.
- `customData`: Gets or sets four bytes each vertex of the following batch draws includes, for an application's shader to read as `customData`, as `Batch2d.customData` does: 0 until set. It doesn't split anything; the batch's own shader ignores it.
- `castShadows`: Gets or sets a value indicating whether the following meshes and models cast shadows, where their material's `castShadows` is on too: true until set.
- `receiveShadows`: Gets or sets a value indicating whether the following meshes and models are darkened by shadows, where their material's `receiveShadows` is on too: true until set.
- `clipPlanes`: Gets the planes the following draws are cut by, a, b, c and d each, at most 4 planes: a point where a x + b y + c z + d is below 0 isn't drawn. Empty until changed; changed in place, read at each draw.
- `fogged`: Gets or sets a value indicating whether the following batch draws are faded by `fog`, as three.js's `PointsMaterial.fog` and `LineBasicMaterial.fog`: true until set. Draws aren't faded while `fog` is null. A mesh is fogged as its material's `fog` specifies.
- `toneMapped`: Gets or sets a value indicating whether the following batch draws are exposed and tone mapped into an sRGB target by the renderer's `exposure` and `toneMapping`, as lit color is: false until set, so their colors arrive as provided; three.js's `PointsMaterial.toneMapped`, true there, is set per draw by a three.js layer. Into an RGBA16F target draws aren't tone mapped as they are drawn (`Material3d.toneMapped`). A mesh is tone mapped as its material's `toneMapped` specifies.
- `shapeRegion`: Gets or sets the region the shapes (`fillTriangle` to `strokePolygon`) are drawn with: null until set, for the batch's own white texture.
  Shapes read the texel at the region's center alone, so it must be white there: `Texture2d.writeWhiteTexel` creates one on a sheet or an atlas, and shapes then join one GPU draw with its sprites or text, as raylib's `SetShapesTexture` does. Assigning it ends the open GPU draw. It is not draw state: `resetState` doesn't change it.
- `lights`: Gets the lights that light its lit materials, read at each `begin`: empty until the application adds some.
- `environment`: Gets or sets the ambient light, the environment map and the background, read at each `begin`: until set, an environment of its own without any light, so a lit material is lit by what the application sets alone, and is black when the application doesn't set any.
- `fog`: Gets or sets the fog, read at each `begin`, or null when there isn't fog: null until set.
- `culling`: Gets or sets a value indicating whether draws out of view are skipped: true until set; read at each draw.
- `open`: Gets a value indicating whether it is open: from `begin` until `end`.
- `resetState`: Restores the draw state to its defaults: `blend` Alpha, `depthTest` LessEqual, `depthWrite` on, `cull` None, `colorWrite` all, `polygonMode` Fill, `pointSize` 1 not attenuated, `shaderValues` null, `customData` 0, `castShadows` and `receiveShadows` on, `clipPlanes` empty, `fogged` on and `toneMapped` off.
  It may be called at any time, open or not. `lights`, `environment`, `fog`, `culling` and `shapeRegion` remain unchanged.
- `begin`: Opens the batch for drawing in the renderer's current pass through a camera, covering the renderer's viewport.
  - `camera`: The camera.
  - throws `String`: A frame isn't being recorded, or a batch (this or another) is already open.

  The camera is read now, its aspect the viewport's, and so are `lights`, `environment`, `fog`, and the renderer's `exposure` and `toneMapping`: changing them after applies at the next `begin`. The draw state remains as the application set it.
- `beginViews`: Opens the batch for drawing in the renderer's current pass through views, each draw drawn once in each.
  - `views`: The views, in the order each draw is drawn in them; at least one.
  - throws `String`: A frame isn't being recorded, a batch (this or another) is already open, `views` is empty, or a view's rectangle is outside the renderer's viewport.

  The views are read now, as `begin` reads a camera, and so are `lights`, `environment`, `fog`, and the renderer's `exposure` and `toneMapping`. The draw state remains as the application set it.
- `end`: Closes the batch, so another can open or the pass can end.
  - throws `String`: The batch isn't open.
- `drawBackground`: Draws the environment's background behind everything: its map, turned, as bright and as blurred as `environment` specifies, at the far plane, depth-tested so it is displayed only where it isn't behind anything drawn. Doesn't draw anything when the environment doesn't have a background.
  It is drawn where it is called; first, it costs every pixel; after the opaque meshes, only the ones they don't cover.
- `drawMesh`: Draws a mesh with a material, placed by a transform, its faces as `polygonMode` specifies.
  - `mesh`: The mesh.
  - `material`: The material, read as it is now.
  - `transform`: The mesh's place in the world, read now.
  - `skinning`: Optional. Its skin's matrices (`Skin3d.computeSkinning`), read now, for a mesh with joints; the mesh is drawn unskinned when omitted.
  - `morphWeights`: Optional. How much of each of its morph targets is added, read now, by target; 0 for every target when omitted.
  - `tint`: Optional. A color, 0xAARRGGBB, multiplying the material's `baseColor` for this draw alone, as raylib's `DrawModel` tint does; white when omitted.
  - `state`: Optional. State this draw uses in place of the material's (`MeshState3d`), read now; the material's when omitted.
  - throws `String`: A disposed mesh, or a texture of the material disposed.

  Its blend, depth test, depth write, cull and color channels are the material's, but for those `state` sets, which apply to this draw alone and don't change the material: a layer whose state is global, as raylib's rlgl is, maintains one `MeshState3d` and passes it each draw.
- `drawMeshInstanced`: Draws a mesh many times with one material, each copy placed by its own transform and tinted by its own color, in one GPU draw.
  - `mesh`: The mesh.
  - `material`: The material, read as it is now.
  - `transforms`: Each copy's place in the parent's units, read now.
  - `colors`: Optional. Each copy's color, 0xAARRGGBB, multiplying its base color, read now, indexed as `transforms`; white when omitted.
  - `transform`: Optional. The parent all the copies are placed in, as an InstancedMesh's own place: each copy is at it times its own; identity when omitted.
  - `firstInstanceIndex`: Optional. The index in `transforms` of the first copy drawn; defaults to 0.
  - `instanceCount`: Optional. How many copies are drawn from it, as an InstancedMesh's `count`; every one to the end of `transforms` when omitted. 0 doesn't draw anything.
  - throws `String`: A disposed mesh, a texture of the material disposed, or copies past the end of `transforms`.

  A shader for it reads each copy's transform as `instanceModel`, its color as `instanceColor`, and the parent transform as `model`; the default does. A mesh's joints are ignored here. With `culling` on, the copies out of view are omitted from the draw.
- `drawModel`: Draws a model: each of its meshes with its material, placed by a transform, each skinned mesh posed by its skin.
  - `model`: The model.
  - `transform`: The model's place in the world, read now.
  - `boneMatrices`: Optional. Each of its skeleton's bones' place in the model (`Skeleton3d.computeWorld`), read now; the rest pose when omitted. Ignored for a model without a skeleton.
  - `tint`: Optional. A color, 0xAARRGGBB, multiplying each material's `baseColor` for this draw alone, as raylib's `DrawModel` tint does; white when omitted.
  - `state`: Optional. State every mesh of this draw uses in place of its material's (`MeshState3d`), read now; each material's when omitted.
  - throws `String`: A disposed model.

  Each mesh's blend, depth test, depth write, cull and color channels are its material's, but for those `state` sets, as `drawMesh` applies them.
- `drawLine`: Draws a line between two points, one pixel wide.
  - `x0`: The start's x.
  - `y0`: The start's y.
  - `z0`: The start's z.
  - `x1`: The end's x.
  - `y1`: The end's y.
  - `z1`: The end's z.
  - `color`: The color.
- `drawLines`: Draws lines through positions, as segments two by two or as one strip, of a width in pixels.
  - `positions`: The positions, x, y and z each, read now.
  - `color`: The color of lines without colors of their own.
  - `colors`: Optional. Each position's color, 0xAARRGGBB, blended along each line; `color` everywhere when omitted.
  - `width`: Optional. The width, in framebuffer pixels, whatever the transform; defaults to 1.
  - `strip`: Optional. Whether the positions are one line through them all, rather than a segment each two; defaults to false.
  - `transform`: Optional. What the positions are moved by, as a Line's own place; identity when omitted.

  A line wider than a pixel is a quad generated in the vertex stage, facing the screen, the same on every graphics adapter.
- `strokeBox`: Draws a box's twelve edges.
  - `bounds`: The box, in world units.
  - `color`: The color.
- `strokeSphere`: Draws a sphere as three circles about its center, one square to each axis.
  - `x`: The center's x.
  - `y`: The center's y.
  - `z`: The center's z.
  - `radius`: The radius.
  - `color`: The color.
- `drawGrid`: Draws a grid of lines on the ground (y 0), centered on the origin.
  - `lineCount`: The number of lines each way.
  - `spacing`: The distance between two lines.
  - `color`: The color.
- `drawAxes`: Draws a transform's axes from its origin: x red, y green, z blue.
  - `transform`: The transform, as a mesh would be placed by it.
  - `length`: Each axis' length, before the transform's scale.
- `drawBillboard`: Draws a texture's region facing the camera, upright with the camera's up and turned about its center, its center at a point.
  - `region`: The region of the texture.
  - `x`: The center's x.
  - `y`: The center's y.
  - `z`: The center's z.
  - `width`: The width, in world units.
  - `height`: The height, in world units.
  - `tint`: Optional. The color its texels are multiplied by; defaults to white.
  - `rotation`: Optional. Its turn in the screen's plane, in radians, clockwise; defaults to 0.
- `drawPoints`: Draws positions as points of `pointSize`, unlit, with the draw state.
  - `positions`: The points' positions, x, y and z each, in world units; read now.
  - `color`: The color of points without one of their own.
  - `colors`: Optional. Each point's own color, 0xAARRGGBB; `color` for every point when omitted.
  - `texture`: Optional. The texture across each square; white when omitted.
  - `transform`: Optional. What the positions are moved by, as a Points object's own place; identity when omitted. A point's size is not scaled by it.

  A point of 1 pixel is the pixel its position falls in; a larger one is a square facing the screen, its center at the position, with the texture across it, as three.js's PointsMaterial's map is.
- `drawTriangles`: Draws triangles as provided, in world units: textured, colored by vertex, or both, unlit, for what doesn't have a mesh; as their edges or corners in another `polygonMode`.
  - `texture`: The texture, or null for white.
  - `positions`: The vertices' positions, x, y and z each.
  - `texCoords`: Optional. The texture coordinates, u and v each; 0, 0 for every vertex when omitted.
  - `colors`: Optional. Each vertex's color, 0xAARRGGBB; white when omitted.
  - `indices`: Optional. Three a triangle, indexing the vertices; when omitted, the vertices are the triangles in order.
  - `normals`: Optional. Each vertex's normal, x, y and z; 0, 0, 1 for every vertex when omitted.
  - `transform`: Optional. What the positions and normals are moved by; identity when omitted.

  The arrays are read during the call, so they may be reused for the next. Normals are for an application's own shader (`shaderValues`), which may light them; the batch's own ignores them.
- `drawPolyline`: Draws lines through points in a plane, one after another, joined at each point with a miter, or a bevel where the miter would reach past twice the thickness, as `Batch2d.drawPolyline` draws them; two points are one line, its ends square, cut at the points.
  - `points`: The points, x and y each, in the plane's units; fewer than two doesn't draw anything.
  - `thickness`: The width, in the plane's units.
  - `color`: The color.
  - `transform`: Optional. The plane it is drawn in; identity, the world's xy plane, when omitted.
- `fillTriangle`: Fills a triangle in a plane.
  - `x0`: The first corner, across.
  - `y0`: The first corner, down.
  - `x1`: The second corner, across.
  - `y1`: The second corner, down.
  - `x2`: The third corner, across.
  - `y2`: The third corner, down.
  - `color`: The color.
  - `transform`: Optional. The plane it is drawn in; identity when omitted.
- `fillRectangle`: Fills a rectangle in a plane.
  - `x`: The left edge.
  - `y`: The top edge.
  - `width`: The width.
  - `height`: The height.
  - `color`: The color.
  - `transform`: Optional. The plane it is drawn in; identity when omitted.
- `strokeRectangle`: Draws a rectangle's outline in a plane.
  - `x`: The left edge.
  - `y`: The top edge.
  - `width`: The width.
  - `height`: The height.
  - `thickness`: The outline's width, centered on the edges.
  - `color`: The color.
  - `transform`: Optional. The plane it is drawn in; identity when omitted.
- `fillRoundedRectangle`: Fills a rectangle with rounded corners in a plane.
  - `x`: The left edge.
  - `y`: The top edge.
  - `width`: The width.
  - `height`: The height.
  - `radius`: The corners' radius, clamped to half the shorter side.
  - `color`: The color.
  - `transform`: Optional. The plane it is drawn in; identity when omitted.
- `strokeRoundedRectangle`: Draws the outline of a rectangle with rounded corners in a plane.
  - `x`: The left edge.
  - `y`: The top edge.
  - `width`: The width.
  - `height`: The height.
  - `radius`: The corners' radius, clamped to half the shorter side.
  - `thickness`: The outline's width, centered on the edges.
  - `color`: The color.
  - `transform`: Optional. The plane it is drawn in; identity when omitted.
- `fillCircle`: Fills a circle in a plane.
  - `x`: The center, across.
  - `y`: The center, down.
  - `radius`: The radius.
  - `color`: The color.
  - `transform`: Optional. The plane it is drawn in; identity when omitted.
- `strokeCircle`: Draws a circle's outline in a plane.
  - `x`: The center, across.
  - `y`: The center, down.
  - `radius`: The radius.
  - `thickness`: The outline's width, centered on the circle.
  - `color`: The color.
  - `transform`: Optional. The plane it is drawn in; identity when omitted.
- `fillEllipse`: Fills an ellipse in a plane, its axes across and down.
  - `x`: The center, across.
  - `y`: The center, down.
  - `radiusX`: The radius across.
  - `radiusY`: The radius down.
  - `color`: The color.
  - `transform`: Optional. The plane it is drawn in; identity when omitted.
- `strokeEllipse`: Draws an ellipse's outline in a plane.
  - `x`: The center, across.
  - `y`: The center, down.
  - `radiusX`: The radius across.
  - `radiusY`: The radius down.
  - `thickness`: The outline's width, centered on the ellipse.
  - `color`: The color.
  - `transform`: Optional. The plane it is drawn in; identity when omitted.
- `fillPolygon`: Fills a polygon in a plane, convex or not, whose edges don't cross.
  - `points`: The corners in order, x and y each, either way round; fewer than three doesn't draw anything.
  - `color`: The color.
  - `transform`: Optional. The plane it is drawn in; identity when omitted.
  - returns: False when its edges cross, and the polygon isn't drawn.
- `strokePolygon`: Draws a polygon's outline in a plane: lines through its corners and back to the first, joined as `drawPolyline` joins them.
  - `points`: The corners in order, x and y each; fewer than two doesn't draw anything.
  - `thickness`: The outline's width, centered on the edges.
  - `color`: The color.
  - `transform`: Optional. The plane it is drawn in; identity when omitted.
- `drawSprite`: Draws a texture's region in a plane, turned and scaled about its origin, the origin at a point, as `Batch2d.drawSprite` draws it.
  - `region`: The region of the texture.
  - `x`: Where the origin is placed, across.
  - `y`: Where the origin is placed, down the texture.
  - `rotation`: Optional. The turn about the origin, in radians, from x toward y; defaults to 0.
  - `scaleX`: Optional. The scale across; defaults to 1, a unit a texel.
  - `scaleY`: Optional. The scale down; defaults to 1.
  - `tint`: Optional. The color its texels are multiplied by; defaults to white.
  - `flipX`: Optional. Whether it is mirrored across about its origin, after its scale; defaults to false.
  - `flipY`: Optional. Whether it is mirrored down about its origin, after its scale; defaults to false.
  - `originX`: Optional. The point it turns about and is placed by, in texels from the region's left; the region's `originX` when omitted.
  - `originY`: Optional. That point, in texels from the region's top; the region's `originY` when omitted.
  - `transform`: Optional. The plane it is drawn in; identity, the world's xy plane, when omitted.

  It lies in the plane z 0 of the transform, x across and y down the texture.
- `drawTextureRegion`: Draws a rectangle of a texture into a rectangle in a plane, turned about an origin, as `Batch2d.drawTextureRegion` draws it (raylib's `DrawTexturePro`): a region isn't created for it.
  - `texture`: The texture.
  - `regionX`: The part's left edge, in texels from the texture's left.
  - `regionY`: The part's top edge, in texels from the texture's top.
  - `regionWidth`: The part's width, in texels; negative mirrors it across.
  - `regionHeight`: The part's height, in texels; negative mirrors it down.
  - `x`: Where the origin is placed, across.
  - `y`: Where the origin is placed, down the texture.
  - `width`: The width it is drawn at.
  - `height`: The height it is drawn at.
  - `rotation`: Optional. The turn about the origin, in radians, from x toward y; defaults to 0.
  - `originX`: Optional. The point it turns about and is placed by, from the drawn rectangle's left; defaults to 0.
  - `originY`: Optional. That point, from the drawn rectangle's top; defaults to 0.
  - `tint`: Optional. The color its texels are multiplied by; defaults to white.
  - `transform`: Optional. The plane it is drawn in; identity when omitted.
- `drawText`: Draws text in a font in a plane, as `Batch2d.drawText` draws it: line by line, left-aligned, its first line's top at a point.
  - `font`: The font.
  - `text`: The text; a character the font lacks is drawn as the font's stand-in, as `GpuFont` describes.
  - `x`: The left edge.
  - `y`: The top of the first line, lines following down the texture.
  - `color`: Optional. The color; defaults to white.
  - `size`: Optional. The size, as the font's size is measured; the font's own, a unit a pixel of it, when omitted.
  - `letterSpacing`: Optional. Space added after each character; defaults to 0.
  - `kerned`: Optional. Whether pairs of characters are kerned as the font specifies them; defaults to true. raylib's `DrawTextEx` doesn't kern.
  - `transform`: Optional. The plane it is drawn in; identity when omitted.
- `drawTextLayout`: Draws laid-out text in a plane, wrapped and aligned as its layout specifies, as `Batch2d.drawTextLayout` draws it.
  - `layout`: The layout.
  - `x`: The left edge of the layout's box, in which its lines are aligned: the box is `maxWidth` wide, or as wide as its widest line when `maxWidth` is 0.
  - `y`: The top of the first line.
  - `color`: Optional. The color; defaults to white.
  - `transform`: Optional. The plane it is drawn in; identity when omitted.
- `drawList`: Replays a draw list: its calls in the order recorded, in its own units placed by a transform.
  - `list`: The list.
  - `transform`: Its place in the world, read now.
  - throws `String`: A mesh, model or texture it contains disposed.

  With `culling` on, a list whose box (`DrawList3d.bounds`), so placed, is out of every view is skipped whole. Its calls are drawn with the draw state as it is now, `customData` among it.
