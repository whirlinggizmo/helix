# helix-recast

Paths around a level's walls for Haxe: where a body of one size may walk on a set of triangles, and the shortest way between two places
there, up its ramps and stairs. It is built on [Recast and Detour](https://github.com/recastnavigation/recastnavigation) 1.6. Natively
they are compiled into the application by hxcpp. In a page they execute as a WebAssembly module (`recast.wasm`, 41 KB gzip) that the
library ships, so neither target requires a C++ toolchain beyond hxcpp's.

It depends on helix-math. The same triangles and options give the same paths natively and in a page, to the bit, and the same
bodies the same velocities.

```hxml
-lib helix-recast
--macro helix.recast.Recast.copyWasm("web")
```

```haxe
import helix.recast.*;

Recast.loadAsync(() -> {
	var data = NavigationMeshData.fromTriangles(positions, indices, {radius: 0.35, height: 1.8, stepHeight: 0.4});
	var path = new NavigationPath3d();
	if (data != null && data.findPath(from, to, path))
		for (i in 0...path.cornerCount)
			trace(path.getCorner(i));
});
```

The names are the library's own, rather than Recast's: sizes are in world units and radians, not cells and degrees, and a path states
whether it is partial. Gyre's `NavigationMesh3d` builds one from a level's colliders.

`NavigationCrowd` computes the velocities at which many bodies go around each other and the walls, by Detour's avoidance. It doesn't move
them: Gyre's `NavigationAgent3d` does.

[examples/path](examples/path/) prints a path around a wall. [llms.txt](llms.txt) is a one-page summary for agents.

## Building it

`python3 tools/gen_recast.py` in the checkout vendors the sources from the pinned release, writes hxcpp's list of them
(`vendor/recast/files.xml`), and builds `wasm/recast.wasm` with Emscripten. Its tests find the same paths in Node and natively, and
compare the two: `python3 helix.py test --native recast`.

## Third-party code

- [Recast and Detour](https://github.com/recastnavigation/recastnavigation) 1.6.0, by Mikko Mononen: `vendor/recast`, unchanged, and in
  `wasm/recast.wasm`. zlib license, `vendor/recast/License.txt`.
