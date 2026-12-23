package helix.recast;

import helix.math.Trig;
import helix.math.Vector3;
import helix.recast.internal.Hr;
import helix.recast.internal.Io;

/** Represents where a body of one size may walk on a set of triangles, and the paths there: along floors, up ramps and stairs, and
	around walls.

	```haxe
	var data = NavigationMeshData.fromTriangles(positions, indices, {radius: 0.35, height: 1.8, stepHeight: 0.4});
	var path = new NavigationPath3d();
	if (data != null && data.findPath(from, to, path))
		for (i in 0...path.cornerCount)
			trace(path.getCorner(i));
	```

	It is stored in the module (`Recast.loadAsync`) until it is disposed. The paths of the same triangles and options are the same
	natively and in a page. */
class NavigationMeshData {
	/** Builds the data from triangles. A room is built in a few milliseconds. The arrays may be reused after it.

		It throws before the module is loaded, for an index without a corner, and for a radius or a height that isn't above 0.

		@param positions  The corners' x, y and z, in world units.
		@param indices  Three corners for each triangle, counterclockwise as seen from the side that is walked on.
		@param options  The body it is for.
		@return  The data, or null when there isn't any place the body can walk. */
	public static function fromTriangles(positions:Array<Float>, indices:Array<Int>, options:NavigationMesh3dOptions):Null<NavigationMeshData> {
		if (!Recast.loaded)
			throw "navigation mesh: Recast.loadAsync must have loaded the module first";
		if (!(options.radius > 0
			&& options.radius < Math.POSITIVE_INFINITY
			&& options.height > 0
			&& options.height < Math.POSITIVE_INFINITY))
			throw 'navigation mesh: the radius and the height must be above 0, not ${options.radius} and ${options.height}';
		var pointCount = Std.int(positions.length / 3),
			triangleCount = Std.int(indices.length / 3);
		Io.open(4 * (3 * pointCount + 3 * triangleCount));
		for (i in 0...3 * pointCount)
			Io.setFloat(i, positions[i]);
		for (i in 0...3 * triangleCount) {
			var index = indices[i];
			if (index < 0 || index >= pointCount)
				throw 'navigation mesh: index $index isn\'t one of the $pointCount corners';
			Io.setInt(3 * pointCount + i, index);
		}
		var slope = options.maxSlope > 0 ? Math.min(options.maxSlope, Math.PI / 2) : 0;
		// A little less than the slope's own, so one exactly that steep counts despite its corners' rounding.
		var mesh = Hr.meshBuild(pointCount, triangleCount, options.radius, options.height, options.stepHeight > 0 ? options.stepHeight : 0,
			Trig.cos(slope) - 1e-6);
		return mesh < 0 ? null : new NavigationMeshData(mesh);
	}

	/** Computes the shortest path between two places.

		Each is moved to the nearest ground: the start within the body's height above or below it and twice its radius across, so the
		middle of a body standing on the ground is accepted, and the end from anywhere. When the end can't be reached, the path leads to
		the reachable place nearest it (`NavigationPath3d.isPartial`).

		@param from  The start, in world units.
		@param to  The end, in world units.
		@param path  The path to write, its earlier corners replaced.
		@return  True when a path was found. False when the start isn't near the ground, or once the data is disposed: the path is then
			empty. */
	public function findPath(from:Vector3, to:Vector3, path:NavigationPath3d):Bool {
		path.makeEmpty();
		if (mesh < 0)
			return false;
		var count = Hr.meshFindPath(mesh, from.x, from.y, from.z, to.x, to.y, to.z);
		if (count <= 0)
			return false;
		Io.open(12 * count);
		for (i in 0...3 * count)
			path.places[i] = Io.getFloat(i);
		path.cornerCount = count;
		path.isPartial = Hr.pathIsPartial() != 0;
		return true;
	}

	/** Releases the data from the module. Paths found on it stay valid. */
	public function dispose():Void {
		if (mesh >= 0)
			Hr.meshDispose(mesh);
		mesh = -1;
	}

	// The module's handle, or -1 once disposed.
	@:allow(helix.recast)
	var mesh:Int;

	function new(mesh:Int)
		this.mesh = mesh;
}
