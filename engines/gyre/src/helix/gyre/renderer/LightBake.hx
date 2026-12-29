package helix.gyre.renderer;

import haxe.io.Bytes;
import helix.gyre.LightVolume3d;
import helix.gyre.PointLight3d;
import helix.gyre.SpotLight3d;
import helix.math.Matrix4;

/** One bake of a light volume, computed in parts (`compute`): the layer's baked lights as it is created, and the triangles that block them once its
	models have loaded, the triangles placed in a tree of boxes, then each cell's light summed over the lights that reach it, a ray to each,
	then the cells inside walls filled from those beside them, and the texture's bytes written, two texels a cell as `lights.glsl` reads
	them. */
@:noCompletion
@:allow(helix.gyre)
class LightBake {
	// The most triangles a box of the tree isn't divided under, and how deep it is divided.
	static inline final LEAF = 4;
	static inline final DEEPEST = 60;
	// The share of a cell from the light within which a triangle doesn't block it: the lamp around it.
	static inline final LAMP = .5;
	// The most texels along a side of the texture.
	static inline final MOST_TEXELS = 4096;
	// A light's values: its place, its color, its range, the direction it shines, and its cosines (a point light's below -1).
	static inline final LIGHT_VALUES = 12;
	// What a ray toward a light meets first.
	static inline final CLEAR = 0;
	static inline final FRONT = 1;
	static inline final BACK = 2;

	final volume:LightVolume3d;
	final layer:SceneLayer3d;
	final application:Application;
	final completed:Null<Void->Void>;
	// The box, in the world, and the lights in it.
	final lowX:Float;
	final lowY:Float;
	final lowZ:Float;
	final highX:Float;
	final highY:Float;
	final highZ:Float;
	final lights:Array<helix.gyre.Light3d> = [];
	// The texture: its size, how many slices are in a row, and its bytes, null until the bake is done.
	final width:Int;
	final height:Int;
	final tiles:Int;
	final tileRows:Int;
	var texels:Null<Bytes> = null;

	final lightValues:Array<Float> = [];
	// The triangles' corner and two edges from it, 9 numbers each; the tree's order of them; and its boxes, 6 numbers each, with each one's first
	// triangle in the order and its count, or its first child and 0, the second following the first.
	var triangles:Array<Float> = [];
	var order:Array<Int> = [];
	var boxes:Array<Float> = [];
	var firsts:Array<Int> = [];
	var counts:Array<Int> = [];
	// The boxes still to divide, and how deep each is.
	final dividing:Array<Int> = [];
	final depths:Array<Int> = [];
	// Each cell's 6 sums, and whether it is inside a wall: most of the lights in range of it are behind the back of a triangle.
	var sums:Array<Float> = [];
	var buried:Array<Bool> = [];
	var cell = 0;
	var stage = 0;

	function new(volume:LightVolume3d, layer:SceneLayer3d, completed:Null<Void->Void>) {
		this.volume = volume;
		this.layer = layer;
		this.completed = completed;
		application = layer.scene.owner;
		var middle = volume.computeWorldPosition(), size = volume.cellSize;
		lowX = middle.x - volume.across * size / 2;
		lowY = middle.y - volume.up * size / 2;
		lowZ = middle.z - volume.deep * size / 2;
		highX = lowX + volume.across * size;
		highY = lowY + volume.up * size;
		highZ = lowZ + volume.deep * size;
		// About as wide as high, within a side's most.
		var across = Math.ceil(Math.sqrt(2 * volume.up * volume.deep / volume.across)),
			most = Std.int(MOST_TEXELS / volume.across);
		tiles = across > most ? most : across > volume.up ? volume.up : across;
		tileRows = Math.ceil(volume.up / tiles);
		width = tiles * volume.across;
		height = 2 * tileRows * volume.deep;
		visit(layer.root, null, false);
	}

