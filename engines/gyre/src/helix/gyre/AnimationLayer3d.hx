package helix.gyre;

import helix.geometry.Animation3d;
import helix.math.Quaternion;
import helix.math.Transform3d;

/** Represents one animation playing on a model's skeleton, or on a part of it, blended from the animation before it.

	A layer is played, paused, resumed and stopped in the same way as everything else that plays over time. A layer follows its model's
	`Node3d.processMode`: while the scene is paused, the layer of a pausable model is stopped where it is, and its state is still
	`Playing`. A layer advances while its model is in one of the current scene's layers (`Scene.sceneLayers`), by the game's seconds, or by the real seconds when the
	model's mode is `Always`. */
class AnimationLayer3d {
	// Created by its model's skeleton: posing every bone (bone null), or one bone and those under it.
	@:allow(helix.gyre)
	function new(skeleton:ModelSkeleton, bone:Null<String>) {
		this.skeleton = skeleton;
		this.bone = bone;
	}

	/** Gets the name of the bone the layer starts at, or null for a layer that poses every bone, such as `Animator3d.base`. It is
		changed by `setBone`. */
	public var bone(default, null):String;

	/** Gets the name of the animation playing, or null when the layer is stopped. While a blend space plays, the name the blend space assigns the
		animation of the greatest weight. */
	public var animationName(default, null):String = null;

	/** Gets the layer's state. */
	public var state(default, null):PlayState = Stopped;

	/** Gets or sets the time in the animation, in seconds, from 0 to its `duration`. A time past either end is wrapped around in an animation that
		loops, and clamped in one that doesn't. While a blend space plays, the seconds into the blend's length. */
	public var time(default, set):Float = 0;

	/** Gets the length of the animation playing, or of the last one played, in seconds, 0 before the first. While a blend space plays, its
		animations' lengths averaged by their weights. */
	public var duration(default, null):Float = 0;

	/** Gets or sets how fast the animation plays. 1 by default. At 0 the animation is stopped where it is. A negative speed is clamped to 0. */
	public var speed(default, set):Float = 1;

	/** Gets or sets how strongly the layer's pose replaces the pose of the layers before it, from 0 to 1, clamped. 1 by default. */
	public var weight(default, set):Float = 1;

	/** Gets or sets the function called with the animation's name when an animation that doesn't loop reaches its end, or null. Null by
		default. */
	public var onComplete:String->Void = null;

	/** Gets or sets the function called with an event's name and its animation's name (`Animation3d.name`) when the layer's time passes
		one of the animation's events (`Animation3d.events`), or null. Null by default.

		It is called for the animation the layer plays, and in a blend space for the animation of the greatest weight alone, so the
		events of two runs blended aren't both reported. It is called as the layer advances, after the frame's fixed steps and before it
		is drawn: for each event passed, in their order, an event at the start reported as play starts, each loop's events again, and an
		event at a loop's end as the loop ends. An
		event skipped by setting `time` isn't reported, and the events of an animation being blended out aren't either. */
	public var onEvent(default, set):(eventName:String, animationName:String) -> Void = null;

	/** Gets the blend space playing, or null while the layer plays one animation or is stopped. */
	public var blendSpace(default, null):Null<BlendSpace> = null;

	/** Gets the position in the blend space across, set by `setBlendPosition`. */
	public var blendX(default, null):Float = 0;

	/** Gets the position in the blend space along, set by `setBlendPosition`. */
	public var blendY(default, null):Float = 0;

	/** Plays an animation from its start, blended from the pose before it.

		A play during another play's blend is blended from the pose as blended at that moment, which stands still while it is blended out.

		@param animationName  The animation's name, as listed by `AnimationLibrary.animationNames`, or the part after its last `|` (Blender
			writes `CharacterArmature|Run` for an armature's action) when exactly one animation's name ends so and the model doesn't contain an animation of that name.
		@param blendSeconds  Optional. The seconds over which the pose before it is blended out. 0.2 by default.
		@param loop  Optional. Whether the animation loops. True by default.
		@return  False when the model doesn't contain the animation. In that case the layer is unchanged. */
	public function play(animationName:String, blendSeconds:Float = 0.2, loop:Bool = true):Bool {
		var animation = skeleton.findAnimation(animationName);
		if (animation == null)
			return false;
		start(blendSeconds);
		space = null;
		blendSpace = null;
		current = animation;
		duration = animation.duration;
		@:bypassAccessor time = 0;
		this.loop = loop;
		state = Playing;
		this.animationName = animationName;
		return true;
	}

