package helix.render;

#if !macro
import helix.math.MathTools;
import helix.geometry.Camera3D;
import helix.geometry.Aabb3D;
import helix.math.Matrix4;
import helix.platform.Blend;
import helix.platform.ColorChannels;
import helix.platform.CullFace;
import helix.platform.DepthTest;
import helix.services.shaders.ShaderValues;
import haxe.io.Bytes;
import helix.math.Vector3;
import helix.platform.Sampling;
import helix.render.RenderPass.RenderCommand;
import helix.services.shaders.Shader;
import helix.services.shaders.ShaderSnapshot;
import helix.services.shaders.ShaderVertexLayout;
#end

/** Provides 3D drawing through a camera or through views: meshes and models with their materials, lit, shadowed and fogged, skinned,
	morphed and instanced; the environment's background; and the batch draws, for what doesn't have a mesh: lines, debug shapes,
	billboards, points, triangles, and sprites, shapes and text in a plane.

	An application constructs one over its `Renderer`, and between `Renderer.beginFrame` and `endFrame` draws between `begin` (or
	`beginViews`) and `end`. Units are world units, right-handed with +y up; colors are 0xAARRGGBB, sRGB.

	**What `begin` reads.** The camera or views, `lights`, `environment`, `fog`, and the renderer's `exposure` and `toneMapping` are read
	at `begin` and remain in effect until `end`.

	**Draw state.** `blend`, `depthTest`, `depthWrite`, `cull`, `colorWrite`, `polygonMode`, `pointSize`, `pointSizeAttenuated`,
	`shaderValues`, `customData`, `castShadows`, `receiveShadows`, `clipPlanes`, `fogged` and `toneMapped` are read at each draw, as
	`culling` and `shapeRegion` are. They are retained across `begin`s, `beginViews` and frames, as raylib's rlgl state is: a value set
	remains in effect until the application sets another. `resetState` restores the draw state to its defaults.

	**Views.** `begin(camera)` draws through one view, the camera's, covering the renderer's viewport. `beginViews` draws through several
	at once, each with its own matrices and rectangle: every draw is drawn once in each view, in the order provided, so the two eyes of a
	headset or two split screens observe one scene drawn once by the application. Lights are chosen, shadows fitted and draws culled for
	all the views together: a draw is skipped only when it is out of every view.

	**Light.** A material is shaded as its `shading` specifies by the lights in `lights` (any number; each draw by the 8 that reach it
	most: each light's brightness through its falloff at the nearest point of the draw's box, and a spot's cone toward the box, widened
	by how far the box reaches from its center), the ambient light and environment map of `environment`, and its own maps, in linear
	light. A batch draw whose application's shader reads the lights is lit by the 8 that reach the first view's eye most.

	**Shadows.** At most 4 lights cast, on every target: each of the first 4 lights in `lights` that casts (`Light3D.castsShadow`) has
	its map drawn before the pass the batch draws in, at `Renderer.endFrame`, from the meshes this batch drew casting that its volume
	contains, and is read by those drawn receiving (`LightShadow3D` describes how). A mesh casts when both the batch's `castShadows` and
	its material's are on, and receives when both `receiveShadows` are. A caster is drawn as it is drawn in color: skinned, morphed,
	instanced, cut by `alphaCutoff`. The batch draws don't cast or receive. The shadow code is compiled into the lit stage
	(`shadows.glsl`), a few kilobytes of text that compress to very little; an application that never casts may build with
	`-D helix_render_no_shadows` to omit it, and a light set to cast in such a build stops the application, naming the define.

	**Targets.** What a target contains is its format's. Into an RGBA8 target or the screen, which store sRGB, lit color and a material
	with `toneMapped` on are exposed and tone mapped by the renderer's `exposure` and `toneMapping`, everything is encoded, and the GPU
	blends the encoded values, so a blended surface mixes as sRGB colors do. Into an RGBA16F target, which stores linear light,
	everything is written linear, not exposed, tone mapped or encoded, and blends linearly: `PostProcess.draw` resolves it by the same
	pair.

	**The batch draws' colors are multiplied as stored.** A batch draw's vertex color, tint and texel are multiplied as the 0xAARRGGBB
	values and the texture store them, without a decode, as raylib and `Batch2D` multiply them: a 0x80 tint on a 0x80 texel produces
	0x40. Into an sRGB target the product is written as it is, unless fog reaches it (`fogged`) or it is tone mapped (`toneMapped`): then
	it is decoded once, fogged, exposed and tone mapped as they specify, and encoded. Into an RGBA16F target it is decoded once and
	written linear.

	**Points.** A point of `pointSize` 1, not attenuated, is the one pixel its position falls in, on every graphics adapter, shaded as its
	vertex; a larger one is a square facing the screen, generated in the vertex stage, with its texture across it. A mesh's larger points
	(`polygonMode` Points) are each vertex's square, its records read one a GPU instance, so an instanced mesh's are a GPU draw for each
	copy; an application's own vertex stage that doesn't read `vertexCorner` draws them as one-pixel points.

	**Sprites, shapes and text in a plane** (`drawSprite`, `drawTextureRegion`, the shapes from `fillTriangle` to `strokePolygon`,
	`drawText`, `drawTextLayout`) are what a layer drawing all its 2D through this batch requires, as raylib's rlgl does: wire and point
	modes and views (stereo) then reach its 2D too. Each is drawn in the plane z 0 of its transform, x across and y down the texture, as
	`Batch2D` draws it, so under an orthographic view whose y runs down (`View3D.setFromScreen`, raylib's 2D) it is upright in pixels; in
	a world whose y runs up, a transform scaled by -1 in y stands it up. They generate their corners on the CPU as `Batch2D` does, and
	join one GPU draw with the batch draws around them that share their texture; shapes are drawn from `shapeRegion`. Lines, outlines and
	curves are constructed from triangles, as many as maintain a curve's edge within a quarter of a unit of the plane (a pixel under
	`View3D.setFromScreen`); a thickness is in the plane's units, centered on the edge or the line. An application drawing only 2D uses
	`Batch2D`.

	**An application's shader** for the batch draws (`shaderValues`) is compiled by `compileShader` (a fragment stage over the batch's
	vertex stage) or `compileShaderStages`; a mesh's is its material's (`Material3D`). The batch populates, by name, what it declares;
	both batches populate the same names, so one shader serves both (`makeShaderExpr`). For a batch draw, the attributes:

	| Name | Type | What |
	|---|---|---|
	| `vertexPosition` | vec3 | The vertex, in world units, moved by the draw's transform. |
	| `vertexTexCoord` | vec2 | The texture coordinates, 0 to 1 across the texture, v down. |
	| `vertexNormal` | vec3 | `drawTriangles`' normal; 0, 0, 1 for the others. |
	| `vertexColor` | vec4 | The vertex's color times the tint, 0 to 1, as stored. |
	| `vertexCustomData` | vec4 | `customData` as the draw was issued. |
	| `vertexCorner` | vec2 | A wide line's or a large point's corner, -1 to 1 (a line's x along it, start to end; y across it); 0, 0 for a vertex drawn where it is. |
	| `vertexLineEnd` | vec3 | The other end of a wide line's segment, in world units. |

	And the uniforms:

	| Name | Type | What |
	|---|---|---|
	| `baseColorTexture` | sampler2D | The draw's texture, the region's, the font's atlas, `shapeRegion`'s, or white. |
	| `fontKind` | int | As `Batch2D` populates it. |
	| `model`, `normalMatrix` | mat4 | Identity: the batch moves the vertices itself. |
	| `modelViewProjection` | mat4 | The view's `viewProjection`. |
	| `baseColor` | vec4 | White: a batch draw doesn't have a material. |
	| `lineWidth` | float | The draw's line width, in framebuffer pixels. |
	| `pointSize`, `pointSizeAttenuated` | float, int | The draw state's. |
	| `clipPlanes`, `clipPlaneCount` | vec4[4], int | The draw state's planes. |
	| `fogged`, `toneMapped` | int | The draw state's, 1 for true. |

	With them the view's names (`View3D`). A name the application writes on its values is overwritten by the batch's.

	**Names mapped by `Shader.withNames`** are populated exactly as names declared in the GLSL: a shader written for raylib's names, its
	`mvp`, `matView`, `colDiffuse` and `texture0` mapped to `modelViewProjection`, `viewMatrix`, `baseColor` and `baseColorTexture`, is
	populated as one declaring those names, a loose `viewMatrix` written per draw as `View3D` specifies. The batch shares the blocks
	itself: each draw reads the view's `View` block and the batch's `Lighting` (the `ShaderScene` written at `begin`) wherever the shader
	declares them, so the application doesn't set a `ShaderValues.scene` or share a block, and a scene it sets on its values is not read
	for them.

	**The batch's vertex stage** passes, read by name in a fragment stage: `texCoord` (vec2), `color` (vec4, as stored), `customData`
	(vec4), `normal` (vec3) and `worldPosition` (vec3, what the clip planes cut by).

	**An application's own vertex stage** (`compileShaderStages`, `makeShaderExpr`) may place its vertices itself, declaring the
	attributes, uniforms and outputs it uses, as raylib's GLSL 330 vertex stages do (`gl_Position = mvp * vec4(vertexPosition, 1.0)`). It
	then loses what the batch's stage generates from `vertexCorner`: wide lines are drawn as one-pixel lines and large points as
	one-pixel points, their middles, as the build detects that the stage doesn't call `placeBatchVertex`; and the planes cut it only
	where it writes `worldPosition`. Or it includes `batch.glsl` (`#include <helix/render/shaders/batch.glsl>`), which includes
	`view.glsl` and declares the attributes and uniforms above and the five outputs, so the stage doesn't declare any of them, and
	provides one function:

	```glsl
	// Places a batch draw's vertex as the batch's own stage does, from a position and a wide line's other end the stage may have moved
	// (passing vertexPosition and vertexLineEnd doesn't change anything): a wide line's or a large point's corner pushed out across the
	// screen by vertexCorner, lineWidth and pointSize. Returns the clip position, and writes the five outputs: worldPosition from the
	// provided position, the others from their attributes. The stage may write any of them again after the call.
	vec4 placeBatchVertex(vec3 position, vec3 lineEnd);
	```

	A fragment stage is cut by `clipPlanes` before it executes, whichever compiled it: the macros wrap its `main`.

	**The lighting include.** `#include <helix/render/shaders/lighting.glsl>` (fragment stage) declares everything a lit shader reads, so
	the shader doesn't declare any of it: the shared block `Lighting`, written at each `begin` and shared with every draw; its shared
	textures; and the draw's own lights as loose uniforms (`lightCount`, `lightPositions`, `lightDirections`, `lightColors`, `lightCones`
	and `receiveShadows`, which `Material3D` lists), in the shader's own loose block. It includes `view.glsl` and `color.glsl`. A
	material's shader includes `material.glsl` instead, which includes this and reads the material's surface (`Material3D`).

	| Name | Type | What |
	|---|---|---|
	| `ambientLight` | vec4 | `environment`'s ambient light, linear radiance. |
	| `environmentIrradiance` | vec4[9] | Its map's spherical-harmonic irradiance. |
	| `environmentParams` | vec4 | Its intensity, last mip, rotation, and 1 when it has a map. |
	| `shadowMatrices` | mat4[24] | Each casting light's maps' matrices: a cascade or a cube face each. |
	| `shadowParams`, `shadowColors` | vec4[4] | Each casting light's first matrix, map count, bias and filter radius; its strength and color. |
	| `shadowCascadeSplits` | vec4 | Where the directional cascades end, in world units from the eye. |
	| `environmentTexture`, `brdfTexture`, `shadowTexture` | samplerCube, sampler2D, sampler2DArrayShadow | The prefiltered cube, the split-sum table, the shadow maps: shared textures. |

	Its functions are helix-render's own shaders' shading, so an application's material shades as the built-in ones do. Every vector is
	in world space. The three shadings apply each of the draw's lights through its falloff, cone and shadow (when the draw receives), the
	ambient light, `bakedLight`, and the environment map's diffuse and reflected light, and return linear light toward the eye. They omit
	what a material adds after shading: its emissive light (`emissive`), fog (`applyFog`), the alpha cutoff (a `discard`), and exposure,
	tone mapping and encoding (`writeColor`); `material.glsl`'s `readMaterialSurface` and `writeMaterialColor` perform all four.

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
	// A surface at a point with a normal and a base color: alpha 1, bakedLight and emissive 0, its other fields Material3D's defaults.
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

	**Order and batching.** Draws are drawn in the order they are called; the draws aren't sorted, so the application draws what is
	opaque first and what is blended after, farthest first. Each mesh is a GPU draw of its own a view, an instanced one one for all its
	copies. The batch draws join one GPU draw while they share a texture, the draw state and the shader values without a write to them
	between, and while they aren't separated by any other draw; a transform passed to one, and `customData`, don't split anything, as
	they are applied to the vertices as each draw is issued. `Renderer.clearTarget` may be called with the batch open, and is recorded
	where it is called.

	**Culling.** With `culling` on, a draw whose box is out of every view's frustum (`View3D.isInView`) is skipped: a mesh's bounds moved
	by its transform, each instanced copy apart, a model mesh by mesh, a billboard by the sphere it can turn in, points, lines, shapes,
	sprites and text by the box around them, a draw list by its box. A skinned mesh's box is its joints': each joint's box of the
	vertices it moves, recorded at `Renderer.createMesh`, moved by the joint's skinning matrix, all joined; a morphed mesh's grows by its
	targets' reach. That box can be larger than the posed mesh; `GpuMesh3D.computeBounds` returns the exact one. A shadow pass culls its
	casters against the light's volume, not the views'.

	```haxe
	var batch = new Batch3D(renderer);
	var sun = new DirectionalLight3D();
	sun.direction.set(-1, -2, -1);
	sun.castsShadow = true;
	batch.lights.push(sun);
	batch.environment.setAmbient(0xff8090a0, .3);
	// each frame, between Renderer.beginFrame and endFrame:
	batch.begin(camera);
	batch.drawBackground();
	batch.drawModel(level, Matrix4.fromTranslation(0, 0, 0, placement));
	batch.end();
	``` */