	// The bake computed until a time; returns whether it is done.
	function compute(until:Float):Bool {
		while (true) {
			switch stage {
				case 0:
					if (isLoading(layer.root))
						return false;
					gather();
				case 1:
					if (dividing.length > 0) {
						divide();
						stage--;
					}
				case 2:
					if (cell < buried.length) {
						sum(cell++);
						stage--;
					}
				case 3:
					fill();
					fill();
				case 4:
					write();
				default:
					return true;
			}
			stage++;
			if (stage < 5 && haxe.Timer.stamp() >= until)
				return false;
		}
	}

	// Whether a visible model under a node is loading, or a material or a mesh of it is.
	static function isLoading(node:Node3d):Bool {
		if (!node.visible)
			return false;
		if (node.drawsMeshes) {
			var model:Model3d = cast node;
			if (waits(model.modelHandle) || waits(model.materialHandle))
				return true;
			for (part in model.meshes)
				if (part.visible && (waits(part.meshHandle) || model.materialHandle == ResourceHandle.none && waits(part.materialHandle)))
					return true;
		}
		for (child in node.children)
			if (isLoading(child))
				return true;
		return false;
	}

	static function waits<T>(handle:ResourceHandle<T>):Bool
		return handle != ResourceHandle.none && !handle.ready && !handle.failed;

	// The triangles gathered.
	function gather():Void {
		visit(layer.root, null, true);
		var cells = volume.across * volume.up * volume.deep;
		sums = [for (_ in 0...cells * 6) 0.];
		buried = [for (_ in 0...cells) false];
		var count = Std.int(triangles.length / 9);
		order = [for (i in 0...count) i];
		if (count > 0) {
			addBox(0, count);
			dividing.push(0);
			depths.push(0);
		}
	}

	// The visible nodes under a node visited, for the models' triangles or for the lights.
	function visit(node:Node3d, parent:Null<Matrix4>, models:Bool):Void {
		if (!node.visible)
			return;
		var world = node.transform.toMatrix();
		if (parent != null)
			Matrix4.compose(world, parent, world);
		if (models && node.drawsMeshes)
			addModel(cast node, world);
		if (!models && (node.lightKind == SceneLights.POINT || node.lightKind == SceneLights.SPOT))
			addLight(cast node, world);
		for (child in node.children)
			visit(child, world, models);
	}

	// A light added, when its range reaches the box.
	function addLight(light:helix.gyre.Light3d, world:Matrix4):Void {
		if (!light.baked || light.lightMask != -1)
			return;
		var spot = light.lightKind == SceneLights.SPOT;
		var range = spot ? (cast light : SpotLight3d).range : (cast light : PointLight3d).range;
		var x = world.m12, y = world.m13, z = world.m14;
		var dx = outside(x, lowX, highX),
			dy = outside(y, lowY, highY),
			dz = outside(z, lowZ, highZ);
		if (dx * dx + dy * dy + dz * dz >= range * range)
			return;
		lights.push(light);
		var color = [0., 0, 0];
		SceneLights.addColor(light.color, light.intensity, color, 0);
		var fx = -world.m8, fy = -world.m9, fz = -world.m10;
		var length = Math.sqrt(fx * fx + fy * fy + fz * fz);
		if (length <= 0)
			length = 1;
		var inner = spot ? Math.cos((cast light : SpotLight3d).innerAngle) : -2.,
			outer = spot ? Math.cos((cast light : SpotLight3d).outerAngle) : -3.;
		for (value in [
			x,
			y,
			z,
			color[0],
			color[1],
			color[2],
			range,
			fx / length,
			fy / length,
			fz / length,
			inner,
			outer
		])
			lightValues.push(value);
	}

	static inline function outside(value:Float, least:Float, most:Float):Float
		return value < least ? least - value : value > most ? value - most : 0;