	/** Plays a blend space's animations in step from their start, blended from the pose before it as `play` is, at the layer's blend
		position. It loops.

		@param blendSpace  The blend space.
		@param blendSeconds  Optional. The seconds over which the pose before it is blended out. 0.2 by default.
		@return  False when the model doesn't contain one of its animations, or the blend space doesn't have any. In that case the layer
			is unchanged. */
	public function playBlendSpace(blendSpace:BlendSpace, blendSeconds:Float = 0.2):Bool {
		if (blendSpace == null)
			return false;
		installBlends();
		if (!findBlended(blendSpace))
			return false;
		start(blendSeconds);
		space = blendSpace;
		this.blendSpace = blendSpace;
		phase = 0;
		loop = true;
		state = Playing;
		weighBlend();
		return true;
	}

	/** Sets the position in the blend space the layer plays, which its animations' weights follow at once. It is retained while another
		animation or blend space is played. 0, 0 by default.

		@param x  The position across.
		@param y  The position along. */
	public function setBlendPosition(x:Float, y:Float):Void {
		skeleton.settle();
		blendX = x;
		blendY = y;
		if (space != null)
			weighBlend();
	}

	// The blend spaces' and the events' hooks, set by the first playBlendSpace and the first onEvent set (installBlends, installEvents),
	// so an application that doesn't play a blend space or listen to events doesn't link them: a layer's blend space found again after
	// the model's animations changed, its pose sampled, and an animation's events passed reported. Without initial values, as the
	// masks' hooks.
	static var relistBlend:Null<AnimationLayer3d->Void>;
	static var sampleBlend:Null<(AnimationLayer3d, Array<Transform3d>) -> Array<Transform3d>>;
	static var passEvents:Null<(AnimationLayer3d, Animation3d, Bool) -> Void>;

	// Installs the blend spaces.
	static function installBlends():Void {
		relistBlend = layer -> {
			if (layer.findBlended(layer.space))
				layer.weighBlend();
			else {
				layer.state = Stopped;
				layer.animationName = null;
				layer.blendSpace = null;
				layer.forget();
			}
		};
		sampleBlend = (layer, out) -> layer.sampleBlended(out);
	}

	// Installs the events.
	static function installEvents():Void
		passEvents = (layer, animation, loop) -> layer.reportEvents(animation, layer.passedFrom, layer.passedTo, loop);

	function set_onEvent(value:(eventName:String, animationName:String) -> Void):(eventName:String, animationName:String) -> Void {
		if (value != null && passEvents == null)
			installEvents();
		return onEvent = value;
	}

	// A play's start: the pose before it blended out over seconds, from where it is, and the layer blended in when it wasn't posing.
	function start(blendSeconds:Float):Void {
		skeleton.settle();
		var blending = blendSeconds > 0;
		if (current != null && presence > 0 && blending) {
			if (previous != null || frozen || space != null)
				freeze();
			else {
				previous = current;
				previousTime = time;
				previousLoop = this.loop;
				previousDuration = duration;
			}
			fade = 0;
			fadeRate = 1 / blendSeconds;
		} else {
			previous = null;
			frozen = false;
			fade = 1;
		}
		if (current == null || presence <= 0)
			presence = blending ? 0 : 1;
		presenceTarget = 1;
		presenceRate = blending ? 1 / blendSeconds : 0;
		if (!blending)
			presence = 1;
	}

