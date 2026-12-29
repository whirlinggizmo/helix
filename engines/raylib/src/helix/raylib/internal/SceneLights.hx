package helix.raylib.internal;

import haxe.io.Bytes;
import helix.math.Matrix4;
import helix.math.MathTools;
import helix.services.shaders.ShaderUniform;

/** Stores the scene's lights (the Lighting extra's `CreateLight`) and lights each draw through a shader declaring rlights' `lights`: the
	lights reaching the draw's bounds most, at most `DRAW_LIGHTS`, written into the shader's `lights` before the draw is recorded, the
	rest of them off.

	A light's score is its brightness (the luminance of its color times its intensity), times its falloff at the bounds' nearest point
	(the shaders' inverse square windowed to zero at its range, and zero past the range), times a spot light's cone toward the bounds'
	sphere, unless the light is inside it. A point or spot light without a range isn't attenuated, and scores its brightness, times a
	spot light's cone, at any distance. A directional light scores its brightness everywhere.

	Linked only by an application calling `CreateLight`, whose first call sets the draws' hooks (`RModels.lighting`, `Frame.lighting`). */
@:noCompletion
@:access(helix.raylib.Mesh)
@:access(helix.raylib.extras.Light)
class SceneLights {
	/** The most lights a draw is lit by, `lights.glsl`'s `MAX_LIGHTS`. */
	public static inline final DRAW_LIGHTS = 8;

	// The scene's lights, in the order created.
	static final lights:Array<helix.raylib.extras.Light> = [];
	// Each draw's choice, best first, and the scores they won with.
	static final chosen:Array<Null<helix.raylib.extras.Light>> = [for (_ in 0...DRAW_LIGHTS) null];
	static final scores:Array<Float> = [for (_ in 0...DRAW_LIGHTS) 0.];

	/** The draw's bounds in the world: the least x, y and z, then the most. */
	public static final box:Array<Float> = [0, 0, 0, 0, 0, 0];

	// An instance's transform, column by column.
	static final instance:Array<Float> = [for (_ in 0...16) 0.];
	// A program's lights fields, by the indices below, as `lights` declares them: the uniforms `lights.enabled` and the rest.
	static final FIELDS = [
		"lights.enabled",
		"lights.type",
		"lights.position",
		"lights.target",
		"lights.color",
		"lights.range",
		"lights.intensity",
		"lights.innerCosine",
		"lights.outerCosine",
		"lights.shadow",
		"lights.specular"
	];
	static final NONE:Array<Null<ShaderUniform>> = [];

	/** Writes the shadows into a program its draw's lights are written into (`Shadows`): set by the first `EnableLightShadows`, null in an
		application that doesn't cast any. It doesn't have an initial value, as `Frame.spriteShader` doesn't. */
	public static var receiving:Null<Program->Void>;

	/** Adds a light to the scene, the draws' hooks set with the first.

		@param light  The light. */
	public static function add(light:helix.raylib.extras.Light):Void {
		if (lights.length == 0) {
			helix.raylib.modules.RModels.lighting = lightMesh;
			helix.raylib.modules.RModels.grouping = group;
			Frame.lighting = lightRun;
		}
		if (lights.indexOf(light) < 0)
			lights.push(light);
	}

	/** Removes a light from the scene.

		@param light  The light. */
	public static function remove(light:helix.raylib.extras.Light):Void
		lights.remove(light);

	/** Returns whether a light is in the scene.

		@param light  The light. */
	public static function has(light:helix.raylib.extras.Light):Bool
		return lights.indexOf(light) >= 0;

	// A program's lights fields, determined once; NONE for a program whose shader doesn't declare lights, or doesn't read any of their
	// fields. A shader calling helixShadow alone reads only their shadow fields.
	static function fields(p:Program):Array<Null<ShaderUniform>> {
		if (p.lightFields == null) {
			var found = [for (name in FIELDS) p.shader.findUniform(name)], read = false;
			for (field in found)
				if (field != null && field.active)
					read = true;
			p.lightFields = found[0] == null || !read ? NONE : found;
		}
		return p.lightFields;
	}

