# PhysicsSystem

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/PhysicsSystem.hx`](../src/helix/jolt/PhysicsSystem.hx), `import helix.jolt.PhysicsSystem;`

Represents the simulation inside a `JoltInterface`: its gravity, its bodies, its constraints and its queries. Returned by `JoltInterface.GetPhysicsSystem`.

```haxe
function SetGravity(inGravity:Vec3):Void
function GetGravity(?out:Vec3):Vec3
function GetPhysicsSettings(?out:PhysicsSettings):PhysicsSettings
function SetPhysicsSettings(inPhysicsSettings:PhysicsSettings):Void
function GetNumBodies():Int
function GetNumActiveBodies(inBodyType:EBodyType):Int
function GetMaxBodies():Int
function GetBodies(outBodies:BodyIDVector):Void
function GetActiveBodies(inBodyType:EBodyType, outBodies:BodyIDVector):Void
function GetBounds(?out:AABox):AABox
function AddConstraint(inConstraint:Constraint):Void
function RemoveConstraint(inConstraint:Constraint):Void
function SetContactListener(inListener:Null<ContactListener>):Void
function GetContactListener():Null<ContactListener>
function OptimizeBroadPhase():Void
function GetBodyInterface():BodyInterface
function GetBodyLockInterfaceNoLock():BodyLockInterfaceNoLock
function GetNarrowPhaseQuery():NarrowPhaseQuery
function WereBodiesInContact(inBodyID1:BodyID, inBodyID2:BodyID):Bool
```

- `SetGravity`: Sets the gravity every body falls by, scaled by each body's gravity factor.
  - `inGravity`: The acceleration, in meters a second squared. Defaults to (0, -9.81, 0).
- `GetGravity`: Returns the gravity.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The acceleration, in meters a second squared.
- `GetPhysicsSettings`: Returns the system's solver and sleep settings.
  - `out`: Optional. The settings to populate; new ones when omitted.
  - returns: A copy of the settings.
- `SetPhysicsSettings`: Sets the system's solver and sleep settings.
  - `inPhysicsSettings`: The settings, read once.
- `GetNumBodies`: Returns the number of bodies created, added or not.
  - returns: The count.
- `GetNumActiveBodies`: Returns the number of bodies awake.
  - `inBodyType`: The kind of body counted.
  - returns: The count.
- `GetMaxBodies`: Returns the most bodies the system contains, from `JoltSettings.mMaxBodies`.
  - returns: The limit.
- `GetBodies`: Populates a list with every body created.
  - `outBodies`: The list, emptied first.
- `GetActiveBodies`: Fills a list with every body awake, dynamic and kinematic: the bodies that moved in the last step, and the ones to read after it.
  - `inBodyType`: The kind of body listed.
  - `outBodies`: The list, emptied first.
- `GetBounds`: Returns the bounds of every body in the system.
  - `out`: Optional. The box to populate; a new one when omitted.
  - returns: The bounds.
- `AddConstraint`: Adds a constraint, which then acts at each step.
  - `inConstraint`: The constraint, created by `BodyInterface.CreateConstraint`.
- `RemoveConstraint`: Removes a constraint. The constraint is retained and may be added again.
  - `inConstraint`: The constraint.
- `SetContactListener`: Sets what receives contacts between bodies during a step, or null to remove it.
  - `inListener`: The listener, a `ContactEventQueue`.
- `GetContactListener`: Returns what hears of contacts between bodies.
  - returns: The listener, or null if there isn't one.
- `OptimizeBroadPhase`: Rebuilds the broad phase's tree for the bodies added. Called once after adding many bodies, before the first step, it causes the first queries and steps to be faster.
- `GetBodyInterface`: Returns the interface that creates bodies and reads and changes them.
  - returns: The interface.
- `GetBodyLockInterfaceNoLock`: Returns the interface that returns a `Body` by its id.
  - returns: The interface.
- `GetNarrowPhaseQuery`: Returns the interface that performs ray casts, shape casts and overlaps against the bodies.
  - returns: The interface.
- `WereBodiesInContact`: Returns whether two bodies touched in the last step.
  - `inBodyID1`: One body.
  - `inBodyID2`: The other body.
  - returns: True when their shapes were in contact.