	// The blend space's animations found by name into blended, sized to its points, and its version noted: false when one isn't the
	// model's or it doesn't have any.
	function findBlended(blendSpace:BlendSpace):Bool {
		var names = blendSpace.names;
		if (names.length == 0)
			return false;
		for (name in names)
			if (skeleton.findAnimation(name) == null)
				return false;
		blended.resize(0);
		for (name in names)
			blended.push(skeleton.findAnimation(name));
		while (weights.length < names.length)
			weights.push(0);
		weights.resize(names.length);
		spaceVersion = blendSpace.version;
		return true;
	}

	// The blend space's weights at the layer's position, its animation of the greatest weight current, and the blend's length; the time
	// at the same fraction of it.
	function weighBlend():Void {
		if (space.version != spaceVersion && !findBlended(space)) {
			stop(0);
			return;
		}
		space.computeWeights(blendX, blendY, weights);
		var length = 0., heaviest = 0;
		for (i in 0...weights.length) {
			length += weights[i] * blended[i].duration;
			if (weights[i] > weights[heaviest])
				heaviest = i;
		}
		current = blended[heaviest];
		currentPhase = space.phases[heaviest];
		animationName = space.names[heaviest];
		duration = length;
		@:bypassAccessor time = phase * length;
	}

	/** Changes the bones the layer poses while its animation plays on where it is, so an attack moves from the whole body to the
		upper body when the character starts to move. The bones it gains or loses are blended in or out.

		@param bone  The name of the bone the layer starts at, or null for every bone.
		@param blendSeconds  Optional. The seconds over which the change is blended. 0.2 by default.
		@return  False when the skeleton doesn't contain the bone. In that case the layer is unchanged. */
	public function setBone(bone:String, blendSeconds:Float = 0.2):Bool {
		if (bone != null && skeleton.findBone(bone) < 0)
			return false;
		installMasks();
		skeleton.settle();
		if (mask == null) {
			fitMask(this);
			settleMask();
		}
		this.bone = bone;
		fitMask(this);
		maskRate = blendSeconds > 0 ? 1 / blendSeconds : 0;
		if (maskRate == 0)
			settleMask();
		return true;
	}

	/** Pauses the layer where it is: the animation, a blend from the pose before, the layer's blend in or out and a change of its bone
		stand still until `resume`. */
	public function pause():Void {
		if (state == Playing)
			state = Paused;
	}

	/** Continues a paused animation. */
	public function resume():Void {
		if (state == Paused)
			state = Playing;
	}

	/** Stops the animation. The layer is blended out, so that only the layers before it are applied.

		@param blendSeconds  Optional. The seconds over which the layer is blended out. 0.2 by default. */
	public function stop(blendSeconds:Float = 0.2):Void {
		skeleton.settle();
		state = Stopped;
		animationName = null;
		blendSpace = null;
		presenceTarget = 0;
		presenceRate = blendSeconds > 0 ? 1 / blendSeconds : 0;
		if (presenceRate == 0)
			forget();
	}

	// The model's skeleton the layer poses.
	final skeleton:ModelSkeleton;
	// The animation playing, or fading out after a stop, its length and whether it loops; null when the layer doesn't pose anything.
	var current:Null<Animation3d> = null;
	var loop = true;
	// The blend space whose animations the layer poses, while it plays and is blended out after a stop; its animations by point, their
	// weights, the version they were found at, and the fraction of the blend's length played.
	var space:Null<BlendSpace> = null;
	final blended:Array<Animation3d> = [];
	final weights:Array<Float> = [];
	var spaceVersion = -1;
	var phase = 0.;
	// The phase of the blend space's point whose animation is current (BlendSpace.add), for its events.
	var currentPhase = 0.;
	// The times an advance moved an animation between, in its own seconds, for its events (passEvents).
	var passedFrom = 0.;
	var passedTo = 0.;
	// The animation blended out after a play, where it is, its length, whether it loops, and how far the blend has advanced (0 to 1) and how
	// fast (a second's change).
	var previous:Null<Animation3d> = null;
	var previousTime = 0.;
	var previousDuration = 0.;
	var previousLoop = true;
	var fade = 1.;
	var fadeRate = 0.;
	// The pose blended out after a play during a fade, as the fade had blended it then (frozen), each bone's transform; created at the
	// first such play and reused.
	var snapshot:Null<Array<Transform3d>> = null;
	var frozen = false;
	// How much of the layer's pose is applied (0 to 1), its target (0 or 1), and how fast (a second's change; 0 at once).
	var presence = 0.;
	var presenceTarget = 0.;
	var presenceRate = 0.;
	// Each bone's share of the layer's pose (0 to 1), its target (masked: 1 for the bones under bone), how fast, and the seconds the
	// mask advances by. Null until the masks are installed and the layer's mask is first fitted: every bone's share is then 1.
	var mask:Null<Array<Float>> = null;
	var masked:Null<Array<Float>> = null;
	var maskRate = 0.;
	var maskSeconds = 0.;

