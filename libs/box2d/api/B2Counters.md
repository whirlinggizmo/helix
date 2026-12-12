# B2Counters

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2Counters.hx`](../src/helix/box2d/B2Counters.hx), `import helix.box2d.B2Counters;`

Counts that describe the size of a simulation. `b2World_GetCounters` returns one that Box2D populates.

```haxe
function new()
var byteCount:Int
var bodyCount:Int
var shapeCount:Int
var contactCount:Int
var jointCount:Int
var islandCount:Int
var stackUsed:Int
var staticTreeHeight:Int
var treeHeight:Int
var taskCount:Int
var colorCounts:Array<Int>
var awakeContactCount:Int
var recycledContactCount:Int
```

- `new`: Creates one, its fields zero.
- `byteCount`: Bytes of memory Box2D has allocated.
- `bodyCount`: The number of bodies.
- `shapeCount`: The number of shapes.
- `contactCount`: The number of contacts.
- `jointCount`: The number of joints.
- `islandCount`: The number of simulation islands.
- `stackUsed`: Bytes of Box2D's stack allocator in use.
- `staticTreeHeight`: The height of the static bodies' broad-phase tree.
- `treeHeight`: The height of the moving bodies' broad-phase trees, the tallest of them.
- `taskCount`: The number of tasks Box2D executed in the last step.
- `colorCounts`: The number of constraints in each of the 24 graph colors, the solver's groups of constraints that can be solved together. An array of 24 integers.
- `awakeContactCount`: Number of contacts touched by the collide pass (graph contacts + awake-set non-touching).
- `recycledContactCount`: Number of contacts recycled in the most recent step.
