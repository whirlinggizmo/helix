# NavigationMeshData

[Back to the library](README.md)

*class* in [`libs/recast/src/helix/recast/NavigationMeshData.hx`](../src/helix/recast/NavigationMeshData.hx), `import helix.recast.NavigationMeshData;`
Types of other libraries it names: [`import helix.math.Vector3;`](../../math/api/Vector3.md).


Represents where a body of one size may walk on a set of triangles, and the paths there: along floors, up ramps and stairs, and around walls.

```haxe
var data = NavigationMeshData.fromTriangles(positions, indices, {radius: 0.35, height: 1.8, stepHeight: 0.4});
var path = new NavigationPath3d();
if (data != null && data.findPath(from, to, path))
	for (i in 0...path.cornerCount)
		trace(path.getCorner(i));
```

It is stored in the module (`Recast.loadAsync`) until it is disposed. The paths of the same triangles and options are the same natively and in a page.

```haxe
static function fromTriangles(positions:Array<Float>, indices:Array<Int>, options:NavigationMesh3dOptions):Null<NavigationMeshData>
function findPath(from:Vector3, to:Vector3, path:NavigationPath3d):Bool
function dispose():Void
```

- `fromTriangles`: Builds the data from triangles. A room is built in a few milliseconds. The arrays may be reused after it.
  - `positions`: The corners' x, y and z, in world units.
  - `indices`: Three corners for each triangle, counterclockwise as seen from the side that is walked on.
  - `options`: The body it is for.
  - returns: The data, or null when there isn't any place the body can walk.

  It throws before the module is loaded, for an index without a corner, and for a radius or a height that isn't above 0.
- `findPath`: Computes the shortest path between two places.
  - `from`: The start, in world units.
  - `to`: The end, in world units.
  - `path`: The path to write, its earlier corners replaced.
  - returns: True when a path was found. False when the start isn't near the ground, or once the data is disposed: the path is then empty.

  Each is moved to the nearest ground: the start within the body's height above or below it and twice its radius across, so the middle of a body standing on the ground is accepted, and the end from anywhere. When the end can't be reached, the path leads to the reachable place nearest it (`NavigationPath3d.reachesEnd`).
- `dispose`: Releases the data from the module. Paths found on it stay valid.
