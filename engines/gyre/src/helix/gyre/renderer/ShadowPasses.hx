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
	`castsShadows` is set. Each has a layer of one shadow map, drawn before the frame's screen pass and read by every lit draw through
	the lit programs' shadowed twins (`shadows.glsl`), its place in the light table (`SceneLights`). A light retains its layer from frame to
	frame while it casts, and the layer isn't drawn again while the light and the casters it reaches are where they were (`unchanged`): a
	skinned caster, and one drawn by a surface shader's caster, count as moved each frame. The frame's layers share the shadow map's `MOST_MAPS` layers, so a light
	without one left is drawn without shadows, which is logged once. Each layer's casters' map layers, kinds and first views are retained on the layer
	(`SceneLayer3d.shadowCasters`) and read back before its draws (`restore`). A shadow map that grows in a frame is disposed at the next
	frame's start, as an earlier layer's draws read it, and each light's layer is drawn again.

	A directional light's map is one square around the camera's target (the followed node, or the point half the distance ahead of an
	unfollowing camera), `shadowDistance` wide, snapped to the map's texels so shadows don't crawl as the camera moves, reaching back
	toward the light past the square. A spot light's is one perspective view of its cone out to its range, and a point light's six views,
	one for each axis, each a third of the map wide and high. The casters are the opaque parts of the models the walk placed, culled by each map's view, sorted by mesh and drawn
	instanced through depth-only programs (`caster.vert`, `caster_skinned.vert`). A part blended by alpha or added doesn't cast. A model whose
	`castShadowType` is `Blob` casts one ball stretched to the box around its parts, and one with a shadow model (`ShadowModel`) that model's
	parts in place of its own. In a
	frame without an opaque caster, the lights are written without shadows, and the map isn't read. After
	a lost context, the platform creates the map again under its handle, and the next frame's passes draw it.

	Installed by the first `castsShadows = true` (`Light3d`), which sets the lights', the walk's and the models' pass's hooks, so an
	application without a shadow-casting light doesn't link it. Cribbed from helix-raylib's `Shadows` (the fits of the three kinds, a
	point light's faces) and `ShadowSlots`. */
@:noCompletion
@:allow(helix.gyre)
class ShadowPasses {
	// The most lights casting in a layer, and in the frame's layers together: the map's layers.
	static inline final MOST_CASTERS = 16;
	static inline final MOST_MAPS = 32;
	// The most lights casting in a layer drawn through the programs of few shadows, as shadows.glsl's GYRE_SHADOW_FEW.
	static inline final FEW_CASTERS = 4;
	// A point light's views.
	static inline final FACE_VIEWS = 6;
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
	// The same for a point light's face, a third of the map wide.
	static var faceMargin = 1 + 6 / 682;
	// The kinds of a caster, as shadows.glsl reads a caster's.
	static inline final SQUARE = 0;
	static inline final CONE = 1;
	static inline final FACES = 2;
	// A caster record's bytes, as the models' pass's records.
	static inline final RECORD_BYTES = ModelPass.RECORD_BYTES;
	// The blobs' ball's mesh key, which isn't a mesh's handle.
	static inline final BALL_KEY = 0;

	// The casting lights collected this frame, in the tree's order: each one's kind (SQUARE, CONE or FACES), place (3), direction (3),
	// range, outer angle, shadow distance and shadows' strength; the lights themselves, as nodes, since hxcpp retains a type an
	// array names in an application without a light; and how many.
	static inline final CASTER_VALUES = 11;
	static final casters:Array<Float> = [for (_ in 0...MOST_CASTERS * CASTER_VALUES) 0.];
	static final casterLights:Array<Null<helix.gyre.Node3d>> = [for (_ in 0...MOST_CASTERS) null];
	static var casterCount = 0;
	// Whether a light past MOST_CASTERS was logged, and whether one past the map's layers was.
	static var logged = false;
	static var loggedLayers = false;

	// The frame's views: each one's view and projection, both composed, and the volume it covers, created as they are first used; and how many. Each
	// caster's map layer, its kind and its first view, CASTER_PLACES of them; and how many casters have a map.
	static final views:Array<Matrix4> = [];
	static final projections:Array<Matrix4> = [];
	static final matrices:Array<Matrix4> = [];
	static final volumes:Array<Frustum> = [];
	static var viewCount = 0;
	static inline final CASTER_PLACES = 3;
	static final casterPlaces:Array<Int> = [for (_ in 0...MOST_CASTERS * CASTER_PLACES) 0];
	static var castCount = 0;
	// The shadow map the draws of the layer drawn now bind.
	static var drawnMap = 0;
	// The first view of the layer's passes, after the frame's earlier layers'.
	static var firstView = 0;
	// The frame's number, from 1, by which a map layer's last use is known.
	static var frame = 1;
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
			SceneLights.writeFew = writeFew;
			SceneWalk.castShadows = drawPasses;
			SceneWalk.restoreShadows = restore;
			ModelPass.shadowedProgram = shadowedProgram;
			ModelPass.casts = casts;
			ModelPass.receiveShadows = receive;
			ModelPass.needCaster = needCaster;
		}
	}

	// The program a part's shadow is cast through created: its surface shader's own, or the static or the skinned casters'.
	static function needCaster(renderer:Renderer, material:Material3d, skinned:Bool):Void {
		if (ModelPass.surfaceProgram != null && material.shaderHandle != ResourceHandle.none && ModelPass.castsBySurface(material)) {
			var pass = renderer.useModelPass();
			pass.hookKind = ModelPass.CASTER + (skinned ? ModelPass.SKINNED : 0);
			ModelPass.surfaceProgram(pass, material);
		} else if (skinned)
			renderer.useShadows().useSkinnedProgram();
		else
			renderer.useShadows().useProgram();
	}

	// A casting light placed by the walk at its drawn world matrix, its values the lights' last (at SceneLights.lightCount); returns its
	// caster's index plus 1, or 0 past MOST_CASTERS, which is logged once.
	static function collect(light:helix.gyre.Light3d):Int {
		if (casterCount >= MOST_CASTERS) {
			if (!logged) {
				logged = true;
				helix.log.Log.warn('a light\'s castsShadows is set, and it is drawn without shadows: $MOST_CASTERS lights of a layer cast shadows at most',
					"gyre");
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
		casters[c + 10] = light.shadowStrength;
		casterLights[casterCount] = light;
		return ++casterCount;
	}

	// A shadowed twin of a lit program, static or skinned (ModelPass.SKINNED added), mapped or not (ModelPass.MAPPED added), for how many
	// lights cast in the layer (ModelPass.shadows).
	static function shadowedProgram(pass:ModelPass, program:Int):Program {
		var skinned = program & ModelPass.SKINNED != 0,
			mapped = program & ModelPass.MAPPED != 0;
		var shader = switch ModelPass.shadows {
			case ModelPass.ONE_SHADOW:
				if (mapped) skinned ? Shader.compile("shaders/lit_skinned.vert", "shaders/lit_mapped_shadowed.frag",
					{defines: ["GYRE_FEW_SHADOWS", "GYRE_ONE_SHADOW"]}) : Shader.compile("shaders/lit.vert", "shaders/lit_mapped_shadowed.frag",
						{defines: ["GYRE_FEW_SHADOWS", "GYRE_ONE_SHADOW"]}); else skinned ? Shader.compile("shaders/lit_skinned.vert",
					"shaders/lit_shadowed.frag",
					{defines: ["GYRE_FEW_SHADOWS", "GYRE_ONE_SHADOW"]}) : Shader.compile("shaders/lit.vert", "shaders/lit_shadowed.frag",
						{defines: ["GYRE_FEW_SHADOWS", "GYRE_ONE_SHADOW"]});
			case ModelPass.FEW_SHADOWS:
				if (mapped) skinned ? Shader.compile("shaders/lit_skinned.vert", "shaders/lit_mapped_shadowed.frag",
					{defines: ["GYRE_FEW_SHADOWS"]}) : Shader.compile("shaders/lit.vert", "shaders/lit_mapped_shadowed.frag",
						{defines: ["GYRE_FEW_SHADOWS"]}); else skinned ? Shader.compile("shaders/lit_skinned.vert", "shaders/lit_shadowed.frag",
					{defines: ["GYRE_FEW_SHADOWS"]}) : Shader.compile("shaders/lit.vert", "shaders/lit_shadowed.frag", {defines: ["GYRE_FEW_SHADOWS"]});
			default:
				if (mapped) skinned ? Shader.compile("shaders/lit_skinned.vert",
					"shaders/lit_mapped_shadowed.frag") : Shader.compile("shaders/lit.vert",
						"shaders/lit_mapped_shadowed.frag"); else skinned ? Shader.compile("shaders/lit_skinned.vert",
					"shaders/lit_shadowed.frag") : Shader.compile("shaders/lit.vert", "shaders/lit_shadowed.frag");
		}
		return new Program(pass.graphics, shader);
	}

	// The kind of programs lit surfaces are drawn through (ModelPass.shadows) by how many lights cast.
	static function kindOf(casting:Int):Int
		return casting == 0 ? ModelPass.NO_SHADOWS : casting == 1 ? ModelPass.ONE_SHADOW : casting <= FEW_CASTERS ? ModelPass.FEW_SHADOWS : ModelPass.MANY_SHADOWS;

	// A frame started: the views counted from the first again, and a map replaced in the last frame disposed.
	static function startFrame(renderer:Renderer):Void {
		viewCount = 0;
		frame++;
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
			viewCount = 0;
			renderer.starts.push(() -> startFrame(renderer));
		}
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
			kept = layer.shadowCasters = [for (_ in 0...MOST_CASTERS * CASTER_PLACES) 0];
		for (i in 0...castCount * CASTER_PLACES)
			kept[i] = casterPlaces[i];
		layer.shadowCastCount = castCount;
		layer.shadowMap = drawnMap;
	}

	// A layer's casting lights assigned a layer of the map each, as many as there are, their views fitted, and the casters drawn into the
	// layers of those that changed.
	static function castLayer(renderer:Renderer, layer:SceneLayer3d, count:Int):Void {
		application = layer.scene.owner;
		readSettings();
		var camera = layer.camera;
		var cameraWorld = CameraView.world;
		var passes = renderer.useShadows();
		firstView = viewCount;
		for (c in 0...count) {
			var at = c * CASTER_VALUES;
			var kind = Std.int(casters[at]);
			var slot = passes.place(casterLights[c]);
			if (slot < 0) {
				if (!loggedLayers) {
					loggedLayers = true;
					helix.log.Log.warn('a light\'s castsShadows is set, and it is drawn without shadows: $MOST_MAPS lights of a scene\'s layers cast shadows at most',
						"gyre");
				}
				count = c;
				break;
			}
			casterPlaces[c * CASTER_PLACES] = slot;
			casterPlaces[c * CASTER_PLACES + 1] = kind;
			casterPlaces[c * CASTER_PLACES + 2] = viewCount;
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
		if (count == 0 || !passes.draw())
			forgetCasters(0);
		else
			forgetCasters(count);
	}

	// The application's graphics settings' shadow map size and filter read, before a layer's maps are fitted.
	static function readSettings():Void {
		var settings = application.installedGraphicsSettings;
		mapSize = settings != null ? settings.shadowMapSize : 2048;
		margin = 1 + 6 / mapSize;
		faceMargin = 1 + 6 / Std.int(mapSize / 3);
		filter = settings == null ? 1 : settings.shadowFilter == Hard ? 0 : settings.shadowFilter == Soft ? 1 : 2;
	}

	// A layer's shadows read back before its draws in the screen's pass: its casters' places and its
	// map. Its walk collected its casting lights again, so the lights past those drawn are written without shadows.
	static function restore(layer:SceneLayer3d):Void {
		casterCount = 0;
		castCount = layer.shadowCastCount;
		ModelPass.shadows = kindOf(castCount);
		var kept = layer.shadowCasters;
		for (i in 0...castCount * CASTER_PLACES)
			casterPlaces[i] = kept[i];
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
		addView();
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
		addView();
	}

	// A point light's six faces, out to its range: +x, -x, +y, -y, +z and -z, as shadows.glsl selects them.
	static function fitFaces(at:Int):Void {
		var x = casters[at + 1], y = casters[at + 2], z = casters[at + 3];
		var range = casters[at + 7];
		Matrix4.fromPerspective(2 * Math.atan(faceMargin), 1, range * NEAR, range, projection);
		for (face in 0...6) {
			var axis = face >> 1, sign = face & 1 == 0 ? 1 : -1;
			Matrix4.fromLookAt(x, y, z, x + (axis == 0 ? sign : 0), y + (axis == 1 ? sign : 0), z + (axis == 2 ? sign : 0), 0, axis == 1 ? 0 : -1,
				axis == 1 ? sign : 0, view);
			addView();
		}
	}

	// Whether a box is in the volume of one of the layer's views, so it may cast a shadow there.
	static function casts(box:Aabb3d):Bool {
		for (k in firstView...viewCount)
			if (volumes[k].intersectsBounds(box))
				return true;
		return false;
	}

	// A view of the view and the projection fitted.
	static function addView():Void {
		var k = viewCount++;
		if (views.length <= k) {
			views.push(new Matrix4());
			projections.push(new Matrix4());
			matrices.push(new Matrix4());
			volumes.push(new Frustum());
		}
		views[k].copyFrom(view);
		projections[k].copyFrom(projection);
		Matrix4.compose(view, projection, matrices[k]);
		Frustum.fromMatrix(matrices[k], volumes[k]);
	}

	// The layer's shadow map bound to a program a lit draw is drawn through.
	static function receive(pass:ModelPass, p:Program):Void
		p.textures[p.shadowSlot] = castCount > 0 ? drawnMap : 0;

	// The layer's casters written into the light table, as shadows.glsl states them: the rows of a square's or a cone's view and
	// projection, its map layer, its kind and the filter, how much of the map a unit of the world is, and its shadows' strength. Its light's
	// place is written with the light (SceneLights.writeLight).
	static function writeCasters():Void {
		for (c in 0...castCount) {
			var at = (SceneLights.firstCaster + c * SceneLights.CASTER_TEXELS) * 4;
			var slot = casterPlaces[c * CASTER_PLACES],
				kind = casterPlaces[c * CASTER_PLACES + 1];
			var m = matrices[casterPlaces[c * CASTER_PLACES + 2]];
			writeRow(at, m.m0, m.m4, m.m8, m.m12);
			writeRow(at + 4, m.m1, m.m5, m.m9, m.m13);
			writeRow(at + 8, m.m2, m.m6, m.m10, m.m14);
			writeRow(at + 12, m.m3, m.m7, m.m11, m.m15);
			var scale = kind == FACES ? Std.int(mapSize / 3) / (mapSize * faceMargin) : Math.sqrt(m.m0 * m.m0 + m.m4 * m.m4 + m.m8 * m.m8);
			// A cone's cosine squared, under 1, as the fraction.
			var cosine = kind == CONE ? Math.cos(casters[c * CASTER_VALUES + 8]) * .9999 : 0;
			writeRow(at + 16, slot, kind * 4 + filter + cosine * cosine, scale, casters[c * CASTER_VALUES + 10]);
		}
	}

	// The casters' rows and the shadow map's width written into the uniforms of a program of one shadow or few: the light table's texels, from its
	// first caster on.
	static function writeFew(p:Program):Void {
		var place = p.castersPlace,
			from = SceneLights.firstCaster * 4,
			room = ModelPass.shadows == ModelPass.ONE_SHADOW ? 1 : FEW_CASTERS;
		for (k in 0...(castCount < room ? castCount : room) * SceneLights.CASTER_TEXELS * 4)
			place.bytes.setFloat(place.offset + k * 4, SceneLights.floatAt(from + k));
		place.bytes.setFloat(place.offset + room * SceneLights.CASTER_TEXELS * 16, mapSize);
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
	// The map's layers: the light each belongs to, the frame it was last used in, and what was drawn into it, its casters' mesh copies
	// and its values (see record), null once it has to be drawn again.
	final slotLights:Array<Null<helix.gyre.Node3d>> = [];
	final slotFrames:Array<Int> = [];
	final slotCopies:Array<Null<Array<MeshCopy>>> = [];
	final slotValues:Array<Null<Array<Float>>> = [];
	// The layer being drawn's: its casters' mesh copies and values, swapped with the map layer's as it is drawn, and whether each
	// caster stays as it is until it is moved.
	var drawnCopies:Array<MeshCopy> = [];
	var drawnValues:Array<Float> = [];
	var still = true;
	// The first of reached in each of a light's views, with the end of the last.
	final viewStarts:Array<Int> = [for (_ in 0...FACE_VIEWS + 1) 0];
	// The ball the blobs are drawn as, created at the first one, and the matrices that stretch it, by blob.
	var ball:Null<MeshCopy> = null;
	final ballWorlds:Array<Matrix4> = [];
	var ballCount = 0;
	final ballBox = new Aabb3d();
	// The casters' programs, static and skinned, created at their first draws, and each one's pipeline.
	var program:Null<Program> = null;
	var pipeline = 0;
	var skinnedProgram:Null<Program> = null;
	var skinnedPipeline = 0;
	// The frame's casters: each one's mesh copy, world matrix, first bone (-1 for one that isn't skinned), mesh's handle and box in the
	// world (6 values), by its index; and how many. A caster whose material has a surface shader has its material, its material's
	// handle (surfaceKeys, 0 for the others) and its instance values (4 floats), so the shader's caster draws it, cut and moved as the
	// surface is. Only a surface shader that cuts or moves has a caster: another's surfaces count among the others. order is their indices sorted by skinned, then surface, then mesh; reached those a light's views reach, view by view.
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
		renderer.restores.push(forgetDrawn);
	}

	// Each map layer drawn again at its next use: after a lost context, or in a new map.
	function forgetDrawn():Void
		for (slot in 0...slotLights.length)
			slotValues[slot] = null;

	// The map's layer a light casts into this frame: the one it has, one whose light didn't cast in this frame or the last, or a new one;
	// -1 when there are MOST_MAPS already.
	function place(light:helix.gyre.Node3d):Int {
		var slot = slotLights.indexOf(light);
		if (slot < 0) {
			for (k in 0...slotLights.length)
				if (slotFrames[k] < frame - 1) {
					slot = k;
					break;
				}
			if (slot < 0) {
				if (slotLights.length >= MOST_MAPS)
					return -1;
				slot = slotLights.length;
				slotCopies.push([]);
			}
			slotLights[slot] = light;
			slotValues[slot] = null;
		}
		slotFrames[slot] = frame;
		return slot;
	}

	// The layer's casters gathered from the models the walk placed, then each casting light's map layer drawn, unless what it contains is
	// unchanged; returns false when there isn't a caster, and the map isn't drawn.
	function draw():Bool {
		var pass = renderer.useModelPass();
		gather(pass);
		if (count == 0)
			return false;
		if (ModelPass.uploadBones != null)
			ModelPass.uploadBones(pass);
		if (map == 0 || mapLayers < slotLights.length || drawnSize != mapSize) {
			if (map != 0)
				retired.push(map);
			mapLayers = slotLights.length;
			drawnSize = mapSize;
			map = graphics.createShadowMap(mapSize, mapLayers);
			forgetDrawn();
		}
		order.resize(count);
		for (i in 0...count)
			order[i] = i;
		sortCasters(pass);
		for (c in 0...castCount)
			drawLight(pass, c);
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
				meshBits = KeySort.bitsFor(meshes.count + 1);
			var bits = 1 + materialBits + meshBits;
			materials.changed = meshes.changed = false;
			for (k in 0...count) {
				var caster = order[k];
				var surfaceKey = surfaceKeys[caster];
				var surface = surfaceKey == 0 ? 0 : 1 + materials.rankOf(surfaceKey);
				var skinned = bones[caster] >= 0 ? 1 : 0;
				keys[k] = ((skinned << materialBits | surface) << meshBits) | (meshKeys[caster] == BALL_KEY ? 0 : 1 + meshes.rankOf(meshKeys[caster]));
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
		count = ballCount = 0;
		pass.casting = true;
		for (m in 0...ModelPass.modelCount) {
			var model = ModelPass.models[m], world = ModelPass.worlds[m];
			if (model.castShadowType == None)
				continue;
			var blob = model.castShadowType == Blob;
			if (blob)
				ballBox.makeEmpty();
			// The model whose meshes cast: its shadow model (Model3d.shadowModelHandle), or itself.
			var caster = blob || model.shadowModel == null ? model : model.shadowModel.casterFor(model);
			var own = caster == model;
			var shared = caster.materialHandle;
			var parts = caster.meshes;
			var posed = caster.posing != null && ModelPass.poseModel != null;
			if (posed)
				ModelPass.poseModel(pass, caster, world, null);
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
				// The texture the screen's pass draws the part with: 0 while it loads, and the failed texture's part in its bind pose. A shadow
				// model isn't drawn on the screen, so its texture matters to its surface shader alone.
				var texture = pass.resolve(material, application);
				if (texture == 0 && (own || material.shaderHandle != ResourceHandle.none))
					continue;
				var failed = texture != 0 && texture == pass.failedTexture;
				var partWorld = world, bone = -1;
				if (!posed && caster.placer != null) {
					partWorld = caster.placer.place(index, world, true);
					if (partWorld == null)
						continue;
				}
				var placed:Aabb3d;
				if (posed) {
					var kind = pass.poseKinds[index];
					if (kind & ModelPass.COVERED != 0 && pass.coarse == ModelPass.COARSE_OUTSIDE)
						continue;
					var placing = kind & ModelPass.PLACING;
					partWorld = pass.poseWorlds[index];
					bone = pass.poseBones[index];
					if (failed && own && placing >= ModelPass.PLACED_RIGID) {
						bone = -1;
						partWorld = world;
						placed = pass.placeBox(copy.bounds, world);
					} else
						// A covered part by its model's box, which contains its own.
						placed = kind & ModelPass.COVERED != 0
							&& pass.coarse == ModelPass.COARSE_INSIDE ? pass.coarseBox : pass.placePosed(caster, copy, placing, partWorld, world, index);
				} else
					placed = pass.placeBox(copy.bounds, partWorld);
				if (blob) {
					ballBox.union(placed, ballBox);
					continue;
				}
				copies[count] = copy;
				worlds[count] = partWorld;
				bones[count] = bone;
				meshKeys[count] = part.meshHandle.toInt();
				var surface = ModelPass.surfaceProgram != null
					&& material.shaderHandle != ResourceHandle.none
					&& !failed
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
				addBox(placed);
			}
			if (blob && ballBox.minX <= ballBox.maxX)
				addBall();
		}
		pass.casting = false;
	}

	// A caster's box recorded, and the caster counted.
	function addBox(placed:Aabb3d):Void {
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

	// A model's blob added as a caster: a ball stretched to the box around its parts, ballBox, as wide one way as the other, so it doesn't change as the
	// model turns.
	function addBall():Void {
		if (ball == null) {
			var mesh = helix.geometry.MeshData.fromSphere(.5, 12, 8);
			ball = new MeshCopy(mesh, new Aabb3d().set(-.5, -.5, -.5, .5, .5, .5));
			renderer.restores.push(() -> ball = null);
		}
		if (ballWorlds.length <= ballCount)
			ballWorlds.push(new Matrix4());
		var box = ballBox, world = ballWorlds[ballCount++];
		var width = (box.maxX - box.minX + box.maxZ - box.minZ) / 2;
		world.m0 = world.m10 = width;
		world.m5 = box.maxY - box.minY;
		world.m12 = (box.minX + box.maxX) / 2;
		world.m13 = (box.minY + box.maxY) / 2;
		world.m14 = (box.minZ + box.maxZ) / 2;
		copies[count] = ball;
		worlds[count] = world;
		bones[count] = -1;
		meshKeys[count] = BALL_KEY;
		surfaces[count] = null;
		surfaceKeys[count] = 0;
		var v = count * 4;
		if (values.length < v + 4)
			values.resize(v + 4);
		for (k in 0...4)
			values[v + k] = 0;
		box.minX = world.m12 - width / 2;
		box.maxX = world.m12 + width / 2;
		box.minZ = world.m14 - width / 2;
		box.maxZ = world.m14 + width / 2;
		addBox(box);
	}

	// A casting light's map layer drawn, by the light's index: the casters each of its views reaches, in order, their records appended, and
	// each run of one mesh, skinned or not, one instanced draw. What the layer contains is left as it is when the light and the casters are where
	// they were.
	function drawLight(pass:ModelPass, light:Int):Void {
		var slot = casterPlaces[light * CASTER_PLACES],
			kind = casterPlaces[light * CASTER_PLACES + 1],
			first = casterPlaces[light * CASTER_PLACES + 2];
		var viewed = kind == FACES ? FACE_VIEWS : 1;
		var at = light * CASTER_VALUES;
		var x = casters[at + 1],
			y = casters[at + 2],
			z = casters[at + 3],
			range = casters[at + 7];
		var n = 0;
		for (v in 0...viewed) {
			viewStarts[v] = n;
			var volume = volumes[first + v];
			for (i in 0...count) {
				var c = order[i], b = c * 6;
				// A placed light's range first, as most casters are out of it.
				if (kind != SQUARE
					&& (boxes[b] > x + range || boxes[b + 3] < x - range || boxes[b + 1] > y + range || boxes[b + 4] < y - range
						|| boxes[b + 2] > z + range || boxes[b + 5] < z - range))
					continue;
				box.set(boxes[b], boxes[b + 1], boxes[b + 2], boxes[b + 3], boxes[b + 4], boxes[b + 5]);
				if (volume.intersectsBounds(box))
					reached[n++] = c;
			}
		}
		viewStarts[viewed] = n;
		record(first, viewed);
		if (still && unchanged(slot))
			return;
		var copiesBefore = slotCopies[slot], valuesBefore = slotValues[slot];
		slotCopies[slot] = drawnCopies;
		slotValues[slot] = still ? drawnValues : null;
		drawnCopies = copiesBefore;
		if (still)
			drawnValues = valuesBefore != null ? valuesBefore : [];
		graphics.beginShadowPass(map, slot);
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
			var tile = Std.int(mapSize / 3);
			for (v in 0...viewed) {
				var from = viewStarts[v], to = viewStarts[v + 1];
				if (from == to)
					continue;
				if (kind == FACES)
					graphics.applyViewport(v % 3 * tile, Std.int(v / 3) * tile, tile, tile);
				while (from < to) {
					var lead = reached[from];
					var last = from + 1;
					while (last < to
						&& copies[reached[last]] == copies[lead]
						&& (bones[reached[last]] >= 0) == (bones[lead] >= 0) && surfaceKeys[reached[last]] == surfaceKeys[lead])
						last++;
					drawRun(pass, first + v, lead, from, last - from, offset);
					from = last;
				}
			}
		}
		graphics.endTargetPass();
	}

	// What a light's map layer is about to contain recorded in drawnCopies and drawnValues: its first view and projection, where each view's
	// casters start, and each caster's mesh and world matrix; and whether each caster is still (still): a skinned one, or one a surface shader
	// draws, isn't.
	function record(first:Int, viewed:Int):Void {
		var into = drawnValues, m = matrices[first], n = viewStarts[viewed];
		still = true;
		into.resize(16 + FACE_VIEWS + 1 + n * 12);
		into[0] = m.m0;
		into[1] = m.m1;
		into[2] = m.m2;
		into[3] = m.m3;
		into[4] = m.m4;
		into[5] = m.m5;
		into[6] = m.m6;
		into[7] = m.m7;
		into[8] = m.m8;
		into[9] = m.m9;
		into[10] = m.m10;
		into[11] = m.m11;
		into[12] = m.m12;
		into[13] = m.m13;
		into[14] = m.m14;
		into[15] = m.m15;
		for (v in 0...FACE_VIEWS + 1)
			into[16 + v] = v <= viewed ? viewStarts[v] : 0;
		drawnCopies.resize(n);
		for (i in 0...n) {
			var c = reached[i];
			if (bones[c] >= 0 || surfaces[c] != null)
				still = false;
			drawnCopies[i] = copies[c];
			var w = worlds[c], at = 16 + FACE_VIEWS + 1 + i * 12;
			into[at] = w.m0;
			into[at + 1] = w.m1;
			into[at + 2] = w.m2;
			into[at + 3] = w.m4;
			into[at + 4] = w.m5;
			into[at + 5] = w.m6;
			into[at + 6] = w.m8;
			into[at + 7] = w.m9;
			into[at + 8] = w.m10;
			into[at + 9] = w.m12;
			into[at + 10] = w.m13;
			into[at + 11] = w.m14;
		}
	}

	// Whether a map layer contains what record recorded.
	function unchanged(slot:Int):Bool {
		var before = slotValues[slot];
		if (before == null || before.length != drawnValues.length)
			return false;
		for (i in 0...drawnValues.length)
			if (before[i] != drawnValues[i])
				return false;
		var copies = slotCopies[slot];
		for (i in 0...drawnCopies.length)
			if (copies[i] != drawnCopies[i])
				return false;
		return true;
	}

	// A run of one mesh drawn through a view as instances, their records at an offset in the models' pass's stream buffer.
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
			if (skinnedPipeline == 0)
				skinnedPipeline = createPipeline(p, true);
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
		if (pipeline == 0)
			pipeline = createPipeline(p, false);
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

	// The static casters' program, created at the first draw. Its pipeline, which waits for it, is created by drawRun.
	function useProgram():Program {
		if (program == null) {
			program = new Program(graphics, Shader.compile("shaders/caster.vert", "shaders/caster.frag"));
		}
		return program;
	}

	// The skinned casters' program, created at the first draw. Its pipeline, which waits for it, is created by drawRun.
	function useSkinnedProgram():Program {
		if (skinnedProgram == null) {
			skinnedProgram = new Program(graphics, Shader.compile("shaders/caster_skinned.vert", "shaders/caster.frag"));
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
			blend: helix.platform.Blend.OPAQUE,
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
