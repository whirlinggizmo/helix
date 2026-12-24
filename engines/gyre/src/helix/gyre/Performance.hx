package helix.gyre;

/** Represents what the last frame cost: the milliseconds spent on each part of it and the counts of what it did, read from
	`Application.performance` at any time, to display on a HUD or to discover what a slow frame spends its time on. Each frame's
	figures replace the last's. A time's name ends in `Time` and is in milliseconds; the rest are counts.

	The times are measured on the CPU: `drawTime` is the commands' recording, not the GPU's work, which appears in `presentTime` when the
	GPU is behind. `computeAverage` averages the last frames, so a figure on a HUD doesn't change every frame.

	```haxe
	var p = app.performance.computeAverage(60, average);
	label.text = '${p.frameTime} ms: physics ${p.physicsTime}, draw ${p.drawTime}, ${p.drawCount} draws';
	``` */
@:allow(helix.gyre)
class Performance {
	/** Gets the milliseconds spent on the frame's work, from reading the input to presenting the frame. The time between frames, which
		also contains the wait for the next, is `Application.fps`'s. */
	public var frameTime(default, null):Float = 0;

	/** Gets the milliseconds spent in the application's code: the scene's `update` and `fixedUpdate`, and the tweens. */
	public var updateTime(default, null):Float = 0;

	/** Gets the milliseconds spent on the fixed steps' collision: the bodies moved and pushed, the touches detected and reported. */
	public var physicsTime(default, null):Float = 0;

	/** Gets the milliseconds spent on the skinned models' animations: their layers sampled and blended, and their bones placed. */
	public var animationTime(default, null):Float = 0;

	/** Gets the milliseconds spent on the skinned models' skins: each bone's matrix for the GPU computed from its pose. */
	public var skinningTime(default, null):Float = 0;

	/** Gets the milliseconds spent drawing on the CPU: the layers culled, sorted and their commands recorded, the skins apart
		(`skinningTime`). */
	public var drawTime(default, null):Float = 0;

	/** Gets the milliseconds spent ending and presenting the frame: the GPU's work appears here when the CPU waits on it, and the display's
		when presenting waits for it (vsync). */
	public var presentTime(default, null):Float = 0;

	/** Gets the number of fixed steps the frame executed: 0, 1, or more after a slow frame. */
	public var physicsStepCount(default, null):Int = 0;

	/** Gets the number of draws submitted to the GPU, the shadows' included. */
	public var drawCount(default, null):Int = 0;

	/** Gets the number of the draws that drew shadow maps. */
	public var shadowDrawCount(default, null):Int = 0;

	/** Gets the number of instances drawn, over every draw: a draw of 200 models is 200. */
	public var instanceCount(default, null):Int = 0;

	/** Gets the number of triangles drawn, over every draw and instance. */
	public var triangleCount(default, null):Int = 0;

	/** Gets the number of bodies moved in a step, 2D and 3D, averaged over the frame's steps; the last frame with steps' while a frame
		doesn't have any. */
	public var bodyCount(default, null):Int = 0;

	/** Gets the number of colliders in the stepped layers, bodies included, averaged as `bodyCount`. */
	public var colliderCount(default, null):Int = 0;

	/** Gets the number of colliders the layers' grids found near a body's path, a cast or a query, each then tested: the work of the
		broad phase passed to the shapes'. */
	public var colliderTestCount(default, null):Int = 0;

	/** Gets the number of mesh colliders' triangles found near a body's path, a cast or a query, each then tested. A body
		reuses those it found while it stays near them and the solids don't change, and they aren't counted again. */
	public var triangleTestCount(default, null):Int = 0;

	/** Gets the number of skinned models whose skins were computed. */
	public var skinnedModelCount(default, null):Int = 0;

	/** Gets the number of bones computed for the skins, over every skinned model. */
	public var boneCount(default, null):Int = 0;

	// The frame being measured, written by the engine's parts as they run; published to the application's at the frame's end.
	static final counting = new Performance();
	// The figures summed over the steps, for bodyCount and colliderCount.
	static var stepBodies = 0;
	static var stepColliders = 0;

	// The last frames' figures, the most frames computeAverage reads, reused in turn; and the next to write and how many are written.
	final history:Array<Performance> = [];
	var historyNext = 0;
	var historyCount = 0;

	/** The most frames `computeAverage` averages. */
	public static inline final HISTORY = 120;

	/** Creates a set of figures, all 0, for `computeAverage` to write to. */
	public function new() {}

	/** Writes the averages of the last frames' figures, each count rounded.

		@param frameCount  How many of the last frames to average, from 1 to `HISTORY`; fewer while the application hasn't drawn that many.
		@param out  The figures to write to; new ones when omitted.
		@return  The averages: `out` when provided. */
	public function computeAverage(frameCount:Int, ?out:Performance):Performance {
		if (out == null)
			out = new Performance();
		var n = Std.int(Math.min(Math.max(frameCount, 1), historyCount));
		out.clear();
		if (n == 0)
			return out;
		for (i in 0...sumTimes.length)
			sumTimes[i] = 0;
		for (i in 0...sumCounts.length)
			sumCounts[i] = 0;
		for (k in 0...n)
			addToSums(history[(historyNext - 1 - k + HISTORY) % HISTORY]);
		writeAverages(out, n);
		return out;
	}

	// Every figure 0.
	function clear():Void {
		frameTime = updateTime = physicsTime = animationTime = skinningTime = drawTime = presentTime = 0;
		physicsStepCount = drawCount = shadowDrawCount = instanceCount = triangleCount = bodyCount = colliderCount = colliderTestCount = triangleTestCount = skinnedModelCount = boneCount = 0;
	}