	// Lights a mesh's draw: its bounds the mesh's moved by its transform, or by each instance's.
	static function lightMesh(p:Program, mesh:helix.raylib.Mesh, model:Matrix4, transforms:Null<Array<helix.raylib.Matrix>>, count:Int):Void {
		var own = fields(p), twin = p.twin, twins = twin == null ? NONE : fields(twin);
		if (own.length == 0 && twins.length == 0)
			return;
		if (!bound(mesh, model, transforms, count))
			unbounded();
		var n = choose();
		if (own.length > 0)
			write(p, own, n);
		if (twins.length > 0)
			write(twin, twins, n);
	}

	/** Determines a mesh's draw's bounds in the world, the least x, y and z then the most, into `box`: the mesh's moved by its
		transform, or grown to contain them moved by each instance's.

		@param mesh  The mesh.
		@param model  Its transform.
		@param transforms  The instances' transforms, `DrawMeshInstanced`'s; null for one draw.
		@param count  How many instances.
		@return  False for a mesh without positions, whose bounds aren't determined. */
	public static function bound(mesh:helix.raylib.Mesh, model:Matrix4, transforms:Null<Array<helix.raylib.Matrix>>, count:Int):Bool {
		var local = meshBounds(mesh);
		if (local == null)
			return false;
		if (transforms != null)
			for (i in 0...count) {
				place(local, transforms[i].toArray(instance), i > 0);
			}
		else
			place(local, model.toArray(instance), false);
		return true;
	}

	// Each instance's bounds in the world (six numbers each), the instances in the parts' order, by their index, and each part's
	// first and count as it is split, reused by each draw.
	static final instanceBoxes:Array<Float> = [];
	static final order:Array<Int> = [];
	static final cuts:Array<Int> = [];

	/** Splits an instanced draw through a lit program into parts by place, each lit by its own lights: a part the scene's lights reach
		more of than a draw's (`DRAW_LIGHTS`) is halved across its longest side, by its instances' middles, until a part's lights fit, it
		contains one instance, or each half is reached by as many lights as it or more. A draw through a program that doesn't declare
		lights, or of a mesh without positions, is one part.

		@param p  The program.
		@param mesh  The mesh.
		@param transforms  The instances' transforms.
		@param count  How many instances.
		@param sorted  Populated with the transforms in the parts' order.
		@param groups  Populated with each part's count, in order.
		@return  How many parts. */
	public static function group(p:Program, mesh:helix.raylib.Mesh, transforms:Array<helix.raylib.Matrix>, count:Int, sorted:Array<helix.raylib.Matrix>,
			groups:Array<Int>):Int {
		var twin = p.twin;
		if (count < 2 || (fields(p).length == 0 && (twin == null || fields(twin).length == 0)))
			return 1;
		var local = meshBounds(mesh);
		if (local == null)
			return 1;
		instanceBoxes.resize(count * 6);
		order.resize(count);
		for (i in 0...count) {
			place(local, transforms[i].toArray(instance), false);
			for (k in 0...6)
				instanceBoxes[i * 6 + k] = box[k];
			order[i] = i;
		}
		cuts.resize(0);
		split(0, count, reaching(0, count));
		if (cuts.length == 2)
			return 1;
		sorted.resize(count);
		for (i in 0...count)
			sorted[i] = transforms[order[i]];
		groups.resize(0);
		var n = 0;
		while (n < cuts.length) {
			groups.push(cuts[n + 1]);
			n += 2;
		}
		return groups.length;
	}

	// Splits the instances order contains from first, count of them, reached by that many lights, into cuts.
	static function split(first:Int, count:Int, reached:Int):Void {
		if (reached <= DRAW_LIGHTS || count < 2) {
			cuts.push(first);
			cuts.push(count);
			return;
		}
		// The longest side of their middles' bounds.
		var axis = 0, longest = -1.;
		for (k in 0...3) {
			var least = Math.POSITIVE_INFINITY, most = Math.NEGATIVE_INFINITY;
			for (i in first...first + count) {
				var b = order[i] * 6,
					middle = instanceBoxes[b + k] + instanceBoxes[b + k + 3];
				if (middle < least)
					least = middle;
				if (middle > most)
					most = middle;
			}
			if (most - least > longest) {
				longest = most - least;
				axis = k;
			}
		}
		var part = order.slice(first, first + count);
		part.sort((a,
				b) -> Reflect.compare(instanceBoxes[a * 6 + axis] + instanceBoxes[a * 6 + axis + 3],
				instanceBoxes[b * 6 + axis] + instanceBoxes[b * 6 + axis + 3]));
		for (i in 0...count)
			order[first + i] = part[i];
		var half = count >> 1;
		var below = reaching(first, half),
			above = reaching(first + half, count - half);
		if (below >= reached && above >= reached) {
			cuts.push(first);
			cuts.push(count);
			return;
		}
		split(first, half, below);
		split(first + half, count - half, above);
	}

