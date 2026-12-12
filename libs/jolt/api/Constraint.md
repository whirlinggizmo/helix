# Constraint

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/Constraint.hx`](../src/helix/jolt/Constraint.hx), `import helix.jolt.Constraint;`

Represents a constraint, created by `BodyInterface.CreateConstraint` and acting once `PhysicsSystem.AddConstraint` has added it.

A constraint is counted by what references it, as a shape is: the system references it while added, and the application references it with `AddRef` and releases it with `Release`. `Jolt.destroy` frees every constraint, referenced or not.

```haxe
function GetRefCount():Int
function AddRef():Void
function Release():Void
function GetType():EConstraintType
function GetSubType():EConstraintSubType
function SetEnabled(inEnabled:Bool):Void
function GetEnabled():Bool
function GetUserData():Int
function SetUserData(inUserData:Int):Void
```

- `GetRefCount`: Returns how many reference the constraint.
  - returns: The count.
- `AddRef`: References the constraint: it remains until `Release` is called as often.
- `Release`: Releases the constraint, freeing it when it isn't referenced by anything else.
- `GetType`: Returns the constraint's family.
  - returns: The family.
- `GetSubType`: Returns the constraint's kind.
  - returns: The kind.
- `SetEnabled`: Enables or disables the constraint, which remains added.
  - `inEnabled`: Whether the constraint acts.
- `GetEnabled`: Returns whether the constraint is on.
  - returns: True when the constraint acts.
- `GetUserData`: Returns the number the application stores with the constraint.
  - returns: The number.
- `SetUserData`: Sets the number the application stores with the constraint.
  - `inUserData`: The number.