	// The masks' hooks, set by the first createAnimationLayer or setBone (installMasks), so an application playing its models' base layers alone
	// doesn't link them: a layer's mask fitted to its bone and its skeleton's bones, and advanced by maskSeconds. Without initial
	// values, as the renderer's hooks.
	static var fitMask:Null<AnimationLayer3d->Void>;
	static var advanceMask:Null<AnimationLayer3d->Void>;

	// Installs the masks.
	static function installMasks():Void {
		fitMask = fitBones;
		advanceMask = advanceBones;
	}

	// The bones under a layer's bone (every bone for null) marked in masked, the mask's length fitted to the skeleton's bones, a new
	// bone's share 0.
	static function fitBones(layer:AnimationLayer3d):Void {
		var skeleton = layer.skeleton, bone = layer.bone;
		if (layer.mask == null) {
			layer.mask = [];
			layer.masked = [];
		}
		var mask = layer.mask, masked = layer.masked;
		var bones = skeleton.boneCount();
		while (mask.length < bones) {
			mask.push(0);
			masked.push(0);
		}
		mask.resize(bones);
		masked.resize(bones);
		var start = bone == null ? -1 : skeleton.findBone(bone);
		for (i in 0...bones)
			masked[i] = bone == null || skeleton.isUnder(i, start) ? 1 : 0;
	}

	// A layer's mask moved toward its target by maskSeconds at its rate.
	static function advanceBones(layer:AnimationLayer3d):Void {
		var mask = layer.mask, masked = layer.masked;
		var change = layer.maskSeconds * layer.maskRate;
		for (i in 0...mask.length)
			if (mask[i] != masked[i])
				mask[i] = mask[i] < masked[i] ? Math.min(masked[i], mask[i] + change) : Math.max(masked[i], mask[i] - change);
	}

	// The mask set to its target at once.
	function settleMask():Void {
		for (i in 0...mask.length)
			mask[i] = masked[i];
	}

	// The pose as blended now, from the pose blended out to the animation playing, retained in the snapshot as the pose a play fades
	// from: a play during a fade starts from where the fade is, without a jump.
	function freeze():Void {
		var count = skeleton.boneCount();
		if (count == 0 || ModelSkeleton.layerPose.length < count) {
			previous = null;
			frozen = false;
			return;
		}
		if (snapshot == null)
			snapshot = [];
		var into = snapshot;
		while (into.length < count)
			into.push(new Transform3d());
		var own = sampleOwn(ModelSkeleton.layerPose);
		var from = previous != null ? skeleton.sample(previous, previousTime, ModelSkeleton.fromPose) : into;
		for (i in 0...count)
			blend(from[i], own[i], fade, into[i]);
		previous = null;
		frozen = true;
	}