	// How many of the scene's lights reach the instances order contains from first, count of them: their bounds placed in box.
	static function reaching(first:Int, count:Int):Int {
		for (i in first...first + count) {
			var b = order[i] * 6;
			for (k in 0...3) {
				if (i == first || instanceBoxes[b + k] < box[k])
					box[k] = instanceBoxes[b + k];
				if (i == first || instanceBoxes[b + k + 3] > box[k + 3])
					box[k + 3] = instanceBoxes[b + k + 3];
			}
		}
		var n = 0;
		for (light in lights)
			if (light.enabled && score(light) > 0)
				n++;
		return n;
	}

	// Lights a run of immediate vertices (rlgl's, a shape's): its bounds those of the vertices' positions, as the batch stores them.
	static function lightRun(p:Program, data:Bytes, first:Int, count:Int, stride:Int):Void {
		var own = fields(p);
		if (own.length == 0 || count <= 0)
			return;
		for (i in 0...count) {
			var at = (first + i) * stride;
			for (k in 0...3) {
				var v = data.getFloat(at + k * 4);
				if (i == 0 || v < box[k])
					box[k] = v;
				if (i == 0 || v > box[k + 3])
					box[k + 3] = v;
			}
		}
		write(p, own, choose());
	}

	// A mesh's bounds in its own space, worked out again once its positions are another array; null for a mesh without positions.
	static function meshBounds(mesh:helix.raylib.Mesh):Null<Array<Float>> {
		var v = mesh.vertices;
		if (v == null || mesh.vertexCount <= 0)
			return null;
		if (mesh.bounds == null || mesh.boundsOf != v) {
			var b = mesh.bounds == null ? [0., 0, 0, 0, 0, 0] : mesh.bounds;
			var count = mesh.vertexCount * 3 < v.length ? mesh.vertexCount : Std.int(v.length / 3);
			for (i in 0...count)
				for (k in 0...3) {
					var x = v[i * 3 + k];
					if (i == 0 || x < b[k])
						b[k] = x;
					if (i == 0 || x > b[k + 3])
						b[k + 3] = x;
				}
			mesh.bounds = b;
			mesh.boundsOf = v;
		}
		return mesh.bounds;
	}

	// The draw's bounds, every light reaching them: for a mesh without positions.
	static function unbounded():Void {
		for (k in 0...3) {
			box[k] = -1e30;
			box[k + 3] = 1e30;
		}
	}

	// Local bounds moved by a transform (column by column) into the draw's, or grown to contain them: the center moved and the half
	// extents through the matrix's absolute values.
	static function place(local:Array<Float>, m:Array<Float>, grow:Bool):Void {
		var cx = (local[0] + local[3]) / 2,
			cy = (local[1] + local[4]) / 2,
			cz = (local[2] + local[5]) / 2;
		var ex = (local[3] - local[0]) / 2,
			ey = (local[4] - local[1]) / 2,
			ez = (local[5] - local[2]) / 2;
		for (k in 0...3) {
			var c = m[k] * cx + m[4 + k] * cy + m[8 + k] * cz + m[12 + k];
			var e = Math.abs(m[k]) * ex + Math.abs(m[4 + k]) * ey + Math.abs(m[8 + k]) * ez;
			if (!grow || c - e < box[k])
				box[k] = c - e;
			if (!grow || c + e > box[k + 3])
				box[k + 3] = c + e;
		}
	}

	// Chooses the lights reaching the draw's bounds most, best first, ties in the order created; returns how many reach them.
	static function choose():Int {
		var n = 0;
		var x0 = box[0], y0 = box[1], z0 = box[2], x1 = box[3], y1 = box[4], z1 = box[5];
		for (light in lights) {
			if (!light.enabled)
				continue;
			// A point or spot light whose range ends before the bounds' nearest point scores 0 (score), and is passed over before its
			// score is worked out: most of a scene's lamps are out of most draws' reach.
			var type = light.type, range = light.range;
			if (range > 0 && (type == helix.raylib.extras.Lighting.LIGHT_POINT || type == SPOT)) {
				var position = light.position;
				var px = position.x, py = position.y, pz = position.z;
				var nx = MathTools.clamp(px, x0, x1) - px,
					ny = MathTools.clamp(py, y0, y1) - py,
					nz = MathTools.clamp(pz, z0, z1) - pz;
				if (nx * nx + ny * ny + nz * nz >= range * range)
					continue;
			}
			var s = score(light);
			if (s <= 0)
				continue;
			var at = n;
			while (at > 0 && scores[at - 1] < s)
				at--;
			if (at >= DRAW_LIGHTS)
				continue;
			if (n < DRAW_LIGHTS)
				n++;
			var j = n - 1;
			while (j > at) {
				scores[j] = scores[j - 1];
				chosen[j] = chosen[j - 1];
				j--;
			}
			scores[at] = s;
			chosen[at] = light;
		}
		return n;
	}

