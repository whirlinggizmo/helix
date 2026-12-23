# NavigationMesh3dOptions

[Back to the library](README.md)

*class* in [`libs/recast/src/helix/recast/NavigationMesh3dOptions.hx`](../src/helix/recast/NavigationMesh3dOptions.hx), `import helix.recast.NavigationMesh3dOptions;`

Specifies the body a navigation mesh is for: how much room it requires, and what it climbs. In a game they are the values of the body that follows the paths.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{radius:Float, height:Float, ?stepHeight:Float, ?maxSlope:Float}
```

```haxe
final radius:Float
final height:Float
final stepHeight:Float = 0
final maxSlope:Float = Math.PI / 4
```

- `radius`: The body's radius, in world units, above 0. A path stays this far from walls.
- `height`: The body's height, in world units, above 0. A path doesn't lead under anything lower.
- `stepHeight`: The highest step that is climbed, in world units. 0 by default. The ground is measured in layers a sixth of the radius high, so a step higher by less than one of them may be climbed too.
- `maxSlope`: The steepest slope that is walked up, in radians, from 0 to π/2: π/4, 45 degrees, by default.
