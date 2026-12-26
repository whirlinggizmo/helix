package helix.gyre.renderer;

import helix.gyre.Performance;
import haxe.io.Bytes;
import helix.geometry.Aabb3d;
import helix.geometry.Frustum;
import helix.gyre.renderer.GpuMeshes.MeshCopy;
import helix.math.Matrix4;
import helix.math.Vector3;
import helix.platform.IGraphics;
import helix.platform.Sampling;
import helix.services.shaders.Shader;

/** The shadows of each 3D layer's lights: at most `MOST_CASTERS` lights casting in a layer, the first in the tree's order whose
	`castsShadows` is set, each drawn into maps that are layers of one shadow map before the frame's screen pass, and read by every lit
	draw of the layer through the lit programs' shadowed twins (`shadows.glsl`). The frame's layers share the shadow map's
	`MOST_LAYERS` layers, so a light whose maps don't fit after the earlier layers' is drawn without shadows, which is logged once.
	Each layer's casters' first map layers and kinds are retained on the layer (`SceneLayer3d.shadowCasters`) and read back before its draws
	(`restore`). A shadow map that grows in a frame is disposed at the next frame's start, as an earlier layer's draws read it.

	A directional light's map is one square around the camera's target (the followed node, or the point half the distance ahead of an
	unfollowing camera), `shadowDistance` wide, snapped to the map's texels so shadows don't crawl as the camera moves, reaching back
	toward the light past the square. A spot light's is one perspective view of its cone out to its range, and a point light's six,
	one for each axis. The casters are the opaque parts of the models the walk placed, culled by each map's view, sorted by mesh and drawn
	instanced through depth-only programs (`caster.vert`, `caster_skinned.vert`). A part blended by alpha or added doesn't cast. In a
	frame without an opaque caster, the lights are written without shadows, and the map isn't read. After
	a lost context, the platform creates the map again under its handle, and the next frame's passes draw it.

	Installed by the first `castsShadows = true` (`Light3d`), which sets the lights', the walk's and the models' pass's hooks, so an
	application without a shadow-casting light doesn't link it. Cribbed from helix-raylib's `Shadows` (the fits of the three kinds, a
	point light's faces) and `ShadowSlots`. */
@:noCompletion
@:allow(helix.gyre)
class ShadowPasses {
	// The most lights casting, and the most layers their maps occupy: four point lights' faces.
	static inline final MOST_CASTERS = 4;
	static inline final MOST_LAYERS = 24;
	// Each layer's width and height, in texels: the graphics settings'.
	static var mapSize = 2048;
	// A spot or point light's near plane, as a share of its range, as shadows.glsl's GYRE_SHADOW_NEAR.
	static inline final NEAR = 1 / 512;
	// How far past the square's middle toward the light a directional light's map reaches, and away from it, in its widths: casters
	// outside the camera's view still cast into it.
	static inline final BACK = 2.;
	static inline final AHEAD = 1.;
	// A spot or point light's map widened past its cone or face by this share, so the filter's grid at the edge stays within the map.
	static var margin = 1 + 6 / 2048;
	// How many texels each side of a point its shadow is blended over, as the graphics settings' filter: 0, 1 or 2.
	static var filter = 1;
	// The kinds of a caster, as shadows.glsl reads a caster's.
	static inline final SQUARE = 0;
	static inline final CONE = 1;
	static inline final FACES = 2;
	// A caster record's bytes, as the models' pass's records.
	static inline final RECORD_BYTES = ModelPass.RECORD_BYTES;

	// The casting lights collected this frame, in the tree's order: each one's kind (SQUARE, CONE or FACES), place (3), direction (3),
	// range, outer angle and shadow distance; and how many.
	static inline final CASTER_VALUES = 10;
	static final casters:Array<Float> = [for (_ in 0...MOST_CASTERS * CASTER_VALUES) 0.];
	static var casterCount = 0;
	// Whether a fifth light with castsShadows set was logged, and whether a light past the frame's map layers was.
	static var logged = false;
	static var loggedLayers = false;

