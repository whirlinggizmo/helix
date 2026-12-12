# TransformedShape

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/TransformedShape.hx`](../src/helix/jolt/TransformedShape.hx), `import helix.jolt.TransformedShape;`

Represents a body's shape where the body is, returned by `BodyInterface.GetTransformedShape`, for querying a query's hit. Read as the body was when returned.

```haxe
function new()
var mBodyID(default, null):BodyID
var mShape(default, null):Shape
function GetWorldTransform(?out:RMat44):RMat44
function GetWorldSpaceBounds(?out:AABox):AABox
function GetWorldSpaceSurfaceNormal(inSubShapeID:SubShapeID, inPosition:RVec3, ?out:Vec3):Vec3
```

- `new`: Creates an empty transformed shape, to populate with `BodyInterface.GetTransformedShape`.
- `mBodyID`: Gets the body.
- `mShape`: Gets the shape.
- `GetWorldTransform`: Returns the transform of the shape.
  - `out`: Optional. The transform to populate; a new one when omitted.
  - returns: The transform.
- `GetWorldSpaceBounds`: Returns the shape's bounds in the world.
  - `out`: Optional. The box to populate; a new one when omitted.
  - returns: The bounds.
- `GetWorldSpaceSurfaceNormal`: Returns the normal of the shape's surface at a point a query hit.
  - `inSubShapeID`: The part of the shape hit, from the query's result.
  - `inPosition`: The point, in the world, in meters.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The normal, of length 1.