	// The layer advanced by seconds: its time, the blends and the mask; then onComplete called when a non-looping animation ended. A
	// paused layer stands still, its blends and its mask included.
	function advance(seconds:Float):Void {
		if (state == Paused)
			return;
		var ended = false;
		// The animation whose events are passed, and the times it moves between in its own seconds.
		var reported:Null<Animation3d> = null, from = 0., to = 0., reportedLoop = true;
		if (space != null && current != null && (state == Playing || state == Stopped)) {
			var moved = duration > 0 ? seconds * speed / duration : 0;
			if (state == Playing && onEvent != null && current.events.length > 0) {
				reported = current;
				var at = phase + currentPhase;
				at -= Math.ffloor(at);
				from = at * current.duration;
				to = (at + moved) * current.duration;
			}
			phase += moved;
			phase -= Math.ffloor(phase);
			@:bypassAccessor time = phase * duration;
		} else if (current != null && (state == Playing || state == Stopped)) {
			if (state == Playing && onEvent != null && current.events.length > 0) {
				reported = current;
				from = time;
				to = time + seconds * speed;
				reportedLoop = loop;
			}
			@:bypassAccessor time = step(time + seconds * speed, duration, loop);
			if (!loop && time >= duration && state == Playing) {
				state = Complete;
				ended = true;
			}
		}
		if (previous != null || frozen) {
			if (previous != null)
				previousTime = step(previousTime + seconds * speed, previousDuration, previousLoop);
			fade += seconds * fadeRate;
			if (fade >= 1) {
				fade = 1;
				previous = null;
				frozen = false;
			}
		}
		if (presence != presenceTarget) {
			var change = seconds * presenceRate;
			presence = presence < presenceTarget ? Math.min(presenceTarget, presence + change) : Math.max(presenceTarget, presence - change);
			if (presence <= 0 && presenceTarget <= 0)
				forget();
		}
		if (mask != null) {
			maskSeconds = seconds;
			advanceMask(this);
		}
		if (reported != null) {
			// Passed in fields, as a Float passed through a function value is boxed natively.
			passedFrom = from;
			passedTo = to;
			passEvents(this, reported, reportedLoop);
		}
		if (ended && onComplete != null)
			onComplete(animationName);
	}

	// The events an animation passes moving from one time to another, each reported to onEvent in their order: from the first time
	// (included) to the second (excluded, but for the animation's end when it is reached). A move of more than a loop reports one
	// loop's events. A play from onEvent ends the reports.
	function reportEvents(animation:Animation3d, from:Float, to:Float, loop:Bool):Void {
		var length = animation.duration, events = animation.events;
		if (length <= 0 || to <= from)
			return;
		if (loop && to - from >= length) {
			from = 0;
			to = length;
		}
		// A loop's end, reached, is passed: its events there before the next loop's at its start.
		var wrapped = loop && to >= length;
		var end = wrapped ? length : to;
		for (i in 0...events.length) {
			var at = events[i].time;
			if (at >= from && (at < end || (wrapped || !loop && to >= length) && at <= length)) {
				onEvent(events[i].name, animation.name);
				if (current != animation || state != Playing && state != Complete)
					return;
			}
		}
		if (!wrapped)
			return;
		end = to - length;
		for (i in 0...events.length) {
			var at = events[i].time;
			if (at >= 0 && at < end) {
				onEvent(events[i].name, animation.name);
				if (current != animation || state != Playing)
					return;
			}
		}
	}

	// Whether the layer blends anything into a pose.
	function applies():Bool
		return current != null && presence > 0 && weight > 0;

	// Whether the layer's pose replaces every bone's whole, so its animation's sample is the pose apply leaves: its weight and presence
	// both 1, without a mask, a blend from the animation before or a frozen pose.
	function replacesPose():Bool
		return current != null && space == null && weight * presence >= 1 && mask == null && previous == null && !frozen;

	// The layer's pose blended into a pose, each bone by the layer's weight, its presence and the bone's share of the mask.
	function apply(pose:Array<Transform3d>):Void {
		if (!applies())
			return;
		var own = sampleOwn(ModelSkeleton.layerPose);
		if (previous != null)
			blendPoses(skeleton.sample(previous, previousTime, ModelSkeleton.fromPose), own, fade, own);
		else if (frozen && snapshot.length >= pose.length)
			for (i in 0...pose.length)
				blend(snapshot[i], own[i], fade, own[i]);
		var share = weight * presence;
		for (i in 0...pose.length) {
			var amount = mask == null ? share : share * mask[i];
			if (amount > 0)
				blend(pose[i], own[i], amount, pose[i]);
		}
	}