	// The frame's layers: each one's view and projection, both composed, and the volume it covers; and how many. Each caster's first
	// layer and kind, as shadows.glsl reads them; and how many casters have layers.
	static final views = [for (_ in 0...MOST_LAYERS) new Matrix4()];
	static final projections = [for (_ in 0...MOST_LAYERS) new Matrix4()];
	static final matrices = [for (_ in 0...MOST_LAYERS) new Matrix4()];
	static final volumes = [for (_ in 0...MOST_LAYERS) new Frustum()];
	static var layerCount = 0;
	static final casterLayers:Array<Float> = [for (_ in 0...MOST_CASTERS * 2) 0.];
	static var castCount = 0;
	// The shadow map the draws of the layer drawn now bind.
	static var drawnMap = 0;
	// The first map layer of the layer's passes, the frame's layers before it drawn by the earlier layers' passes.
	static var firstLayer = 0;
	// The renderer whose starts the frame's start (startFrame) is added to, once.
	static var startedRenderer:Null<Renderer> = null;
	// The application of the frame's passes, whose images a surface shader's caster reads.
	static var application:Null<Application> = null;

	// Scratch values, reused.
	static final view = new Matrix4();
	static final projection = new Matrix4();
	static final moved = new Vector3();

	// Installs the shadows, called by each light as its castsShadows is set.
	static function install():Void {
		if (SceneLights.collectCaster == null) {
			SceneLights.collectCaster = collect;
			SceneLights.writeCasters = writeCasters;
			SceneWalk.castShadows = drawPasses;
			SceneWalk.restoreShadows = restore;
			ModelPass.shadowedProgram = shadowedProgram;
			ModelPass.casts = casts;
			ModelPass.receiveShadows = receive;
		}
	}

	// A casting light placed by the walk at its drawn world matrix, its values the lights' last (at SceneLights.lightCount); returns its
	// caster's index plus 1, or 0 past MOST_CASTERS, which is logged once.
	static function collect(light:helix.gyre.Light3d):Int {
		if (casterCount >= MOST_CASTERS) {
			if (!logged) {
				logged = true;
				helix.log.Log.warn('a light\'s castsShadows is set, and it is drawn without shadows: $MOST_CASTERS lights cast shadows at most', "gyre");
			}
			return 0;
		}
		var values = SceneLights.values,
			at = SceneLights.lightCount * SceneLights.LIGHT_VALUES,
			c = casterCount * CASTER_VALUES;
		var kind = Std.int(values[at]);
		casters[c] = kind == SceneLights.DIRECTIONAL ? SQUARE : kind == SceneLights.SPOT ? CONE : FACES;
		for (k in 0...6)
			casters[c + 1 + k] = values[at + 1 + k];
		casters[c + 7] = values[at + 11];
		casters[c + 8] = kind == SceneLights.SPOT ? (cast light : helix.gyre.SpotLight3d).outerAngle : 0;
		casters[c + 9] = kind == SceneLights.DIRECTIONAL ? (cast light : helix.gyre.DirectionalLight3d).shadowDistance : 0;
		return ++casterCount;
	}

	// The shadowed twin of the lit program, static or skinned (ModelPass.SKINNED added): lit.vert or
	// lit_skinned.vert over lit_shadowed.frag, or over lit_mapped_shadowed.frag for the mapped one (ModelPass.MAPPED added).
	static function shadowedProgram(pass:ModelPass, program:Int):Program {
		var skinned = program & ModelPass.SKINNED != 0;
		if (program & ModelPass.MAPPED != 0)
			return new Program(pass.graphics,
				skinned ? Shader.compile("shaders/lit_skinned.vert",
					"shaders/lit_mapped_shadowed.frag") : Shader.compile("shaders/lit.vert", "shaders/lit_mapped_shadowed.frag"));
		return new Program(pass.graphics,
			skinned ? Shader.compile("shaders/lit_skinned.vert",
				"shaders/lit_shadowed.frag") : Shader.compile("shaders/lit.vert", "shaders/lit_shadowed.frag"));
	}

	// The models' pass's lit programs and their pipelines disposed when they were created before the shadows were installed: their
	// shadowed twins are created at their next draws.
	static function replaceLit(pass:ModelPass):Void {
		var lit = pass.litProgram,
			skinned = pass.skinnedPrograms[ModelPass.LIT];
		if ((lit == null || lit.shadowSlot >= 0) && (skinned == null || skinned.shadowSlot >= 0))
			return;
		var pipelines = pass.litPipelines;
		for (i in 0...pipelines.length)
			if (pipelines[i] != 0) {
				pass.graphics.disposePipeline(pipelines[i]);
				pipelines[i] = 0;
			}
		if (lit != null)
			lit.dispose();
		if (skinned != null)
			skinned.dispose();
		pass.litProgram = null;
		pass.skinnedPrograms[ModelPass.LIT] = null;
	}

