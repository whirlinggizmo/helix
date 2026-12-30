package helix.gyre.renderer;

import helix.geometry.Aabb3d;
import helix.math.Matrix4;
import helix.services.shaders.Shader;

/** The decals (`Decal3d`): the walk collects each visible one at its drawn world matrix, in the tree's order. As a layer's models are
	drawn, the decals outside the camera's frustum are left out, and each opaque lit part of a model is assigned the decals whose boxes reach
	its own and whose masks include the model, by the graphics settings' `decalQuality`:

	- `Full`: the last 8 of them, as a set the part's run is drawn with, through a program that lays them on the surface before it is lit
	  (`decals.glsl`): Gyre's own (`lit_decals.frag`) or the surface shader's. The parts of one mesh, one material and one set of decals next
	  to each other in the order are one draw. The pictures are layers of one texture array (`DecalPictures`).
	- `Simple`: the decal's triangles are cut from the parts under it and drawn over them (`DecalCuts`).

	Installed by the first `Decal3d`, so an application without decals doesn't link it. */
@:noCompletion
@:allow(helix.gyre)
class Decals {
	// The most decals a part is drawn with, as decals.glsl's GYRE_DECALS_MOST, and a decal's floats there.
	static inline final MOST = 8;
	static inline final VALUES = 24;

	// The decals the walk placed this frame, and each one's drawn world matrix.
	static final decals:Array<helix.gyre.Decal3d> = [];
	static final worlds:Array<Matrix4> = [];
	static var decalCount = 0;

	// Installs the decals' collection in the walk and their draws in the models' pass, called by each decal as it is created.
	static function install():Void {
		if (SceneWalk.collectDecal == null) {
			ModelPass.install();
			SceneWalk.collectDecal = collect;
			ModelPass.beginDecals = begin;
			ModelPass.layDecals = lay;
			ModelPass.decaledProgram = decaledProgram;
			ModelPass.writeDecals = write;
			ModelPass.drawDecals = end;
			SceneWalk.forgets.push(forget);
		}
	}

	// The decals' own programs created at the quality set. Returns whether the surfaces' programs lay the decals.
	static function needDecals(renderer:Renderer, need:LayerNeeds):Bool {
		var settings = need.application.installedGraphicsSettings;
		var quality:helix.gyre.DecalQuality = settings == null ? Full : settings.decalQuality;
		if (quality == None)
			return false;
		var own = renderer.installedDecals;
		if (own == null)
			own = renderer.installedDecals = new Decals(renderer.useModelPass());
		if (quality == Simple) {
			own.cuts.useProgram();
			return false;
		}
		own.pictures.useProgram();
		return true;
	}

	// A decal placed by the walk, at its drawn world matrix.
	static function collect(node:helix.gyre.Node3d, world:Matrix4):Void {
		decals[decalCount] = cast node;
		worlds[decalCount] = world;
		decalCount++;
	}

	// The decals forgotten after the layer's draws, or as a walk that isn't drawn is replaced.
	static function forget():Void {
		for (i in 0...decalCount) {
			decals[i] = null;
			worlds[i] = null;
		}
		decalCount = 0;
	}

	static function begin(pass:ModelPass, layer:SceneLayer3d):Void {
		var own = pass.renderer.installedDecals;
		if (own == null) {
			if (decalCount == 0)
				return;
			own = pass.renderer.installedDecals = new Decals(pass);
		}
		own.beginLayer(layer);
	}

	static function lay(pass:ModelPass):Void {
		var own = pass.renderer.installedDecals;
		if (own != null && own.shownCount > 0)
			own.layPart(pass.hookPart);
	}

	static function end(pass:ModelPass, layer:SceneLayer3d):Void {
		var own = pass.renderer.installedDecals;
		if (own != null && own.shownCount > 0 && own.simple)
			own.cuts.draw(own, layer.scene.owner);
		forget();
	}

	static function decaledProgram(pass:ModelPass, skinned:Bool):Program
		return pass.renderer.installedDecals.useProgram(skinned);

	static function write(pass:ModelPass, p:Program):Void
		pass.renderer.installedDecals.writeSet(p, pass.hookPart);

