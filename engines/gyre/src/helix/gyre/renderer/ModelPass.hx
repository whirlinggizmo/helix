package helix.gyre.renderer;

import helix.gyre.Performance;
import haxe.io.Bytes;
import helix.geometry.Aabb3d;
import helix.geometry.Frustum;
import helix.math.Matrix4;
import helix.platform.Blend;
import helix.platform.IGraphics;
import helix.platform.Sampling;
import helix.gyre.renderer.GpuMeshes.MeshCopy;
import helix.services.shaders.Shader;

/** The models' opaque pass: each visible part of each model the walk places is culled by its mesh's box in the world against the
	camera's frustum, sorted by its program (lit, then unlit, then each mirrored), its material and its mesh, and a run of one program,
	one mesh and one material is one instanced draw, each instance a 72-byte record of its world matrix's top three rows, its model's
	tint, its first bone and its surface shader's instance values. The records of a frame are appended to one stream buffer. A posed
	model's parts are placed once for each pass by the skinning (`BonePalette`), and its skinned parts are culled together by its box
	before each one's own.

	A surface whose texture failed to load, or whose file's image is missing, is drawn through unlit.vert and failed.frag: its magenta
	texel alone, opaque, without the lights, the colors or the tint. A lit material's surfaces are drawn through lit.vert and lit.frag (pbr.glsl's metallic-roughness BRDF, tone mapped and encoded to
	sRGB), an unlit material's through unlit.vert and unlit.frag at its color times its texture, its vertices' colors and its model's
	tint. Colors are multiplied in linear light: a texel, a material's color and emission and a model's tint are decoded from sRGB, a
	vertex's color is linear. Each pixel of a lit draw is lit by every light reaching it, read from the layer's light table through a hook
	the first light installs (`SceneLights`). Without a visible light in the layer, or in an application that doesn't create one, a lit draw is lit by the default sun (white, from above, behind and a little
	right of the camera) and a dim gray ambient.

	A part whose material's blend is `Alpha` or `Add` is passed to the blended pass (`BlendedPass`) through a hook the first such
	material installs (`installBlending`), and drawn there in runs of its order: depth tested and not written, and blended by its alpha. An application whose
	materials are all opaque doesn't link the blended pass.

	In a layer with a light that casts shadows (`ShadowPasses`), a lit material's surfaces are drawn through the lit program's shadowed twins
	(lit_shadowed.frag), one for few casting lights and one for more, each light's irradiance through its shadows, and the shadows' casters' records are appended to the frame's
	stream buffer before the screen's pass.

	A material with a surface shader is drawn through its shader's programs (`SurfaceShaders`, installed by the first surface shader),
	each draw writing the material's values, and each record containing the instance's values of the shader's instance uniforms, so models
	with different values are still one draw. A sprite
	with a material is added as a part, a square facing the camera (`SpriteMaterials`).

	Installed by the first `Model3d`, which installs the walk too, so an application without models doesn't link the meshes' uploads or
	the pass. Cribbed from helix-render's `Batch3d` (the instance records and the sort) and helix-raylib's `MeshGpu`. */
@:noCompletion
@:allow(helix.gyre)
class ModelPass {
	// A record's bytes: the world matrix's top three rows (12 floats), the tint (4 bytes), the first bone (a float) and the instance
	// values (4 floats), at INSTANCE_VALUES.
	static inline final RECORD_BYTES = 72;
	static inline final INSTANCE_VALUES = 56;
	// The color a surface is drawn with after its texture failed to load.
	static inline final FAILED = 0xffff00ff;
	// The programs, by their sort key: lit first, then unlit, then a surface whose texture failed (its magenta texel alone). A skinned
	// part adds SKINNED to its program's key, drawn through the program's skinned twin, and a part mirrored by its world matrix (a
	// negative determinant) adds MIRRORED, drawn through pipelines whose front faces are wound the other way, so each is drawn in runs of
	// its own; a key's program is its key & PROGRAM.
	static inline final LIT = 0;
	static inline final UNLIT = 1;
	static inline final FAILED_PROGRAM = 2;
	static inline final PROGRAM = 3;
	static inline final SKINNED = 4;
	static inline final MIRRORED = 8;
	// A part whose material has a surface shader adds SURFACE_SHADER, drawn through its shader's programs (SurfaceShaders); CASTER is the
	// kind of a surface shader's program that draws into a shadow map (ShadowPasses).
	static inline final SURFACE_SHADER = 16;
	static inline final CASTER = 64;
	// A lit part whose material has textures besides the base color's (Material3d.mapped) adds MAPPED, drawn through the mapped program.
	static inline final MAPPED = 32;
	// A part whose model isn't in the first light layer alone (Model3d.lightLayers) adds LAYERED, so it is drawn in runs apart from the others,
	// each run of one set of layers.
	static inline final LAYERED = 128;
	// A part with decals laid on it at DecalQuality.Full adds DECALED, so it is drawn after the others, through the decaled program
	// or its surface shader's, in runs of one set of decals.
	static inline final DECALED = 256;
	// A lit part in a light volume adds IN_VOLUME, so it is drawn through a program that reads the volume's cells, in runs of one volume.
	static inline final IN_VOLUME = 512;
	// The bits of a part's sort key its program's key occupies, above its material's and its mesh's ranks.
	static inline final PROGRAM_BITS = 10;
	// How a posed model's part is placed (poseModel), its kind & PLACING: at the model's world matrix; at its bone's posed
	// place; a rigid skinned part at its joint's skin matrix, drawn as a part that isn't skinned; a skinned part blending its joints, drawn through the bone palette. A part the model's box covers adds
	// COVERED.
	static inline final PLACED_MODEL = 0;
	static inline final PLACED_BONE = 1;
	static inline final PLACED_RIGID = 2;
	static inline final PLACED_BLENDED = 3;
	static inline final PLACING = 3;
	static inline final COVERED = 4;
	// Where a posed model's box around its covered parts lies (coarse): partly in the frustum, or without a box, each part then culled
	// by its own; inside every plane, each covered part then drawn without a test; outside one, each covered part then culled.
	static inline final COARSE_PARTS = 0;
	static inline final COARSE_INSIDE = 1;
	static inline final COARSE_OUTSIDE = 2;
	// The pipelines' states, by their index: opaque, blended by alpha, added.
	static inline final OPAQUE = 0;
	static inline final ALPHA = 1;
	static inline final ADD = 2;
	// The default sun's direction toward the light in the camera's space: up, back and right, normalized from (0.4, 1, 0.6).
	static inline final SUN_RIGHT = 0.4;
	static inline final SUN_UP = 1.0;
	static inline final SUN_BACK = 0.6;
	// The default ambient written with the default sun, in linear light: a dim gray sky and a darker gray ground, as a
	// HemisphereLight of skyColor 0xff595959 and groundColor 0xff3f3f3f at an intensity of 1. A face turned away from the sun is drawn at
	// about a tenth of a lit face's light, dark but readable.
	static inline final AMBIENT_SKY = 0.1;
	static inline final AMBIENT_GROUND = 0.05;

