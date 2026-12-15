package helix.geometry;

import helix.math.Interpolate;
import helix.math.Quaternion;
import helix.math.Transform3d;

/** Represents an animation of a skeleton: tracks moving its bones over time. */
class Animation3d {
	/** Gets its name: empty when it doesn't have one. */
	public final name:String;

	/** Gets its tracks. */
	public final tracks:Array<AnimationTrack3d>;

	/** Gets how long it lasts, in seconds: the latest key of all its tracks; 0 without keys. */
	public var duration(get, never):Float;

	function get_duration():Float {
		var last = 0.;
		for (track in tracks)
			if (track.times.length > 0 && track.times[track.times.length - 1] > last)
				last = track.times[track.times.length - 1];
		return last;
	}

	/** Gets its events, in the order of their times, events of the same time in the order they were added. It is changed through
		`addEvent` and `removeEvents`, and shared with the animations created from it (`new`'s `events`). */
	public final events:Array<AnimationEvent>;

	/** Creates an animation.

		@param name  Its name.
		@param tracks  Its tracks.
		@param events  Optional. Its events, in the order of their times, retained rather than copied, so an animation created from
			another for another skeleton shares the other's. Empty by default. */
	public function new(name:String, tracks:Array<AnimationTrack3d>, ?events:Array<AnimationEvent>) {
		this.name = name;
		this.tracks = tracks;
		this.events = events != null ? events : [];
	}

	/** Adds an event, after the events of earlier or the same times. An event after `duration` is never passed.

		@param time  The moment, in seconds from the animation's start.
		@param name  Its name. */
	public function addEvent(time:Float, name:String):Void {
		var at = events.length;
		while (at > 0 && events[at - 1].time > time)
			at--;
		events.insert(at, new AnimationEvent(time, name));
	}

	/** Removes its events of a name, or every event.

		@param name  Optional. The events' name, or null for every event. Null by default. */
	public function removeEvents(?name:String):Void {
		var kept = 0;
		for (event in events)
			if (name != null && event.name != name)
				events[kept++] = event;
		events.resize(kept);
	}

	/** Returns a skeleton's pose at a time: its rest pose, with each track's part of its bone's transform at that time; a bone that isn't
		moved by any track retains its rest. Before a track's first key it retains the first; after its last, the last, so playing it
		over and over is the caller's (the time modulo `duration`).

		@param skeleton  The skeleton.
		@param time  The time, in seconds.
		@param out  Optional. Set to the pose, its transforms reused, grown or shrunk to fit.
		@return  Each bone's transform relative to its parent. */
	public function computePose(skeleton:Skeleton3d, time:Float, ?out:Array<Transform3d>):Array<Transform3d> {
		out = skeleton.computeRestPose(out);
		for (track in tracks) {
			var keys = track.times, count = keys.length;
			if (count == 0 || track.boneIndex < 0 || track.boneIndex >= out.length)
				continue;
			var size = track.property == Rotation ? 4 : 3,
				cubic = track.interpolation == CubicSpline;
			// A key's value starts here: after its in-tangent, for a cubic track.
			inline function at(key:Int):Int
				return cubic ? key * size * 3 + size : key * size;
			var v = track.values, target = out[track.boneIndex];
			// The key at or before the time, and how far on to the next.
			var k = 0;
			while (k + 1 < count && keys[k + 1] <= time)
				k++;
			var span = k + 1 < count ? keys[k + 1] - keys[k] : 0.,
				t = span > 0 && time > keys[k] ? (time - keys[k]) / span : 0.;
			if (time <= keys[0] || k + 1 >= count || track.interpolation == Step || span <= 0)
				t = 0;
			for (c in 0...size) {
				var a = v[at(k) + c], b = k + 1 < count ? v[at(k + 1) + c] : a;
				if (cubic && t > 0)
					// A key's tangents are a second's change, the curve's a span's.
					scratch[c] = Interpolate.hermite(a, span * v[at(k) + size + c], b, span * v[at(k + 1) - size + c], t);
				else
					scratch[c] = t == 0 ? a : a + (b - a) * t;
			}
			switch track.property {
				case Translation:
					target.position.set(scratch[0], scratch[1], scratch[2]);
				case Scale:
					target.scale.set(scratch[0], scratch[1], scratch[2]);
				case Rotation:
					if (track.interpolation == Linear && t > 0) {
						from.set(v[at(k)], v[at(k) + 1], v[at(k) + 2], v[at(k) + 3]);
						to.set(v[at(k + 1)], v[at(k + 1) + 1], v[at(k + 1) + 2], v[at(k + 1) + 3]);
						Quaternion.slerp(from, to, t, target.rotation);
					} else
						target.rotation.set(scratch[0], scratch[1], scratch[2], scratch[3]).normalize(target.rotation);
			}
		}
		return out;
	}

	// A key's components between keys, and two rotations to go between, reused.
	static final scratch = [0., 0, 0, 0];

	static final from = new Quaternion();

	static final to = new Quaternion();
}