	final pass:ModelPass;
	// The decaled programs, static and skinned, created at their first draws.
	final programs:Array<Null<Program>> = [null, null];
	final pictures:DecalPictures;
	final cuts:DecalCuts;
	// The layer's decals drawn, in the tree's order: each one, the matrix from its box (-0.5 to 0.5 along each axis) into the world, its box
	// in the world, and its values in decals.glsl; their count; and every mask together, which most models without decals fail.
	final shown:Array<Null<helix.gyre.Decal3d>> = [];
	final boxWorlds:Array<Matrix4> = [];
	final boxes:Array<Aabb3d> = [];
	final values:Array<Float> = [];
	var shownCount = 0;
	var masks = 0;
	// Whether the layer's decals are drawn by DecalCuts.
	var simple = false;
	// The layer's sets of decals, counted from 1: each one's count, and its MOST decals, by their index in shown.
	final setCounts:Array<Int> = [0];
	final setDecals:Array<Int> = [for (_ in 0...MOST) 0];
	var setCount = 0;
	// The decals of the part being laid.
	final found:Array<Int> = [for (_ in 0...MOST) 0];
	final inverse = new Matrix4();

	function new(pass:ModelPass) {
		this.pass = pass;
		pictures = new DecalPictures(pass);
		cuts = new DecalCuts(pass);
	}

	// The layer's decals computed: those in the camera's frustum whose picture is ready.
	function beginLayer(layer:SceneLayer3d):Void {
		for (i in 0...shownCount)
			shown[i] = null;
		shownCount = setCount = masks = 0;
		var application = layer.scene.owner,
			frustum = layer.camera.drawnFrustum;
		var settings = application.installedGraphicsSettings;
		var quality:helix.gyre.DecalQuality = settings == null ? Full : settings.decalQuality;
		simple = quality == Simple;
		if (quality == None)
			return;
		pass.useSurfaceTextures(application);
		for (i in 0...decalCount) {
			var decal = decals[i];
			if (!decal.imageHandle.ready || decal.tint >>> 24 == 0)
				continue;
			var n = shownCount;
			if (n == boxWorlds.length) {
				boxWorlds.push(new Matrix4());
				boxes.push(new Aabb3d());
			}
			var m = place(worlds[i], decal.width, decal.depth, decal.height, boxWorlds[n]);
			var box = boxes[n].makeEmpty();
			Model3d.addCorners(-.5, -.5, -.5, .5, .5, .5, m, box);
			if (!frustum.intersectsBounds(box))
				continue;
			// A box without a size doesn't contain a surface.
			if (m.invert(inverse) == null)
				continue;
			if (!simple) {
				var layerIndex = pictures.layerOf(decal.imageHandle);
				if (layerIndex < 0)
					continue;
				writeValues(n * VALUES, decal, layerIndex);
			}
			shown[n] = decal;
			masks |= decal.decalMask;
			shownCount = n + 1;
		}
		if (simple)
			cuts.begin();
	}

	// A decal's box's matrix into the world: its world matrix with its size.
	static function place(w:Matrix4, x:Float, y:Float, z:Float, m:Matrix4):Matrix4 {
		m.m0 = w.m0 * x;
		m.m1 = w.m1 * x;
		m.m2 = w.m2 * x;
		m.m3 = 0;
		m.m4 = w.m4 * y;
		m.m5 = w.m5 * y;
		m.m6 = w.m6 * y;
		m.m7 = 0;
		m.m8 = w.m8 * z;
		m.m9 = w.m9 * z;
		m.m10 = w.m10 * z;
		m.m11 = 0;
		m.m12 = w.m12;
		m.m13 = w.m13;
		m.m14 = w.m14;
		m.m15 = 1;
		return m;
	}

