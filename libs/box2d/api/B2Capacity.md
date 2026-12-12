# B2Capacity

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2Capacity.hx`](../src/helix/box2d/B2Capacity.hx), `import helix.box2d.B2Capacity;`

Expected counts that allow a world to reserve memory when it is created and avoid allocating while it executes. Every field defaults to 0, which doesn't reserve any memory.

```haxe
function new()
var staticShapeCount:Int
var dynamicShapeCount:Int
var staticBodyCount:Int
var dynamicBodyCount:Int
var contactCount:Int
var arenaByteCount:Int
```

- `new`: Creates one, its fields zero.
- `staticShapeCount`: The expected number of static shapes.
- `dynamicShapeCount`: The expected number of dynamic and kinematic shapes.
- `staticBodyCount`: The expected number of static bodies.
- `dynamicBodyCount`: The expected number of dynamic and kinematic bodies.
- `contactCount`: The expected number of contacts.
- `arenaByteCount`: The bytes to reserve for temporary allocations.
