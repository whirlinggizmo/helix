# B2ExplosionDef

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2ExplosionDef.hx`](../src/helix/box2d/B2ExplosionDef.hx), `import helix.box2d.B2ExplosionDef;`

Configures an explosion for `b2World_Explode`. The explosion considers each shape's geometry when it computes the impulse, and applies to circles, capsules and polygons.

```haxe
function new()
var maskBits:haxe.Int64
var position:B2Pos
var radius:Float
var falloff:Float
var impulsePerLength:Float
```

- `new`: Creates one containing Box2D's defaults, as `b2DefaultExplosionDef()` returns. The structs it contains are created with it.
- `maskBits`: The categories of shape the explosion affects. Defaults to all bits.
- `position`: The center of the explosion, in the world. Defaults to the origin.
- `radius`: The radius of the explosion, in length units. Defaults to 0.
- `falloff`: The distance beyond the radius over which the impulse falls to zero, in length units. Defaults to 0.
- `impulsePerLength`: The impulse applied for each unit of the shape's perimeter that faces the explosion. Negative for an implosion. Defaults to 0.