	// A model's opaque triangles that may be between a light and the box added, in the world.
	function addModel(model:Model3d, world:Matrix4):Void {
		if (model.castShadowType != Mesh || model.posing != null)
			return;
		var meshes = model.meshes;
		for (index in 0...meshes.length) {
			var part = meshes[index];
			if (!part.visible)
				continue;
			var material = (model.materialHandle != ResourceHandle.none ? model.materialHandle : part.materialHandle).resource;
			var data = part.meshHandle.resource;
			if (material == null || data == null || material.blendState > ModelPass.OPAQUE || data.jointIndices != null)
				continue;
			var placed = model.placer != null ? model.placer.place(index, world, false) : world;
			if (placed != null)
				addTriangles(data, placed);
		}
	}

	function addTriangles(data:helix.geometry.MeshData, w:Matrix4):Void {
		var positions = data.positions, indices = data.indices;
		var mirrored = ModelPass.mirrors(w);
		var corners = [0., 0, 0, 0, 0, 0, 0, 0, 0];
		for (t in 0...data.triangleCount) {
			for (c in 0...3) {
				var k = mirrored && c > 0 ? 3 - c : c;
				var v = (indices != null ? indices[t * 3 + k] : t * 3 + k) * 3;
				var x = positions[v],
					y = positions[v + 1],
					z = positions[v + 2];
				corners[c * 3] = w.m0 * x + w.m4 * y + w.m8 * z + w.m12;
				corners[c * 3 + 1] = w.m1 * x + w.m5 * y + w.m9 * z + w.m13;
				corners[c * 3 + 2] = w.m2 * x + w.m6 * y + w.m10 * z + w.m14;
			}
			for (k in 0...9)
				triangles.push(k < 3 ? corners[k] : corners[k] - corners[k % 3]);
		}
	}

	// A box of the tree around some of the order's triangles added.
	function addBox(first:Int, count:Int):Void {
		var x0 = Math.POSITIVE_INFINITY, y0 = x0, z0 = x0, x1 = -x0, y1 = x1, z1 = x1;
		for (i in first...first + count) {
			var t = order[i] * 9;
			for (c in 0...3) {
				var x = triangles[t],
					y = triangles[t + 1],
					z = triangles[t + 2];
				if (c > 0) {
					x += triangles[t + c * 3];
					y += triangles[t + c * 3 + 1];
					z += triangles[t + c * 3 + 2];
				}
				if (x < x0)
					x0 = x;
				if (y < y0)
					y0 = y;
				if (z < z0)
					z0 = z;
				if (x > x1)
					x1 = x;
				if (y > y1)
					y1 = y;
				if (z > z1)
					z1 = z;
			}
		}
		boxes.push(x0);
		boxes.push(y0);
		boxes.push(z0);
		boxes.push(x1);
		boxes.push(y1);
		boxes.push(z1);
		firsts.push(first);
		counts.push(count);
	}

	// The middle of a triangle along an axis, times 3.
	inline function middle(triangle:Int, axis:Int):Float {
		var t = triangle * 9 + axis;
		return 3 * triangles[t] + triangles[t + 3] + triangles[t + 6];
	}

	// A box divided in two across the axis its triangles' middles are spread along the most, half way.
	function divide():Void {
		var box = dividing.pop(), depth = depths.pop();
		var first = firsts[box], count = counts[box], end = first + count;
		if (count <= LEAF || depth >= DEEPEST)
			return;
		var axis = 0, widest = -1., half = 0.;
		for (a in 0...3) {
			var least = Math.POSITIVE_INFINITY, most = Math.NEGATIVE_INFINITY;
			for (i in first...end) {
				var m = middle(order[i], a);
				if (m < least)
					least = m;
				if (m > most)
					most = m;
			}
			if (most - least > widest) {
				widest = most - least;
				axis = a;
				half = (least + most) / 2;
			}
		}
		if (widest <= 0)
			return;
		var i = first, j = end - 1;
		while (i <= j) {
			if (middle(order[i], axis) < half)
				i++;
			else {
				var other = order[i];
				order[i] = order[j];
				order[j--] = other;
			}
		}
		if (i == first || i == end)
			return;
		var child = firsts.length;
		addBox(first, i - first);
		addBox(i, end - i);
		firsts[box] = child;
		counts[box] = 0;
		for (k in 0...2) {
			dividing.push(child + k);
			depths.push(depth + 1);
		}
	}

