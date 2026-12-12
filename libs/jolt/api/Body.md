# Body

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/Body.hx`](../src/helix/jolt/Body.hx), `import helix.jolt.Body;`

Represents a body, returned by `BodyInterface.CreateBody` and, by its id, by `BodyLockInterfaceNoLock.TryGetBody`. Reads the body as it is now. `BodyInterface` changes it, by its id (`GetID`).

```haxe
function GetID():BodyID
function IsActive():Bool
function IsStatic():Bool
function IsKinematic():Bool
function IsDynamic():Bool
function GetMotionType():EMotionType
function IsSensor():Bool
function GetObjectLayer():Int
function GetFriction():Float
function GetRestitution():Float
function GetPosition(?out:RVec3):RVec3
function GetRotation(?out:Quat):Quat
function GetWorldTransform(?out:RMat44):RMat44
function GetLinearVelocity(?out:Vec3):Vec3
function GetAngularVelocity(?out:Vec3):Vec3
function GetWorldSpaceBounds(?out:AABox):AABox
function GetShape():Shape
function GetWorldSpaceSurfaceNormal(inSubShapeID:SubShapeID, inPosition:RVec3, ?out:Vec3):Vec3
function GetUserData():Int
```

- `GetID`: Returns the body's id.
  - returns: The id.
- `IsActive`: Returns whether the body is awake.
  - returns: True when awake.
- `IsStatic`: Returns whether the body never moves.
  - returns: True for a static body.
- `IsKinematic`: Returns whether the application moves the body.
  - returns: True for a kinematic body.
- `IsDynamic`: Returns whether the simulation moves the body.
  - returns: True for a dynamic body.
- `GetMotionType`: Returns how the body moves.
  - returns: The motion type.
- `IsSensor`: Returns whether the body is a sensor.
  - returns: True for a sensor.
- `GetObjectLayer`: Returns the body's object layer.
  - returns: The object layer.
- `GetFriction`: Returns the body's friction.
  - returns: The friction.
- `GetRestitution`: Returns the body's bounce.
  - returns: The bounce, 0 to 1.
- `GetPosition`: Returns the body's position.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The position, in meters.
- `GetRotation`: Returns the body's rotation.
  - `out`: Optional. The quaternion to populate; a new one when omitted.
  - returns: The rotation.
- `GetWorldTransform`: Returns the body's transform.
  - `out`: Optional. The transform to populate; a new one when omitted.
  - returns: The transform.
- `GetLinearVelocity`: Returns the body's velocity.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The velocity, in meters a second.
- `GetAngularVelocity`: Returns the body's angular velocity.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The angular velocity, in radians a second about each axis.
- `GetWorldSpaceBounds`: Returns the body's bounds in the world.
  - `out`: Optional. The box to populate; a new one when omitted.
  - returns: The bounds.
- `GetShape`: Returns the body's shape.
  - returns: The shape.
- `GetWorldSpaceSurfaceNormal`: Returns the normal of the body's surface at a point a query hit.
  - `inSubShapeID`: The part of the shape hit, from the query's result.
  - `inPosition`: The point, in the world, in meters.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The normal, of length 1.
- `GetUserData`: Returns the number the application stores with the body.
  - returns: The number.