	// The lights' hook, set by the first light (SceneLights.install): the layer's lights written into a lit program and their table bound,
	// false when the layer doesn't have any light. Without an initial value, as SceneWalk's hooks.
	static var writeLights:Null<(pass:ModelPass, p:Program) -> Bool>;
	// The blended pass's hook, set by the first material blended (installBlending): a part passed to the blended pass, its index the
	// pass's hookPart, and whether it is added. Without an initial value, as writeLights.
	static var blendPart:Null<(pass:ModelPass, additive:Bool) -> Void>;
	// The skinning's hooks, set by the first read of a model's skeleton (BonePalette.install): a posed model's parts placed, once for
	// each model a pass draws, into the pass's pose arrays (poseCopies and the others), and where the model's box lies in a frustum
	// (coarse; COARSE_INSIDE without a frustum); a blended part's box in the model's space as it is posed, the part of the model posed last
	// at the pass's hookPart, computed only for a reader of it; the bone palette uploaded before the passes; and a program's skinned twin's shader, by
	// program (lit, unlit or MAPPED: a skinned surface whose texture failed is drawn by the failed program in its bind pose). Without initial
	// values, as writeLights.
	static var poseModel:Null<(pass:ModelPass, model:Model3d, world:Matrix4, frustum:Null<Frustum>) -> Void>;
	static var boxPart:Null<(pass:ModelPass, model:Model3d) -> Aabb3d>;
	static var uploadBones:Null<ModelPass->Void>;
	static var skinnedShader:Null<Int->Shader>;
	// The shadows' hooks, set by the first light whose castsShadows is set (ShadowPasses.install): the lit program's shadowed twin,
	// static or skinned (LIT, or LIT + SKINNED), which replaces the lit
	// program, or the mapped one's (MAPPED added); whether a box is in one of the layer's maps; and the layer's shadow map bound to such a program before its draws. Without
	// initial values, as writeLights.
	static var shadowedProgram:Null<(pass:ModelPass, program:Int) -> Program>;
	// How many lights cast in the layer drawn now, by which its lit parts' programs are chosen (ShadowPasses.restore): at 0 they are drawn
	// without shadows, then one, few, or more.
	static inline final NO_SHADOWS = 0;
	static inline final ONE_SHADOW = 1;
	static inline final FEW_SHADOWS = 2;
	static inline final MANY_SHADOWS = 3;
	static var shadows = NO_SHADOWS;
	static var casts:Null<(box:Aabb3d) -> Bool>;
	static var receiveShadows:Null<(pass:ModelPass, p:Program) -> Void>;
	// The program a part's shadow is cast through created (needPart), set with the shadows' hooks; and whether a posed model's part, by its
	// index, is drawn through the bone palette, set by the skinning (BonePalette.install). Without initial values, as writeLights.
	static var needCaster:Null<(renderer:Renderer, material:Material3d, skinned:Bool) -> Void>;
	static var blendsPart:Null<(pass:ModelPass, model:Model3d, index:Int) -> Bool>;
	// The decals' hooks, set by the first decal (Decals.install): the layer's collected decals computed before its parts are added; an
	// opaque lit part of a model, at hookPart, whose decals are found, its set's index written into partDecals; the program a decaled part
	// is drawn through, static or skinned; a set, at hookPart, written into such a program; and the decals drawn after the opaque
	// parts. Without initial values, as writeLights.
	static var beginDecals:Null<(pass:ModelPass, layer:SceneLayer3d) -> Void>;
	static var layDecals:Null<(pass:ModelPass) -> Void>;
	static var decaledProgram:Null<(pass:ModelPass, skinned:Bool) -> Program>;
	static var writeDecals:Null<(pass:ModelPass, p:Program) -> Void>;
	static var drawDecals:Null<(pass:ModelPass, layer:SceneLayer3d) -> Void>;
	// The light volumes' hooks, set by the first bake (LightVolumes.install): the volume a lit part, at hookPart, is in, written into partVolumes, 0 for
	// one outside each; the program such a part is drawn through, by its key, hookKind; and a volume, at hookPart, written into such a program and its cells
	// bound. Without initial values, as writeLights.
	static var placeInVolume:Null<(pass:ModelPass) -> Void>;
	static var volumeProgram:Null<(pass:ModelPass) -> Program>;
	static var writeVolume:Null<(pass:ModelPass, p:Program) -> Void>;
	// Whether a material's surface shader has a program of a kind, hookKind, that reads a light volume, as each does but one with every texture it can have,
	// skinned with decals. Set by the first surface shader, as surfaceProgram.
	static var readsVolume:Null<(pass:ModelPass, material:Material3d) -> Bool>;
	// The surface shaders' hooks, set by the first surface shader (SurfaceShaders.install): a material's surface shader's program of a
	// kind, hookKind (LIT or UNLIT plus SKINNED, or CASTER plus SKINNED), created at its first draw with its own pipelines' table and textures;
	// what a draw of it writes besides the material's colors: the seconds played and the material's values; and a part's instance
	// values of the shader's instance uniforms, written into instanceFloats (a model's, its skeleton's owner's, the material's, or 0).
	// Without initial values, as writeLights.
	static var surfaceProgram:Null<(pass:ModelPass, material:Material3d) -> Program>;
	// Whether a material's surface shader has a program of a kind, hookKind, set as surfaceProgram is.
	static var hasSurfaceProgram:Null<(pass:ModelPass, material:Material3d) -> Bool>;
	static var writeSurface:Null<(pass:ModelPass, p:Program, material:Material3d) -> Void>;
	static var readInstance:Null<(material:Material3d, model:Null<Model3d>) -> Void>;
	// The instance values readInstance wrote last, the four floats of a record.
	static final instanceFloats:Array<Float> = [0, 0, 0, 0];
	// A run of shadow casters whose material has a surface shader drawn through the shader's caster, the run read from the passes'
	// fields (ShadowPasses.runLead and the others). Set by the first surface shader, as surfaceProgram.
	static var surfaceCasters:Null<(passes:ShadowPasses, pass:ModelPass) -> Void>;
	// Whether a material's surface shader has casters of its own, as one that moves a vertex or discards has: the others' surfaces
	// cast through the shadows' own casters. Set by the first surface shader, as surfaceProgram.
	static var castsBySurface:Null<(material:Material3d) -> Bool>;
	// Whether a material's surface shader moves its vertices, which may then be outside the part's box. Set by the first surface shader,
	// as surfaceProgram.
	static var movesVertices:Null<(material:Material3d) -> Bool>;
	// The sprites' hook, set by the first sprite's material (SpriteMaterials.install): the sprites the walk placed with a material
	// added as parts. Without an initial value, as writeLights.
	static var addSprites:Null<(pass:ModelPass, layer:SceneLayer3d) -> Void>;

	// The models the walk placed this frame, and each one's drawn world matrix.
	static final models:Array<Model3d> = [];
	static final worlds:Array<Matrix4> = [];
	static var modelCount = 0;

	// Installs the pass, and the walk that places the models, called by each model as it is created.
	static function install():Void {
		if (SceneWalk.collect == null) {
			SceneWalk.installPlacing();
			SceneWalk.collect = collect;
			SceneWalk.drawCollected = draw;
			SceneWalk.forgets.push(forget);
		}
	}

	// A model placed by the walk, at its drawn world matrix.
	static function collect(node:helix.gyre.Node3d, world:Matrix4):Void {
		models[modelCount] = cast node;
		worlds[modelCount] = world;
		modelCount++;
	}

	// Installs the blended pass and the models' hooks in it, called by each material as its blend is set to Alpha or Add.
	static function installBlending():Void {
		if (blendPart == null) {
			BlendedPass.install();
			blendPart = addBlended;
			BlendedPass.drawParts = drawBlended;
		}
	}

	// A blended part passed to the blended pass, at the middle of its box in the world, its kind its program's key (so a skinned or a
	// mirrored part is drawn in a run of its own) and its run's keys its material and its mesh.
	static function addBlended(pass:ModelPass, additive:Bool):Void {
		var part = pass.hookPart;
		var boxes = pass.partBoxes, b = part * 6;
		BlendedPass.add(BlendedPass.PART + pass.programKeys[part], part, (boxes[b] + boxes[b + 3]) / 2, (boxes[b + 1] + boxes[b + 4]) / 2,
			(boxes[b + 2] + boxes[b + 5]) / 2, pass.materialKeys[part], pass.meshKeys[part], additive);
	}

	// A run of the blended pass's parts drawn, by their indices in its order, BlendedPass.runLength of them.
	static function drawBlended(renderer:Renderer, parts:Array<Int>, additive:Bool):Void
		renderer.useModelPass().drawRun(parts, BlendedPass.runLength, additive ? ADD : ALPHA);