class Batch3D {
	#if !macro
	/** Gets or sets how the following batch draws are combined with what is under them: Alpha (`Blend.ALPHA`) until set; any factors
		and operations the platform's `Blend` accepts. A mesh is blended as its material specifies, or as its draw's `MeshState3D`
		specifies. */
	public var blend(default, set):Blend = Blend.ALPHA;

	/** Gets or sets the following batch draws' depth test: LessEqual until set; Off draws them over everything drawn before. A mesh is
		tested as its material specifies, or as its draw's `MeshState3D` specifies. */
	public var depthTest(default, set):DepthTest = LessEqual;

	/** Gets or sets a value indicating whether the following batch draws write depth: true until set. A mesh writes depth as its
		material specifies, or as its draw's `MeshState3D` specifies. */
	public var depthWrite(default, set):Bool = true;

	/** Gets or sets which faces of the following batch draws' triangles aren't drawn: None until set, so both sides are. A mesh is
		culled as its material specifies, or as its draw's `MeshState3D` specifies. */
	public var cull(default, set):CullFace = None;

	/** Gets or sets the color channels the following batch draws write: all four until set. A mesh writes what its material's
		`colorWrite` specifies, or what its draw's `MeshState3D` specifies. */
	public var colorWrite(default, set):ColorChannels = All;

	/** Gets or sets how the following meshes' and batch draws' faces are drawn: filled, as their edges, or as their corners. Fill until
		set. */
	public var polygonMode(default, set):PolygonMode3D = Fill;

	/** Gets or sets the size of the following points (`drawPoints`, `PolygonMode3D.Points`), in framebuffer pixels: 1 until set. Below 0
		is clamped to 0.

		With `pointSizeAttenuated` on, under a perspective projection, a point is `pointSize × (viewportHeight / 2) / -z` framebuffer
		pixels across, where `viewportHeight` is its view's rectangle's height in framebuffer pixels and `-z` its distance in front of the
		eye along the view's axis: three.js's `size` with `sizeAttenuation`, so a three.js layer passes a material's `size` as it is (and,
		not attenuated, `size` times the device pixel ratio, as three.js does). A point so drawn is `pointSize` world units across only
		where the projection's vertical field of view is 90°. Under an orthographic projection it is not attenuated. */
	public var pointSize(default, set):Float = 1;

	/** Gets or sets a value indicating whether the following points shrink with distance, with the formula `pointSize` states: false
		until set. */
	public var pointSizeAttenuated(default, set):Bool = false;

	/** Gets or sets the application's own shader the following batch draws are drawn with, as values over it containing its own uniforms
		and textures, or null for the batch's: null until set. A mesh is drawn with its material's.

		Its shader is compiled by `compileShader` or `compileShaderStages`, and reads the names the class lists. Its values are read as
		each draw is issued. */
	public var shaderValues(default, set):Null<ShaderValues> = null;

	/** Gets or sets four bytes each vertex of the following batch draws includes, for an application's shader to read as `customData`,
		as `Batch2D.customData` does: 0 until set. It doesn't split anything; the batch's own shader ignores it. */
	public var customData:Int = 0;

	/** Gets or sets a value indicating whether the following meshes and models cast shadows, where their material's `castShadows` is
		on too: true until set. */
	public var castShadows:Bool = true;

	/** Gets or sets a value indicating whether the following meshes and models are darkened by shadows, where their material's
		`receiveShadows` is on too: true until set. */
	public var receiveShadows:Bool = true;

	/** Gets the planes the following draws are cut by, a, b, c and d each, at most 4 planes: a point where a x + b y + c z + d is below
		0 isn't drawn. Empty until changed; changed in place, read at each draw. */
	public final clipPlanes:Array<Float> = [];

	/** Gets or sets a value indicating whether the following batch draws are faded by `fog`, as three.js's `PointsMaterial.fog` and
		`LineBasicMaterial.fog`: true until set. Draws aren't faded while `fog` is null. A mesh is fogged as its material's `fog`
		specifies. */
	public var fogged:Bool = true;

	/** Gets or sets a value indicating whether the following batch draws are exposed and tone mapped into an sRGB target by the
		renderer's `exposure` and `toneMapping`, as lit color is: false until set, so their colors arrive as provided; three.js's
		`PointsMaterial.toneMapped`, true there, is set per draw by a three.js layer. Into an RGBA16F target draws aren't tone mapped as
		they are drawn (`Material3D.toneMapped`). A mesh is tone mapped as its material's `toneMapped` specifies. */
	public var toneMapped(default, set):Bool = false;

	/** Gets or sets the region the shapes (`fillTriangle` to `strokePolygon`) are drawn with: null until set, for the batch's own white
		texture.

		Shapes read the texel at the region's center alone, so it must be white there: `Texture2D.writeWhiteTexel` creates one on a sheet
		or an atlas, and shapes then join one GPU draw with its sprites or text, as raylib's `SetShapesTexture` does. Assigning it ends
		the open GPU draw. It is not draw state: `resetState` doesn't change it. */
	public var shapeRegion(default, set):Null<TextureRegion2D> = null;

	/** Gets the lights that light its lit materials, read at each `begin`: empty until the application adds some. */
	public final lights:Array<Light3D> = [];

	/** Gets or sets the ambient light, the environment map and the background, read at each `begin`: until set, an environment of its
		own without any light, so a lit material is lit by what the application sets alone, and is black when the application doesn't
		set any. */
	public var environment:Environment3D = new Environment3D();

	/** Gets or sets the fog, read at each `begin`, or null when there isn't fog: null until set. */
	public var fog:Null<Fog3D> = null;

	/** Gets or sets a value indicating whether draws out of view are skipped: true until set; read at each draw. */
	public var culling:Bool = true;

	/** Gets a value indicating whether it is open: from `begin` until `end`. */
	public var open(default, null):Bool = false;

	/** Creates a batch over a renderer, with its default shaders: every shading (skinned, morphed and instanced too), the shadow casters,
		the background, and the batch draws' (lines, points, triangles, shapes, sprites and text). An application includes the shaders of
		the draws it calls: the meshes' with `drawMesh` or `drawModel`, the wide lines' and large points' with `drawLines` or
		`drawPoints`, the tone-mapped batch draws' once `toneMapped` is set.

		@param renderer  The renderer it records into. */
	public function new(renderer:Renderer) {
		this.renderer = renderer;
		batchShader = RenderShaders.compileOwn("batch3d.vert", "batch3d.frag");
		narrow = renderer.stream("batch3d", 40, layoutOf(false));
		wide = renderer.stream("wide3d", 60, layoutOf(true));
		instances = renderer.stream("instances", GpuMesh3D.INSTANCE_STRIDE, layoutOf(false));
		instanceTemplate = Bytes.alloc(GpuMesh3D.INSTANCE_STRIDE);
		for (i in 0...16)
			instanceTemplate.setFloat(i * 4, i % 5 == 0 ? 1 : 0);
		instanceTemplate.setInt32(64, -1);
		identityInstance = renderer.staticBuffer(instanceTemplate, false);
		plane = new PlaneDrawing2D(planeUse, planeVertex, planeVisible);
	}

	function set_blend(value:Blend):Blend {
		return blend = value;
	}

	function set_depthTest(value:DepthTest):DepthTest {
		return depthTest = value;
	}

	function set_depthWrite(value:Bool):Bool {
		return depthWrite = value;
	}

	function set_cull(value:CullFace):CullFace {
		return cull = value;
	}

	function set_colorWrite(value:ColorChannels):ColorChannels {
		return colorWrite = value;
	}

	function set_polygonMode(value:PolygonMode3D):PolygonMode3D {
		return polygonMode = value;
	}

	function set_pointSize(value:Float):Float {
		if (value != 1)
			MeshPoints.install();
		return pointSize = value > 0 ? value : 0;
	}

	function set_toneMapped(value:Bool):Bool {
		if (value && tonedShader == null)
			tonedShader = wide -> {
				if (wide && tonedWideShader == null)
					tonedWideShader = RenderShaders.compileOwn("batch.vert", "batch3d-toned.frag");
				else if (!wide && tonedNarrowShader == null)
					tonedNarrowShader = RenderShaders.compileOwn("batch3d.vert", "batch3d-toned.frag");
				wide ? tonedWideShader : tonedNarrowShader;
			};
		return toneMapped = value;
	}

	function set_pointSizeAttenuated(value:Bool):Bool {
		if (value)
			MeshPoints.install();
		return pointSizeAttenuated = value;
	}

	function set_shaderValues(value:Null<ShaderValues>):Null<ShaderValues> {
		if (open)
			flush();
		return shaderValues = value;
	}

	function set_shapeRegion(value:Null<TextureRegion2D>):Null<TextureRegion2D> {
		if (open)
			flush();
		plane.shapeRegion = value;
		return shapeRegion = value;
	}

	/** Restores the draw state to its defaults: `blend` Alpha, `depthTest` LessEqual, `depthWrite` on, `cull` None, `colorWrite` all,
		`polygonMode` Fill, `pointSize` 1 not attenuated, `shaderValues` null, `customData` 0, `castShadows` and `receiveShadows` on,
		`clipPlanes` empty, `fogged` on and `toneMapped` off.

		It may be called at any time, open or not. `lights`, `environment`, `fog`, `culling` and `shapeRegion` remain unchanged. */
	public function resetState():Void {
		blend = Blend.ALPHA;
		depthTest = LessEqual;
		depthWrite = true;
		cull = None;
		colorWrite = All;
		polygonMode = Fill;
		@:bypassAccessor pointSize = 1;
		@:bypassAccessor pointSizeAttenuated = false;
		shaderValues = null;
		customData = 0;
		castShadows = true;
		receiveShadows = true;
		clipPlanes.resize(0);
		fogged = true;
		@:bypassAccessor toneMapped = false;
	}