	// A frame started: the map layers counted from the first again, and a map replaced in the last frame disposed.
	static function startFrame(renderer:Renderer):Void {
		layerCount = 0;
		var passes = renderer.installedShadows;
		if (passes != null && passes.retired.length > 0) {
			for (map in passes.retired)
				renderer.graphics.disposeTexture(map);
			passes.retired.resize(0);
		}
	}

	// A layer's shadows' pass, after its walk and before the screen's: the casting lights' map layers fitted after the frame's earlier
	// layers', and the casters drawn into each, then what the layer's draws read retained on the layer. The casters collected are
	// forgotten for the next walk.
	static function drawPasses(renderer:Renderer, layer:SceneLayer3d):Void {
		if (startedRenderer != renderer) {
			startedRenderer = renderer;
			layerCount = 0;
			renderer.starts.push(() -> startFrame(renderer));
		}
		if (renderer.installedModelPass != null)
			replaceLit(renderer.installedModelPass);
		castCount = 0;
		var count = casterCount;
		casterCount = 0;
		// Without a model placed, a lit sprite with a material is drawn without shadows.
		if (count > 0 && ModelPass.modelCount == 0)
			forgetCasters(0);
		else if (count > 0)
			castLayer(renderer, layer, count);
		drawnMap = renderer.installedShadows != null ? renderer.installedShadows.map : 0;
		var kept = layer.shadowCasters;
		if (kept == null)
			kept = layer.shadowCasters = [for (_ in 0...MOST_CASTERS * 2) 0.];
		for (i in 0...castCount * 2)
			kept[i] = casterLayers[i];
		layer.shadowCastCount = castCount;
		layer.shadowMap = drawnMap;
	}

	// A layer's casting lights' map layers fitted, as many as fit in the frame's map layers left, and the casters drawn into each.
	static function castLayer(renderer:Renderer, layer:SceneLayer3d, count:Int):Void {
		application = layer.scene.owner;
		readSettings();
		var camera = layer.camera;
		var cameraWorld = CameraView.world;
		firstLayer = layerCount;
		for (c in 0...count) {
			var at = c * CASTER_VALUES;
			var kind = Std.int(casters[at]);
			if (layerCount + (kind == FACES ? 6 : 1) > MOST_LAYERS) {
				if (!loggedLayers) {
					loggedLayers = true;
					helix.log.Log.warn('a light\'s castsShadows is set, and it is drawn without shadows: the layers\' lights cast into $MOST_LAYERS maps at most',
						"gyre");
				}
				count = c;
				break;
			}
			casterLayers[c * 2] = layerCount;
			casterLayers[c * 2 + 1] = casters[at];
			switch kind {
				case SQUARE:
					fitSquare(at, camera, cameraWorld);
				case CONE:
					fitCone(at);
				default:
					fitFaces(at);
			}
		}
		castCount = count;
		if (count == 0 || !renderer.useShadows().draw())
			forgetCasters(0);
		else
			forgetCasters(count);
	}

	// The application's graphics settings' shadow map size and filter read, before a layer's maps are fitted.
	static function readSettings():Void {
		var settings = application.installedGraphicsSettings;
		mapSize = settings != null ? settings.shadowMapSize : 2048;
		margin = 1 + 6 / mapSize;
		filter = settings == null ? 1 : settings.shadowFilter == Hard ? 0 : settings.shadowFilter == Soft ? 1 : 2;
	}

	// A layer's shadows read back before its draws in the screen's pass: its casters' map layers and kinds, its passes' number and its
	// map. Its walk collected its casting lights again, so the lights past those drawn are written without shadows.
	static function restore(layer:SceneLayer3d):Void {
		casterCount = 0;
		castCount = layer.shadowCastCount;
		var kept = layer.shadowCasters;
		for (i in 0...castCount * 2)
			casterLayers[i] = kept[i];
		drawnMap = layer.shadowMap;
		forgetCasters(castCount);
	}