	// The layer's own pose sampled into out: its animation's at its time, or its blend space's animations each at the same fraction of its
	// length moved by its phase, blended by their weights (a weight's share of those blended so far).
	function sampleOwn(out:Array<Transform3d>):Array<Transform3d>
		return space == null ? skeleton.sample(current, time, out) : sampleBlend(this, out);

	// The blend space's animations sampled into out and blended (sampleOwn).
	function sampleBlended(out:Array<Transform3d>):Array<Transform3d> {
		var sum = 0.;
		var mix = ModelSkeleton.mixPose;
		for (i in 0...weights.length) {
			var w = weights[i];
			if (w <= 0)
				continue;
			var animation = blended[i];
			var at = phase + space.phases[i];
			at -= Math.ffloor(at);
			if (sum == 0)
				skeleton.sample(animation, at * animation.duration, out);
			else {
				skeleton.sample(animation, at * animation.duration, mix);
				var amount = w / (sum + w);
				for (b in 0...out.length)
					blend(out[b], mix[b], amount, out[b]);
			}
			sum += w;
		}
		return out;
	}

	// The animations found again by name in the model's list, after it changed: one that isn't there any more stops the layer.
	function relist():Void {
		if (previous != null) {
			previous = skeleton.findAnimation(previous.name);
			if (previous != null)
				previousDuration = previous.duration;
			else
				fade = 1;
		}
		if (current == null)
			return;
		if (space != null) {
			relistBlend(this);
			return;
		}
		var found = skeleton.findAnimation(current.name);
		if (found == null) {
			state = Stopped;
			animationName = null;
			forget();
			return;
		}
		current = found;
		duration = found.duration;
	}

	// The animation and the blend from the one before discarded, once the layer has been blended out.
	function forget():Void {
		presence = 0;
		current = null;
		space = null;
		previous = null;
		frozen = false;
		fade = 1;
	}

	// A time moved on in an animation of a length: wrapped when it loops, stopped at its end when it doesn't.
	static function step(time:Float, length:Float, loop:Bool):Float {
		if (length <= 0)
			return 0;
		if (loop)
			return time - Math.ffloor(time / length) * length;
		return time > length ? length : time < 0 ? 0 : time;
	}

	// Two poses blended bone by bone into out (which may be either).
	static function blendPoses(from:Array<Transform3d>, to:Array<Transform3d>, amount:Float, out:Array<Transform3d>):Void
		for (i in 0...out.length)
			blend(from[i], to[i], amount, out[i]);

	// Two transforms blended into out: their positions and scales straight, their rotations along the shorter arc.
	static function blend(from:Transform3d, to:Transform3d, amount:Float, out:Transform3d):Void {
		if (amount >= 1) {
			out.copyFrom(to);
			return;
		}
		var a = from.position, b = to.position;
		out.position.set(a.x + (b.x - a.x) * amount, a.y + (b.y - a.y) * amount, a.z + (b.z - a.z) * amount);
		var s = from.scale, t = to.scale;
		out.scale.set(s.x + (t.x - s.x) * amount, s.y + (t.y - s.y) * amount, s.z + (t.z - s.z) * amount);
		Quaternion.slerp(from.rotation, to.rotation, amount, out.rotation);
	}

	function set_time(value:Float):Float {
		skeleton.settle();
		time = value >= 0 && value <= duration ? value : Math.isFinite(value) ? step(value, duration, loop) : 0;
		if (space != null)
			phase = duration > 0 ? time / duration : 0;
		return time;
	}

	function set_speed(value:Float):Float
		return speed = value > 0 ? value : 0;

	function set_weight(value:Float):Float {
		skeleton.settle();
		return weight = value > 0 ? (value < 1 ? value : 1) : 0;
	}
}