	// Another's figures copied.
	function copyFrom(other:Performance):Void {
		frameTime = other.frameTime;
		updateTime = other.updateTime;
		physicsTime = other.physicsTime;
		animationTime = other.animationTime;
		skinningTime = other.skinningTime;
		drawTime = other.drawTime;
		presentTime = other.presentTime;
		physicsStepCount = other.physicsStepCount;
		drawCount = other.drawCount;
		shadowDrawCount = other.shadowDrawCount;
		instanceCount = other.instanceCount;
		triangleCount = other.triangleCount;
		bodyCount = other.bodyCount;
		colliderCount = other.colliderCount;
		colliderTestCount = other.colliderTestCount;
		triangleTestCount = other.triangleTestCount;
		skinnedModelCount = other.skinnedModelCount;
		boneCount = other.boneCount;
	}

	// The seconds of a clock that only differences of are read, as milliseconds.
	static inline function now():Float
		return haxe.Timer.stamp() * 1000;

	// The application's performance created as it is first read, and the frames' figures published to it from the next frame on.
	static function install(application:Application):Performance {
		Application.publishPerformance = publishTo;
		begin();
		return new Performance();
	}

	// A frame's measuring begun: the counts and times 0, but the bodies and colliders of the last frame with steps.
	static function begin():Void {
		var keptBodies = counting.bodyCount,
			keptColliders = counting.colliderCount;
		counting.clear();
		counting.bodyCount = keptBodies;
		counting.colliderCount = keptColliders;
		stepBodies = stepColliders = 0;
		posingTime = 0;
	}

	// The milliseconds of the frame's drawing in which models were posed (ModelSkeleton.poseSkins), counted as animationTime.
	static var posingTime = 0.;

	// A frame's figures, its frameTime and drawTime written to counting (drawTime the whole drawing yet), published to an application's
	// performance, which retains them in its history; then the next frame's measuring begun.
	static function publishTo(application:Application):Void {
		var c = counting;
		c.drawTime = Math.max(0, c.drawTime - c.presentTime - c.skinningTime - posingTime);
		if (c.physicsStepCount > 0) {
			c.bodyCount = Math.round(stepBodies / c.physicsStepCount);
			c.colliderCount = Math.round(stepColliders / c.physicsStepCount);
		}
		var p = application.measured;
		if (p != null) {
			p.copyFrom(c);
			// Allocated at the first frame, so a frame after it doesn't allocate.
			if (p.history.length == 0)
				for (_ in 0...HISTORY)
					p.history.push(new Performance());
			p.history[p.historyNext].copyFrom(c);
			p.historyNext = (p.historyNext + 1) % HISTORY;
			if (p.historyCount < HISTORY)
				p.historyCount++;
		}
		begin();
	}

	// A step's bodies and colliders counted, of one layer.
	static inline function countStep(bodies:Int, colliders:Int):Void {
		stepBodies += bodies;
		stepColliders += colliders;
	}

	// A draw submitted counted: its elements (three a triangle) and instances.
	static inline function countDraw(elementCount:Int, instanceCount:Int):Void {
		counting.drawCount++;
		counting.instanceCount += instanceCount;
		counting.triangleCount += Std.int(elementCount / 3) * instanceCount;
	}

	// A shadow map's draw counted, as countDraw and among the shadows'.
	static inline function countShadowDraw(elementCount:Int, instanceCount:Int):Void {
		countDraw(elementCount, instanceCount);
		counting.shadowDrawCount++;
	}

	// The figures of several frames summed, for computeAverage, reused so it doesn't allocate: the times, then the counts.
	static final sumTimes = [for (_ in 0...7) 0.];
	static final sumCounts = [for (_ in 0...11) 0.];

	// A frame's figures added to the sums.
	static function addToSums(p:Performance):Void {
		sumTimes[0] += p.frameTime;
		sumTimes[1] += p.updateTime;
		sumTimes[2] += p.physicsTime;
		sumTimes[3] += p.animationTime;
		sumTimes[4] += p.skinningTime;
		sumTimes[5] += p.drawTime;
		sumTimes[6] += p.presentTime;
		sumCounts[0] += p.physicsStepCount;
		sumCounts[1] += p.drawCount;
		sumCounts[2] += p.shadowDrawCount;
		sumCounts[3] += p.instanceCount;
		sumCounts[4] += p.triangleCount;
		sumCounts[5] += p.bodyCount;
		sumCounts[6] += p.colliderCount;
		sumCounts[7] += p.colliderTestCount;
		sumCounts[8] += p.triangleTestCount;
		sumCounts[9] += p.skinnedModelCount;
		sumCounts[10] += p.boneCount;
	}

	// The sums of n frames written to figures as their averages.
	static function writeAverages(out:Performance, n:Int):Void {
		out.frameTime = sumTimes[0] / n;
		out.updateTime = sumTimes[1] / n;
		out.physicsTime = sumTimes[2] / n;
		out.animationTime = sumTimes[3] / n;
		out.skinningTime = sumTimes[4] / n;
		out.drawTime = sumTimes[5] / n;
		out.presentTime = sumTimes[6] / n;
		out.physicsStepCount = Math.round(sumCounts[0] / n);
		out.drawCount = Math.round(sumCounts[1] / n);
		out.shadowDrawCount = Math.round(sumCounts[2] / n);
		out.instanceCount = Math.round(sumCounts[3] / n);
		out.triangleCount = Math.round(sumCounts[4] / n);
		out.bodyCount = Math.round(sumCounts[5] / n);
		out.colliderCount = Math.round(sumCounts[6] / n);
		out.colliderTestCount = Math.round(sumCounts[7] / n);
		out.triangleTestCount = Math.round(sumCounts[8] / n);
		out.skinnedModelCount = Math.round(sumCounts[9] / n);
		out.boneCount = Math.round(sumCounts[10] / n);
	}
}
