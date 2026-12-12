# B2PlaneSolverResult

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2PlaneSolverResult.hx`](../src/helix/box2d/B2PlaneSolverResult.hx), `import helix.box2d.B2PlaneSolverResult;`

What `b2SolvePlanes` returns.

```haxe
function new()
var delta:B2Vec2
var iterationCount:Int
```

- `new`: Creates one, its fields zero.
- `delta`: The final translation, relative to the position the collision planes were found at.
- `iterationCount`: The number of iterations the plane solver used. Diagnostic.