	// The lights whose caster's index is past a count written without shadows: every light when the layer doesn't draw a caster (a
	// model isn't placed, or every placed model is blended, loading or hidden), and those whose maps don't fit. The map retains an
	// earlier frame's depth, so a lit draw doesn't read it.
	static function forgetCasters(from:Int):Void {
		if (from == 0)
			castCount = 0;
		var values = SceneLights.values;
		for (light in 0...SceneLights.lightCount) {
			var at = light * SceneLights.LIGHT_VALUES + 14;
			if (values[at] > from)
				values[at] = 0;
		}
	}

	// A directional light's square around the camera's target, its width the light's shadow distance, snapped to its texels.
	static function fitSquare(at:Int, camera:Camera3d, cameraWorld:Matrix4):Void {
		var width = casters[at + 9];
		var target = camera.target;
		var tx, ty, tz;
		if (target != null && target.drawnWorld != null && !target.disposed) {
			var t = target.drawnWorld;
			tx = t.m12;
			ty = t.m13;
			tz = t.m14;
		} else {
			// Half the width ahead of the camera, along its forward direction (-z).
			var w = cameraWorld, half = width / 2;
			tx = w.m12 - w.m8 * half;
			ty = w.m13 - w.m9 * half;
			tz = w.m14 - w.m10 * half;
		}
		var dx = casters[at + 4], dy = casters[at + 5], dz = casters[at + 6];
		var up = Math.abs(dy) > .99;
		Matrix4.fromLookAt(0, 0, 0, dx, dy, dz, 0, up ? 0 : 1, up ? 1 : 0, view);
		view.transformPoint(tx, ty, tz, moved);
		var texel = width / mapSize, half = width / 2;
		var cx = Math.floor(moved.x / texel) * texel,
			cy = Math.floor(moved.y / texel) * texel;
		Matrix4.fromOrthographic(cx - half, cx + half, cy - half, cy + half, -moved.z - width * BACK, -moved.z + width * AHEAD, projection);
		addSceneLayer();
	}

	// A spot light's cone, out to its range.
	static function fitCone(at:Int):Void {
		var x = casters[at + 1], y = casters[at + 2], z = casters[at + 3];
		var dx = casters[at + 4], dy = casters[at + 5], dz = casters[at + 6];
		var range = casters[at + 7];
		var half = Math.min(Math.atan(Math.tan(casters[at + 8]) * margin), 1.5);
		var up = Math.abs(dy) > .99;
		Matrix4.fromLookAt(x, y, z, x + dx, y + dy, z + dz, 0, up ? 0 : 1, up ? 1 : 0, view);
		Matrix4.fromPerspective(half * 2, 1, range * NEAR, range, projection);
		addSceneLayer();
	}

	// A point light's six faces, out to its range: +x, -x, +y, -y, +z and -z, as shadows.glsl selects them.
	static function fitFaces(at:Int):Void {
		var x = casters[at + 1], y = casters[at + 2], z = casters[at + 3];
		var range = casters[at + 7];
		Matrix4.fromPerspective(2 * Math.atan(margin), 1, range * NEAR, range, projection);
		for (face in 0...6) {
			var axis = face >> 1, sign = face & 1 == 0 ? 1 : -1;
			Matrix4.fromLookAt(x, y, z, x + (axis == 0 ? sign : 0), y + (axis == 1 ? sign : 0), z + (axis == 2 ? sign : 0), 0, axis == 1 ? 0 : -1,
				axis == 1 ? sign : 0, view);
			addSceneLayer();
		}
	}

	// Whether a box is in the volume of one of the layer's maps, so it may cast a shadow there.
	static function casts(box:Aabb3d):Bool {
		for (k in firstLayer...layerCount)
			if (volumes[k].intersectsBounds(box))
				return true;
		return false;
	}

	// A layer of the view and the projection fitted.
	static function addSceneLayer():Void {
		var k = layerCount++;
		views[k].copyFrom(view);
		projections[k].copyFrom(projection);
		Matrix4.compose(view, projection, matrices[k]);
		Frustum.fromMatrix(matrices[k], volumes[k]);
	}

	// The layer's shadow map bound to a program a lit draw is drawn through.
	static function receive(pass:ModelPass, p:Program):Void
		p.textures[p.shadowSlot] = castCount > 0 ? drawnMap : 0;