	/** Returns how much a light reaches the draw's bounds: its brightness, through its falloff at their nearest point and a spot
		light's cone toward them; 0 for a light that can't reach them.

		@param light  The light. */
	static function score(light:helix.raylib.extras.Light):Float {
		var c = light.color;
		// An intensity under 0 scores under 0, as 0 does, and the light isn't chosen: the intensity is clamped to 0 or more.
		var s = (0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b) / 255 * light.intensity;
		if (s <= 0 || (light.type != helix.raylib.extras.Lighting.LIGHT_POINT && light.type != SPOT))
			return s;
		var px = light.position.x,
			py = light.position.y,
			pz = light.position.z;
		var nx = MathTools.clamp(px, box[0], box[3]) - px,
			ny = MathTools.clamp(py, box[1], box[4]) - py,
			nz = MathTools.clamp(pz, box[2], box[5]) - pz;
		// A range under 0 means the light doesn't have one, as 0 does.
		var d2 = nx * nx + ny * ny + nz * nz, range = light.range;
		if (range > 0) {
			if (d2 >= range * range)
				return 0;
			// The shaders' falloff: inverse square (from 0.1 out, for the score), windowed to zero at the range.
			var q2 = d2 / (range * range),
				window = MathTools.clamp(1 - q2 * q2, 0, 1);
			s *= window * window / (d2 > 0.01 ? d2 : 0.01);
		}
		if (light.type == SPOT) {
			// The cone toward the bounds' sphere: the angle from the cone's middle to their center, less the angle their radius
			// covers, so a spot over part of a wide floor reaches it; a light within the sphere reaches it whatever its cone.
			var tx = (box[0] + box[3]) / 2 - px,
				ty = (box[1] + box[4]) / 2 - py,
				tz = (box[2] + box[5]) / 2 - pz;
			var tl = Math.sqrt(tx * tx + ty * ty + tz * tz);
			var rx = (box[3] - box[0]) / 2,
				ry = (box[4] - box[1]) / 2,
				rz = (box[5] - box[2]) / 2;
			var radius = Math.sqrt(rx * rx + ry * ry + rz * rz);
			if (tl > radius) {
				var dx = light.target.x - px,
					dy = light.target.y - py,
					dz = light.target.z - pz;
				var dl = Math.sqrt(dx * dx + dy * dy + dz * dz);
				var cosine = dl > 0 ? (tx * dx + ty * dy + tz * dz) / (tl * dl) : 1;
				var angle = Math.acos(MathTools.clamp(cosine, -1, 1)) - Math.asin(radius / tl);
				s *= cone(angle > 0 ? Math.cos(angle) : 1, coneCosine(light, true), coneCosine(light, false));
			}
		}
		return s;
	}

	/** Returns a spot light's cone at a direction, as the shaders have it: 1 inside the inner angle, fading smoothly to 0 at the outer.

		@param cosine  The cosine of the angle from the cone's middle.
		@param inner  The inner angle's cosine.
		@param outer  The outer angle's cosine. */
	public static function cone(cosine:Float, inner:Float, outer:Float):Float {
		if (inner - outer <= 1e-6)
			return cosine >= outer ? 1 : 0;
		var t = MathTools.clamp((cosine - outer) / (inner - outer), 0, 1);
		return t * t * (3 - 2 * t);
	}

	static inline final SPOT = 2;

