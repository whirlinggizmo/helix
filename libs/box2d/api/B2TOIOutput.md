# B2TOIOutput

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2TOIOutput.hx`](../src/helix/box2d/B2TOIOutput.hx), `import helix.box2d.B2TOIOutput;`

The output of a time of impact computation. Box2D populates it.

```haxe
function new()
var state:B2TOIState
var point:B2Vec2
var normal:B2Vec2
var fraction:Float
```

- `new`: Creates one, its fields zero.
- `state`: The type of result.
- `point`: The hit point.
- `normal`: The hit normal.
- `fraction`: The sweep time of the collision.
