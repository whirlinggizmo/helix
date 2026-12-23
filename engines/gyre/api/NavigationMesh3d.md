# NavigationMesh3d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/NavigationMesh3d.hx`](../src/helix/gyre/NavigationMesh3d.hx), `import helix.gyre.NavigationMesh3d;`
Types of other libraries it names: [`import helix.math.Vector3;`](../../../libs/math/api/Vector3.md), [`import helix.recast.NavigationMesh3dOptions;`](../../../libs/recast/api/NavigationMesh3dOptions.md), [`import helix.recast.NavigationPath3d;`](../../../libs/recast/api/NavigationPath3d.md).


Represents where a body of one size may walk in a level, and the paths there, around walls and up stairs and ramps: a hero sent to a place clicked, a monster chasing it.

It is built from the solid colliders at and under a node, so a path leads around whatever stops a body.

```haxe
var navigation = new NavigationMesh3d(level, {radius: 0.35, height: 1.8, stepHeight: 0.4});
var path = new NavigationPath3d();

// When a place is clicked:
if (navigation.findPath(hero.transform.position, clicked, path))
	corner = 1;
```

A `NavigationAgent3d` moves a body along such a path, around the other agents.

Triggers, one-way colliders, disabled colliders, and bodies with what is under them are left out. The colliders' groups aren't considered. It is built once the colliders' meshes are loaded, and it isn't built again when a collider moves or is added (`rebuild`). It is disposed with its node.

The paths are found by Recast and Detour, through helix-recast. A page fetches its module, `recast.wasm`, which the build copies beside it with a line in its hxml: `--macro helix.recast.Recast.copyWasm("web")`. An application that doesn't create a navigation mesh doesn't include it.

```haxe
function new(level:Node3d, options:NavigationMesh3dOptions)
var ready(get, never):Bool
var failed(default, null):Bool
function rebuild():Void
function findPath(from:Vector3, to:Vector3, path:NavigationPath3d):Bool
function dispose():Void
```

- `new`: Creates a navigation mesh, which is built during the next frame, or once the module and the meshes under the node are loaded.
  - `level`: The node whose colliders it is built from, its own included.
  - `options`: The size of the body it is for. A radius or a height that isn't above 0 throws.
- `ready`: Gets a value indicating whether it is built, so paths are found. It stays true while it is built again: paths are found on the earlier one until then.
- `failed`: Gets a value indicating whether the last build failed, such as for a level without any ground. The reason is logged.
- `rebuild`: Builds it again from the colliders as they are then, during the next frame. A door that opened is walked through after it.
- `findPath`: Computes the shortest path between two places.
  - `from`: The start, in world units.
  - `to`: The end, in world units.
  - `path`: The path to write, its earlier corners replaced.
  - returns: True when a path was found. False before it is built, or when the start isn't near the ground: the path is then empty.

  Each is moved to the nearest ground: the start within the body's height above or below it and twice its radius across, so a body's own position is accepted, and the end from anywhere, so a place clicked on a wall leads to its foot. When the end can't be reached, the path leads to the reachable place nearest it (`NavigationPath3d.isPartial`).
- `dispose`: Releases it. Paths already found stay valid.
