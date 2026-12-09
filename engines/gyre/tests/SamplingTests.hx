import haxe.io.Bytes;
import helix.formats.gltf.GltfFile;
import helix.geometry.Animation3d;
import helix.geometry.AnimationProperty3d;
import helix.geometry.AnimationTrack3d;
import helix.geometry.Bone3d;
import helix.geometry.KeyInterpolation;
import helix.geometry.Skeleton3d;
import helix.gyre.AnimationSampler3d;
import helix.math.Interpolate;
import helix.math.Quaternion;
import helix.math.Transform3d;
import helix.services.models.Models;

/** Checks Gyre's animation sampling (`AnimationSampler3d`) against the algorithm it replaces, retained here alone as the reference: the rest
	pose, then each track of the animation in its order, its keys searched from the first. The poses are compared to the bit at many
	times (before the first key, on each key, between keys, after the last, and looped) for tracks that move and that don't, evenly and
	unevenly spaced, with repeated and unordered times, step, linear and cubic, of each part, a track replaced by a later one of its
	bone's part, and a track of a bone the skeleton doesn't have. The tracks folded into the base pose and the ways keys are found are
	checked too. Then each animation of the robot of Gyre's skinning example, read from its file. */
@:access(helix.gyre.AnimationSampler3d)
@:access(helix.services.models.Models)
class SamplingTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	// Two numbers the same to the bit: equal, a zero's sign included, or both NaN.
	static function same(a:Float, b:Float):Bool
		return a == b && (a != 0 || 1 / a == 1 / b) || Math.isNaN(a) && Math.isNaN(b);

	/** The pose of an animation at a time as Gyre sampled it before its sampler: the rest pose, with each track's part of its bone's
		transform at that time, the keys searched from the first.

		@param skeleton  The skeleton.
		@param animation  The animation.
		@param time  The time, in seconds.
		@param out  The pose to populate, a transform for each bone.
		@return  out. */
	public static function reference(skeleton:Skeleton3d, animation:Animation3d, time:Float, out:Array<Transform3d>):Array<Transform3d> {
		var bones = skeleton.bones.length;
		for (i in 0...bones)
			out[i].copyFrom(skeleton.bones[i].rest);
		var values = [0., 0, 0, 0];
		var from = new Quaternion(), to = new Quaternion();
		for (track in animation.tracks) {
			var keys = track.times, count = keys.length;
			if (count == 0 || track.boneIndex < 0 || track.boneIndex >= bones)
				continue;
			var rotation = track.property == Rotation;
			var size = rotation ? 4 : 3,
				cubic = track.interpolation == CubicSpline;
			var v = track.values, target = out[track.boneIndex];
			var k = 0;
			while (k + 1 < count && keys[k + 1] <= time)
				k++;
			var span = k + 1 < count ? keys[k + 1] - keys[k] : 0.;
			var t = span > 0 && time > keys[k] ? (time - keys[k]) / span : 0.;
			if (time <= keys[0] || k + 1 >= count || track.interpolation == Step || span <= 0)
				t = 0;
			var at = cubic ? k * size * 3 + size : k * size;
			var next = k + 1 < count ? (cubic ? (k + 1) * size * 3 + size : (k + 1) * size) : at;
			for (c in 0...size) {
				var a = v[at + c], b = v[next + c];
				values[c] = cubic
					&& t > 0 ? Interpolate.hermite(a, span * v[at + size + c], b, span * v[next - size + c], t) : t == 0 ? a : a + (b - a) * t;
			}
			switch track.property {
				case Translation:
					target.position.set(values[0], values[1], values[2]);
				case Scale:
					target.scale.set(values[0], values[1], values[2]);
				case Rotation:
					if (track.interpolation == Linear && t > 0) {
						from.set(v[at], v[at + 1], v[at + 2], v[at + 3]);
						to.set(v[next], v[next + 1], v[next + 2], v[next + 3]);
						Quaternion.slerp(from, to, t, target.rotation);
					} else
						target.rotation.set(values[0], values[1], values[2], values[3]).normalize(target.rotation);
			}
		}
		return out;
	}

	// A pose of a count of bones.
	static function poseOf(count:Int):Array<Transform3d>
		return [for (_ in 0...count) new Transform3d()];

	// The times an animation is checked at: before its first key, on each key of its tracks, between each two keys at several fractions,
	// after its last, a spread of times across it, and times past its length looped as a layer loops them.
	static function timesOf(animation:Animation3d):Array<Float> {
		var keys:Array<Float> = [];
		for (track in animation.tracks)
			for (key in track.times)
				keys.push(key);
		keys.sort((a, b) -> a < b ? -1 : a > b ? 1 : 0);
		var times = [-1., -1e-9, 0, 1e-12];
		for (k in 0...keys.length) {
			if (k > 0 && keys[k] == keys[k - 1])
				continue;
			times.push(keys[k]);
			if (k + 1 < keys.length && keys[k + 1] > keys[k])
				for (f in [.001, .25, .5, .75, .999])
					times.push(keys[k] + (keys[k + 1] - keys[k]) * f);
		}
		var length = animation.duration;
		times.push(length);
		times.push(length + 1e-9);
		times.push(length + 1);
		for (i in 0...257)
			times.push(length * i / 256);
		if (length > 0)
			for (i in 0...100) {
				var time = i * .0731 + 1.7;
				times.push(time - Math.ffloor(time / length) * length);
			}
		return times;
	}

	/** Each bone's part's (bone * 3 + 0 for its position, 1 for its rotation, 2 for its scale) difference from the reference allowed:
		-1 for the parts the sampler evaluates or doesn't have a track of, compared to the bit, and for a part whose track the sampler
		folded into its base pose, a ten-thousandth of the track's largest number (twice that for a rotation, normalized).

		@param skeleton  The skeleton.
		@param animation  The animation.
		@param sampler  The animation's sampler for the skeleton.
		@return  The differences allowed. */
	public static function tolerancesOf(skeleton:Skeleton3d, animation:Animation3d, sampler:AnimationSampler3d):Array<Float> {
		var count = skeleton.bones.length;
		var tolerances = [for (_ in 0...count * 3) -1.];
		for (track in animation.tracks) {
			if (track.times.length == 0 || track.boneIndex < 0 || track.boneIndex >= count)
				continue;
			var part = track.property == Translation ? 0 : track.property == Rotation ? 1 : 2;
			var size = part == 1 ? 4 : 3,
				cubic = track.interpolation == CubicSpline;
			var largest = 0.;
			for (k in 0...track.times.length)
				for (c in 0...size)
					largest = Math.max(largest, Math.abs(track.values[cubic ? k * size * 3 + size + c : k * size + c]));
			// A later track of the part replaces an earlier one.
			tolerances[track.boneIndex * 3 + part] = largest * 1e-4 * (part == 1 ? 2 : 1) + 1e-12;
		}
		for (j in 0...sampler.kinds.length)
			tolerances[sampler.bones[j] * 3 + (sampler.kinds[j] & 3)] = -1;
		return tolerances;
	}

	// The numbers of a part of a transform: its position, its rotation or its scale.
	static function partOf(transform:Transform3d, part:Int):Array<Float>
		return switch part {
			case 0: [transform.position.x, transform.position.y, transform.position.z];
			case 1: [
					transform.rotation.x,
					transform.rotation.y,
					transform.rotation.z,
					transform.rotation.w
				];
			default: [transform.scale.x, transform.scale.y, transform.scale.z];
		}

	/** Whether a pose matches the reference's: each part to the bit, or a folded part within its tolerance, a rotation or its negation.

		@param sampled  The pose sampled.
		@param expected  The reference's pose.
		@param tolerances  Each part's difference allowed (tolerancesOf).
		@param count  The count of bones.
		@return  The first bone and part that doesn't match, or null. */
	public static function mismatchOf(sampled:Array<Transform3d>, expected:Array<Transform3d>, tolerances:Array<Float>, count:Int):Null<String> {
		for (bone in 0...count)
			for (part in 0...3) {
				var a = partOf(sampled[bone], part),
					b = partOf(expected[bone], part);
				var tolerance = tolerances[bone * 3 + part];
				var matches = true, negated = part == 1;
				for (c in 0...a.length) {
					if (tolerance < 0 ? !same(a[c], b[c]) : !(Math.abs(a[c] - b[c]) <= tolerance))
						matches = false;
					if (tolerance < 0 || !(Math.abs(a[c] + b[c]) <= tolerance))
						negated = false;
				}
				if (!matches && !negated)
					return 'bone $bone part $part ($a, expected $b, ${tolerance < 0 ? "to the bit" : 'within $tolerance'})';
			}
		return null;
	}

	// An animation sampled by its sampler and by the reference at its times: the tracks evaluated the same to the bit at each, the
	// tracks folded within their tolerance. Returns the sampler.
	static function sampledAsBefore(skeleton:Skeleton3d, animation:Animation3d, label:String):AnimationSampler3d {
		var count = skeleton.bones.length;
		var sampler = new AnimationSampler3d(skeleton, animation);
		var tolerances = tolerancesOf(skeleton, animation, sampler);
		var sampled = poseOf(count), expected = poseOf(count);
		var times = timesOf(animation);
		for (time in times) {
			reference(skeleton, animation, time, expected);
			// Written over a pose of another animation, so a part the sampler doesn't write is seen.
			for (transform in sampled)
				transform.position.set(99, 99, 99);
			sampler.sample(time, sampled);
			var mismatch = mismatchOf(sampled, expected, tolerances, count);
			check(mismatch == null, '$label at $time: $mismatch differs from the reference');
		}
		return sampler;
	}

	// A track of a bone's part.
	static function track(bone:Int, property:AnimationProperty3d, interpolation:KeyInterpolation, times:Array<Float>, values:Array<Float>):AnimationTrack3d
		return new AnimationTrack3d(bone, property, interpolation, times, values);

	// A key's values repeated for each of a count of keys.
	static function repeated(value:Array<Float>, count:Int):Array<Float>
		return [for (_ in 0...count) for (v in value) v];

	// The skeleton of the constructed tracks: ten bones in a chain, each at a rest of its own, one with a negative zero.
	static function skeleton():Skeleton3d {
		var bones = [];
		for (i in 0...10) {
			var rest = new Transform3d();
			rest.position.set(i * .5, i == 3 ? -0. : 1, -i);
			rest.rotation.set(.1 * i, .2, -.3, 1).normalize(rest.rotation);
			rest.scale.set(1, 1 + i * .1, 1);
			bones.push(new Bone3d('b$i', i - 1, rest));
		}
		return new Skeleton3d(bones);
	}

	// Evenly spaced times: a count of keys at a rate a second from a start, as a file stores them (each a float's rounding).
	static function even(count:Int, rate:Float, start = 0.):Array<Float>
		return [
			for (k in 0...count)
				haxe.io.FPHelper.i32ToFloat(haxe.io.FPHelper.floatToI32(start + k / rate))
		];

	// The constructed tracks, of every kind, in an animation over skeleton()'s bones.
	static function madeAnimation():Animation3d {
		var even81 = even(81, 24),
			uneven = [0., .1, .15, .6, .61, 1.4, 2.0],
			repeatedTimes = [0., .2, .2, .5, .5, .5, 1],
			unordered = [0., .5, .3, .8, 1],
			late = even(11, 10, .5);
		var turn = (k:Int) -> {
			var q = Quaternion.fromAxisAngle(0, 1, 0, k * .7);
			// Every other key the opposite sign, so slerp turns the shorter way.
			var s = k % 2 == 0 ? 1. : -1.;
				[q.x * s, q.y * s, q.z * s, q.w * s];
		};
		var steady = [0.18257418583505536, 0.3651483716701107, 0.5477225575051661, 0.7302967433402214];
		var tracks = [
			// Still: the same value at each key, written into the base pose.
			track(0, Translation, Linear, even81, repeated([1, 2, 3], 81)),
			track(0, Rotation, Linear, even81, repeated(steady, 81)),
			track(0, Scale, Step, uneven, repeated([2, 2, 2], 7)),
			track(1, Rotation, Step, uneven, repeated([0, 0, 1, 1], 7)),
			track(1, Translation, CubicSpline, [.4], [9, 9, 9, 4, 5, 6, 9, 9, 9]),
			// Still to the bit only at a key: a negative zero lost between keys, and a rotation too far from a length of 1 for slerp
			// to go straight.
			track(2, Translation, Linear, uneven, repeated([-0., 1, 2], 7)),
			track(2, Rotation, Linear, uneven, repeated([0, 0, .6, .6], 7)),
			// The same values with tangents: a cubic track moves between keys.
			track(2, Scale, CubicSpline, [0, 1], [1, 1, 1, 1, 1, 1, -1, -1, -1, 2, 2, 2, 1, 1, 1, 3, 3, 3]),
			// Moving, evenly spaced, of each part and kind.
			track(3, Translation, Linear, even81, [for (k in 0...81) for (c in 0...3) Math.sin(k * .3 + c)]),
			track(3, Rotation, Linear, even81, [for (k in 0...81) for (v in turn(k)) v]),
			track(3, Scale, Step, even81, [for (k in 0...81) for (c in 0...3) 1 + k * .01 * c]),
			track(4, Rotation, CubicSpline, late, [
				for (k in 0...11)
					for (part in 0...3)
						for (v in turn(k + part))
							v * (part == 1 ? 1 : .3)
			]),
			track(4, Translation, CubicSpline, late,
				[
					for (k in 0...11)
						for (part in 0...3)
							for (c in 0...3)
								Math.cos(k + part * 2 + c)
				]),
			track(4, Scale, Linear, late, [for (k in 0...11) for (c in 0...3) 1 + Math.sin(k + c) * .2]),
			// Moving, unevenly spaced, with repeated times and out of order.
			track(5, Translation, Linear, uneven, [for (k in 0...7) for (c in 0...3) k * k * .1 + c]),
			track(5, Rotation, Step, uneven, [for (k in 0...7) for (v in turn(k)) v]),
			track(5, Scale, Linear, repeatedTimes, [for (k in 0...7) for (c in 0...3) 1 + k * .2 - c * .1]),
			track(6, Rotation, Linear, repeatedTimes, [for (k in 0...7) for (v in turn(k)) v]),
			track(6, Translation, Linear, unordered, [for (k in 0...5) for (c in 0...3) k - c]),
			track(6, Scale, CubicSpline, unordered, [for (k in 0...5) for (part in 0...3) for (c in 0...3) 1 + (k + part + c) * .05]),
			// Two keys alone, and a track replaced by a later one of its bone's part: a moving one by a still one and a still one by a
			// moving one.
			track(7, Translation, Linear, [.2, .9], [0, 0, 0, 1, 2, 3]),
			track(7, Rotation, Linear, even81, [for (k in 0...81) for (v in turn(k)) v]),
			track(7, Rotation, Linear, uneven, repeated(steady, 7)),
			track(7, Scale, Step, uneven, repeated([3, 3, 3], 7)),
			track(7, Scale, Linear, uneven, [for (k in 0...7) for (c in 0...3) 1 + k * .1]),
			// Nearly still, folded: a millionth of noise, a rotation negated at every other key, and a cubic track of small tangents.
			track(8, Translation, Linear, even81, [for (k in 0...81) for (c in 0...3) (c + 1) * (1 + Math.sin(k * 1.3 + c) * 1e-6)]),
			track(8, Rotation, Linear, uneven,
				[
					for (k in 0...7)
						for (v in steady)
							v * (k % 2 == 0 ? 1 : -1) * (1 + Math.cos(k) * 1e-6)
				]),
			track(8, Scale, CubicSpline, [0, 1], [1e-6, 0, 0, 2, 2, 2, 0, 1e-6, 0, 0, 0, -1e-6, 2, 2, 2.000001, 0, 0, 0]),
			// Moving: noise of three ten-thousandths, past the tolerance, and a cubic track of the same values with large tangents.
			track(9, Translation, Linear, uneven, [for (k in 0...7) for (c in 0...3) 1 + (k == 3 ? 3e-4 : 0)]),
			track(9, Scale, CubicSpline, [0, 1], [.5, 0, 0, 2, 2, 2, 0, 0, 0, 0, 0, 0, 2, 2, 2, 0, 0, 0]),
			// Left out: a bone the skeleton doesn't have, and a track without keys.
			track(10, Translation, Linear, [0, 1], [0, 0, 0, 1, 1, 1]),
			track(-1, Translation, Linear, [0, 1], [0, 0, 0, 1, 1, 1]),
			track(6, Rotation, Linear, [], []),
		];
		return new Animation3d("Made", tracks);
	}

	static function madeTracks():Void {
		var bones = skeleton();
		var animation = madeAnimation();
		var tracks = animation.tracks;
		var sampler = sampledAsBefore(bones, animation, "the constructed tracks");
		// The tracks evaluated at each sample: each moving one, but not those still or replaced, a bone's still one after a moving one
		// of its part included.
		var moving = [
			for (j in 0...sampler.kinds.length)
				'${sampler.bones[j]}:${sampler.kinds[j] & 3}'
		];
		check(moving.join(",") == "1:1,2:1,2:2,3:0,3:1,3:2,4:1,4:0,4:2,5:0,5:1,5:2,6:1,6:0,6:2,7:0,7:2,9:0,9:2",
			'only the moving tracks are evaluated at each sample ($moving)');
		var lookups = [for (j in 0...sampler.kinds.length) sampler.kinds[j] >> 4];
		check(lookups.join(",") == "1,1,1,0,0,0,0,0,0,1,1,2,2,2,2,1,1,1,1", 'evenly spaced keys are guessed, rising keys searched, others scanned ($lookups)');
		check(sampler.base[0] == 1 && sampler.base[1] == 2 && sampler.base[7] == 2 && sampler.base[10] == 4 && sampler.base[12] == 6
			&& sampler.base[80] == 1 && sampler.base[87] == 2,
			"the still tracks are written into the base pose");
		// Each kind alone, so a track evaluated over another of its bone's part doesn't hide a difference.
		for (i in 0...tracks.length)
			sampledAsBefore(bones, new Animation3d("One", [tracks[i]]), 'track $i alone');
		// An animation without tracks is the rest pose.
		sampledAsBefore(bones, new Animation3d("Empty", []), "an animation without tracks");
	}

	// The robot of Gyre's skinning example, read from its file, from the checkout's root as the tests run.
	static function robotFile():Bytes {
		var path = "engines/gyre/examples/skinning/native/robot.glb";
		#if sys
		return sys.io.File.getBytes(path);
		#elseif js
		var buffer:Dynamic = js.Syntax.code("require('fs').readFileSync({0})", path);
		return Bytes.ofData(js.Syntax.code("{0}.buffer.slice({0}.byteOffset, {0}.byteOffset + {0}.byteLength)", buffer));
		#end
	}

	static function robot():Void {
		var contents = Models.contents(GltfFile.read(robotFile(), "robot.glb"), "robot.glb");
		var skeleton:Skeleton3d = contents.skeleton;
		var animations:Array<Animation3d> = contents.animations;
		check(skeleton != null && animations.length > 0, "the robot has a skeleton and animations");
		var dance = null;
		for (animation in animations) {
			var sampler = sampledAsBefore(skeleton, animation, 'the robot\'s ${animation.name}');
			if (animation.name == "Robot_Dance")
				dance = sampler;
		}
		check(dance != null, "the robot dances");
		var guessed = 0;
		for (kind in dance.kinds)
			if (kind >> 4 == 0)
				guessed++;
		check(dance.animation.tracks.length == 129 && dance.kinds.length == 10 && guessed == 10,
			'Robot_Dance evaluates 10 of its 129 tracks, 119 folded, each by a guess (${dance.kinds.length} of ${dance.animation.tracks.length}, $guessed guessed)');
	}

	static function main():Void {
		madeTracks();
		robot();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
