# PhysicsSettings

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/PhysicsSettings.hx`](../src/helix/jolt/PhysicsSettings.hx), `import helix.jolt.PhysicsSettings;`

Represents a `PhysicsSystem`'s solver and sleep settings. Read with `PhysicsSystem.GetPhysicsSettings`, changed, and set with `PhysicsSystem.SetPhysicsSettings`. The defaults are Jolt's.

```haxe
function new()
var mBaumgarte:Float
var mSpeculativeContactDistance:Float
var mPenetrationSlop:Float
var mLinearCastThreshold:Float
var mNumVelocitySteps:Int
var mNumPositionSteps:Int
var mMinVelocityForRestitution:Float
var mTimeBeforeSleep:Float
var mPointVelocitySleepThreshold:Float
var mAllowSleeping:Bool
var mCheckActiveEdges:Bool
```

- `new`: Creates settings with Jolt's defaults.
- `mBaumgarte`: Gets or sets the share of the penetration removed each step, 0 to 1. Defaults to 0.2.
- `mSpeculativeContactDistance`: Gets or sets the distance at which contacts are created before shapes touch, in meters. Defaults to 0.02.
- `mPenetrationSlop`: Gets or sets the penetration allowed, in meters. Defaults to 0.02.
- `mLinearCastThreshold`: Gets or sets the share of a body's inner radius it may move in a step before a `EMotionQuality_LinearCast` body is cast. Defaults to 0.75.
- `mNumVelocitySteps`: Gets or sets the velocity steps of the solver each collision step. Defaults to 10.
- `mNumPositionSteps`: Gets or sets the position steps of the solver each collision step. Defaults to 2.
- `mMinVelocityForRestitution`: Gets or sets the slowest closing speed that bounces, in meters a second. Defaults to 1.
- `mTimeBeforeSleep`: Gets or sets the seconds a body must be still before it sleeps. Defaults to 0.5.
- `mPointVelocitySleepThreshold`: Gets or sets the speed below which a body's points count as still, in meters a second. Defaults to 0.03.
- `mAllowSleeping`: Gets or sets a value indicating whether bodies may sleep. Defaults to true.
- `mCheckActiveEdges`: Gets or sets a value indicating whether a contact on a mesh's inner edge is corrected to the face's normal. Defaults to true.
