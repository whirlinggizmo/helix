package helix.gyre;

import helix.geometry.Aabb3d;
import helix.geometry.Animation3d;
import helix.geometry.AnimationTrack3d;
import helix.geometry.Skeleton3d;
import helix.math.Interpolate;
import helix.math.Matrix4;
import helix.math.Quaternion;
import helix.math.Transform3d;

/** An animation prepared once for a skeleton's bones, to sample its pose at a time without allocating. Its base pose is the rest pose
	with every still track's first key written in. Only the tracks that move are evaluated at each sample, each to the bit as it was
	evaluated over the rest pose in the animation's order.

	A track is still when it has one key, or when every number of every key is within a ten-thousandth of the track's largest number
	from the first key's. A rotation and its negation are the same turn, a rotation's length is within a ten-thousandth of 1, and a
	cubic track's tangents times its length are within the tolerance too. Files store a still track's keys with rounding noise, so exact
	equality would leave most of them moving. A track a later track of its bone and part replaces isn't evaluated. A track's keys are
	found by a guess from their rate when they are evenly spaced, by a binary search when they rise, and from the first key otherwise.
	Created by `ModelSkeleton` at an animation's first sample. */
@:noCompletion
@:allow(helix.gyre)
class AnimationSampler3d {
	// A track's part (its kind's low two bits).
	static inline final TRANSLATION = 0;
	static inline final ROTATION = 1;
	static inline final SCALE = 2;
	// A track's interpolation (its kind's next two bits).
	static inline final STEP = 0 << 2;
	static inline final LINEAR = 1 << 2;
	static inline final CUBIC = 2 << 2;
	// How a track's keys are found (its kind's next two bits): from a guess by their rate, by a binary search, or from the first key.
	static inline final EVEN = 0 << 4;
	static inline final RISING = 1 << 4;
	static inline final SCANNED = 2 << 4;
	// The numbers of a bone in the base pose: its position, its rotation (x, y, z, w) and its scale.
	static inline final BONE_FLOATS = 10;

	// The animation and the skeleton it was prepared for.
	final animation:Animation3d;
	final skeleton:Skeleton3d;
	// The base pose, BONE_FLOATS numbers a bone.
	final base:Array<Float> = [];
	// The tracks that move, each one's bone, kind, keys' times and values, first key's time, and keys a second (EVEN only).
	final bones:Array<Int> = [];
	final kinds:Array<Int> = [];
	final times:Array<Array<Float>> = [];
	final values:Array<Array<Float>> = [];
	final starts:Array<Float> = [];
	final rates:Array<Float> = [];
	// The bones a moving track moves, directly or through a bone above, in the skeleton's order. The others' places in the model are the
	// same at every time.
	final movedBones:Array<Int> = [];

	// A track's value at a time written into a bone's transform, shared.
	static final scratch = [0., 0, 0, 0];
	static final from = new Quaternion();
	static final to = new Quaternion();
	// The transform a still track's value is evaluated into as the sampler is prepared.
	static final first = new Transform3d();