	/** Opens the batch for drawing in the renderer's current pass through a camera, covering the renderer's viewport.

		The camera is read now, its aspect the viewport's, and so are `lights`, `environment`, `fog`, and the renderer's `exposure` and
		`toneMapping`: changing them after applies at the next `begin`. The draw state remains as the application set it.
		@param camera  The camera.
		@throws String  A frame isn't being recorded, or a batch (this or another) is already open. */
	public function begin(camera:Camera3D):Void {
		var width = renderer.viewportWidth, height = renderer.viewportHeight;
		var v = new View3D();
		v.setFromCamera(camera, height > 0 ? width / height : 1);
		beginViews([v]);
	}

	/** Opens the batch for drawing in the renderer's current pass through views, each draw drawn once in each.

		The views are read now, as `begin` reads a camera, and so are `lights`, `environment`, `fog`, and the renderer's `exposure` and
		`toneMapping`. The draw state remains as the application set it.
		@param views  The views, in the order each draw is drawn in them; at least one.
		@throws String  A frame isn't being recorded, a batch (this or another) is already open, `views` is empty, or a view's rectangle
			is outside the renderer's viewport. */
	public function beginViews(views:Array<View3D>):Void {
		if (views.length == 0)
			throw "helix-render: beginViews without any views";
		if (fog != null)
			throw "helix-render: Batch3D.fog is not yet built (stage 6, fog); set it to null";
		var x = renderer.viewportX,
			y = renderer.viewportY,
			width = renderer.viewportWidth,
			height = renderer.viewportHeight;
		for (v in views)
			if (v.viewportX < 0 || v.viewportY < 0 || v.viewportX + v.viewportWidth > width || v.viewportY + v.viewportHeight > height)
				throw 'helix-render: a view\'s rectangle (${v.viewportX}, ${v.viewportY}, ${v.viewportWidth} x ${v.viewportHeight}) outside the renderer\'s viewport (${width} x ${height})';
		while (viewPool.length < views.length)
			viewPool.push(new RenderView(batchShader));
		if (makeLighting != null && lightingBegin == null)
			makeLighting(this);
		if (lightingBegin != null)
			lightingBegin(views);
		renderer.opening(this, flush);
		open = true;
		viewCount = views.length;
		var linear = renderer.linearPass();
		for (i in 0...views.length) {
			var v = views[i], r = viewPool[i];
			var whole = v.viewportWidth == 0 && v.viewportHeight == 0;
			r.set(v.viewMatrix, v.projectionMatrix, x + (whole ? 0 : v.viewportX), y + (whole ? 0 : v.viewportY), whole ? width : v.viewportWidth,
				whole ? height : v.viewportHeight);
			r.setLook(linear, renderer.exposure, renderer.toneMapping, null);
			r.write();
		}
		var first = viewPool[0];
		renderer.command(Viewport(first.x, first.y, first.width, first.height));
	}

	/** Closes the batch, so another can open or the pass can end.

		@throws String  The batch isn't open. */
	public function end():Void {
		if (!open)
			throw "helix-render: Batch3D.end with the batch not open";
		flush();
		if (viewCount > 1)
			renderer.command(Viewport(renderer.viewportX, renderer.viewportY, renderer.viewportWidth, renderer.viewportHeight));
		renderer.closing(this);
		open = false;
	}

	/** Draws the environment's background behind everything: its map, turned, as bright and as blurred as `environment` specifies, at
		the far plane, depth-tested so it is displayed only where it isn't behind anything drawn. Doesn't draw anything when the
		environment doesn't have a background.

		It is drawn where it is called; first, it costs every pixel; after the opaque meshes, only the ones they don't cover. */
	public function drawBackground():Void {
		throw "helix-render: Batch3D.drawBackground is not yet built (stage 4, environment maps)";
	}

	/** Draws a mesh with a material, placed by a transform, its faces as `polygonMode` specifies.

		Its blend, depth test, depth write, cull and color channels are the material's, but for those `state` sets, which apply to this
		draw alone and don't change the material: a layer whose state is global, as raylib's rlgl is, maintains one `MeshState3D` and
		passes it each draw.

		@param mesh  The mesh.
		@param material  The material, read as it is now.
		@param transform  The mesh's place in the world, read now.
		@param skinning  Optional. Its skin's matrices (`Skin3D.computeSkinning`), read now, for a mesh with joints; the mesh is drawn
			unskinned when omitted.
		@param morphWeights  Optional. How much of each of its morph targets is added, read now, by target; 0 for every target when
			omitted.
		@param tint  Optional. A color, 0xAARRGGBB, multiplying the material's `baseColor` for this draw alone, as raylib's `DrawModel`
			tint does; white when omitted.
		@param state  Optional. State this draw uses in place of the material's (`MeshState3D`), read now; the material's when
			omitted.
		@throws String  A disposed mesh, or a texture of the material disposed. */
	public function drawMesh(mesh:GpuMesh3D, material:Material3D, transform:Matrix4, ?skinning:Array<Matrix4>, ?morphWeights:Array<Float>, ?tint:Int,
			?state:MeshState3D):Void {
		requireOpen();
		if (morphWeights != null && morphWeights.length > 0)
			throw "helix-render: Batch3D.drawMesh with morph weights is not yet built (stage 7, morph targets)";
		flush();
		var bounds = skinning != null && mesh.hasJoints ? mesh.skinnedBounds(skinning, posed) : mesh.bounds;
		if (culling && !placedInView(bounds, transform)) {
			// Out of view, it may still cast into it.
			if (shadowMesh != null)
				shadowMesh(mesh, material, transform, state, bounds, skinning, 0, 0);
			return;
		}
		meshDraw(mesh, material, transform, skinning, tint, state, 0, 1, false, bounds);
	}

	/** Draws a mesh many times with one material, each copy placed by its own transform and tinted by its own color, in one GPU draw.

		A shader for it reads each copy's transform as `instanceModel`, its color as `instanceColor`, and the parent transform as
		`model`; the default does. A mesh's joints are ignored here. With `culling` on, the copies out of view are omitted from the draw.
		@param mesh  The mesh.
		@param material  The material, read as it is now.
		@param transforms  Each copy's place in the parent's units, read now.
		@param colors  Optional. Each copy's color, 0xAARRGGBB, multiplying its base color, read now, indexed as `transforms`; white when
			omitted.
		@param transform  Optional. The parent all the copies are placed in, as an InstancedMesh's own place: each copy is at it times
			its own; identity when omitted.
		@param firstInstanceIndex  Optional. The index in `transforms` of the first copy drawn; defaults to 0.
		@param instanceCount  Optional. How many copies are drawn from it, as an InstancedMesh's `count`; every one to the end of
			`transforms` when omitted. 0 doesn't draw anything.
		@throws String  A disposed mesh, a texture of the material disposed, or copies past the end of `transforms`. */
	public function drawMeshInstanced(mesh:GpuMesh3D, material:Material3D, transforms:Array<Matrix4>, ?colors:Array<Int>, ?transform:Matrix4,
			firstInstanceIndex = 0, ?instanceCount:Int):Void {
		requireOpen();
		var count = instanceCount == null ? transforms.length - firstInstanceIndex : instanceCount;
		if (firstInstanceIndex < 0 || count < 0 || firstInstanceIndex + count > transforms.length)
			throw 'helix-render: copies $firstInstanceIndex to ${firstInstanceIndex + count} of ${transforms.length} transforms';
		if (count == 0)
			return;
		flush();
		if (shadowInstanced != null)
			shadowInstanced(mesh, material, transforms, transform, firstInstanceIndex, count);
		var first = instances.count, kept = 0;
		// The box around the copies, in the parent's units, for the lights that reach them.
		var lit = lightingPrepare != null;
		posed.makeEmpty();
		for (i in firstInstanceIndex...firstInstanceIndex + count) {
			var copy = transforms[i];
			if (culling) {
				var world = transform == null ? copy : Matrix4.compose(copy, transform, scratch);
				if (!placedInView(mesh.bounds, world))
					continue;
			}
			if (lit)
				posed.union(transformBox(mesh.bounds, copy, box), posed);
			var at = instances.reserve(1), b = instances.bytes;
			b.blit(at, instanceTemplate, 0, GpuMesh3D.INSTANCE_STRIDE);
			writeMatrix(b, at, copy);
			bytesOf(b, at + 64, colors == null ? 0xffffffff : colors[i]);
			kept++;
		}
		if (kept == 0)
			return;
		meshDraw(mesh, material, transform == null ? identity : transform, null, null, null, first, kept, true, posed);
	}

	/** Draws a model: each of its meshes with its material, placed by a transform, each skinned mesh posed by its skin.

		Each mesh's blend, depth test, depth write, cull and color channels are its material's, but for those `state` sets, as
		`drawMesh` applies them.

		@param model  The model.
		@param transform  The model's place in the world, read now.
		@param boneMatrices  Optional. Each of its skeleton's bones' place in the model (`Skeleton3D.computeWorld`), read now; the rest
			pose when omitted. Ignored for a model without a skeleton.
		@param tint  Optional. A color, 0xAARRGGBB, multiplying each material's `baseColor` for this draw alone, as raylib's `DrawModel`
			tint does; white when omitted.
		@param state  Optional. State every mesh of this draw uses in place of its material's (`MeshState3D`), read now; each
			material's when omitted.
		@throws String  A disposed model. */
	public function drawModel(model:GpuModel3D, transform:Matrix4, ?boneMatrices:Array<Matrix4>, ?tint:Int, ?state:MeshState3D):Void {
		requireOpen();
		if (model.disposed)
			throw "helix-render: a draw of a disposed model";
		for (i in 0...model.meshes.length) {
			var skinning = model.skinningOf(i, boneMatrices);
			drawMesh(model.meshes[i], model.materials[model.meshMaterialIndices[i]], transform, skinning, null, tint, state);
		}
	}

	/** Draws a line between two points, one pixel wide.

		@param x0  The start's x.
		@param y0  The start's y.
		@param z0  The start's z.
		@param x1  The end's x.
		@param y1  The end's y.
		@param z1  The end's z.
		@param color  The color. */
	public function drawLine(x0:Float, y0:Float, z0:Float, x1:Float, y1:Float, z1:Float, color:Int):Void {
		requireOpen();
		if (culling) {
			box.makeEmpty();
			box.expand(x0, y0, z0);
			box.expand(x1, y1, z1);
			if (!inView(box))
				return;
		}
		segment(x0, y0, z0, color, x1, y1, z1, color, 1);
	}

	/** Draws lines through positions, as segments two by two or as one strip, of a width in pixels.

		A line wider than a pixel is a quad generated in the vertex stage, facing the screen, the same on every graphics adapter.
		@param positions  The positions, x, y and z each, read now.
		@param color  The color of lines without colors of their own.
		@param colors  Optional. Each position's color, 0xAARRGGBB, blended along each line; `color` everywhere when omitted.
		@param width  Optional. The width, in framebuffer pixels, whatever the transform; defaults to 1.
		@param strip  Optional. Whether the positions are one line through them all, rather than a segment each two; defaults to false.
		@param transform  Optional. What the positions are moved by, as a Line's own place; identity when omitted. */
	public function drawLines(positions:Array<Float>, color:Int, ?colors:Array<Int>, width = 1., strip = false, ?transform:Matrix4):Void {
		requireOpen();
		if (positions.length < 6 || !inView(positionsBox(positions, transform)))
			return;
		var count = Std.int(positions.length / 3);
		var a = new Vector3(), b = new Vector3();
		var i = 0;
		while (i + 1 < count) {
			inline function at(index:Int, out:Vector3):Vector3 {
				var x = positions[index * 3],
					y = positions[index * 3 + 1],
					z = positions[index * 3 + 2];
				return transform == null ? out.set(x, y, z) : transform.transformPoint(x, y, z, out);
			}
			at(i, a);
			at(i + 1, b);
			segment(a.x, a.y, a.z, colors == null ? color : colors[i], b.x, b.y, b.z, colors == null ? color : colors[i + 1], width);
			i += strip ? 1 : 2;
		}
	}