	// The models a layer's walk placed drawn, after the walk.
	static function draw(renderer:Renderer, layer:SceneLayer3d):Void {
		if (modelCount > 0 || addSprites != null)
			renderer.useModelPass().drawModels(layer);
		forget();
	}

	// The models a walk placed forgotten, once drawn or as a walk that isn't drawn is replaced.
	static function forget():Void {
		for (i in 0...modelCount)
			models[i] = null;
		modelCount = 0;
	}

	final graphics:IGraphics;
	final renderer:Renderer;
	// The unlit, the lit and the failed programs, created at their first draws, and their pipelines by state (OPAQUE, ALPHA, ADD), then
	// the same three for mirrored parts, then those six for skinned parts, 0 until their first draws; and the programs' skinned twins,
	// by program.
	var program:Null<Program> = null;
	final pipelines = [for (_ in 0...12) 0];
	var litProgram:Null<Program> = null;
	final litPipelines = [for (_ in 0...12) 0];
	var failedProgram:Null<Program> = null;
	final failedPipelines = [for (_ in 0...12) 0];
	final skinnedPrograms:Array<Null<Program>> = [null, null];
	// The mapped program and its skinned twin, each created at its first draw with its own pipelines.
	final mappedPrograms:Array<Null<Program>> = [null, null];
	// The shadowed twins: the lit program's, its skinned twin's, the mapped program's and its skinned twin's, for one casting light, then the
	// four for few and the four for more.
	final shadowedPrograms:Array<Null<Program>> = [for (_ in 0...12) null];

	// The skinning's bone palette, set by its first use (BonePalette), and its data texture as last uploaded.
	var bones:Any;
	var paletteTexture = 0;
	// The parts of the posed model poseModel placed last, by their index among its parts: each one's mesh copy, kind (PLACED_MODEL and
	// the others), world matrix and first bone in the palette (-1 for a part that isn't drawn through the palette); their count; and the model's box around its covered parts in the world, and where it lies (coarse).
	final poseCopies:Array<Null<MeshCopy>> = [];
	final poseKinds:Array<Int> = [];
	final poseWorlds:Array<Null<Matrix4>> = [];
	final poseBones:Array<Int> = [];
	var poseCount = 0;
	final coarseBox = new Aabb3d();
	var coarse = COARSE_PARTS;
	// Whether the shadows' casters are gathered: a posed model outside every map isn't placed.
	var casting = false;
	var surfaceTextures:Null<SurfaceTextures> = null;
	// The 1x1 white texture a surface without a texture is drawn with, and the magenta one a failed texture is; 0 until first used and
	// after a lost context.
	var whiteTexture = 0;
	var failedTexture = 0;
	// The frame's records, the stream buffer they are appended to, its capacity in bytes (0 until the first draw) and the bytes appended
	// to it this frame, and the buffers a larger one replaced, disposed at the next frame's start.
	var records = Bytes.alloc(RECORD_BYTES * 64);
	var buffer = 0;
	var capacity = 0;
	var appended = 0;
	final retired:Array<Int> = [];
	// The frame's drawn parts: each one's mesh copy, material, texture, model (null for a sprite), world matrix, first bone, tint and
	// light layers, and its sort keys (its program's, the material's handle, and the mesh's handle, or a sprite's run below 0), by its index; order is
	// the indices sorted.
	final copies:Array<MeshCopy> = [];
	final materials:Array<Material3d> = [];
	final partTextures:Array<Int> = [];
	final partModels:Array<Null<Model3d>> = [];
	final meshWorlds:Array<Matrix4> = [];
	final partBones:Array<Int> = [];
	final partTints:Array<Int> = [];
	final partLayers:Array<Int> = [];
	// Each part's set of decals (Decals), 0 without any.
	final partDecals:Array<Int> = [];
	// Each part's light volume (LightVolumes), 0 outside each.
	final partVolumes:Array<Int> = [];
	final programKeys:Array<Int> = [];
	final materialKeys:Array<Int> = [];
	final meshKeys:Array<Int> = [];
	final order:Array<Int> = [];
	// The layer's count of drawn parts, and of opaque ones, which order contains first; a blended run's parts follow them in order.
	var partCount = 0;
	var opaqueCount = 0;
	// The least mesh key of the layer's parts, 0 or a sprite's run's below it.
	var leastMeshKey = 0;
	// The most parts an earlier layer of the frame drew, which the next frame's start forgets with the last layer's.
	var layerPartCount = 0;
	// The layer's camera, its view and projection and its drawn world matrix, for the frame's draws.
	var camera:Null<Camera3d> = null;
	var viewProjection:Null<Matrix4> = null;
	var cameraWorld:Null<Matrix4> = null;
	// The application the layer is in.
	var application:Null<helix.gyre.Application> = null;
	// The light table's data texture (SceneLights) and its rows, 0 until the first light, and those a larger one replaced, disposed at
	// the next frame's start.
	var lightTexture = 0;
	var lightRows = 0;
	final retiredTextures:Array<Int> = [];
	// Each drawn part's box in the world, 6 values by its index: the least x, y and z, then the most.
	final partBoxes:Array<Float> = [];
	// The frame's draws: each one's first part in order and its count of parts.
	final drawFirsts:Array<Int> = [];
	final drawCounts:Array<Int> = [];
	var drawCount = 0;
	final box = new Aabb3d();
	final drawBuffers = [0, 0];
	final offsets = [0, 0];
	final textures = [0];
	final samplings:Array<Sampling> = [SURFACE];
	// A skinned draw's buffers (its mesh's vertices, the records, its mesh's bones and weights), and their offsets.
	final skinBuffers = [0, 0, 0];
	final skinOffsets = [0, 0, 0];
	// The index of the part passed to a hook (blendPart, boxPart), as hxcpp boxes an integer past 255 passed through a function value. It
	// is set before its hook is called, so it doesn't have an initial value.
	var hookPart:Int;
	// The kind of program passed to a hook (surfaceProgram, volumeProgram, readsVolume), a part's sort key or CASTER, as hookPart.
	var hookKind:Int;

	// How a surface's texture is sampled: filtered linearly between its mipmaps, repeated past its edges.
	static inline final SURFACE:Sampling = new Sampling(Linear, Repeat, Repeat);

	// The opaque parts' sort by one key each (keySort): their program's key, then their material's and their mesh's ranks, retained between frames and in their handles' order, so the order is that of comparing the keys themselves (sorting), which
	// sorts them when the ranks outgrow a key. The shadows' casters' sort reads the materials' and the meshes' ranks too.
	final keySort = new KeySort();
	final materialRanks = new HandleRanks();
	final meshRanks = new HandleRanks();
	final sorting:PartOrder;

	function new(renderer:Renderer) {
		this.renderer = renderer;
		sorting = new PartOrder(this);
		graphics = renderer.graphics;
		renderer.starts.push(startFrame);
		renderer.restores.push(restored);
	}

	// The unlit program's shader: unlit.vert and unlit.frag, compiled as the application builds.
	static function shader():Shader
		return Shader.compile("shaders/unlit.vert", "shaders/unlit.frag");

	// The failed program's shader: unlit.vert and failed.frag, compiled as the application builds.
	static function failedShader():Shader
		return Shader.compile("shaders/unlit.vert", "shaders/failed.frag");

	// The lit program's shader: lit.vert and lit.frag, compiled as the application builds.
	static function litShader():Shader
		return Shader.compile("shaders/lit.vert", "shaders/lit.frag");