	// An animation prepared for a skeleton's bones.
	function new(skeleton:Skeleton3d, animation:Animation3d) {
		this.skeleton = skeleton;
		this.animation = animation;
		var boneCount = skeleton.bones.length;
		for (bone in skeleton.bones) {
			var rest = bone.rest;
			base.push(rest.position.x);
			base.push(rest.position.y);
			base.push(rest.position.z);
			base.push(rest.rotation.x);
			base.push(rest.rotation.y);
			base.push(rest.rotation.z);
			base.push(rest.rotation.w);
			base.push(rest.scale.x);
			base.push(rest.scale.y);
			base.push(rest.scale.z);
		}
		// The last track of each bone's part: a track replaces the part it moves, so an earlier one of that part is never seen.
		var last = [for (_ in 0...boneCount * 3) -1];
		var tracks = animation.tracks;
		for (i in 0...tracks.length) {
			var track = tracks[i];
			if (track.times.length > 0 && track.boneIndex >= 0 && track.boneIndex < boneCount)
				last[track.boneIndex * 3 + partOf(track)] = i;
		}
		for (i in 0...tracks.length) {
			var track = tracks[i];
			if (track.times.length == 0
				|| track.boneIndex < 0
				|| track.boneIndex >= boneCount
				|| last[track.boneIndex * 3 + partOf(track)] != i)
				continue;
			var kind = partOf(track) | switch track.interpolation {
				case Step: STEP;
				case Linear: LINEAR;
				case CubicSpline: CUBIC;
			}
			if (isStill(track, kind)) {
				var o = track.boneIndex * BONE_FLOATS;
				switch kind & 3 {
					case TRANSLATION:
						base[o] = first.position.x;
						base[o + 1] = first.position.y;
						base[o + 2] = first.position.z;
					case ROTATION:
						base[o + 3] = first.rotation.x;
						base[o + 4] = first.rotation.y;
						base[o + 5] = first.rotation.z;
						base[o + 6] = first.rotation.w;
					default:
						base[o + 7] = first.scale.x;
						base[o + 8] = first.scale.y;
						base[o + 9] = first.scale.z;
				}
				continue;
			}
			var keys = track.times, count = keys.length;
			var rising = true;
			for (k in 1...count)
				if (!(keys[k - 1] < keys[k]))
					rising = false;
			var rate = 0.;
			var lookup = SCANNED;
			if (rising) {
				lookup = RISING;
				// Evenly spaced: each key within a quarter of a key's span of where the rate places it, so a guess is at most a key off.
				var span = (keys[count - 1] - keys[0]) / (count - 1);
				if (count > 2 && span > 0 && Math.isFinite(span)) {
					var even = true;
					for (k in 0...count)
						if (!(Math.abs(keys[k] - (keys[0] + k * span)) <= span * .25))
							even = false;
					if (even) {
						lookup = EVEN;
						rate = 1 / span;
					}
				}
			}
			bones.push(track.boneIndex);
			kinds.push(kind | lookup);
			times.push(keys);
			values.push(track.values);
			starts.push(keys[0]);
			rates.push(rate);
		}
		// A bone whose parent follows it is placed from its parent's earlier place, so it is counted as moved.
		var moved = [for (_ in 0...boneCount) false];
		for (bone in bones)
			moved[bone] = true;
		for (i in 0...boneCount) {
			var parent = skeleton.bones[i].parentIndex;
			if (moved[i] || parent >= 0 && (parent >= i || moved[parent])) {
				moved[i] = true;
				movedBones.push(i);
			}
		}
	}

	// A track's part: TRANSLATION, ROTATION or SCALE.
	static function partOf(track:AnimationTrack3d):Int
		return switch track.property {
			case Translation: TRANSLATION;
			case Rotation: ROTATION;
			case Scale: SCALE;
		}

	// The share of a track's largest number its keys may differ by and still be folded into the base pose.
	static inline final STILL_TOLERANCE = 1e-4;

