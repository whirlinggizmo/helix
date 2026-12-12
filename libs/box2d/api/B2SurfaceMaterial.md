# B2SurfaceMaterial

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2SurfaceMaterial.hx`](../src/helix/box2d/B2SurfaceMaterial.hx), `import helix.box2d.B2SurfaceMaterial;`

The surface properties of a shape, which is the 2D boundary. A chain can have one for each segment.

```haxe
function new()
var friction:Float
var restitution:Float
var rollingResistance:Float
var tangentSpeed:Float
var userMaterialId:haxe.Int64
var customColor:Int
```

- `new`: Creates one containing Box2D's defaults, as `b2DefaultSurfaceMaterial()` returns. The structs it contains are created with it.
- `friction`: The Coulomb (dry) friction coefficient, usually 0 to 1. Defaults to 0.6.
- `restitution`: The coefficient of restitution (bounce), usually 0 to 1. Defaults to 0.
- `rollingResistance`: The rolling resistance, usually 0 to 1. Defaults to 0.
- `tangentSpeed`: The speed of the surface along its tangent, in meters per second, as on a conveyor belt. Defaults to 0.
- `userMaterialId`: A number the application chooses to identify the material. It is passed to the friction and restitution callbacks and returned with query results, and Box2D doesn't use it otherwise. Defaults to 0.
- `customColor`: The color to debug draw the shape with, as 0xRRGGBB. Defaults to 0, which draws the usual color.
