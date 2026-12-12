# ShapeSettings

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/ShapeSettings.hx`](../src/helix/jolt/ShapeSettings.hx), `import helix.jolt.ShapeSettings;`

Represents what a shape is built from: a hull's points, a mesh's triangles, a compound's parts. `Create` builds the shape.

```haxe
var hull = new ConvexHullShapeSettings();
hull.mPoints = points;
var result = hull.Create();
if (result.HasError())
	trace(result.GetError());
var shape = result.Get();
```

```haxe
var mUserData:Int
function Create():ShapeResult
```

- `mUserData`: Gets or sets the number the shape stores for the application. Defaults to 0.
- `Create`: Builds the shape.
  - returns: The result: the shape, or why it couldn't be built.