	// Whether a track is still, its first key's value left in first: one key, or every key's every number within STILL_TOLERANCE of
	// the track's largest number from the first key's (a rotation's q and -q the same turn). A rotation's length is within
	// STILL_TOLERANCE of 1, and a cubic track's tangents times its length within the tolerance, so its value between keys is too.
	static function isStill(track:AnimationTrack3d, kind:Int):Bool {
		var keys = track.times, v = track.values, count = keys.length;
		var size = kind & 3 == ROTATION ? 4 : 3;
		var cubic = kind & 12 == CUBIC;
		evaluate(kind, keys, v, 0, keys[0], first);
		if (count == 1)
			return true;
		// A key's value starts after its in-tangent, for a cubic track.
		var stride = cubic ? size * 3 : size, offset = cubic ? size : 0;
		var largest = 0.;
		for (k in 0...count)
			for (c in 0...size) {
				var value = Math.abs(v[k * stride + offset + c]);
				if (!(value <= largest))
					largest = value;
			}
		var tolerance = largest * STILL_TOLERANCE;
		if (!(tolerance < Math.POSITIVE_INFINITY))
			return false;
		if (size == 4) {
			var x = v[offset], y = v[offset + 1], z = v[offset + 2], w = v[offset + 3];
			if (!(Math.abs(Math.sqrt(x * x + y * y + z * z + w * w) - 1) <= STILL_TOLERANCE))
				return false;
		}
		for (k in 1...count) {
			var at = k * stride + offset;
			var sign = 1.;
			if (size == 4 && v[at] * v[offset] + v[at + 1] * v[offset + 1] + v[at + 2] * v[offset + 2] + v[at + 3] * v[offset + 3] < 0)
				sign = -1;
			for (c in 0...size)
				if (!(Math.abs(v[at + c] * sign - v[offset + c]) <= tolerance))
					return false;
		}
		if (cubic) {
			var length = keys[count - 1] - keys[0];
			for (k in 0...count)
				for (c in 0...size)
					if (!(Math.abs(v[k * stride + c]) * length <= tolerance
						&& Math.abs(v[k * stride + size * 2 + c]) * length <= tolerance))
						return false;
		}
		return true;
	}

	// The box around every bone's place in the model at any time of the animation, and the most a bone is scaled, computed once: from its
	// pose at 30 times a second or more, and widened by over half the furthest a bone moves between two of them, as it moves in arcs.
	var reach:Null<Aabb3d> = null;
	var reachScale = 1.;
	// How much the box was widened, and each bone's most distance from its parent.
	var reachPad = 0.;
	final reachMoves:Array<Float> = [];

	static inline final REACH_RATE = 30.;
	static inline final MOST_REACHES = 600;
	static final reachPose:Array<Transform3d> = [];
	static final reachWorlds:Array<Matrix4> = [];

	function reachOf():Aabb3d {
		if (reach != null)
			return reach;
		var box = reach = new Aabb3d().makeEmpty();
		var bones = skeleton.bones, duration = animation.duration;
		while (reachPose.length < bones.length) {
			reachPose.push(new Transform3d());
			reachWorlds.push(new Matrix4());
		}
		var last = [for (_ in 0...bones.length * 3) 0.];
		reachMoves.resize(0);
		for (_ in bones)
			reachMoves.push(0);
		var count = duration > 0
			&& duration * REACH_RATE < MOST_REACHES ? Math.ceil(duration * REACH_RATE) + 1 : duration > 0 ? MOST_REACHES : 1;
		var furthest = 0., scale = 0.;
		for (k in 0...count) {
			sample(count > 1 ? duration * k / (count - 1) : 0, reachPose);
			for (i in 0...bones.length) {
				reachMoves[i] = Math.max(reachMoves[i], reachPose[i].position.length);
				var m = reachPose[i].toMatrix(reachWorlds[i]);
				var parent = bones[i].parentIndex;
				if (parent >= 0)
					Matrix4.compose(m, reachWorlds[parent], m);
				var x = m.m12, y = m.m13, z = m.m14;
				box.expand(x, y, z);
				scale = Math.max(scale,
					Math.max(m.m0 * m.m0 + m.m1 * m.m1 + m.m2 * m.m2,
						Math.max(m.m4 * m.m4 + m.m5 * m.m5 + m.m6 * m.m6, m.m8 * m.m8 + m.m9 * m.m9 + m.m10 * m.m10)));
				if (k > 0) {
					var dx = x - last[i * 3],
						dy = y - last[i * 3 + 1],
						dz = z - last[i * 3 + 2];
					furthest = Math.max(furthest, dx * dx + dy * dy + dz * dz);
				}
				last[i * 3] = x;
				last[i * 3 + 1] = y;
				last[i * 3 + 2] = z;
			}
		}
		reachScale = Math.sqrt(scale);
		var pad = .6 * Math.sqrt(furthest);
		// A number that isn't finite: anywhere.
		if (!(pad < Math.POSITIVE_INFINITY && reachScale < Math.POSITIVE_INFINITY))
			pad = Math.POSITIVE_INFINITY;
		reachPad = pad;
		return box.set(box.minX - pad, box.minY - pad, box.minZ - pad, box.maxX + pad, box.maxY + pad, box.maxZ + pad);
	}

