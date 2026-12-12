# Shape

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/Shape.hx`](../src/helix/jolt/Shape.hx), `import helix.jolt.Shape;`

Represents a shape, which bodies share: created directly (`BoxShape`, `SphereShape`) or by a settings object's `Create`.

A shape is counted by what references it. A body created from a shape references it, and the shape is freed when the last body referencing it is destroyed. A shape retained to create bodies later is referenced by the application with `AddRef`, and released with `Release`. `Jolt.destroy` frees every shape, referenced or not, and a shape that was never referenced by any body.

```haxe
function GetRefCount():Int
function AddRef():Void
function Release():Void
function GetType():EShapeType
function GetSubType():EShapeSubType
function MustBeStatic():Bool
function GetLocalBounds(?out:AABox):AABox
function GetCenterOfMass(?out:Vec3):Vec3
function GetVolume():Float
function GetMassProperties(?out:MassProperties):MassProperties
function GetUserData():Int
function SetUserData(inUserData:Int):Void
```

- `GetRefCount`: Returns how many reference the shape.
  - returns: The count.
- `AddRef`: References the shape: it remains until `Release` is called as often.
- `Release`: Releases the shape, freeing it when it isn't referenced by anything else.
- `GetType`: Returns the shape's family.
  - returns: The family.
- `GetSubType`: Returns the shape's kind.
  - returns: The kind.
- `MustBeStatic`: Returns whether only a static body may use the shape, as a mesh or a height field.
  - returns: True when the shape must be static.
- `GetLocalBounds`: Returns the shape's bounds about its own center of mass.
  - `out`: Optional. The box to populate; a new one when omitted.
  - returns: The bounds.
- `GetCenterOfMass`: Returns the shape's center of mass, from its own origin.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The center of mass, in meters.
- `GetVolume`: Returns the shape's volume.
  - returns: The volume, in cubic meters.
- `GetMassProperties`: Returns the shape's mass and inertia from its density.
  - `out`: Optional. The mass properties to populate; new ones when omitted.
  - returns: The mass properties.
- `GetUserData`: Returns the number an application stores with the shape.
  - returns: The number.
- `SetUserData`: Sets the number an application stores with the shape.
  - `inUserData`: The number.