	/** Draws a box's twelve edges.

		@param bounds  The box, in world units.
		@param color  The color. */
	public function strokeBox(bounds:Aabb3D, color:Int):Void {
		drawLines(boxEdges(bounds), color);
	}

	/** Draws a sphere as three circles about its center, one square to each axis.

		@param x  The center's x.
		@param y  The center's y.
		@param z  The center's z.
		@param radius  The radius.
		@param color  The color. */
	public function strokeSphere(x:Float, y:Float, z:Float, radius:Float, color:Int):Void {
		drawLines(sphereEdges(x, y, z, radius), color);
	}

	/** Draws a grid of lines on the ground (y 0), centered on the origin.

		@param lineCount  The number of lines each way.
		@param spacing  The distance between two lines.
		@param color  The color. */
	public function drawGrid(lineCount:Int, spacing:Float, color:Int):Void {
		drawLines(gridEdges(lineCount, spacing), color);
	}

	/** Draws a transform's axes from its origin: x red, y green, z blue.

		@param transform  The transform, as a mesh would be placed by it.
		@param length  Each axis' length, before the transform's scale. */
	public function drawAxes(transform:Matrix4, length:Float):Void {
		drawLines([0, 0, 0, length, 0, 0, 0, 0, 0, 0, length, 0, 0, 0, 0, 0, 0, length], 0,
			[0xffff0000, 0xffff0000, 0xff00ff00, 0xff00ff00, 0xff0000ff, 0xff0000ff], 1, false, transform);
	}

	/** Draws a texture's region facing the camera, upright with the camera's up and turned about its center, its center at a point.

		@param region  The region of the texture.
		@param x  The center's x.
		@param y  The center's y.
		@param z  The center's z.
		@param width  The width, in world units.
		@param height  The height, in world units.
		@param tint  Optional. The color its texels are multiplied by; defaults to white.
		@param rotation  Optional. Its turn in the screen's plane, in radians, clockwise; defaults to 0. */
	public function drawBillboard(region:TextureRegion2D, x:Float, y:Float, z:Float, width:Float, height:Float, tint:Int = 0xffffffff, rotation = 0.):Void {
		requireOpen();
		billboard(region, x, y, z, width, height, tint, rotation);
	}

	/** Draws positions as points of `pointSize`, unlit, with the draw state.

		A point of 1 pixel is the pixel its position falls in; a larger one is a square facing the screen, its center at the position,
		with the texture across it, as three.js's PointsMaterial's map is.
		@param positions  The points' positions, x, y and z each, in world units; read now.
		@param color  The color of points without one of their own.
		@param colors  Optional. Each point's own color, 0xAARRGGBB; `color` for every point when omitted.
		@param texture  Optional. The texture across each square; white when omitted.
		@param transform  Optional. What the positions are moved by, as a Points object's own place; identity when omitted. A point's
			size is not scaled by it. */
	public function drawPoints(positions:Array<Float>, color:Int, ?colors:Array<Int>, ?texture:Texture2D, ?transform:Matrix4):Void {
		requireOpen();
		if (texture != null)
			texture.drawnHandle();
		if (positions.length < 3 || !inView(positionsBox(positions, transform)))
			return;
		var count = Std.int(positions.length / 3);
		for (i in 0...count) {
			var x = positions[i * 3],
				y = positions[i * 3 + 1],
				z = positions[i * 3 + 2];
			if (transform != null) {
				transform.transformPoint(x, y, z, moved);
				x = moved.x;
				y = moved.y;
				z = moved.z;
			}
			point(x, y, z, .5, .5, colors == null ? color : colors[i], texture);
		}
	}

	/** Draws triangles as provided, in world units: textured, colored by vertex, or both, unlit, for what doesn't have a mesh; as their
		edges or corners in another `polygonMode`.

		The arrays are read during the call, so they may be reused for the next. Normals are for an application's own shader
		(`shaderValues`), which may light them; the batch's own ignores them.
		@param texture  The texture, or null for white.
		@param positions  The vertices' positions, x, y and z each.
		@param texCoords  Optional. The texture coordinates, u and v each; 0, 0 for every vertex when omitted.
		@param colors  Optional. Each vertex's color, 0xAARRGGBB; white when omitted.
		@param indices  Optional. Three a triangle, indexing the vertices; when omitted, the vertices are the triangles in order.
		@param normals  Optional. Each vertex's normal, x, y and z; 0, 0, 1 for every vertex when omitted.
		@param transform  Optional. What the positions and normals are moved by; identity when omitted. */
	public function drawTriangles(texture:Null<Texture2D>, positions:Array<Float>, ?texCoords:Array<Float>, ?colors:Array<Int>, ?indices:Array<Int>,
			?normals:Array<Float>, ?transform:Matrix4):Void {
		requireOpen();
		if (texture != null)
			texture.drawnHandle();
		var count = indices != null ? indices.length - indices.length % 3 : Std.int(positions.length / 9) * 3;
		if (count == 0 || !inView(positionsBox(positions, transform)))
			return;
		var t = pending;
		var k = 0;
		for (n in 0...count) {
			var i = indices != null ? indices[n] : n;
			var x = positions[i * 3],
				y = positions[i * 3 + 1],
				z = positions[i * 3 + 2];
			var nx = normals != null ? normals[i * 3] : 0.,
				ny = normals != null ? normals[i * 3 + 1] : 0.,
				nz = normals != null ? normals[i * 3 + 2] : 1.;
			if (transform != null) {
				transform.transformPoint(x, y, z, moved);
				x = moved.x;
				y = moved.y;
				z = moved.z;
				transform.transformDirection(nx, ny, nz, moved);
				var l = Math.sqrt(moved.x * moved.x + moved.y * moved.y + moved.z * moved.z);
				nx = l > 0 ? moved.x / l : 0;
				ny = l > 0 ? moved.y / l : 0;
				nz = l > 0 ? moved.z / l : 1;
			}
			var at = k * 9;
			t[at] = x;
			t[at + 1] = y;
			t[at + 2] = z;
			t[at + 3] = texCoords != null ? texCoords[i * 2] : 0;
			t[at + 4] = texCoords != null ? texCoords[i * 2 + 1] : 0;
			t[at + 5] = nx;
			t[at + 6] = ny;
			t[at + 7] = nz;
			t[at + 8] = colors != null ? colors[i] : 0xffffffff;
			if (++k == 3) {
				triangle(texture, 0, t);
				k = 0;
			}
		}
	}

	/** Draws lines through points in a plane, one after another, joined at each point with a miter, or a bevel where the miter would
		reach past twice the thickness, as `Batch2D.drawPolyline` draws them; two points are one line, its ends square, cut at the points.

		@param points  The points, x and y each, in the plane's units; fewer than two doesn't draw anything.
		@param thickness  The width, in the plane's units.
		@param color  The color.
		@param transform  Optional. The plane it is drawn in; identity, the world's xy plane, when omitted. */
	public function drawPolyline(points:Array<Float>, thickness:Float, color:Int, ?transform:Matrix4):Void {
		inPlane(transform);
		plane.polyline(points, thickness, color, false);
	}

	/** Fills a triangle in a plane.

		@param x0  The first corner, across.
		@param y0  The first corner, down.
		@param x1  The second corner, across.
		@param y1  The second corner, down.
		@param x2  The third corner, across.
		@param y2  The third corner, down.
		@param color  The color.
		@param transform  Optional. The plane it is drawn in; identity when omitted. */
	public function fillTriangle(x0:Float, y0:Float, x1:Float, y1:Float, x2:Float, y2:Float, color:Int, ?transform:Matrix4):Void {
		inPlane(transform);
		plane.triangle(x0, y0, x1, y1, x2, y2, color);
	}

	/** Fills a rectangle in a plane.

		@param x  The left edge.
		@param y  The top edge.
		@param width  The width.
		@param height  The height.
		@param color  The color.
		@param transform  Optional. The plane it is drawn in; identity when omitted. */
	public function fillRectangle(x:Float, y:Float, width:Float, height:Float, color:Int, ?transform:Matrix4):Void {
		inPlane(transform);
		plane.rectangle(x, y, width, height, color);
	}

	/** Draws a rectangle's outline in a plane.

		@param x  The left edge.
		@param y  The top edge.
		@param width  The width.
		@param height  The height.
		@param thickness  The outline's width, centered on the edges.
		@param color  The color.
		@param transform  Optional. The plane it is drawn in; identity when omitted. */
	public function strokeRectangle(x:Float, y:Float, width:Float, height:Float, thickness:Float, color:Int, ?transform:Matrix4):Void {
		inPlane(transform);
		plane.strokeRectangle(x, y, width, height, thickness, color);
	}

	/** Fills a rectangle with rounded corners in a plane.

		@param x  The left edge.
		@param y  The top edge.
		@param width  The width.
		@param height  The height.
		@param radius  The corners' radius, clamped to half the shorter side.
		@param color  The color.
		@param transform  Optional. The plane it is drawn in; identity when omitted. */
	public function fillRoundedRectangle(x:Float, y:Float, width:Float, height:Float, radius:Float, color:Int, ?transform:Matrix4):Void {
		inPlane(transform);
		plane.roundedRectangle(x, y, width, height, radius, color);
	}

	/** Draws the outline of a rectangle with rounded corners in a plane.

		@param x  The left edge.
		@param y  The top edge.
		@param width  The width.
		@param height  The height.
		@param radius  The corners' radius, clamped to half the shorter side.
		@param thickness  The outline's width, centered on the edges.
		@param color  The color.
		@param transform  Optional. The plane it is drawn in; identity when omitted. */
	public function strokeRoundedRectangle(x:Float, y:Float, width:Float, height:Float, radius:Float, thickness:Float, color:Int, ?transform:Matrix4):Void {
		inPlane(transform);
		plane.strokeRoundedRectangle(x, y, width, height, radius, thickness, color);
	}

	/** Fills a circle in a plane.

		@param x  The center, across.
		@param y  The center, down.
		@param radius  The radius.
		@param color  The color.
		@param transform  Optional. The plane it is drawn in; identity when omitted. */
	public function fillCircle(x:Float, y:Float, radius:Float, color:Int, ?transform:Matrix4):Void {
		inPlane(transform);
		plane.ellipse(x, y, radius, radius, color);
	}

	/** Draws a circle's outline in a plane.

		@param x  The center, across.
		@param y  The center, down.
		@param radius  The radius.
		@param thickness  The outline's width, centered on the circle.
		@param color  The color.
		@param transform  Optional. The plane it is drawn in; identity when omitted. */
	public function strokeCircle(x:Float, y:Float, radius:Float, thickness:Float, color:Int, ?transform:Matrix4):Void {
		inPlane(transform);
		plane.strokeEllipse(x, y, radius, radius, thickness, color);
	}

	/** Fills an ellipse in a plane, its axes across and down.

		@param x  The center, across.
		@param y  The center, down.
		@param radiusX  The radius across.
		@param radiusY  The radius down.
		@param color  The color.
		@param transform  Optional. The plane it is drawn in; identity when omitted. */
	public function fillEllipse(x:Float, y:Float, radiusX:Float, radiusY:Float, color:Int, ?transform:Matrix4):Void {
		inPlane(transform);
		plane.ellipse(x, y, radiusX, radiusY, color);
	}

	/** Draws an ellipse's outline in a plane.

		@param x  The center, across.
		@param y  The center, down.
		@param radiusX  The radius across.
		@param radiusY  The radius down.
		@param thickness  The outline's width, centered on the ellipse.
		@param color  The color.
		@param transform  Optional. The plane it is drawn in; identity when omitted. */
	public function strokeEllipse(x:Float, y:Float, radiusX:Float, radiusY:Float, thickness:Float, color:Int, ?transform:Matrix4):Void {
		inPlane(transform);
		plane.strokeEllipse(x, y, radiusX, radiusY, thickness, color);
	}