	// The buffers a larger one replaced in the last frame disposed, and the last frame's parts forgotten.
	function startFrame():Void {
		for (b in retired)
			graphics.disposeBuffer(b);
		retired.resize(0);
		for (t in retiredTextures)
			graphics.disposeTexture(t);
		retiredTextures.resize(0);
		appended = 0;
		var count = partCount > layerPartCount ? partCount : layerPartCount;
		for (i in 0...count) {
			copies[i] = null;
			materials[i] = null;
			partModels[i] = null;
			meshWorlds[i] = null;
		}
		partCount = layerPartCount = 0;
		for (i in 0...poseCount) {
			poseCopies[i] = null;
			poseWorlds[i] = null;
		}
		poseCount = 0;
	}

	// Whether a box in the world is outside a frustum or, without one, isn't in any of the shadows' maps as the casters are gathered.
	function misses(frustum:Null<Frustum>, box:Aabb3d):Bool {
		if (frustum != null)
			return !frustum.intersectsBounds(box);
		return casting && !casts(box);
	}

	// The pose arrays fitted to a posed model's count of parts.
	function fitPose(count:Int):Void {
		while (poseCopies.length < count) {
			poseCopies.push(null);
			poseKinds.push(PLACED_MODEL);
			poseWorlds.push(null);
			poseBones.push(-1);
		}
		if (count > poseCount)
			poseCount = count;
	}

	// Set as a part isn't drawn while a texture of its material loads, which UiModels clears and reads.
	static var incomplete = false;

	// The visible parts of the models a layer's walk placed culled, sorted and drawn.
	function drawModels(layer:SceneLayer3d):Void {
		var camera = layer.camera;
		var frustum = camera.drawnFrustum;
		var application = layer.scene.owner;
		if (frustum == null || application == null)
			return;
		var meshes = renderer.useMeshes();
		if (partCount > layerPartCount)
			layerPartCount = partCount;
		partCount = 0;
		opaqueCount = 0;
		leastMeshKey = 0;
		if (beginDecals != null)
			beginDecals(this, layer);
		for (m in 0...modelCount) {
			var model = models[m], world = worlds[m];
			var shared = model.materialHandle;
			var parts = model.meshes;
			var posed = model.posing != null && poseModel != null;
			if (posed)
				poseModel(this, model, world, frustum);
			for (index in 0...parts.length) {
				var part = parts[index];
				if (!part.visible)
					continue;
				var copy = posed ? poseCopies[index] : meshes.copyOf(part.meshHandle);
				if (copy == null)
					continue;
				var handle = shared != ResourceHandle.none ? shared : part.materialHandle;
				var material = handle.resource;
				if (material == null)
					continue;
				var partWorld = world, bone = -1, placing = PLACED_MODEL;
				if (!posed && model.placer != null) {
					partWorld = model.placer.place(index, world, true);
					if (partWorld == null)
						continue;
				}
				var placed:Aabb3d;
				if (posed) {
					var kind = poseKinds[index];
					placing = kind & PLACING;
					partWorld = poseWorlds[index];
					bone = poseBones[index];
					if (kind & COVERED != 0 && coarse != COARSE_PARTS) {
						if (coarse == COARSE_OUTSIDE)
							continue;
						// Inside the frustum with the model's box: the part's own box is read by the blended pass alone.
						placed = material.blendState > OPAQUE ? placePosed(model, copy, placing, partWorld, world, index) : coarseBox;
					} else {
						placed = placePosed(model, copy, placing, partWorld, world, index);
						if (!frustum.intersectsBounds(placed))
							continue;
					}
				} else {
					placed = placeBox(copy.bounds, partWorld);
					if (!frustum.intersectsBounds(placed))
						continue;
				}
				var texture = resolve(material, application);
				if (texture == 0) {
					incomplete = true;
					continue;
				}
				// A skinned surface whose texture failed is drawn magenta in its bind pose, through the failed program itself.
				if (texture == failedTexture && placing >= PLACED_RIGID) {
					bone = -1;
					partWorld = world;
				}
				addPart(copy, material, handle.toInt(), texture, model, partWorld, bone, placed, part.meshHandle.toInt(), model.tint);
			}
		}
		if (addSprites != null)
			addSprites(this, layer);
		this.application = application;
		this.camera = camera;
		viewProjection = camera.drawnViewProjection;
		cameraWorld = CameraView.world;
		if (uploadBones != null)
			uploadBones(this);
		if (opaqueCount > 0)
			drawParts(opaqueCount, application.window);
		if (drawDecals != null)
			drawDecals(this, layer);
	}

	// A part added to the frame's: its mesh copy, its material and the material's key, its texture, its model (null for a sprite), its
	// world matrix, its first bone (-1 for one that isn't skinned), its box in the world, its mesh's key and its tint. An opaque part is
	// added to order, a blended one passed to the blended pass.
	function addPart(copy:MeshCopy, material:Material3d, materialKey:Int, texture:Int, model:Null<Model3d>, world:Matrix4, bone:Int, placed:Aabb3d,
			meshKey:Int, tint:Int):Void {
		var count = partCount;
		copies[count] = copy;
		materials[count] = material;
		partTextures[count] = texture;
		partModels[count] = model;
		meshWorlds[count] = world;
		partBones[count] = bone;
		partTints[count] = tint;
		var layers = model != null ? model.lightLayers : 1;
		partLayers[count] = layers;
		var surface = surfaceProgram != null && material.shaderHandle != ResourceHandle.none && texture != failedTexture;
		programKeys[count] = (texture == failedTexture ? FAILED_PROGRAM : material.lit ? LIT : UNLIT)
			+ (bone >= 0 ? SKINNED : 0)
			+ (mirrors(world) ? MIRRORED : 0)
			+ (layers != 1 && material.lit ? LAYERED : 0)
			+ (surface ? SURFACE_SHADER : material.mapped && material.lit && texture != failedTexture ? MAPPED : 0);
		materialKeys[count] = materialKey;
		meshKeys[count] = meshKey;
		if (meshKey < leastMeshKey)
			leastMeshKey = meshKey;
		var b = count * 6;
		if (partBoxes.length < b + 6)
			partBoxes.resize(b + 6);
		partBoxes[b] = placed.minX;
		partBoxes[b + 1] = placed.minY;
		partBoxes[b + 2] = placed.minZ;
		partBoxes[b + 3] = placed.maxX;
		partBoxes[b + 4] = placed.maxY;
		partBoxes[b + 5] = placed.maxZ;
		partCount = count + 1;
		var blend = material.blendState;
		partDecals[count] = 0;
		// The blend is read as more than OPAQUE or not, as it is undefined in a page for a material whose blend was never set.
		var laid = layDecals != null && model != null && material.lit && texture != failedTexture;
		if (blend > OPAQUE)
			laid = false;
		if (laid) {
			hookPart = count;
			layDecals(this);
			if (partDecals[count] > 0)
				programKeys[count] += DECALED;
		}
		partVolumes[count] = 0;
		if (placeInVolume != null && material.lit && texture != failedTexture) {
			hookPart = count;
			placeInVolume(this);
			if (partVolumes[count] > 0)
				programKeys[count] += IN_VOLUME;
		}
		if (blend > OPAQUE && blendPart != null) {
			hookPart = count;
			blendPart(this, blend == ADD);
		} else
			order[opaqueCount++] = count;
	}

	// The opaque parts sorted into runs of one program, one material and one mesh, their records appended, and each run drawn as instances.
	function drawParts(count:Int, window:helix.services.window.Window):Void {
		order.resize(count);
		sortParts(count);
		drawCount = 0;
		var first = 0;
		while (first < count) {
			var last = runEnd(first, count);
			addDraw(first, last - first);
			first = last;
		}
		var offset = appendRecords(0, count);
		renderer.applyWindowViewport(window);
		drawRuns(0, offset, OPAQUE);
	}