	// A decal's values as decals.glsl reads them, inverse the matrix from the world into its box.
	function writeValues(at:Int, decal:helix.gyre.Decal3d, layerIndex:Int):Void {
		var m = inverse, v = values;
		if (v.length < at + VALUES)
			v.resize(at + VALUES);
		v[at] = m.m0;
		v[at + 1] = m.m4;
		v[at + 2] = m.m8;
		v[at + 3] = m.m12;
		v[at + 4] = m.m1;
		v[at + 5] = m.m5;
		v[at + 6] = m.m9;
		v[at + 7] = m.m13;
		v[at + 8] = m.m2;
		v[at + 9] = m.m6;
		v[at + 10] = m.m10;
		v[at + 11] = m.m14;
		var normal = decal.normalImageHandle;
		v[at + 12] = layerIndex;
		v[at + 13] = normal != ResourceHandle.none && normal.ready ? pictures.layerOf(normal) : -1;
		v[at + 14] = decal.roughness == null ? -1 : decal.roughness;
		v[at + 15] = 0;
		var tint = decal.tint, glow = decal.emissive;
		v[at + 16] = ModelPass.linear((tint >> 16) & 0xff);
		v[at + 17] = ModelPass.linear((tint >> 8) & 0xff);
		v[at + 18] = ModelPass.linear(tint & 0xff);
		v[at + 19] = (tint >>> 24) / 255;
		v[at + 20] = ModelPass.linear((glow >> 16) & 0xff);
		v[at + 21] = ModelPass.linear((glow >> 8) & 0xff);
		v[at + 22] = ModelPass.linear(glow & 0xff);
		v[at + 23] = 0;
	}

	// The decals that reach a part of the models' pass found: at Full, the last of them its set, and at Simple, the part one to cut each
	// from.
	function layPart(part:Int):Void {
		var layers = pass.partModels[part].decalLayers;
		if (layers & masks == 0)
			return;
		var b = part * 6, bounds = pass.partBoxes;
		var minX = bounds[b],
			minY = bounds[b + 1],
			minZ = bounds[b + 2],
			maxX = bounds[b + 3],
			maxY = bounds[b + 4],
			maxZ = bounds[b + 5];
		var count = 0, i = shownCount;
		while (i-- > 0) {
			var box = boxes[i];
			if (box.maxX < minX || box.minX > maxX || box.maxZ < minZ || box.minZ > maxZ || box.maxY < minY || box.minY > maxY
				|| shown[i].decalMask & layers == 0)
				continue;
			if (simple) {
				cuts.addPart(i, part);
				continue;
			}
			found[count++] = i;
			if (count == MOST)
				break;
		}
		if (count > 0)
			pass.partDecals[part] = setOf(count);
	}

	// The set of the decals found, counted from 1, the layer's own of the same decals when there is one. Found last first, and stored in the
	// tree's order.
	function setOf(count:Int):Int {
		for (s in 1...setCount + 1) {
			if (setCounts[s] != count)
				continue;
			var same = true;
			for (k in 0...count)
				if (setDecals[s * MOST + k] != found[count - 1 - k]) {
					same = false;
					break;
				}
			if (same)
				return s;
		}
		var set = ++setCount;
		setCounts[set] = count;
		for (k in 0...MOST)
			setDecals[set * MOST + k] = k < count ? found[count - 1 - k] : 0;
		return set;
	}

	// A set of decals written into a program that lays them on the surface, and the pictures bound.
	function writeSet(p:Program, set:Int):Void {
		p.textures[p.decalSlot] = pictures.texture;
		var count = setCounts[set];
		ModelPass.writeVector(p, "gyreDecalCount", count, 0, 0);
		var block = p.blockOf("gyreDecals"), at = p.offsetOf("gyreDecals");
		for (k in 0...count) {
			var from = setDecals[set * MOST + k] * VALUES;
			for (f in 0...VALUES)
				block.setFloat(at + (k * VALUES + f) * 4, values[from + f]);
		}
	}

	function useProgram(skinned:Bool):Program {
		var index = skinned ? 1 : 0;
		var p = programs[index];
		if (p == null) {
			p = programs[index] = new Program(pass.graphics,
				skinned ? Shader.compile("shaders/lit_skinned.vert",
					"shaders/lit_decals.frag") : Shader.compile("shaders/lit.vert", "shaders/lit_decals.frag"));
			p.findSlots();
		}
		return p;
	}
}