	// The pose at a time sampled into out: the base pose, then each track that moves at that time. The base pose isn't written again
	// into the pose this sampler wrote last (again), whose moving parts the tracks replace.
	function sample(time:Float, out:Array<Transform3d>, again = false):Array<Transform3d> {
		var base = this.base;
		var boneCount = again ? 0 : Std.int(base.length / BONE_FLOATS);
		for (i in 0...boneCount) {
			var o = i * BONE_FLOATS, target = out[i];
			target.position.set(base[o], base[o + 1], base[o + 2]);
			target.rotation.set(base[o + 3], base[o + 4], base[o + 5], base[o + 6]);
			target.scale.set(base[o + 7], base[o + 8], base[o + 9]);
		}
		for (j in 0...kinds.length) {
			var kind = kinds[j], keys = times[j];
			var count = keys.length;
			var k = 0;
			switch kind & 48 {
				case EVEN:
					var guess = (time - starts[j]) * rates[j];
					k = guess > 0 ? (guess < count - 1 ? Std.int(guess) : count - 1) : 0;
					while (k + 1 < count && keys[k + 1] <= time)
						k++;
					while (k > 0 && keys[k] > time)
						k--;
				case RISING:
					// The last key at or before the time, or the first.
					var high = count - 1;
					while (k < high) {
						var middle = (k + high + 1) >> 1;
						if (keys[middle] <= time)
							k = middle;
						else
							high = middle - 1;
					}
				default:
					while (k + 1 < count && keys[k + 1] <= time)
						k++;
			}
			evaluate(kind, keys, values[j], k, time, out[bones[j]]);
		}
		return out;
	}

	// A track's value at a time written into a transform, from its key k (the last at or before the time, or the first) toward the
	// next: as helix-geometry's Animation3d.computePose evaluates it.
	static function evaluate(kind:Int, keys:Array<Float>, v:Array<Float>, k:Int, time:Float, target:Transform3d):Void {
		var count = keys.length;
		var rotation = kind & 3 == ROTATION;
		var interpolation = kind & 12;
		var size = rotation ? 4 : 3, cubic = interpolation == CUBIC;
		var span = k + 1 < count ? keys[k + 1] - keys[k] : 0.;
		var t = span > 0 && time > keys[k] ? (time - keys[k]) / span : 0.;
		if (time <= keys[0] || k + 1 >= count || interpolation == STEP || span <= 0)
			t = 0;
		// A key's value starts after its in-tangent, for a cubic track.
		var at = cubic ? k * size * 3 + size : k * size;
		var next = k + 1 < count ? (cubic ? (k + 1) * size * 3 + size : (k + 1) * size) : at;
		if (rotation && interpolation == LINEAR && t > 0) {
			from.set(v[at], v[at + 1], v[at + 2], v[at + 3]);
			to.set(v[next], v[next + 1], v[next + 2], v[next + 3]);
			Quaternion.slerp(from, to, t, target.rotation);
			return;
		}
		var values = scratch;
		for (c in 0...size) {
			var a = v[at + c], b = v[next + c];
			values[c] = cubic
				&& t > 0 ? Interpolate.hermite(a, span * v[at + size + c], b, span * v[next - size + c], t) : t == 0 ? a : a + (b - a) * t;
		}
		switch kind & 3 {
			case TRANSLATION:
				target.position.set(values[0], values[1], values[2]);
			case ROTATION:
				target.rotation.set(values[0], values[1], values[2], values[3]).normalize(target.rotation);
			default:
				target.scale.set(values[0], values[1], values[2]);
		}
	}
}