	// The opaque parts order contains from 0, count of them, sorted by their program's key, their material's and their mesh's ranks,
	// packed into one key each, or by comparing their keys (sorting) when the ranks outgrow a key once those the sort
	// doesn't read are dropped. A part's sprite's run is ranked below the meshes, in its key's order.
	function sortParts(count:Int):Void {
		var materials = materialRanks, meshes = meshRanks;
		materials.begin();
		meshes.begin();
		keySort.fit(count);
		var keys = keySort.keys;
		var sprites = -leastMeshKey;
		var dropped = false;
		// A rank added while the keys are packed changes the ranks packed before it, so the keys are packed again.
		for (_ in 0...4) {
			var materialBits = KeySort.bitsFor(materials.count),
				meshBits = KeySort.bitsFor(sprites + meshes.count);
			var bits = PROGRAM_BITS + materialBits + meshBits;
			materials.changed = meshes.changed = false;
			for (k in 0...count) {
				var part = order[k];
				var meshKey = meshKeys[part];
				var material = materials.rankOf(materialKeys[part]);
				var mesh = meshKey < 0 ? sprites + meshKey : sprites + meshes.rankOf(meshKey);
				keys[k] = ((programKeys[part] << materialBits | material) << meshBits) | mesh;
			}
			if (materials.changed || meshes.changed)
				continue;
			if (bits <= KeySort.keyBits) {
				keySort.sort(order, count, bits);
				return;
			}
			if (dropped)
				break;
			materials.drop();
			meshes.drop();
			dropped = true;
		}
		sorting.sort(order, 0, count);
	}

	// A run of the blended pass drawn: its parts, by their indices, placed in order after the opaque ones in its order, their records
	// appended, and drawn as instances in a state (ALPHA or ADD).
	function drawRun(parts:Array<Int>, count:Int, state:Int):Void {
		var base = opaqueCount;
		for (k in 0...count)
			order[base + k] = parts[k];
		drawCount = 0;
		var first = base, end = base + count;
		while (first < end) {
			var last = runEnd(first, end);
			addDraw(first, last - first);
			first = last;
		}
		drawRuns(base, appendRecords(base, count), state);
	}

	// The records of the parts order contains from first, count of them, appended to the stream buffer; returns their offset in bytes.
	function appendRecords(first:Int, count:Int):Int {
		var bytes = count * RECORD_BYTES;
		if (bytes > records.length) {
			var size = records.length;
			while (size < bytes)
				size *= 2;
			records = Bytes.alloc(size);
		}
		for (k in 0...count)
			writeRecord(k * RECORD_BYTES, order[first + k]);
		return appendBytes(records, bytes);
	}

	// Bytes appended to the frame's stream buffer, which the shadows' casters' records share; returns their offset in bytes.
	function appendBytes(records:Bytes, bytes:Int):Int {
		// A buffer too small for this frame's records is replaced by a larger one, retired until the frame has ended.
		if (appended + bytes > capacity) {
			if (buffer != 0)
				retired.push(buffer);
			capacity = Std.int(Math.max(bytes, capacity * 2));
			capacity = (capacity + 3) & ~3;
			buffer = graphics.createBuffer(capacity);
			appended = 0;
		}
		appended += bytes;
		return graphics.appendBuffer(buffer, records, bytes);
	}

	// The frame's draws drawn in a state (OPAQUE, ALPHA or ADD), their records at an offset in the stream buffer, the first of them the
	// part at an index of order. A surface's program is its material's shader's, so it is looked up at each draw.
	function drawRuns(base:Int, offset:Int, state:Int):Void {
		drawBuffers[1] = buffer;
		offsets[1] = offset;
		var current = -1;
		var p:Null<Program> = null;
		var drawPipeline = 0;
		var skinned = false;
		for (d in 0...drawCount) {
			var at = drawFirsts[d], lead = order[at];
			var kind = programKeys[lead];
			var program = kind & PROGRAM;
			var copy = copies[lead], material = materials[lead];
			hookKind = kind;
			var q = twinOf(kind, material);
			if (kind != current || q != null && q != p) {
				current = kind;
				var mirrored = kind & MIRRORED != 0;
				skinned = kind & SKINNED != 0;
				var slot = state + (mirrored ? 3 : 0);
				var table:Array<Int>;
				if (q != null) {
					p = q;
					table = q.pipelines;
				} else {
					slot += skinned ? 6 : 0;
					table = program == FAILED_PROGRAM ? failedPipelines : program == LIT ? litPipelines : pipelines;
					p = skinned ? useSkinnedProgram(program) : program == FAILED_PROGRAM ? useFailedProgram() : program == LIT ? useLitProgram() : useProgram();
				}
				if (table[slot] == 0)
					table[slot] = createPipeline(p, program == LIT || q != null, state, mirrored, skinned, false);
				drawPipeline = table[slot];
				if (program == LIT || q != null)
					writeVector(p, "cameraPosition", cameraWorld.m12, cameraWorld.m13, cameraWorld.m14);
				writeViewProjection(p, viewProjection);
				if (program != FAILED_PROGRAM || q != null)
					writeOutput(p, state);
			}
			meshesUpload(copy);
			if (program != FAILED_PROGRAM)
				writeColor(p, material.color);
			if (program == LIT || kind & SURFACE_SHADER != 0)
				writeVector(p, "surfaceMaterial", material.metallic, material.roughness, 0);
			if (kind & SURFACE_SHADER != 0)
				writeSurface(this, p, material);
			if (p.normalSlot >= 0)
				writeMaps(p, material);
			if (program == LIT) {
				var e = material.emissive, // A surface whose image failed doesn't emit, as its color alone would light the whole of it.

					intensity = material.emissiveImageHandle.failed ? 0 : material.emissiveIntensity;
				writeVector(p, "surfaceEmissive", linear((e >> 16) & 0xff) * intensity, linear((e >> 8) & 0xff) * intensity, linear(e & 0xff) * intensity);
				if (writeLights == null || !writeLights(this, p))
					writeSun(p, cameraWorld);
				var layers = partLayers[lead],
					layersBlock = p.blockOf("lightLayers"),
					layersAt = p.offsetOf("lightLayers");
				layersBlock.setFloat(layersAt + 8, layers & 0xffff);
				layersBlock.setFloat(layersAt + 12, layers >>> 16);
				// A decaled program reads the shadows whether or not they are installed.
				if (p.shadowSlot >= 0 && receiveShadows != null)
					receiveShadows(this, p);
				if (kind & IN_VOLUME != 0) {
					hookPart = partVolumes[lead];
					writeVolume(this, p);
				}
				if (kind & DECALED != 0) {
					hookPart = partDecals[lead];
					writeDecals(this, p);
				} else if (p.decalSlot >= 0)
					// A program with decals drawn in a light volume for its many casting lights.
					p.blockOf("gyreDecalCount").setFloat(p.offsetOf("gyreDecalCount"), 0);
			}
			if (skinned) {
				skinBuffers[0] = copy.vertexBuffer;
				skinBuffers[1] = buffer;
				skinBuffers[2] = copy.skinBuffer;
				skinOffsets[1] = offset;
				var bound = p.textures;
				bound[p.surfaceSlot] = partTextures[lead];
				bound[p.paletteSlot] = paletteTexture;
				graphics.draw(drawPipeline, skinBuffers, skinOffsets, copy.indexBuffer, 0, copy.indexCount, at - base, drawCounts[d], bound, p.samplings,
					p.uniforms);
				Performance.countDraw(copy.indexCount, drawCounts[d]);
				continue;
			}
			drawBuffers[0] = copy.vertexBuffer;
			var bound = p.textures != null ? p.textures : textures;
			bound[p.surfaceSlot] = partTextures[lead];
			graphics.draw(drawPipeline, drawBuffers, offsets, copy.indexBuffer, 0, copy.indexCount, at - base, drawCounts[d], bound,
				p.textures != null ? p.samplings : samplings, p.uniforms);
			Performance.countDraw(copy.indexCount, drawCounts[d]);
		}
	}