	// A cell's light summed at its middle.
	function sum(cell:Int):Void {
		var x = cell % volume.across, rest = Std.int(cell / volume.across);
		var z = rest % volume.deep, y = Std.int(rest / volume.deep);
		var size = volume.cellSize, at = cell * 6;
		var px = lowX + (x + .5) * size,
			py = lowY + (y + .5) * size,
			pz = lowZ + (z + .5) * size;
		var behind = 0, reached = 0;
		for (light in 0...lights.length) {
			var l = light * LIGHT_VALUES;
			var dx = lightValues[l] - px,
				dy = lightValues[l + 1] - py,
				dz = lightValues[l + 2] - pz,
				range = lightValues[l + 6];
			var d2 = dx * dx + dy * dy + dz * dz;
			var share = d2 / (range * range);
			if (share >= 1)
				continue;
			reached++;
			var distance = Math.sqrt(d2);
			if (distance > 0) {
				var met = meet(px, py, pz, dx, dy, dz, 1 - LAMP * size / distance);
				if (met == BACK)
					behind++;
				if (met != CLEAR)
					continue;
				dx /= distance;
				dy /= distance;
				dz /= distance;
			}
			// A light in the cell isn't brighter without limit, as it is spread over the cell.
			var fade = 1 - share * share;
			var least = size * size / 4;
			var strength = fade * fade / (d2 > least ? d2 : least);
			var inner = lightValues[l + 10], outer = lightValues[l + 11];
			if (outer >= -1) {
				var cosine = -(dx * lightValues[l + 7] + dy * lightValues[l + 8] + dz * lightValues[l + 9]);
				var t = inner - outer > 1e-6 ? (cosine - outer) / (inner - outer) : cosine >= outer ? 1. : 0.;
				t = t < 0 ? 0 : t > 1 ? 1 : t;
				strength *= t * t * (3 - 2 * t);
			}
			var all = 0.;
			for (k in 0...3) {
				var channel = lightValues[l + 3 + k] * strength;
				sums[at + k] += channel;
				all += channel;
			}
			sums[at + 3] += dx * all;
			sums[at + 4] += dy * all;
			sums[at + 5] += dz * all;
		}
		buried[cell] = behind * 2 > reached;
	}

	// The boxes a ray has still to visit.
	static final visiting:Array<Int> = [];

	// What a ray meets first, up to a share of its length: a triangle's front, its back, or not anything.
	function meet(x:Float, y:Float, z:Float, dx:Float, dy:Float, dz:Float, end:Float):Int {
		var met = CLEAR, nearest = end;
		if (order.length == 0 || end <= 0)
			return met;
		var ix = 1 / dx, iy = 1 / dy, iz = 1 / dz;
		var next = 0;
		visiting[next++] = 0;
		while (next > 0) {
			var box = visiting[--next], b = box * 6;
			var ax = (boxes[b] - x) * ix, bx = (boxes[b + 3] - x) * ix;
			var ay = (boxes[b + 1] - y) * iy, by = (boxes[b + 4] - y) * iy;
			var az = (boxes[b + 2] - z) * iz, bz = (boxes[b + 5] - z) * iz;
			// Compared so a ray in a side's plane, whose distance there isn't a number, is within the box.
			var enter = 0., leave = nearest;
			var least = ax < bx ? ax : bx, most = ax < bx ? bx : ax;
			if (least > enter)
				enter = least;
			if (most < leave)
				leave = most;
			least = ay < by ? ay : by;
			most = ay < by ? by : ay;
			if (least > enter)
				enter = least;
			if (most < leave)
				leave = most;
			least = az < bz ? az : bz;
			most = az < bz ? bz : az;
			if (least > enter)
				enter = least;
			if (most < leave)
				leave = most;
			if (enter > leave)
				continue;
			var count = counts[box], first = firsts[box];
			if (count == 0) {
				visiting[next++] = first;
				visiting[next++] = first + 1;
				continue;
			}
			for (i in first...first + count) {
				var t = order[i] * 9;
				var e1x = triangles[t + 3],
					e1y = triangles[t + 4],
					e1z = triangles[t + 5];
				var e2x = triangles[t + 6],
					e2y = triangles[t + 7],
					e2z = triangles[t + 8];
				var qx = dy * e2z - dz * e2y,
					qy = dz * e2x - dx * e2z,
					qz = dx * e2y - dy * e2x;
				var facing = e1x * qx + e1y * qy + e1z * qz;
				if (facing == 0)
					continue;
				var inverse = 1 / facing;
				var sx = x - triangles[t],
					sy = y - triangles[t + 1],
					sz = z - triangles[t + 2];
				var u = (sx * qx + sy * qy + sz * qz) * inverse;
				if (!(u >= 0 && u <= 1))
					continue;
				var rx = sy * e1z - sz * e1y,
					ry = sz * e1x - sx * e1z,
					rz = sx * e1y - sy * e1x;
				var v = (dx * rx + dy * ry + dz * rz) * inverse;
				if (!(v >= 0 && u + v <= 1))
					continue;
				var distance = (e2x * rx + e2y * ry + e2z * rz) * inverse;
				if (distance > 0 && distance < nearest) {
					nearest = distance;
					met = facing > 0 ? FRONT : BACK;
				}
			}
		}
		return met;
	}

