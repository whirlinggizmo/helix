package helix.recast;

import helix.math.Vector3;
import helix.recast.internal.Hr;
import helix.recast.internal.Io;

/** Computes the velocities at which many bodies on one navigation mesh go around each other and its walls, all in one call. An engine
	sets each body as it is, computes, and moves the bodies itself.

	```haxe
	var crowd = new NavigationCrowd(data);
	crowd.bodyCount = bodies.length;
	for (i => body in bodies)
		crowd.setBody(i, body.position, body.velocity, body.desired, 0.35, true);
	crowd.computeVelocities();
	for (i => body in bodies)
		crowd.getVelocity(i, body.velocity);
	```

	Each body steers around the 8 nearest within 12 of its radii. It retains the walls near each body between calls, in the module, until it
	is disposed. */
class NavigationCrowd {
	/** Creates one without any bodies.

		@param data  The navigation mesh they move on. Once it is disposed, each body has the velocity it requested. */
	public function new(data:NavigationMeshData)
		crowd = data.mesh < 0 ? -1 : Hr.crowdCreate(data.mesh);

	/** Gets or sets how many bodies there are, 0 or more, clamped. Those added are at rest at the origin. */
	public var bodyCount(default, set):Int = 0;

	/** Sets a body.

		@param index  The body, from 0 to `bodyCount` less one. Another throws.
		@param position  Its place, in world units. Those further apart than the height the mesh was built for aren't in each other's way.
		@param velocity  Its velocity now. The y isn't read.
		@param desired  The velocity it would have without the others. The computed one isn't faster. The y isn't read.
		@param radius  Its radius.
		@param avoids  Whether it steers around the others. They go around it either way. */
	public function setBody(index:Int, position:Vector3, velocity:Vector3, desired:Vector3, radius:Float, avoids:Bool):Void {
		var at = startOf(index);
		values[at] = position.x;
		values[at + 1] = position.y;
		values[at + 2] = position.z;
		values[at + 3] = velocity.x;
		values[at + 4] = velocity.z;
		values[at + 5] = desired.x;
		values[at + 6] = desired.z;
		values[at + 7] = radius;
		values[at + 8] = avoids ? 1 : 0;
	}

	/** Computes every body's velocity from what was set. The same calls return the same velocities natively and in a page. */
	public function computeVelocities():Void {
		if (bodyCount == 0)
			return;
		if (crowd < 0) {
			for (i in 0...bodyCount) {
				var at = i * BODY;
				values[at + 9] = values[at + 5];
				values[at + 10] = values[at + 6];
			}
			return;
		}
		Io.open(4 * BODY * bodyCount);
		for (i in 0...BODY * bodyCount)
			Io.setFloat(i, values[i]);
		Hr.crowdCompute(crowd, bodyCount);
		// The module's memory may have grown.
		Io.open(4 * BODY * bodyCount);
		for (i in 0...bodyCount) {
			var at = i * BODY;
			values[at + 9] = Io.getFloat(at + 9);
			values[at + 10] = Io.getFloat(at + 10);
		}
	}

	/** Copies a body's velocity as last computed: across the ground, its y 0.

		@param index  The body, from 0 to `bodyCount` less one. Another throws.
		@param out  Optional. The velocity to write. Created when omitted.
		@return  The velocity. */
	public function getVelocity(index:Int, ?out:Vector3):Vector3 {
		var at = startOf(index);
		return (out == null ? new Vector3() : out).set(values[at + 9], 0, values[at + 10]);
	}

	/** Releases it from the module. After it, each body has the velocity it requested. */
	public function dispose():Void {
		if (crowd >= 0)
			Hr.crowdDispose(crowd);
		crowd = -1;
	}

	// A body's floats, as hr.h's HR_BODY: the nine set, then the velocity computed.
	static inline final BODY = 11;

	final values:Array<Float> = [];
	// The module's handle, or -1 once disposed.
	var crowd:Int;

	function startOf(index:Int):Int {
		if (index < 0 || index >= bodyCount)
			throw 'navigation crowd: body $index isn\'t one of its $bodyCount';
		return index * BODY;
	}

	function set_bodyCount(value:Int):Int {
		if (value < 0)
			value = 0;
		for (i in BODY * bodyCount...BODY * value)
			values[i] = 0;
		return bodyCount = value;
	}
}