	// The end of the run of one program, one material, one mesh, one set of decals and one light volume that starts at an index of order.
	function runEnd(first:Int, count:Int):Int {
		var lead = order[first];
		var last = first + 1;
		while (last < count
			&& programKeys[order[last]] == programKeys[lead]
			&& materialKeys[order[last]] == materialKeys[lead]
			&& meshKeys[order[last]] == meshKeys[lead]
			&& (programKeys[lead] & LAYERED == 0 || partLayers[order[last]] == partLayers[lead])
			&& partDecals[order[last]] == partDecals[lead]
			&& partVolumes[order[last]] == partVolumes[lead])
			last++;
		return last;
	}

	// A draw of the frame added: its first part in order and its count of parts.
	function addDraw(first:Int, count:Int):Void {
		drawFirsts[drawCount] = first;
		drawCounts[drawCount] = count;
		drawCount++;
	}

	// The default sun written into a lit program, for a layer without any light: one white directional light from above, behind
	// and a little right of the camera, its direction read from the camera's drawn world matrix, and the default ambient
	// as the hemisphere.
	function writeSun(p:Program, camera:Matrix4):Void {
		var x = camera.m0 * SUN_RIGHT + camera.m8 * SUN_BACK,
			y = camera.m1 * SUN_RIGHT + SUN_UP + camera.m9 * SUN_BACK,
			z = camera.m2 * SUN_RIGHT + camera.m10 * SUN_BACK;
		var length = Math.sqrt(x * x + y * y + z * z);
		if (length > 0) {
			x /= length;
			y /= length;
			z /= length;
		} else
			y = 1;
		p.textures[p.lightSlot] = 0;
		p.lightFrame = 0;
		writeFour(p, "sunDirection", x, y, z, 0);
		writeFour(p, "sunColor", 1, 1, 1, 1);
		writeFour(p, "lightLayers", 0xffff, 0xffff, 1, 0);
		writeFour(p, "lightCounts", 0, 0, 0, 0);
		writeFour(p, "lightSlices", 0, 0, 0, 0);
		writeVector(p, "skyLight", AMBIENT_SKY, AMBIENT_SKY, AMBIENT_SKY);
		writeVector(p, "groundLight", AMBIENT_GROUND, AMBIENT_GROUND, AMBIENT_GROUND);
	}

	// The light table uploaded, its bytes whole rows of texels, into a data texture created again when the table grew.
	function uploadLights(table:Bytes, rows:Int):Void {
		if (lightRows != rows) {
			if (lightTexture != 0)
				retiredTextures.push(lightTexture);
			lightTexture = graphics.createDataTexture(SceneLights.ROW, rows);
			lightRows = rows;
		}
		graphics.updateTexture(lightTexture, 0, 0, SceneLights.ROW, rows, table);
	}

	// How a surface's program writes its color in a state (output.glsl).
	function writeOutput(p:Program, state:Int):Void {
		var glow = renderer.glowing && state != ALPHA ? state == OPAQUE ? 1 : -1 : 0;
		writeFour(p, "gyreOutput", renderer.exposure, state == OPAQUE ? 1 : 0, state == ALPHA ? 1 : 0, glow);
		p.blockOf("gyreWhole").setFloat(p.offsetOf("gyreWhole"), state == ADD ? 0 : 1);
		p.blockOf("gyreToned").setFloat(p.offsetOf("gyreToned"), renderer.toneMapped ? 1 : 0);
	}

	// A vector's four components written into a program's uniform.
	static function writeFour(p:Program, name:String, x:Float, y:Float, z:Float, w:Float):Void {
		writeVector(p, name, x, y, z);
		p.blockOf(name).setFloat(p.offsetOf(name) + 12, w);
	}

	// A vector's first three components written into a program's uniform (its first element, for an array).
	static function writeVector(p:Program, name:String, x:Float, y:Float, z:Float):Void {
		var block = p.blockOf(name), at = p.offsetOf(name);
		block.setFloat(at, x);
		block.setFloat(at + 4, y);
		block.setFloat(at + 8, z);
	}

	// The linear light of each sRGB channel's value, computed at the first use.
	static var linearTable:Null<Array<Float>> = null;