	/** Fills a polygon in a plane, convex or not, whose edges don't cross.

		@param points  The corners in order, x and y each, either way round; fewer than three doesn't draw anything.
		@param color  The color.
		@param transform  Optional. The plane it is drawn in; identity when omitted.
		@return  False when its edges cross, and the polygon isn't drawn. */
	public function fillPolygon(points:Array<Float>, color:Int, ?transform:Matrix4):Bool {
		inPlane(transform);
		return plane.polygon(points, color);
	}

	/** Draws a polygon's outline in a plane: lines through its corners and back to the first, joined as `drawPolyline` joins them.

		@param points  The corners in order, x and y each; fewer than two doesn't draw anything.
		@param thickness  The outline's width, centered on the edges.
		@param color  The color.
		@param transform  Optional. The plane it is drawn in; identity when omitted. */
	public function strokePolygon(points:Array<Float>, thickness:Float, color:Int, ?transform:Matrix4):Void {
		inPlane(transform);
		plane.polyline(points, thickness, color, true);
	}

	/** Draws a texture's region in a plane, turned and scaled about its origin, the origin at a point, as `Batch2D.drawSprite` draws it.

		It lies in the plane z 0 of the transform, x across and y down the texture.
		@param region  The region of the texture.
		@param x  Where the origin is placed, across.
		@param y  Where the origin is placed, down the texture.
		@param rotation  Optional. The turn about the origin, in radians, from x toward y; defaults to 0.
		@param scaleX  Optional. The scale across; defaults to 1, a unit a texel.
		@param scaleY  Optional. The scale down; defaults to 1.
		@param tint  Optional. The color its texels are multiplied by; defaults to white.
		@param flipX  Optional. Whether it is mirrored across about its origin, after its scale; defaults to false.
		@param flipY  Optional. Whether it is mirrored down about its origin, after its scale; defaults to false.
		@param originX  Optional. The point it turns about and is placed by, in texels from the region's left; the region's `originX` when
			omitted.
		@param originY  Optional. That point, in texels from the region's top; the region's `originY` when omitted.
		@param transform  Optional. The plane it is drawn in; identity, the world's xy plane, when omitted. */
	public function drawSprite(region:TextureRegion2D, x:Float, y:Float, rotation = 0., scaleX = 1., scaleY = 1., tint:Int = 0xffffffff, flipX = false,
			flipY = false, ?originX:Float, ?originY:Float, ?transform:Matrix4):Void {
		inPlane(transform);
		plane.sprite(region, x, y, rotation, scaleX, scaleY, tint, flipX, flipY, originX, originY);
	}

	/** Draws a rectangle of a texture into a rectangle in a plane, turned about an origin, as `Batch2D.drawTextureRegion` draws it (raylib's
		`DrawTexturePro`): a region isn't created for it.

		@param texture  The texture.
		@param regionX  The part's left edge, in texels from the texture's left.
		@param regionY  The part's top edge, in texels from the texture's top.
		@param regionWidth  The part's width, in texels; negative mirrors it across.
		@param regionHeight  The part's height, in texels; negative mirrors it down.
		@param x  Where the origin is placed, across.
		@param y  Where the origin is placed, down the texture.
		@param width  The width it is drawn at.
		@param height  The height it is drawn at.
		@param rotation  Optional. The turn about the origin, in radians, from x toward y; defaults to 0.
		@param originX  Optional. The point it turns about and is placed by, from the drawn rectangle's left; defaults to 0.
		@param originY  Optional. That point, from the drawn rectangle's top; defaults to 0.
		@param tint  Optional. The color its texels are multiplied by; defaults to white.
		@param transform  Optional. The plane it is drawn in; identity when omitted. */
	public function drawTextureRegion(texture:Texture2D, regionX:Float, regionY:Float, regionWidth:Float, regionHeight:Float, x:Float, y:Float, width:Float,
			height:Float, rotation = 0., originX = 0., originY = 0., tint:Int = 0xffffffff, ?transform:Matrix4):Void {
		inPlane(transform);
		plane.textureRegion(texture, regionX, regionY, regionWidth, regionHeight, x, y, width, height, rotation, originX, originY, tint);
	}

	/** Draws text in a font in a plane, as `Batch2D.drawText` draws it: line by line, left-aligned, its first line's top at a point.

		@param font  The font.
		@param text  The text; a character the font lacks is drawn as the font's stand-in, as `GpuFont2D` describes.
		@param x  The left edge.
		@param y  The top of the first line, lines following down the texture.
		@param color  Optional. The color; defaults to white.
		@param size  Optional. The size, as the font's size is measured; the font's own, a unit a pixel of it, when omitted.
		@param letterSpacing  Optional. Space added after each character; defaults to 0.
		@param kerned  Optional. Whether pairs of characters are kerned as the font specifies them; defaults to true. raylib's
			`DrawTextEx` doesn't kern.
		@param transform  Optional. The plane it is drawn in; identity when omitted. */
	public function drawText(font:GpuFont2D, text:String, x:Float, y:Float, color:Int = 0xffffffff, ?size:Float, letterSpacing = 0., kerned = true,
			?transform:Matrix4):Void {
		inPlane(transform);
		plane.text(font, text, x, y, color, size, letterSpacing, kerned);
	}

	/** Draws laid-out text in a plane, wrapped and aligned as its layout specifies, as `Batch2D.drawTextLayout` draws it.

		@param layout  The layout.
		@param x  The left edge of the layout's box, in which its lines are aligned: the box is `maxWidth` wide, or as wide as its widest
			line when `maxWidth` is 0.
		@param y  The top of the first line.
		@param color  Optional. The color; defaults to white.
		@param transform  Optional. The plane it is drawn in; identity when omitted. */
	public function drawTextLayout(layout:TextLayout2D, x:Float, y:Float, color:Int = 0xffffffff, ?transform:Matrix4):Void {
		inPlane(transform);
		plane.layout(layout, x, y, color);
	}

	/** Replays a draw list: its calls in the order recorded, in its own units placed by a transform.

		With `culling` on, a list whose box (`DrawList3D.bounds`), so placed, is out of every view is skipped whole. Its calls are drawn
		with the draw state as it is now, `customData` among it.
		@param list  The list.
		@param transform  Its place in the world, read now.
		@throws String  A mesh, model or texture it contains disposed. */
	public function drawList(list:DrawList3D, transform:Matrix4):Void {
		requireOpen();
		if (!list.bounds.isEmpty && shadowMesh == null && !placedInView(list.bounds, transform))
			return;
		list.replay(this, transform);
	}

	// The renderer, the default shaders, each shader's populated names, the views drawn through, and the frame's streams: the batch
	// draws' 40-byte vertices, wide lines' and large points' 60-byte ones, instanced meshes' copies.
	final renderer:Renderer;
	// The batch draws' shader; those created as the application's calls require them: the wide lines' and large points' (wideShader, at
	// the first), the tone-mapped (tonedShader, created by the first toneMapped set, narrow or wide), and the Unlit material's (at the
	// first mesh draw).
	final batchShader:Shader;
	var wideShader:Null<Shader> = null;
	var tonedShader:Null<Bool->Shader> = null;
	var tonedNarrowShader:Null<Shader> = null;
	var tonedWideShader:Null<Shader> = null;
	var unlitShader:Null<Shader> = null;
	final fills = new haxe.ds.ObjectMap<Shader, RenderFill>();
	final viewPool:Array<RenderView> = [];
	var viewCount = 0;
	final narrow:RenderStream;
	final wide:RenderStream;
	final instances:RenderStream;
	final plane:PlaneDrawing2D;
	// One copy placed where it is and white, read by a mesh drawn once, and the record every copy starts from.
	final identityInstance:Int;
	final instanceTemplate:Bytes;
	// The GPU draw being assembled: its kind (0 triangles, 1 lines, 2 one-pixel points, 3 wide lines and large points), first vertex,
	// texture, and the draw state it was started with.
	var running = false;
	var runKind = 0;
	var runFirst = 0;
	var runTexture = 0;
	var runSampling = Sampling.LINEAR;
	var runFontKind = 0;
	var runValues:Null<ShaderValues> = null;
	var runCapture = new ShaderSnapshot();
	var nextCapture = new ShaderSnapshot();
	var runBlend = Blend.ALPHA;
	var runDepthTest:DepthTest = LessEqual;
	var runDepthWrite = true;
	var runCull:CullFace = None;
	var runColorWrite:ColorChannels = All;
	var runLineWidth = 1.;
	var runPointSize = 1.;
	var runAttenuated = false;
	var runFogged = true;
	var runToneMapped = false;
	final runPlanes:Array<Float> = [];
	// The plane drawn in by the 2D draws, null for the world's xy plane; its normal; the texture and font kind they read; a triangle's
	// corners as they come.
	var planeMatrix:Null<Matrix4> = null;
	var planeTexture:Null<Texture2D> = null;
	var planeFontKind = 0;
	var planeNX = 0.;
	var planeNY = 0.;
	var planeNZ = 1.;
	final pending:Array<Float> = [for (_ in 0...18) 0.];
	var pendingCount = 0;

	// The lit work, hooks a BatchLighting sets at the first begin once something emitting light has installed its maker
	// (BatchLighting.install), so an application that doesn't emit light doesn't link any of it: reading the lights and the environment
	// at begin and sharing the Lighting block with the views; and preparing a draw, from its application's shader if it has one, its
	// material and mesh, and its box and transform (a batch draw has only its shader of these): returning the shader it is drawn with
	// (the lit materials' for a lit one, null for the unlit one), and setting lightWriter to what writes its lights, chosen by its box
	// in the world or by the first view's eye, with its material's lit names, on its values, or to null when its shader doesn't read
	// any.
	@:allow(helix.render)
	static var makeLighting:Null<Batch3D->Void> = null;

	var lightingBegin:Null<Array<View3D>->Void> = null;
	var lightingPrepare:Null<(Null<Shader>, Null<Material3D>, Null<GpuMesh3D>, Null<Aabb3D>, Null<Matrix4>) -> Null<Shader>> = null;
	var lightWriter:Null<ShaderValues->Void> = null;

	// The shadow casters, hooks a BatchShadows sets once a light has cast (BatchShadows.install): a mesh drawn once, with its box in
	// its own units and its skin's palette and first bone where the color draw has written them (0, 0 where it hasn't), and a mesh's
	// instanced copies, each passed before the view culls them, so what is out of view still casts into it.
	var shadowMesh:Null<(GpuMesh3D, Material3D, Matrix4, Null<MeshState3D>, Aabb3D, Null<Array<Matrix4>>, Int, Int) -> Void> = null;
	var shadowInstanced:Null<(GpuMesh3D, Material3D, Array<Matrix4>, Null<Matrix4>, Int, Int) -> Void> = null;

	// Meshes drawn as large points, hooks MeshPoints sets once the application sets a point size (MeshPoints.install): the pipeline a
	// mesh's points are drawn by, and the recording of its draws in a view. A large point's six corners, each with a copy placed where
	// it is and white, read by a mesh drawn once as large points; the corners of each copy of an instanced one.
	@:allow(helix.render)
	static var pointsPipeline:Null<(Batch3D, Shader, GpuMesh3D, Material3D, Null<MeshState3D>) -> RenderDraw.RenderPipeline> = null;
	@:allow(helix.render)
	static var pointsRecord:Null<(Batch3D, RenderDraw.RenderPipeline, GpuMesh3D, ShaderValues, Bool, Int, Int, Int) -> Void> = null;

	var pointCorners = 0;
	var copyCorners:Null<RenderStream> = null;
	// Scratch values, reused.
	final box = new Aabb3D();
	final posed = new Aabb3D();
	final moved = new Vector3();
	final scratch = new Matrix4();
	final normalScratch = new Matrix4();
	final mvpScratch = new Matrix4();

	static final identity = new Matrix4();
	static var narrowLayout:Null<ShaderVertexLayout> = null;
	static var wideLayout:Null<ShaderVertexLayout> = null;

	// The frame's bone palette: the matrices of every skinned draw, in chunks of one data texture each (one, once a frame has indicated
	// how many it requires), each uploaded once before the first pass drawing from it. The frame it is populated in, the bones it
	// contained last frame.
	final paletteChunks:Array<BonePalette> = [];
	var paletteFrame = -1;
	var paletteLastBones = 0;
	var paletteBones = 0;
	var paletteOffset = 0;