	// The cells inside walls beside others filled with the average of those, so a surface isn't darkened by the cells behind it.
	function fill():Void {
		var across = volume.across, deep = volume.deep, slice = across * deep;
		var filled = [];
		for (cell in 0...buried.length) {
			if (!buried[cell])
				continue;
			var x = cell % across,
				z = Std.int(cell / across) % deep,
				y = Std.int(cell / slice);
			var count = 0;
			var total = [0., 0, 0, 0, 0, 0];
			for (side in 0...6) {
				var other = switch side {
					case 0: x > 0 ? cell - 1 : -1;
					case 1: x + 1 < across ? cell + 1 : -1;
					case 2: z > 0 ? cell - across : -1;
					case 3: z + 1 < deep ? cell + across : -1;
					case 4: y > 0 ? cell - slice : -1;
					default: y + 1 < volume.up ? cell + slice : -1;
				}
				if (other < 0 || buried[other])
					continue;
				count++;
				for (k in 0...6)
					total[k] += sums[other * 6 + k];
			}
			if (count == 0)
				continue;
			filled.push(cell);
			for (k in 0...6)
				sums[cell * 6 + k] = total[k] / count;
		}
		for (cell in filled)
			buried[cell] = false;
	}

	// The texture's bytes written, and what only the bake reads forgotten.
	function write():Void {
		var bytes = Bytes.alloc(width * height * 8);
		bytes.fill(0, bytes.length, 0);
		var half = tileRows * volume.deep * width * 8;
		for (cell in 0...buried.length) {
			var x = cell % volume.across, rest = Std.int(cell / volume.across);
			var z = rest % volume.deep, y = Std.int(rest / volume.deep);
			var at = ((Std.int(y / tiles) * volume.deep + z) * width + y % tiles * volume.across + x) * 8;
			for (k in 0...3) {
				bytes.setUInt16(at + k * 2, toHalf(sums[cell * 6 + k]));
				bytes.setUInt16(at + half + k * 2, toHalf(sums[cell * 6 + 3 + k]));
			}
		}
		texels = bytes;
		triangles = sums = boxes = [];
		order = firsts = counts = [];
		buried = [];
	}

	// A number's bits as a half float, one too large the largest and one too small 0.
	static function toHalf(value:Float):Int {
		var sign = value < 0 ? 0x8000 : 0;
		var size = Math.abs(value);
		if (!(size >= 6.103515625e-5))
			return sign;
		if (size >= 65504)
			return sign | 0x7bff;
		var bits = haxe.io.FPHelper.floatToI32(size);
		return sign | (((bits >> 23) - 112) << 10) + ((bits & 0x7fffff) >> 13);
	}
}