	// An sRGB channel's value, 0 to 255, in linear light.
	static function linear(channel:Int):Float {
		if (linearTable == null)
			linearTable = [
				for (i in 0...256) {
					var c = i / 255;
					c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4);
				}
			];
		return linearTable[channel];
	}

	// A mesh's buffers created at its first draw.
	inline function meshesUpload(copy:MeshCopy):Void
		if (copy.vertexBuffer == 0)
			renderer.useMeshes().upload(copy);

	// A part's record written at a byte offset: its world matrix's rows, its model's tint as four bytes, its first bone in the bone
	// palette (0 for a part that isn't skinned), and its instance values, read for a part drawn through a surface shader (readInstance),
	// 0 for the others.
	function writeRecord(at:Int, part:Int):Void {
		var w = meshWorlds[part];
		var r = records;
		r.setFloat(at, w.m0);
		r.setFloat(at + 4, w.m4);
		r.setFloat(at + 8, w.m8);
		r.setFloat(at + 12, w.m12);
		r.setFloat(at + 16, w.m1);
		r.setFloat(at + 20, w.m5);
		r.setFloat(at + 24, w.m9);
		r.setFloat(at + 28, w.m13);
		r.setFloat(at + 32, w.m2);
		r.setFloat(at + 36, w.m6);
		r.setFloat(at + 40, w.m10);
		r.setFloat(at + 44, w.m14);
		var tint = partTints[part];
		// The tint's bytes red, green, blue and alpha in memory, one little-endian word.
		r.setInt32(at + 48, (tint >>> 24) << 24 | (tint & 0xff) << 16 | (tint & 0xff00) | ((tint >> 16) & 0xff));
		var bone = partBones[part];
		r.setFloat(at + 52, bone >= 0 ? bone : 0);
		if (programKeys[part] & SURFACE_SHADER != 0) {
			readInstance(materials[part], partModels[part]);
			var values = instanceFloats;
			r.setFloat(at + INSTANCE_VALUES, values[0]);
			r.setFloat(at + INSTANCE_VALUES + 4, values[1]);
			r.setFloat(at + INSTANCE_VALUES + 8, values[2]);
			r.setFloat(at + INSTANCE_VALUES + 12, values[3]);
		} else
			for (k in 0...4)
				r.setFloat(at + INSTANCE_VALUES + k * 4, 0);
	}

	// Whether a world matrix mirrors what it places: its upper three rows and columns have a negative determinant.
	static function mirrors(w:Matrix4):Bool
		return w.m0 * (w.m5 * w.m10 - w.m6 * w.m9) - w.m4 * (w.m1 * w.m10 - w.m2 * w.m9) + w.m8 * (w.m1 * w.m6 - w.m2 * w.m5) < 0;

	// A posed part's box in the world, by its placing: a blended part's box as posed (boxPart) placed by the model's world matrix, another
	// part's mesh's box by the part's own.
	function placePosed(model:Model3d, copy:MeshCopy, placing:Int, partWorld:Matrix4, world:Matrix4, index:Int):Aabb3d {
		if (placing != PLACED_BLENDED)
			return placeBox(copy.bounds, partWorld);
		hookPart = index;
		return placeBox(boxPart(this, model), world);
	}

	// A mesh's box placed in the world by a matrix: the box around its eight corners, written into out (the pass's shared box when
	// omitted).
	function placeBox(local:Aabb3d, world:Matrix4, ?out:Aabb3d):Aabb3d {
		var box = out != null ? out : this.box;
		Model3d.addBox(local, world, box.makeEmpty());
		return box;
	}

	// The texture a material is drawn with: its image's with mipmaps, its file's image, white without either, magenta after its image
	// failed; 0 while its image, or another of a lit material's textures, loads.
	function resolve(material:Material3d, application:Application):Int {
		var handle = material.imageHandle;
		var image = material.fileImageHandle;
		var none = handle == ResourceHandle.none && image == ResourceHandle.none;
		if (none && material.fileImageFailed || handle != ResourceHandle.none && handle.failed)
			return failed();
		if (material.mapped && material.lit && !mapsReady(material, application))
			return 0;
		if (material.shaderTextures != null && !material.shaderTextures.settled())
			return 0;
		if (none)
			return white();
		useSurfaceTextures(application);
		if (handle != ResourceHandle.none)
			return handle.ready ? surfaceTextures.texture(handle) : 0;
		return surfaceTextures.fileTexture(image);
	}

	function useSurfaceTextures(application:Application):Void
		if (surfaceTextures == null) {
			surfaceTextures = new SurfaceTextures(graphics, application);
			renderer.restores.push(surfaceTextures.restored);
		}

	// Whether a material's textures besides the base color's are on the GPU, or left out as their loads failed.
	function mapsReady(material:Material3d, application:Application):Bool {
		useSurfaceTextures(application);
		return map(material.metallicRoughnessImageHandle, material.fileMetallicRoughnessHandle) != 0
			&& map(material.normalImageHandle, material.fileNormalHandle) != 0
			&& map(material.occlusionImageHandle, material.fileOcclusionHandle) != 0
			&& map(material.emissiveImageHandle, material.fileEmissiveHandle) != 0;
	}

	// The texture of one of a material's maps: its own, its file's, white without either or after its load failed; 0 while it loads.
	function map(handle:ResourceHandle<helix.services.images.ImageData>, image:ResourceHandle<helix.services.images.EncodedImageData>):Int {
		if (handle != ResourceHandle.none)
			return handle.failed ? white() : handle.ready ? surfaceTextures.texture(handle) : 0;
		return image != ResourceHandle.none ? surfaceTextures.fileTexture(image) : white();
	}

	// A lit material's textures besides the base color's bound to a program that samples them, with the normal map's scale and the
	// occlusion's strength, and for a surface shader's program which of them there are.
	function writeMaps(p:Program, material:Material3d):Void {
		var blank = white();
		var values = blank,
			normal = blank,
			occlusion = blank,
			emission = blank;
		if (material.mapped) {
			values = map(material.metallicRoughnessImageHandle, material.fileMetallicRoughnessHandle);
			normal = map(material.normalImageHandle, material.fileNormalHandle);
			occlusion = map(material.occlusionImageHandle, material.fileOcclusionHandle);
			emission = map(material.emissiveImageHandle, material.fileEmissiveHandle);
		}
		p.textures[p.metallicRoughnessSlot] = values;
		p.textures[p.normalSlot] = normal;
		p.textures[p.occlusionSlot] = occlusion;
		p.textures[p.emissionSlot] = emission;
		var block = p.blockOf("surfaceMaterial"),
			at = p.offsetOf("surfaceMaterial");
		block.setFloat(at + 8, normal != blank ? material.normalScale : 0);
		block.setFloat(at + 12, material.occlusionStrength);
		if (p.valueNames != null)
			writeFour(p, "surfaceMaps", values != blank ? 1 : 0, normal != blank ? 1 : 0, occlusion != blank ? 1 : 0, emission != blank ? 1 : 0);
	}

	function white():Int {
		if (whiteTexture == 0)
			whiteTexture = solid(0xffffffff);
		return whiteTexture;
	}

	function failed():Int {
		if (failedTexture == 0)
			failedTexture = solid(FAILED);
		return failedTexture;
	}

	// A 1x1 texture of a color.
	function solid(color:Int):Int {
		var texel = Bytes.alloc(4);
		texel.set(0, (color >> 16) & 0xff);
		texel.set(1, (color >> 8) & 0xff);
		texel.set(2, color & 0xff);
		texel.set(3, color >>> 24);
		return graphics.createTexture(1, 1, [texel]);
	}

	// The program of a kind, hookKind, besides those with pipelines' tables of the pass's own: a surface shader's, one that reads a light volume,
	// a decaled, a shadowed or a mapped one; null for the others.
	inline function twinOf(kind:Int, material:Material3d):Null<Program>
		return kind & SURFACE_SHADER != 0 ? surfaceProgram(this,
			material) : kind & IN_VOLUME != 0 ? volumeProgram(this) : kind & DECALED != 0 ? decaledProgram(this,
				kind & SKINNED != 0) : kind & PROGRAM == LIT
			&& shadows != NO_SHADOWS ? useShadowedProgram(kind) : kind & MAPPED != 0 ? useMappedProgram(kind & SKINNED != 0) : null;

	// The programs a model's meshes are drawn through, visible or not, created (Model3d.needShaders).
	static function needModel(renderer:Renderer, model:Model3d, need:LayerNeeds):Void {
		var pass = renderer.useModelPass();
		var shared = model.materialHandle, parts = model.meshes;
		for (index in 0...parts.length) {
			if (!parts[index].visible)
				continue;
			var material = (shared != ResourceHandle.none ? shared : parts[index].materialHandle).resource;
			if (material != null)
				pass.needPart(material, blendsPart != null && blendsPart(pass, model, index), model.decalLayers, model.castShadowType != None, need);
		}
		if (model.shadowModel != null && model.castShadowType == Mesh && needCaster != null)
			needShadowModel(renderer, model.shadowModel.casterFor(model), need);
	}

	// The programs a shadow model's meshes cast through created.
	static function needShadowModel(renderer:Renderer, caster:Model3d, need:LayerNeeds):Void {
		var pass = renderer.useModelPass(),
			before = shadows,
			parts = caster.meshes;
		for (shadowKind in need.shadowKinds) {
			if (shadowKind == NO_SHADOWS)
				continue;
			shadows = shadowKind;
			for (index in 0...parts.length) {
				var material = parts[index].visible ? parts[index].materialHandle.resource : null;
				if (material == null
					|| material.blendState > OPAQUE
					|| material.shaderHandle != ResourceHandle.none
					&& !material.shaderHandle.ready)
					continue;
				needCaster(renderer, material, blendsPart != null && blendsPart(pass, caster, index));
			}
		}
		shadows = before;
	}

	// The programs a part is drawn through and casts its shadow through, by what its layer has.
	function needPart(material:Material3d, skinned:Bool, decalLayers:Int, casting:Bool, need:LayerNeeds):Void {
		var surface = surfaceProgram != null && material.shaderHandle != ResourceHandle.none, opaque = true;
		// Read as more than OPAQUE or not, and not negated, as addPart reads it.
		if (material.blendState > OPAQUE)
			opaque = false;
		if (surface && !material.shaderHandle.ready)
			return;
		var kind = (material.lit ? LIT : UNLIT) + (skinned ? SKINNED : 0) + (surface ? SURFACE_SHADER : material.mapped && material.lit ? MAPPED : 0);
		var before = shadows;
		for (shadowKind in need.shadowKinds) {
			shadows = shadowKind;
			if (shadowKind != NO_SHADOWS && casting && opaque && needCaster != null)
				needCaster(renderer, material, skinned);
			needKind(kind, material);
			if (!material.lit)
				continue;
			var decaled = opaque && need.laysDecals && decalLayers & need.decalMasks != 0,
				inside = need.hasVolumes && placeInVolume != null;
			if (decaled)
				needKind(kind + DECALED, material);
			if (inside)
				needKind(kind + IN_VOLUME, material);
			if (decaled && inside)
				needKind(kind + DECALED + IN_VOLUME, material);
		}
		shadows = before;
	}

	function needKind(kind:Int, material:Material3d):Void {
		hookKind = kind;
		if (kind & SURFACE_SHADER != 0 && !hasSurfaceProgram(this, material))
			return;
		if (twinOf(kind, material) != null)
			return;
		var program = kind & PROGRAM;
		if (kind & SKINNED != 0)
			useSkinnedProgram(program);
		else if (program == LIT)
			useLitProgram();
		else
			useProgram();
	}

	// The unlit program, created at the first draw.
	function useProgram():Program {
		if (program == null)
			program = new Program(graphics, shader());
		return program;
	}

	// The failed program, created at the first draw of a surface whose texture failed.
	function useFailedProgram():Program {
		if (failedProgram == null)
			failedProgram = new Program(graphics, failedShader());
		return failedProgram;
	}

	// A program's skinned twin, created at its first draw: its shader the skinning's (skinnedShader), with its samplers' slots.
	function useSkinnedProgram(program:Int):Program {
		var p = skinnedPrograms[program];
		if (p == null) {
			p = skinnedPrograms[program] = new Program(graphics, skinnedShader(program));
			p.findSlots();
		}
		return p;
	}

	// The mapped program, lit.vert or lit_skinned.vert over lit_mapped.frag.
	function useMappedProgram(skinned:Bool):Program {
		var index = skinned ? 1 : 0;
		var p = mappedPrograms[index];
		if (p == null) {
			p = mappedPrograms[index] = new Program(graphics, skinned ? skinnedShader(MAPPED) : mappedShader());
			p.findSlots();
		}
		return p;
	}

	// The shadowed twin of a lit part's program, by its key and how many lights cast in the layer.
	function useShadowedProgram(kind:Int):Program {
		var index = (kind & SKINNED != 0 ? 1 : 0) + (kind & MAPPED != 0 ? 2 : 0) + (shadows - ONE_SHADOW) * 4;
		var p = shadowedPrograms[index];
		if (p == null) {
			p = shadowedPrograms[index] = shadowedProgram(this, kind & (PROGRAM | SKINNED | MAPPED));
			p.findSlots();
		}
		return p;
	}

	// The mapped program's shader: lit.vert and lit_mapped.frag, compiled as the application builds.
	static function mappedShader():Shader
		return Shader.compile("shaders/lit.vert", "shaders/lit_mapped.frag");

	// The lit program, created at the first lit draw.
	function useLitProgram():Program {
		if (litProgram == null) {
			litProgram = new Program(graphics, litShader());
			litProgram.findSlots();
		}
		return litProgram;
	}

	// A program's pipeline in a state: the mesh's vertices (with their normals for a lit program) and the instances' records, depth
	// tested, back faces culled; opaque (OPAQUE) with the depth written, or blended by alpha (ALPHA) or added (ADD) without it. A
	// mirrored part's front faces are wound clockwise, as its world matrix turns the mesh's counter-clockwise faces round. A skinned
	// program reads each record's first bone too, and the mesh's bones and weights from a third buffer. A surface shader's program with
	// instance uniforms reads each record's instance values. A surface shader's caster (caster true) writes the depth alone, both faces
	// drawn.
	function createPipeline(p:Program, lit:Bool, state:Int, mirrored:Bool, skinned:Bool, caster:Bool):Int {
		var s = p.shader;
		var vertices:Array<helix.platform.VertexAttribute> = [
			{slot: s.getAttribute("vertexPosition").slot, format: Float3, offset: 0},
			{slot: s.getAttribute("vertexTexCoord").slot, format: Float2, offset: 24},
			{slot: s.getAttribute("vertexColor").slot, format: UByte4Norm, offset: 32}
		];
		if (lit)
			vertices.push({slot: s.getAttribute("vertexNormal").slot, format: Float3, offset: 12});
		var instances:Array<helix.platform.VertexAttribute> = [
			{slot: s.getAttribute("instanceRow0").slot, format: Float4, offset: 0},
			{slot: s.getAttribute("instanceRow1").slot, format: Float4, offset: 16},
			{slot: s.getAttribute("instanceRow2").slot, format: Float4, offset: 32},
			{slot: s.getAttribute("instanceTint").slot, format: UByte4Norm, offset: 48}
		];
		var values = s.findAttribute("instanceValues");
		if (values != null)
			instances.push({slot: values.slot, format: Float4, offset: INSTANCE_VALUES});
		var buffers:Array<helix.platform.VertexBuffer> = [
			{
				stride: GpuMeshes.VERTEX_BYTES,
				instanced: false,
				attributes: vertices
			},
			{
				stride: RECORD_BYTES,
				instanced: true,
				attributes: instances
			}
		];
		if (skinned) {
			instances.push({slot: s.getAttribute("instanceBone").slot, format: Float1, offset: 52});
			buffers.push({
				stride: GpuMeshes.SKIN_BYTES,
				instanced: false,
				attributes: [
					{slot: s.getAttribute("vertexJoints").slot, format: UShort4Norm, offset: 0},
					{slot: s.getAttribute("vertexWeights").slot, format: UShort4Norm, offset: 8}
				]
			});
		}
		return graphics.createPipeline({
			shader: p.handle,
			buffers: buffers,
			primitive: Triangles,
			indexed: true,
			// A failed surface's program doesn't write how far past white it is.
			blend: state == OPAQUE ? Blend.OPAQUE : state == ALPHA ? Blend.ALPHA : s.findUniform("gyreOutput") == null ? SurfaceBlend.ADDED : SurfaceBlend.GLOWING,
			depthTest: LessEqual,
			depthWrite: state == OPAQUE,
			cull: caster ? None : Back,
			clockwise: mirrored,
			depthOnly: caster,
			flip: ViewProjection,
			flipBlockSlot: p.placeOf("viewProjection").blockSlot,
			flipOffset: p.placeOf("viewProjection").offset
		});
	}

	// The camera's view and projection written into the program's viewProjection.
	function writeViewProjection(p:Program, m:Matrix4):Void {
		var block = p.blockOf("viewProjection"),
			at = p.offsetOf("viewProjection");
		block.setFloat(at, m.m0);
		block.setFloat(at + 4, m.m1);
		block.setFloat(at + 8, m.m2);
		block.setFloat(at + 12, m.m3);
		block.setFloat(at + 16, m.m4);
		block.setFloat(at + 20, m.m5);
		block.setFloat(at + 24, m.m6);
		block.setFloat(at + 28, m.m7);
		block.setFloat(at + 32, m.m8);
		block.setFloat(at + 36, m.m9);
		block.setFloat(at + 40, m.m10);
		block.setFloat(at + 44, m.m11);
		block.setFloat(at + 48, m.m12);
		block.setFloat(at + 52, m.m13);
		block.setFloat(at + 56, m.m14);
		block.setFloat(at + 60, m.m15);
	}

	// A material's color written into the program's surfaceColor, its channels decoded from sRGB, its alpha 0 to 1.
	function writeColor(p:Program, color:Int):Void {
		var block = p.blockOf("surfaceColor"), at = p.offsetOf("surfaceColor");
		block.setFloat(at, linear((color >> 16) & 0xff));
		block.setFloat(at + 4, linear((color >> 8) & 0xff));
		block.setFloat(at + 8, linear(color & 0xff));
		block.setFloat(at + 12, (color >>> 24) / 255);
	}

	// After a lost context: the textures are created again at their next use. The stream buffer, the program and its pipeline are
	// created again by the platform under their handles.
	function restored():Void {
		whiteTexture = failedTexture = 0;
	}
}

/** The order of the models' pass's parts by their indices: by their program, their material's handle, then their mesh's. It sorts them
	when their ranks outgrow a key (`ModelPass.sortParts`). */
@:noCompletion
@:allow(helix.gyre)
class PartOrder extends IndexSort {
	final pass:ModelPass;

	function new(pass:ModelPass) {
		super();
		this.pass = pass;
	}

	override function before(a:Int, b:Int):Bool {
		var programs = pass.programKeys;
		if (programs[a] != programs[b])
			return programs[a] < programs[b];
		var materials = pass.materialKeys;
		if (materials[a] != materials[b])
			return materials[a] < materials[b];
		return pass.meshKeys[a] < pass.meshKeys[b];
	}
}