	// The layer's casters written into the light table, as shadows.glsl states them: the rows of a square's or a cone's view and
	// projection, its first map layer, its kind, how much of the map a unit of the world is, and the filter. Its light's place is
	// written with the light (SceneLights.writeLight).
	static function writeCasters():Void {
		for (c in 0...castCount) {
			var at = (SceneLights.firstCaster + c * SceneLights.CASTER_TEXELS) * 4;
			var layer = casterLayers[c * 2], kind = casterLayers[c * 2 + 1];
			var m = matrices[Std.int(layer)];
			writeRow(at, m.m0, m.m4, m.m8, m.m12);
			writeRow(at + 4, m.m1, m.m5, m.m9, m.m13);
			writeRow(at + 8, m.m2, m.m6, m.m10, m.m14);
			writeRow(at + 12, m.m3, m.m7, m.m11, m.m15);
			writeRow(at + 16, layer, kind, kind == FACES ? 1 / margin : Math.sqrt(m.m0 * m.m0 + m.m4 * m.m4 + m.m8 * m.m8), filter);
		}
	}

	// A texel of the light table written at a float's index.
	static function writeRow(at:Int, x:Float, y:Float, z:Float, w:Float):Void {
		SceneLights.put(at, x);
		SceneLights.put(at + 1, y);
		SceneLights.put(at + 2, z);
		SceneLights.put(at + 3, w);
	}