	static function layoutOf(wide:Bool):ShaderVertexLayout {
		if (!wide && narrowLayout != null)
			return narrowLayout;
		if (wide && wideLayout != null)
			return wideLayout;
		var placements:Array<helix.services.shaders.ShaderVertexPlacement> = [
			{name: "vertexPosition", offset: 0, format: Float3},
			{
				name: "vertexTexCoord",
				offset: 12,
				format: Float2,
				optional: true
			},
			{
				name: "vertexNormal",
				offset: 20,
				format: Float3,
				optional: true
			},
			{
				name: "vertexColor",
				offset: 32,
				format: UByte4Norm,
				optional: true
			},
			{
				name: "vertexCustomData",
				offset: 36,
				format: UByte4Norm,
				optional: true
			}
		];
		if (wide) {
			placements.push({
				name: "vertexCorner",
				offset: 40,
				format: Float2,
				optional: true
			});
			placements.push({
				name: "vertexLineEnd",
				offset: 48,
				format: Float3,
				optional: true
			});
		}
		var layout = new ShaderVertexLayout([{stride: wide ? 60 : 40, placements: placements}], Renderer.unfedAttributes);
		if (wide)
			wideLayout = layout;
		else
			narrowLayout = layout;
		return layout;
	}

	function fillFor(s:Shader):RenderFill {
		var f = fills.get(s);
		if (f == null)
			fills.set(s, f = new RenderFill(s));
		return f;
	}

	function requireOpen():Void
		if (!open)
			throw "helix-render: a Batch3D draw outside begin and end";

	// Whether the shader drawing the batch draws now places wide lines and large points: the batch's own, or one whose vertex stage reads
	// vertexCorner.
	function canPlace():Bool {
		var values = shaderValues;
		if (values == null)
			return true;
		var a = values.shader.findAttribute("vertexCorner");
		return a != null && a.active;
	}

	static function samePlanes(a:Array<Float>, b:Array<Float>):Bool {
		if (a.length != b.length)
			return false;
		for (i in 0...a.length)
			if (a[i] != b[i])
				return false;
		return true;
	}

	static function sameValues(a:ShaderSnapshot, b:ShaderSnapshot):Bool {
		if (a.uniforms.length != b.uniforms.length || a.textures.length != b.textures.length)
			return false;
		for (i in 0...a.textures.length)
			if (a.textures[i] != b.textures[i] || a.samplings[i] != b.samplings[i])
				return false;
		for (i in 0...a.uniforms.length) {
			var x = a.uniforms[i], y = b.uniforms[i];
			if (x == null || y == null) {
				if (x != y)
					return false;
				continue;
			}
			if (x.length != y.length || x.compare(y) != 0)
				return false;
		}
		return true;
	}

	// Joins the following vertices to a GPU draw of a kind reading a texture, starting the next one when anything it was started with
	// differs.
	function start(kind:Int, texture:Null<Texture2D>, fontKind:Int, lineWidth = 1.):Void {
		requireOpen();
		var t = texture == null ? renderer.white : texture;
		var handle = t.drawnHandle(), sampling = t.sampling;
		renderer.checkReadable(handle);
		var values = shaderValues;
		if (values != null) {
			// The application's values as a draw reads them: through the draw's own values, the view's block shared.
			var probe = fillFor(values.shader).values;
			probe.base = values;
			probe.scene = viewPool[0].scene;
			probe.capture(nextCapture);
			if (running && !sameValues(nextCapture, runCapture))
				flush();
		}
		if (running
			&& (kind != runKind
				|| handle != runTexture
				|| sampling != runSampling
				|| fontKind != runFontKind
				|| values != runValues
				|| blend != runBlend
				|| depthTest != runDepthTest
				|| depthWrite != runDepthWrite
				|| cull != runCull
				|| colorWrite != runColorWrite
				|| lineWidth != runLineWidth
				|| pointSize != runPointSize
				|| pointSizeAttenuated != runAttenuated
				|| fogged != runFogged
				|| toneMapped != runToneMapped
				|| !samePlanes(clipPlanes, runPlanes)))
			flush();
		if (running)
			return;
		running = true;
		runKind = kind;
		runFirst = (kind == 3 ? wide : narrow).count;
		runTexture = handle;
		runSampling = sampling;
		runFontKind = fontKind;
		runValues = values;
		if (values != null) {
			var swap = runCapture;
			runCapture = nextCapture;
			nextCapture = swap;
		}
		runBlend = blend;
		runDepthTest = depthTest;
		runDepthWrite = depthWrite;
		runCull = cull;
		runColorWrite = colorWrite;
		runLineWidth = lineWidth;
		runPointSize = pointSize;
		runAttenuated = pointSizeAttenuated;
		runFogged = fogged;
		runToneMapped = toneMapped;
		runPlanes.resize(0);
		for (p in clipPlanes)
			runPlanes.push(p);
	}

	// A batch vertex: position, texture coordinates, normal, color and customData.
	function put(x:Float, y:Float, z:Float, u:Float, v:Float, nx:Float, ny:Float, nz:Float, color:Int):Void {
		var at = narrow.reserve(1), b = narrow.bytes;
		b.setFloat(at, x);
		b.setFloat(at + 4, y);
		b.setFloat(at + 8, z);
		b.setFloat(at + 12, u);
		b.setFloat(at + 16, v);
		b.setFloat(at + 20, nx);
		b.setFloat(at + 24, ny);
		b.setFloat(at + 28, nz);
		bytesOf(b, at + 32, color);
		bytesOf(b, at + 36, customData);
	}

	// A wide line's or a large point's vertex: as `put`, with its corner and the line's other end.
	function putWide(x:Float, y:Float, z:Float, u:Float, v:Float, color:Int, cornerX:Float, cornerY:Float, endX:Float, endY:Float, endZ:Float):Void {
		var at = wide.reserve(1), b = wide.bytes;
		b.setFloat(at, x);
		b.setFloat(at + 4, y);
		b.setFloat(at + 8, z);
		b.setFloat(at + 12, u);
		b.setFloat(at + 16, v);
		b.setFloat(at + 20, 0);
		b.setFloat(at + 24, 0);
		b.setFloat(at + 28, 1);
		bytesOf(b, at + 32, color);
		bytesOf(b, at + 36, customData);
		b.setFloat(at + 40, cornerX);
		b.setFloat(at + 44, cornerY);
		b.setFloat(at + 48, endX);
		b.setFloat(at + 52, endY);
		b.setFloat(at + 56, endZ);
	}

	static inline function bytesOf(b:Bytes, at:Int, color:Int):Void {
		b.set(at, color >> 16 & 255);
		b.set(at + 1, color >> 8 & 255);
		b.set(at + 2, color & 255);
		b.set(at + 3, color >>> 24);
	}

	// Records the GPU draw being assembled, once a view.
	function flush():Void {
		if (!running)
			return;
		running = false;
		var stream = runKind == 3 ? wide : narrow;
		var count = stream.count - runFirst;
		if (count <= 0)
			return;
		var s = runValues != null ? runValues.shader : runToneMapped ? tonedShader(runKind == 3) : runKind == 3 ? wideShader : batchShader;
		var fill = fillFor(s);
		var primitive:helix.platform.Primitive = runKind == 1 ? Lines : runKind == 2 ? Points : Triangles;
		var spec = renderer.pipelineFor(s, renderer.stateFor(primitive, false, runBlend, runDepthTest, runDepthWrite, runCull, runColorWrite),
			layoutOf(runKind == 3));
		// An application's shader reading the lights receives those reaching the first view's eye most.
		if (runValues != null && lightingPrepare != null)
			lightingPrepare(s, null, null, null, null);
		var litWrite = runValues != null ? lightWriter : null;
		for (i in 0...viewCount) {
			var view = viewPool[i];
			if (viewCount > 1)
				renderer.command(Viewport(view.x, view.y, view.width, view.height));
			fill.values.base = runValues;
			fill.values.scene = view.scene;
			fill.texture(fill.baseColorTexture, runTexture, runSampling);
			fill.integer(fill.fontKind, runFontKind);
			fill.matrix(fill.model, identity);
			fill.matrix(fill.normalMatrix, identity);
			fill.matrix(fill.modelViewProjection, view.viewProjection);
			fill.color(fill.baseColor, 0xffffffff);
			fill.float(fill.lineWidth, runLineWidth);
			fill.float(fill.pointSize, runPointSize);
			fill.integer(fill.pointSizeAttenuated, runAttenuated ? 1 : 0);
			fill.planes(runPlanes);
			fill.integer(fill.fogged, runFogged ? 1 : 0);
			fill.integer(fill.toneMapped, runToneMapped ? 1 : 0);
			fill.integer(fill.skinned, 0);
			if (litWrite != null)
				litWrite(fill.values);
			fill.view(view);
			var d = renderer.makeDraw(spec);
			d.setBuffer(0, 0, stream);
			d.first = runFirst;
			d.count = count;
			fill.values.capture(d.snapshot);
			renderer.record(d);
		}
	}

	// Whether a box in the world may be seen in any view; always while culling is off.
	function inView(b:Aabb3D):Bool {
		if (!culling)
			return true;
		for (i in 0...viewCount)
			if (viewPool[i].frustum.intersectsBounds(b))
				return true;
		return false;
	}

	// Whether a box, moved by a matrix, may be seen.
	function placedInView(b:Aabb3D, m:Null<Matrix4>):Bool {
		if (!culling)
			return true;
		if (m == null)
			return inView(b);
		transformBox(b, m, box);
		return inView(box);
	}

	// Writes a matrix's 16 numbers, by columns, as floats.
	static inline function writeMatrix(bytes:Bytes, at:Int, m:Matrix4):Void {
		bytes.setFloat(at, m.m0);
		bytes.setFloat(at + 4, m.m1);
		bytes.setFloat(at + 2 * 4, m.m2);
		bytes.setFloat(at + 3 * 4, m.m3);
		bytes.setFloat(at + 4 * 4, m.m4);
		bytes.setFloat(at + 5 * 4, m.m5);
		bytes.setFloat(at + 6 * 4, m.m6);
		bytes.setFloat(at + 7 * 4, m.m7);
		bytes.setFloat(at + 8 * 4, m.m8);
		bytes.setFloat(at + 9 * 4, m.m9);
		bytes.setFloat(at + 10 * 4, m.m10);
		bytes.setFloat(at + 11 * 4, m.m11);
		bytes.setFloat(at + 12 * 4, m.m12);
		bytes.setFloat(at + 13 * 4, m.m13);
		bytes.setFloat(at + 14 * 4, m.m14);
		bytes.setFloat(at + 15 * 4, m.m15);
	}

	static function transformBox(b:Aabb3D, m:Matrix4, out:Aabb3D):Aabb3D {
		var empty = b.isEmpty, minX = b.minX, minY = b.minY, minZ = b.minZ, maxX = b.maxX, maxY = b.maxY, maxZ = b.maxZ;
		out.makeEmpty();
		if (empty)
			return out;
		for (corner in 0...8) {
			var x = corner & 1 == 0 ? minX : maxX,
				y = corner & 2 == 0 ? minY : maxY,
				z = corner & 4 == 0 ? minZ : maxZ;
			out.expand(m.m0 * x + m.m4 * y + m.m8 * z + m.m12, m.m1 * x + m.m5 * y + m.m9 * z + m.m13, m.m2 * x + m.m6 * y + m.m10 * z + m.m14);
		}
		return out;
	}

	// The box around positions, x, y and z each, moved by a matrix.
	function positionsBox(positions:Array<Float>, m:Null<Matrix4>):Aabb3D {
		box.makeEmpty();
		var i = 0;
		while (i + 2 < positions.length) {
			var x = positions[i], y = positions[i + 1], z = positions[i + 2];
			if (m != null) {
				m.transformPoint(x, y, z, moved);
				x = moved.x;
				y = moved.y;
				z = moved.z;
			}
			box.expand(x, y, z);
			i += 3;
		}
		return box;
	}

