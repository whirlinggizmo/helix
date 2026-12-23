# NavigationCrowd

[Back to the library](README.md)

*class* in [`libs/recast/src/helix/recast/NavigationCrowd.hx`](../src/helix/recast/NavigationCrowd.hx), `import helix.recast.NavigationCrowd;`
Types of other libraries it names: [`import helix.math.Vector3;`](../../math/api/Vector3.md).


Computes the velocities at which many bodies on one navigation mesh go around each other and its walls, all in one call. An engine sets each body as it is, computes, and moves the bodies itself.

```haxe
var crowd = new NavigationCrowd(data);
crowd.bodyCount = bodies.length;
for (i => body in bodies)
	crowd.setBody(i, body.position, body.velocity, body.desired, 0.35, true);
crowd.computeVelocities();
for (i => body in bodies)
	crowd.getVelocity(i, body.velocity);
```

Each body steers around the 8 nearest within 12 of its radii. It retains the walls near each body between calls, in the module, until it is disposed.

```haxe
function new(data:NavigationMeshData)
var bodyCount(default, set):Int
function setBody(index:Int, position:Vector3, velocity:Vector3, desired:Vector3, radius:Float, avoids:Bool):Void
function computeVelocities():Void
function getVelocity(index:Int, ?out:Vector3):Vector3
function dispose():Void
```

- `new`: Creates one without any bodies.
  - `data`: The navigation mesh they move on. Once it is disposed, each body has the velocity it requested.
- `bodyCount`: Gets or sets how many bodies there are, 0 or more, clamped. Those added are at rest at the origin.
- `setBody`: Sets a body.
  - `index`: The body, from 0 to `bodyCount` less one. Another throws.
  - `position`: Its place, in world units. Those further apart than the height the mesh was built for aren't in each other's way.
  - `velocity`: Its velocity now. The y isn't read.
  - `desired`: The velocity it would have without the others. The computed one isn't faster. The y isn't read.
  - `radius`: Its radius.
  - `avoids`: Whether it steers around the others. They go around it either way.
- `computeVelocities`: Computes every body's velocity from what was set. The same calls return the same velocities natively and in a page.
- `getVelocity`: Copies a body's velocity as last computed: across the ground, its y 0.
  - `index`: The body, from 0 to `bodyCount` less one. Another throws.
  - `out`: Optional. The velocity to write. Created when omitted.
  - returns: The velocity.
- `dispose`: Releases it from the module. After it, each body has the velocity it requested.