	// A matrix's 16 floats written at an offset, column by column.
	static function writeMatrix(block:Bytes, at:Int, m:Matrix4):Void {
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

	final renderer:Renderer;
	final graphics:IGraphics;
	// The shadow map, its layers and their size, 0 until the first pass, and the maps a larger one replaced this frame, disposed at the next frame's
	// start.
	var map = 0;
	var mapLayers = 0;
	var drawnSize = 0;
	final retired:Array<Int> = [];
	// The casters' programs, static and skinned, created at their first draws, and each one's pipeline.
	var program:Null<Program> = null;
	var pipeline = 0;
	var skinnedProgram:Null<Program> = null;
	var skinnedPipeline = 0;
	// The frame's casters: each one's mesh copy, world matrix, first bone (-1 for one that isn't skinned), mesh's handle and box in the
	// world (6 values), by its index; and how many. A caster whose material has a surface shader has its material, its material's
	// handle (surfaceKeys, 0 for the others) and its instance values (4 floats), so the shader's caster draws it, cut and moved as the
	// surface is. Only a surface shader that cuts or moves has a caster: another's surfaces count among the others. order is their indices sorted by skinned, then surface, then mesh; reached those a layer's volume reaches.
	final copies:Array<MeshCopy> = [];
	final worlds:Array<Matrix4> = [];
	final bones:Array<Int> = [];
	final meshKeys:Array<Int> = [];
	final surfaces:Array<Null<Material3d>> = [];
	final surfaceKeys:Array<Int> = [];
	final values:Array<Float> = [];
	// The run of casters whose material has a surface shader that ModelPass.surfaceCasters draws: its layer's view and projection,
	// the application whose images it reads, its first caster, its first instance, its count of instances and its records' offset.
	var runMatrix:Null<Matrix4> = null;
	var runApplication:Null<Application> = null;
	var runLead = 0;
	var runFirst = 0;
	var runInstances = 0;
	var runOffset = 0;
	final boxes:Array<Float> = [];
	var count = 0;
	final order:Array<Int> = [];
	final reached:Array<Int> = [];
	final sorting:CasterOrder;
	final box = new Aabb3d();
	// The records of a layer's casters.
	var records = Bytes.alloc(RECORD_BYTES * 64);
	// A draw's buffers and their offsets, and a skinned draw's (with its mesh's bones and weights) and its textures.
	final drawBuffers = [0, 0];
	final offsets = [0, 0];
	final skinBuffers = [0, 0, 0];
	final skinOffsets = [0, 0, 0];
	final skinTextures = [0];
	final skinSamplings:Array<Sampling> = [new Sampling(Nearest, Clamp, Clamp)];
	final noTextures:Array<Int> = [];
	final noSamplings:Array<Sampling> = [];

	function new(renderer:Renderer) {
		this.renderer = renderer;
		graphics = renderer.graphics;
		sorting = new CasterOrder(this);
	}

	// The layer's casters gathered from the models the walk placed, then each of its map layers drawn, from firstLayer; returns false
	// when there isn't a caster, and the map layers aren't drawn.
	function draw():Bool {
		var pass = renderer.useModelPass();
		gather(pass);
		if (count == 0)
			return false;
		if (ModelPass.uploadBones != null)
			ModelPass.uploadBones(pass);
		if (map == 0 || mapLayers < layerCount || drawnSize != mapSize) {
			if (map != 0)
				retired.push(map);
			mapLayers = layerCount;
			drawnSize = mapSize;
			map = graphics.createShadowMap(mapSize, mapLayers);
		}
		order.resize(count);
		for (i in 0...count)
			order[i] = i;
		sortCasters(pass);
		for (k in firstLayer...layerCount)
			drawLayer(pass, k);
		return true;
	}

	// The casters order contains sorted as CasterOrder compares them: by one key each (the models' pass's keySort), whether it's
	// skinned, then its surface material's and its mesh's ranks (the models' pass's), or by comparing their keys (sorting)
	// when the ranks outgrow a key once those the sort doesn't read are dropped.
	function sortCasters(pass:ModelPass):Void {
		var materials = pass.materialRanks, meshes = pass.meshRanks;
		materials.begin();
		meshes.begin();
		var keySort = pass.keySort;
		keySort.fit(count);
		var keys = keySort.keys;
		var dropped = false;
		// A rank added while the keys are packed changes the ranks packed before it, so the keys are packed again.
		for (_ in 0...4) {
			var materialBits = KeySort.bitsFor(materials.count + 1),
				meshBits = KeySort.bitsFor(meshes.count);
			var bits = 1 + materialBits + meshBits;
			materials.changed = meshes.changed = false;
			for (k in 0...count) {
				var caster = order[k];
				var surfaceKey = surfaceKeys[caster];
				var surface = surfaceKey == 0 ? 0 : 1 + materials.rankOf(surfaceKey);
				var skinned = bones[caster] >= 0 ? 1 : 0;
				keys[k] = ((skinned << materialBits | surface) << meshBits) | meshes.rankOf(meshKeys[caster]);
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

	// The opaque parts of the models placed this frame, each with its mesh copy, its world matrix (a posed part's), its first bone and
	// a box in the world that contains it. A part whose mesh or texture loads isn't drawn, and doesn't cast, and a skinned part whose texture failed
	// casts in its bind pose, as it is drawn.
	function gather(pass:ModelPass):Void {
		var meshes = renderer.useMeshes();
		count = 0;
		pass.casting = true;
		for (m in 0...ModelPass.modelCount) {
			var model = ModelPass.models[m], world = ModelPass.worlds[m];
			var shared = model.materialHandle;
			var parts = model.meshes;
			var posed = model.posing != null && ModelPass.poseModel != null;
			if (posed)
				ModelPass.poseModel(pass, model, world, null);
			for (index in 0...parts.length) {
				var part = parts[index];
				if (!part.visible)
					continue;
				var copy = posed ? pass.poseCopies[index] : meshes.copyOf(part.meshHandle);
				if (copy == null)
					continue;
				var handle = shared != ResourceHandle.none ? shared : part.materialHandle;
				var material = handle.resource;
				if (material == null || material.blendState > ModelPass.OPAQUE)
					continue;
				// The texture the screen's pass draws the part with: 0 while it loads, and the failed texture's part in its bind pose.
				var texture = pass.resolve(material, application);
				if (texture == 0)
					continue;
				var partWorld = world, bone = -1;
				var placed:Aabb3d;
				if (posed) {
					var kind = pass.poseKinds[index];
					if (kind & ModelPass.COVERED != 0 && pass.coarse == ModelPass.COARSE_OUTSIDE)
						continue;
					var placing = kind & ModelPass.PLACING;
					partWorld = pass.poseWorlds[index];
					bone = pass.poseBones[index];
					if (texture == pass.failedTexture && placing >= ModelPass.PLACED_RIGID) {
						bone = -1;
						partWorld = world;
						placed = pass.placeBox(copy.bounds, world);
					} else
						// A covered part by its model's box, which contains its own.
						placed = kind & ModelPass.COVERED != 0
							&& pass.coarse == ModelPass.COARSE_INSIDE ? pass.coarseBox : pass.placePosed(model, copy, placing, partWorld, world, index);
				} else
					placed = pass.placeBox(copy.bounds, world);
				copies[count] = copy;
				worlds[count] = partWorld;
				bones[count] = bone;
				meshKeys[count] = part.meshHandle.toInt();
				var surface = ModelPass.surfaceProgram != null
					&& material.shaderHandle != ResourceHandle.none
					&& texture != pass.failedTexture
					&& ModelPass.castsBySurface(material);
				surfaces[count] = surface ? material : null;
				surfaceKeys[count] = surface ? handle.toInt() : 0;
				var v = count * 4;
				if (values.length < v + 4)
					values.resize(v + 4);
				if (surface) {
					ModelPass.readInstance(material, model);
					var read = ModelPass.instanceFloats;
					for (k in 0...4)
						values[v + k] = read[k];
				} else
					for (k in 0...4)
						values[v + k] = 0;
				var b = count * 6;
				if (boxes.length < b + 6)
					boxes.resize(b + 6);
				boxes[b] = placed.minX;
				boxes[b + 1] = placed.minY;
				boxes[b + 2] = placed.minZ;
				boxes[b + 3] = placed.maxX;
				boxes[b + 4] = placed.maxY;
				boxes[b + 5] = placed.maxZ;
				count++;
			}
		}
		pass.casting = false;
	}

	// A layer drawn: the casters its volume reaches, in order, their records appended, and each run of one mesh, skinned or not, one
	// instanced draw.
	function drawLayer(pass:ModelPass, k:Int):Void {
		var volume = volumes[k];
		var n = 0;
		for (i in 0...count) {
			var c = order[i], b = c * 6;
			box.set(boxes[b], boxes[b + 1], boxes[b + 2], boxes[b + 3], boxes[b + 4], boxes[b + 5]);
			if (volume.intersectsBounds(box))
				reached[n++] = c;
		}
		graphics.beginShadowPass(map, k);
		if (n > 0) {
			var bytes = n * RECORD_BYTES;
			if (bytes > records.length) {
				var size = records.length;
				while (size < bytes)
					size *= 2;
				records = Bytes.alloc(size);
			}
			for (i in 0...n)
				writeRecord(i * RECORD_BYTES, reached[i]);
			var offset = pass.appendBytes(records, bytes);
			var first = 0;
			while (first < n) {
				var lead = reached[first];
				var last = first + 1;
				while (last < n
					&& copies[reached[last]] == copies[lead]
					&& (bones[reached[last]] >= 0) == (bones[lead] >= 0) && surfaceKeys[reached[last]] == surfaceKeys[lead])
					last++;
				drawRun(pass, k, lead, first, last - first, offset);
				first = last;
			}
		}
		graphics.endTargetPass();
	}

	// A run of one mesh drawn into a layer as instances, their records at an offset in the models' pass's stream buffer.
	function drawRun(pass:ModelPass, k:Int, lead:Int, first:Int, instances:Int, offset:Int):Void {
		var copy = copies[lead];
		if (copy.vertexBuffer == 0)
			renderer.useMeshes().upload(copy);
		if (surfaces[lead] != null) {
			// Passed through fields, as hxcpp boxes an integer past 255 passed through a function value.
			runMatrix = matrices[k];
			runApplication = application;
			runLead = lead;
			runFirst = first;
			runInstances = instances;
			runOffset = offset;
			ModelPass.surfaceCasters(this, pass);
			return;
		}
		if (bones[lead] >= 0) {
			var p = useSkinnedProgram();
			writeView(p, matrices[k]);
			skinBuffers[0] = copy.vertexBuffer;
			skinBuffers[1] = pass.buffer;
			skinBuffers[2] = copy.skinBuffer;
			skinOffsets[1] = offset;
			skinTextures[0] = pass.paletteTexture;
			graphics.draw(skinnedPipeline, skinBuffers, skinOffsets, copy.indexBuffer, 0, copy.indexCount, first, instances, skinTextures, skinSamplings,
				p.uniforms);
			Performance.countShadowDraw(copy.indexCount, instances);
			return;
		}
		var p = useProgram();
		writeView(p, matrices[k]);
		drawBuffers[0] = copy.vertexBuffer;
		drawBuffers[1] = pass.buffer;
		offsets[1] = offset;
		graphics.draw(pipeline, drawBuffers, offsets, copy.indexBuffer, 0, copy.indexCount, first, instances, noTextures, noSamplings, p.uniforms);
		Performance.countShadowDraw(copy.indexCount, instances);
	}

	// A caster's record at a byte offset: its world matrix's rows, a tint the casters don't read, its first bone, and its instance
	// values, which only a surface shader's caster reads.
	function writeRecord(at:Int, caster:Int):Void {
		var w = worlds[caster];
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
		r.setInt32(at + 48, -1);
		var bone = bones[caster];
		r.setFloat(at + 52, bone >= 0 ? bone : 0);
		var v = caster * 4, values = this.values;
		r.setFloat(at + ModelPass.INSTANCE_VALUES, values[v]);
		r.setFloat(at + ModelPass.INSTANCE_VALUES + 4, values[v + 1]);
		r.setFloat(at + ModelPass.INSTANCE_VALUES + 8, values[v + 2]);
		r.setFloat(at + ModelPass.INSTANCE_VALUES + 12, values[v + 3]);
	}

	// A layer's view and projection written into a caster's program.
	static function writeView(p:Program, m:Matrix4):Void
		writeMatrix(p.blockOf("viewProjection"), p.offsetOf("viewProjection"), m);

	// The static casters' program and its pipeline, created at the first draw.
	function useProgram():Program {
		if (program == null) {
			program = new Program(graphics, Shader.compile("shaders/caster.vert", "shaders/caster.frag"));
			pipeline = createPipeline(program, false);
		}
		return program;
	}

	// The skinned casters' program and its pipeline, created at the first draw.
	function useSkinnedProgram():Program {
		if (skinnedProgram == null) {
			skinnedProgram = new Program(graphics, Shader.compile("shaders/caster_skinned.vert", "shaders/caster.frag"));
			skinnedPipeline = createPipeline(skinnedProgram, true);
		}
		return skinnedProgram;
	}

	// A caster's pipeline: the mesh's positions and the instances' rows (and a skinned caster's first bone, its mesh's bones and
	// weights), depth tested and written alone, both faces drawn, so an open mesh and a mirrored part cast alike.
	function createPipeline(p:Program, skinned:Bool):Int {
		var s = p.shader;
		var instances:Array<helix.platform.VertexAttribute> = [
			{slot: s.getAttribute("instanceRow0").slot, format: Float4, offset: 0},
			{slot: s.getAttribute("instanceRow1").slot, format: Float4, offset: 16},
			{slot: s.getAttribute("instanceRow2").slot, format: Float4, offset: 32}
		];
		var buffers:Array<helix.platform.VertexBuffer> = [
			{
				stride: GpuMeshes.VERTEX_BYTES,
				instanced: false,
				attributes: [{slot: s.getAttribute("vertexPosition").slot, format: Float3, offset: 0}]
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
			blend: ModelPass.COVER,
			depthTest: LessEqual,
			depthWrite: true,
			cull: None,
			clockwise: false,
			depthOnly: true,
			flip: ViewProjection,
			flipBlockSlot: p.placeOf("viewProjection").blockSlot,
			flipOffset: p.placeOf("viewProjection").offset
		});
	}
}

/** The order of a frame's casters by their indices: those that aren't skinned first, then by surface shader's material, then by mesh,
	so a run of one mesh is one instanced draw. It sorts them when their ranks outgrow a key
	(`ShadowPasses.sortCasters`). */
@:noCompletion
@:allow(helix.gyre)
class CasterOrder extends IndexSort {
	final passes:ShadowPasses;

	function new(passes:ShadowPasses) {
		super();
		this.passes = passes;
	}

	override function before(a:Int, b:Int):Bool {
		var skinnedA = passes.bones[a] >= 0, skinnedB = passes.bones[b] >= 0;
		if (skinnedA != skinnedB)
			return skinnedB;
		var surfaces = passes.surfaceKeys;
		if (surfaces[a] != surfaces[b])
			return surfaces[a] < surfaces[b];
		return passes.meshKeys[a] < passes.meshKeys[b];
	}
}