	// A triangle, as the polygon mode draws it: filled, as its edges, or as its corners.
	function triangle(texture:Null<Texture2D>, fontKind:Int, t:Array<Float>):Void {
		// Each corner: x, y, z, u, v, nx, ny, nz, color (as a Float of its bits).
		switch polygonMode {
			case Fill:
				start(0, texture, fontKind);
				for (k in 0...3) {
					var c = k * 9;
					put(t[c], t[c + 1], t[c + 2], t[c + 3], t[c + 4], t[c + 5], t[c + 6], t[c + 7], Std.int(t[c + 8]));
				}
			case Lines:
				start(1, texture, fontKind);
				for (edge in [0, 1, 1, 2, 2, 0]) {
					var c = edge * 9;
					put(t[c], t[c + 1], t[c + 2], t[c + 3], t[c + 4], t[c + 5], t[c + 6], t[c + 7], Std.int(t[c + 8]));
				}
			case Points:
				for (k in 0...3) {
					var c = k * 9;
					point(t[c], t[c + 1], t[c + 2], t[c + 3], t[c + 4], Std.int(t[c + 8]), texture);
				}
		}
	}

	// A point: the pixel it falls in at a size of 1, not attenuated, or where the shader can't place squares; a square facing the screen
	// otherwise, the texture across it.
	function point(x:Float, y:Float, z:Float, u:Float, v:Float, color:Int, texture:Null<Texture2D>):Void {
		if (pointSize == 1 && !pointSizeAttenuated || !canPlace()) {
			start(2, texture, 0);
			put(x, y, z, u, v, 0, 0, 1, color);
			return;
		}
		if (wideShader == null)
			wideShader = RenderShaders.compileOwn("batch.vert", "batch3d.frag");
		start(3, texture, 0);
		putWide(x, y, z, 0, 0, color, -1, 1, x, y, z);
		putWide(x, y, z, 1, 0, color, 1, 1, x, y, z);
		putWide(x, y, z, 1, 1, color, 1, -1, x, y, z);
		putWide(x, y, z, 0, 0, color, -1, 1, x, y, z);
		putWide(x, y, z, 1, 1, color, 1, -1, x, y, z);
		putWide(x, y, z, 0, 1, color, -1, -1, x, y, z);
	}

	// A line segment: one pixel wide, or wider as a quad generated in the vertex stage.
	function segment(x0:Float, y0:Float, z0:Float, c0:Int, x1:Float, y1:Float, z1:Float, c1:Int, width:Float):Void {
		if (width <= 1 || !canPlace()) {
			start(1, null, 0);
			put(x0, y0, z0, 0, 0, 0, 0, 1, c0);
			put(x1, y1, z1, 0, 0, 0, 0, 1, c1);
			return;
		}
		if (wideShader == null)
			wideShader = RenderShaders.compileOwn("batch.vert", "batch3d.frag");
		start(3, null, 0, width);
		putWide(x0, y0, z0, 0, 0, c0, -1, -1, x1, y1, z1);
		putWide(x0, y0, z0, 0, 0, c0, -1, 1, x1, y1, z1);
		putWide(x1, y1, z1, 0, 0, c1, 1, 1, x0, y0, z0);
		putWide(x0, y0, z0, 0, 0, c0, -1, -1, x1, y1, z1);
		putWide(x1, y1, z1, 0, 0, c1, 1, 1, x0, y0, z0);
		putWide(x1, y1, z1, 0, 0, c1, 1, -1, x0, y0, z0);
	}

	// The 2D draws' sinks: their texture, each vertex placed in the plane, three a triangle.
	function planeUse(texture:Null<Texture2D>, fontKind:Int):Void {
		requireOpen();
		planeTexture = texture;
		planeFontKind = fontKind;
	}

	function planeVertex(x:Float, y:Float, u:Float, v:Float, color:Int):Void {
		var c = pendingCount * 9;
		var m = planeMatrix;
		if (m == null) {
			pending[c] = x;
			pending[c + 1] = y;
			pending[c + 2] = 0;
		} else {
			m.transformPoint(x, y, 0, moved);
			pending[c] = moved.x;
			pending[c + 1] = moved.y;
			pending[c + 2] = moved.z;
		}
		pending[c + 3] = u;
		pending[c + 4] = v;
		pending[c + 5] = planeNX;
		pending[c + 6] = planeNY;
		pending[c + 7] = planeNZ;
		pending[c + 8] = color;
		if (++pendingCount == 3) {
			pendingCount = 0;
			triangle(planeTexture, planeFontKind, pending);
		}
	}

	function planeVisible(minX:Float, minY:Float, maxX:Float, maxY:Float):Bool {
		requireOpen();
		if (!culling)
			return true;
		box.makeEmpty();
		box.expand(minX, minY, 0);
		box.expand(maxX, maxY, 0);
		if (planeMatrix != null)
			transformBox(box, planeMatrix, box);
		return inView(box);
	}

	// Draws in a plane: its transform, the scale its curves are cut at, its normal.
	function inPlane(transform:Null<Matrix4>):Void {
		requireOpen();
		planeMatrix = transform;
		pendingCount = 0;
		if (transform == null) {
			planeNX = planeNY = 0;
			planeNZ = 1;
		} else {
			transform.transformDirection(0, 0, 1, moved);
			var l = Math.sqrt(moved.x * moved.x + moved.y * moved.y + moved.z * moved.z);
			planeNX = l > 0 ? moved.x / l : 0;
			planeNY = l > 0 ? moved.y / l : 0;
			planeNZ = l > 0 ? moved.z / l : 1;
		}
		plane.scale = 1;
	}

	// The palette texture containing a skin's matrices, four texels a bone, 64 bones a row, after those of the draws before it; its
	// first bone is stored in paletteOffset. The texture is written once, before the pass that first draws from it.
	function bones(skinning:Array<Matrix4>):Int {
		var frame = renderer.frameNumber;
		if (paletteFrame != frame) {
			paletteFrame = frame;
			paletteLastBones = paletteBones;
			paletteBones = 0;
			// One chunk of the rows the last frame required, created again when it is four times too big. A frame requiring more than
			// the chunk contains creates others, each twice the one before.
			var wanted = MathTools.max(1, Math.ceil(paletteLastBones / 64));
			if (paletteChunks.length > 1
				|| paletteChunks.length == 1
				&& (paletteChunks[0].rows < wanted || paletteChunks[0].rows > 16 && paletteChunks[0].rows > wanted * 4))
				for (c in paletteChunks.splice(0, paletteChunks.length))
					renderer.disposeData(c.handle);
			for (c in paletteChunks) {
				c.used = 0;
				c.uploadedFrame = -1;
			}
		}
		var n = skinning.length;
		var chunk = paletteChunks.length > 0 ? paletteChunks[paletteChunks.length - 1] : null;
		if (chunk == null || chunk.used + n > chunk.rows * 64) {
			var rows = MathTools.max(MathTools.max(1, Math.ceil(paletteLastBones / 64)), Math.ceil(n / 64));
			if (chunk != null)
				rows = MathTools.max(rows, chunk.rows * 2);
			paletteChunks.push(chunk = new BonePalette(renderer.dataTexture(256, rows), rows));
		}
		var data = chunk.bytes;
		var at = chunk.used * 64;
		for (i in 0...n)
			writeMatrix(data, at + i * 64, skinning[i]);
		paletteOffset = chunk.used;
		chunk.used += n;
		paletteBones += n;
		if (chunk.uploadedFrame != frame) {
			chunk.uploadedFrame = frame;
			var graphics = renderer.graphics;
			renderer.updateBeforePass(() -> {
				graphics.updateTexture(chunk.handle, 0, 0, 256, chunk.rows, chunk.bytes);
			});
		}
		return chunk.handle;
	}

	// A color multiplied by a tint, channel by channel, as stored.
	static function tinted(color:Int, tint:Int):Int {
		inline function times(shift:Int):Int
			return Math.round((color >>> shift & 255) * (tint >>> shift & 255) / 255);
		return times(24) << 24 | times(16) << 16 | times(8) << 8 | times(0);
	}

	// The pipeline a mesh's faces, edges or one-pixel points are drawn by, its state the draw's or else its material's.
	function meshPipeline(s:Shader, mesh:GpuMesh3D, material:Material3D, state:Null<MeshState3D>, primitive:helix.platform.Primitive,
			indexBuffer:Int):RenderDraw.RenderPipeline {
		var blend = state != null && state.blend != null ? state.blend : material.blend;
		var depthTest = state != null && state.depthTest != null ? state.depthTest : material.depthTest;
		var depthWrite = state != null && state.depthWrite != null ? state.depthWrite : material.depthWrite;
		var cull = state != null && state.cull != null ? state.cull : material.cull;
		var colorWrite = state != null && state.colorWrite != null ? state.colorWrite : material.colorWrite;
		return renderer.pipelineFor(s, renderer.stateFor(primitive, indexBuffer != 0, blend, depthTest, depthWrite, cull, colorWrite), mesh.layout);
	}

	// A mesh's draw, once a view: its material's names or its application's shader, its state, skinned when matrices are provided;
	// instanced copies from the frame's stream when it has some; its lights chosen by its box, in the units its transform places.
	function meshDraw(mesh:GpuMesh3D, material:Material3D, transform:Matrix4, skinning:Null<Array<Matrix4>>, tint:Null<Int>, state:Null<MeshState3D>,
			firstInstance:Int, instanceCount:Int, instanced:Bool, bounds:Aabb3D):Void {
		if (mesh.disposed)
			throw "helix-render: a draw of a disposed mesh";
		var custom = material.shaderValues;
		var s = custom != null ? custom.shader : null;
		if (lightingPrepare != null)
			s = lightingPrepare(s, material, mesh, bounds, transform);
		if (s == null) {
			if (unlitShader == null)
				unlitShader = RenderShaders.compileOwn("mesh.vert", "unlit.frag");
			s = unlitShader;
		}
		// A lit material in an application that doesn't emit any light (BatchLighting.install) is black, as a material without light is.
		var dark = s == unlitShader && material.shading != Unlit;
		var litWrite = lightWriter;
		var fill = fillFor(s);
		var primitive:helix.platform.Primitive = Triangles;
		var indexBuffer = mesh.indexBuffer,
			count = mesh.indexed ? mesh.triangleCount * 3 : mesh.vertexCount - mesh.vertexCount % 3;
		var large = false;
		switch polygonMode {
			case Fill:
			case Lines:
				primitive = Lines;
				indexBuffer = mesh.edges();
				count = mesh.edgeCount;
			case Points:
				primitive = Points;
				count = mesh.indexed ? mesh.triangleCount * 3 : mesh.vertexCount;
				if ((pointSize != 1 || pointSizeAttenuated) && pointsPipeline != null) {
					var corner = s.findAttribute("vertexCorner");
					large = corner != null && corner.active;
				}
		}
		if (count <= 0)
			return;
		var spec = large ? pointsPipeline(this, s, mesh, material, state) : meshPipeline(s, mesh, material, state, primitive, indexBuffer);
		var skinned = skinning != null && mesh.hasJoints;
		var boneTexture = skinned && fill.boneTexture.declared ? bones(skinning) : 0;
		var boneOffset = boneTexture != 0 ? paletteOffset : 0;
		if (shadowMesh != null && !instanced)
			shadowMesh(mesh, material, transform, state, bounds, skinned ? skinning : null, boneTexture, boneOffset);
		var baseTexture = material.baseColorTexture,
			alpha = material.alphaTexture;
		var baseHandle = baseTexture == null ? renderer.white.handle : baseTexture.drawnHandle();
		var alphaHandle = alpha == null ? renderer.white.handle : alpha.drawnHandle();
		var normalMatrix = transform.invert(normalScratch);
		if (normalMatrix == null)
			normalMatrix = normalScratch.makeIdentity();
		normalMatrix.transpose(normalMatrix);
		var color = tint == null ? material.baseColor : tinted(material.baseColor, tint);
		for (i in 0...viewCount) {
			var view = viewPool[i];
			if (viewCount > 1)
				renderer.command(Viewport(view.x, view.y, view.width, view.height));
			var values = fill.values;
			values.base = material.shaderValues;
			values.scene = view.scene;
			fill.matrix(fill.model, transform);
			fill.matrix(fill.normalMatrix, normalMatrix);
			fill.matrix(fill.modelViewProjection, Matrix4.compose(transform, view.viewProjection, mvpScratch));
			fill.color(fill.baseColor, dark ? color & 0xff000000 : color);
			fill.texture(fill.baseColorTexture, baseHandle, baseTexture == null ? Sampling.LINEAR : baseTexture.sampling);
			fill.texture(fill.alphaTexture, alphaHandle, alpha == null ? Sampling.LINEAR : alpha.sampling);
			fill.integer(fill.colorSpaceSrgb, material.colorSpace == Srgb ? 1 : 0);
			fill.integer(fill.baseColorTextureSrgb, baseTexture == null || baseTexture.colorSpace != Linear ? 1 : 0);
			fill.float(fill.alphaCutoff, material.alphaCutoff);
			fill.matrix2D(fill.textureTransform, material.textureTransform);
			fill.integer(fill.vertexColors, material.vertexColors ? 1 : 0);
			fill.integer(fill.toneMapped, material.toneMapped ? 1 : 0);
			fill.integer(fill.skinned, skinned ? 1 : 0);
			fill.integer(fill.boneOffset, boneOffset);
			fill.integer(fill.morphTargetCount, 0);
			fill.float(fill.pointSize, pointSize);
			fill.integer(fill.pointSizeAttenuated, pointSizeAttenuated ? 1 : 0);
			fill.planes(clipPlanes);
			if (skinned) {
				if (boneTexture != 0)
					fill.texture(fill.boneTexture, boneTexture, Sampling.NEAREST);
				if (fill.boneMatrices.declared && !fill.boneMatrices.shared)
					for (b in 0...fill.boneMatrices.elementCount)
						values.writeMatrix(fill.boneMatrices, b < skinning.length ? skinning[b] : identity, b);
			}
			if (litWrite != null)
				litWrite(values);
			fill.view(view);
			if (large) {
				pointsRecord(this, spec, mesh, values, instanced, firstInstance, instanceCount, i);
				continue;
			}
			var d = renderer.makeDraw(spec);
			d.setBuffer(0, mesh.buffer);
			if (instanced)
				d.setBuffer(1, 0, instances);
			else
				d.setBuffer(1, identityInstance);
			d.indexBuffer = indexBuffer;
			d.first = 0;
			d.count = count;
			d.firstInstance = firstInstance;
			d.instanceCount = instanceCount;
			values.capture(d.snapshot);
			renderer.record(d);
		}
	}

