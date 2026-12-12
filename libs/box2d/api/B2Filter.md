# B2Filter

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2Filter.hx`](../src/helix/box2d/B2Filter.hx), `import helix.box2d.B2Filter;`

Decides which shapes collide. It applies to shape against shape and to shapes found by a query such as `b2World_CastRay`.

```haxe
function new()
var categoryBits:haxe.Int64
var maskBits:haxe.Int64
var groupIndex:Int
```

- `new`: Creates one containing Box2D's defaults, as `b2DefaultFilter()` returns. The structs it contains are created with it.
- `categoryBits`: The categories the shape belongs to, usually one bit for each kind of object in the application, such as static, dynamic or player. Defaults to 1.
- `maskBits`: The categories the shape collides with. A player might collide with static objects and other players only. Defaults to all bits.
- `groupIndex`: A group of shapes that never collide (negative) or always collide (positive), whatever the mask bits indicate. 0 doesn't have an effect. A ragdoll whose shapes share one unique negative index does not collide with itself. Defaults to 0.