	/** Returns the cosine of a spot light's inner or outer angle, its `outerAngle` clamped to 0 to 89.9 degrees and its `innerAngle` to
		0 to the outer angle.

		@param light  The light.
		@param inner  true for the inner angle, false for the outer. */
	public static function coneCosine(light:helix.raylib.extras.Light, inner:Bool):Float {
		// Worked out again only when the angles change: every lit draw reads the cosines of each light it is lit by.
		if (light.innerAngle != light.coneInnerAngle || light.outerAngle != light.coneOuterAngle) {
			light.coneInnerAngle = light.innerAngle;
			light.coneOuterAngle = light.outerAngle;
			light.innerCosine = cosineOf(light, true);
			light.outerCosine = cosineOf(light, false);
		}
		return inner ? light.innerCosine : light.outerCosine;
	}

	static function cosineOf(light:helix.raylib.extras.Light, inner:Bool):Float {
		var outer = light.outerAngle > 0 ? (light.outerAngle < 89.9 ? light.outerAngle : 89.9) : 0;
		var angle = inner && light.innerAngle < outer ? light.innerAngle : outer;
		return Math.cos((angle > 0 ? angle : 0) * Math.PI / 180);
	}

	// A slot's record in a program's lightsWritten: whether it is on (1) or off (0), then the values written into its fields.
	static inline final RECORD = 15;

	// Writes the draw's lights into a program's lights, its others off, and the shadows they cast. A slot is written only when what it
	// receives differs from what the program's lightsWritten records was written last, so the program's values are the same as when
	// every slot is written.
	static function write(p:Program, f:Array<Null<ShaderUniform>>, n:Int):Void {
		if (receiving != null)
			receiving(p);
		var values = p.values;
		var slots = f[0].elementCount < DRAW_LIGHTS ? f[0].elementCount : DRAW_LIGHTS;
		var last = p.lightsWritten;
		if (last == null) {
			last = p.lightsWritten = [for (_ in 0...DRAW_LIGHTS * RECORD) Math.NaN];
		}
		for (i in 0...slots) {
			var at = i * RECORD;
			if (i >= n) {
				if (last[at] != 0) {
					values.writeInt(f[0], 0, i);
					last[at] = 0;
				}
				continue;
			}
			var light = chosen[i];
			var position = light.position,
				target = light.target,
				c:Int = cast light.color;
			// The chosen lights' intensities are over 0 (score).
			var range = light.range > 0 ? light.range : 0.,
				intensity = light.intensity,
				specular = light.specular > 0 ? light.specular : 0.;
			var inner = coneCosine(light, true),
				outer = coneCosine(light, false);
			if (last[at] == 1 && last[at + 1] == light.type && last[at + 2] == position.x && last[at + 3] == position.y && last[at + 4] == position.z
				&& last[at + 5] == target.x && last[at + 6] == target.y && last[at + 7] == target.z && last[at + 8] == c && last[at + 9] == range
				&& last[at + 10] == intensity && last[at + 11] == inner && last[at + 12] == outer && last[at + 13] == light.shadowIndex
				&& last[at + 14] == specular)
				continue;
			last[at] = 1;
			last[at + 1] = light.type;
			last[at + 2] = position.x;
			last[at + 3] = position.y;
			last[at + 4] = position.z;
			last[at + 5] = target.x;
			last[at + 6] = target.y;
			last[at + 7] = target.z;
			last[at + 8] = c;
			last[at + 9] = range;
			last[at + 10] = intensity;
			last[at + 11] = inner;
			last[at + 12] = outer;
			last[at + 13] = light.shadowIndex;
			last[at + 14] = specular;
			values.writeInt(f[0], 1, i);
			if (f[1] != null)
				values.writeInt(f[1], light.type, i);
			if (f[2] != null)
				values.writeVector3(f[2], position.x, position.y, position.z, i);
			if (f[3] != null)
				values.writeVector3(f[3], target.x, target.y, target.z, i);
			if (f[4] != null) {
				var color = light.color;
				if (f[4].type.componentCount == 4)
					values.writeVector(f[4], color.r / 255, color.g / 255, color.b / 255, color.a / 255, i);
				else
					values.writeVector3(f[4], color.r / 255, color.g / 255, color.b / 255, i);
			}
			if (f[5] != null)
				values.writeFloat(f[5], range, i);
			if (f[6] != null)
				values.writeFloat(f[6], intensity, i);
			if (f[7] != null)
				values.writeFloat(f[7], inner, i);
			if (f[8] != null)
				values.writeFloat(f[8], outer, i);
			if (f[9] != null)
				values.writeInt(f[9], light.shadowIndex, i);
			if (f[10] != null)
				values.writeFloat(f[10], specular, i);
		}
	}
}