	// The positions of a box's twelve edges, two ends each.
	static function boxEdges(b:Aabb3D):Array<Float> {
		var out = [];
		for (e in [
			[0, 1], [1, 3], [3, 2], [2, 0], [4, 5], [5, 7], [7, 6], [6, 4], [0, 4], [1, 5], [2, 6], [3, 7]])
			for (corner in e) {
				out.push(corner & 1 == 0 ? b.minX : b.maxX);
				out.push(corner & 2 == 0 ? b.minY : b.maxY);
				out.push(corner & 4 == 0 ? b.minZ : b.maxZ);
			}
		return out;
	}

	// The positions of three circles about a center, one square to each axis, as segments.
	static function sphereEdges(x:Float, y:Float, z:Float, radius:Float):Array<Float> {
		var out = [], n = 32;
		for (axis in 0...3)
			for (i in 0...n) {
				for (k in [i, i + 1]) {
					var a = k * Math.PI * 2 / n,
						c = Math.cos(a) * radius,
						s = Math.sin(a) * radius;
					out.push(x + (axis == 0 ? 0 : c));
					out.push(y + (axis == 0 ? c : axis == 1 ? 0 : s));
					out.push(z + (axis == 2 ? 0 : s));
				}
			}
		return out;
	}

	// The positions of a grid's lines on y 0, centered on the origin.
	static function gridEdges(lineCount:Int, spacing:Float):Array<Float> {
		var out = [], half = (lineCount - 1) * spacing / 2;
		for (i in 0...lineCount) {
			var p = -half + i * spacing;
			for (v in [p, 0, -half, p, 0, half, -half, 0, p, half, 0, p])
				out.push(v);
		}
		return out;
	}

	// The vertices of a billboard facing the first view, its center at a point.
	function billboard(region:TextureRegion2D, x:Float, y:Float, z:Float, width:Float, height:Float, tint:Int, rotation:Float):Void {
		var texture = region.texture;
		texture.drawnHandle();
		var radius = Math.sqrt(width * width + height * height) / 2;
		if (culling) {
			box.set(x - radius, y - radius, z - radius, x + radius, y + radius, z + radius);
			if (!inView(box))
				return;
		}
		var v = viewPool[0].view;
		var rx = v.m0, ry = v.m4, rz = v.m8, ux = v.m1, uy = v.m5, uz = v.m9;
		var cos = Math.cos(rotation),
			sin = Math.sin(rotation),
			hw = width / 2,
			hh = height / 2;
		var w = texture.width, h = texture.height;
		var u0 = region.regionX / w,
			v0 = region.regionY / h,
			u1 = (region.regionX + region.regionWidth) / w,
			v1 = (region.regionY + region.regionHeight) / h;
		var corners = [[-hw, hh, u0, v0], [hw, hh, u1, v0], [hw, -hh, u1, v1], [-hw, -hh, u0, v1]];
		var t = pending;
		var k = 0;
		for (index in [0, 1, 2, 0, 2, 3]) {
			var c = corners[index];
			// Turned clockwise on the screen: right and up turned the other way.
			var px = c[0] * cos + c[1] * sin, py = -c[0] * sin + c[1] * cos;
			var at = k * 9;
			t[at] = x + rx * px + ux * py;
			t[at + 1] = y + ry * px + uy * py;
			t[at + 2] = z + rz * px + uz * py;
			t[at + 3] = c[2];
			t[at + 4] = c[3];
			t[at + 5] = 0;
			t[at + 6] = 0;
			t[at + 7] = 1;
			t[at + 8] = tint;
			if (++k == 3) {
				triangle(texture, 0, t);
				k = 0;
			}
		}
	}
	#end

	/** Compiles a fragment stage over the batch's vertex stage, for a `Batch3D`'s batch draws (`shaderValues`).

		It compiles while the application builds, as helix-services' `Shader.compile` compiles one, and returns it as a value in the application: its
		vertex stage drawn the right way up into a render target whatever it writes (`ShaderOptions.clipScale`) and able to draw
		one-pixel points (`ShaderOptions.points`), helix-render's includes located (`#include <helix/render/shaders/color.glsl>`). A name the class
		lists declared with another type stops the build at the call.
		The fragment stage is GLSL as helix-services' `Shader.compile` accepts it: `#version 300 es` or 330 to 440 (GL's form), or
		`#version 450` (Vulkan's), the batch's vertex stage provided in the same form; GLSL ES 100 (raylib's) is not accepted, and a layer
		adapts it first. The vertex stage passes `texCoord` (vec2), `color` (vec4), `customData` (vec4), `normal` (vec3) and
		`worldPosition` (vec3), read by name; the fragment stage is cut by `clipPlanes` before its `main` runs.
		@param fragment  The fragment stage's file, relative to the file containing the call.
		@param options  Optional. Defines, includes and a file to watch, as `Shader.compile` accepts them.
		@return  The shader, for a `ShaderValues` over it. */
	public static macro function compileShader(fragment:String,
			?options:haxe.macro.Expr.ExprOf<helix.services.shaders.ShaderOptions>):haxe.macro.Expr.ExprOf<helix.services.shaders.Shader> {
		return helix.render.RenderShaders.fragmentOver("batch.vert", fragment, options);
	}

	/** Compiles a vertex and a fragment stage, both the application's, for a `Batch3D`'s batch draws (`shaderValues`).

		It compiles while the application builds, as helix-services' `Shader.compile` compiles one, and returns it as a value in the application: its
		vertex stage drawn the right way up into a render target whatever it writes (`ShaderOptions.clipScale`) and able to draw
		one-pixel points (`ShaderOptions.points`), helix-render's includes located (`#include <helix/render/shaders/color.glsl>`). A name the class
		lists declared with another type stops the build at the call.
		Both stages are GLSL in one form, as helix-services' `Shader.compile` accepts it: `#version 300 es` or 330 to 440, or
		`#version 450`. The vertex stage may place its vertices itself, declaring what it reads; wide lines and large points are then
		drawn as their one-pixel middles. Placed by `placeBatchVertex(position, lineEnd)` (`#include <helix/render/shaders/batch.glsl>`), they are
		drawn wide and large, as the class describes.
		@param vertex  The vertex stage's file, relative to the file containing the call.
		@param fragment  The fragment stage's file, relative to the file containing the call.
		@param options  Optional. Defines, includes and a file to watch.
		@return  The shader, for a `ShaderValues` over it. */
	public static macro function compileShaderStages(vertex:String, fragment:String,
			?options:haxe.macro.Expr.ExprOf<helix.services.shaders.ShaderOptions>):haxe.macro.Expr.ExprOf<helix.services.shaders.Shader> {
		return helix.render.RenderShaders.stages(vertex, fragment, options);
	}

	#if macro
	/** Returns the expression of a shader compiled for helix-render from two stages' text, for a layer's macro that generates or adapts
		the text itself, as `Shader.makeExpr` returns one: helix-raylib's `LoadShader`, whose one shader draws rlgl's batch here, its
		meshes as a `Material3D`'s, and a `Batch2D`'s draws, every one populating the same names, so one `Shader.withNames` map serves
		them all (`mvp` to `modelViewProjection`, `colDiffuse` to `baseColor`, white where it isn't set by any material).

		The texts are GLSL in one form, as `compileShaderStages` accepts them, the vertex stage placing its vertices itself or by
		`placeBatchVertex`; the fragment stage is cut by `clipPlanes`, as there. Names the shader maps by `withNames` are populated as
		declared ones, and the batch shares `View` and `Lighting` with each draw itself (the class states so). The options are
		`Shader.makeExpr`'s, and the shader is compiled with them as provided but for what helix-render sets itself: `clipScale` and
		`points` on, whatever the options specify; helix-render's includes (`helix/render/shaders/batch.glsl`, `mesh.glsl`,
		`material.glsl`, `lighting.glsl`, `view.glsl`, `color.glsl`) added to `includes`, where a text provided under one of their names
		stops the build; the blocks `View` and `Lighting` added to `shared` where the shader declares them; and its check of the names
		the classes list executed after the options' own `check`.
		@param vertex  The vertex stage: a name for messages and its GLSL.
		@param fragment  The fragment stage: a name for messages and its GLSL.
		@param options  The options, as `Shader.makeExpr` accepts them.
		@param pos  Where an error is reported.
		@return  An expression of type `Shader`. */
	public static function makeShaderExpr(vertex:{name:String, text:String}, fragment:{name:String, text:String},
			options:helix.services.shaders.ShaderBuildOptions, pos:haxe.macro.Expr.Position):haxe.macro.Expr {
		return helix.render.RenderShaders.make(vertex, fragment, options, pos);
	}
	#end
}

#if !macro
/** One data texture of the bone palette, and the bytes it is written from. */
private class BonePalette {
	/** The data texture. */
	public final handle:Int;

	/** Its rows of 64 bones. */
	public final rows:Int;

	/** What is uploaded to it each frame it is drawn from. */
	public final bytes:Bytes;

	/** The bones written to it this frame. */
	public var used = 0;

	/** The frame it was last uploaded in. */
	public var uploadedFrame = -1;

	/** Creates a palette texture of rows. */
	public function new(handle:Int, rows:Int) {
		this.handle = handle;
		this.rows = rows;
		bytes = Bytes.alloc(256 * rows * 16);
	}
}
#end
