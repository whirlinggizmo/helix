# BodyCreationSettings

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/BodyCreationSettings.hx`](../src/helix/jolt/BodyCreationSettings.hx), `import helix.jolt.BodyCreationSettings;`

Represents what a body is created from: its shape, where it starts and how it moves. Read once by `BodyInterface.CreateBody`, and may be changed and read again for another body.

```haxe
var settings = new BodyCreationSettings(new BoxShape(new Vec3(0.5, 0.5, 0.5)), new RVec3(0, 10, 0), Quat.sIdentity(),
	EMotionType_Dynamic, LAYER_MOVING);
settings.mRestitution = 0.5;
var id = bodyInterface.CreateAndAddBody(settings, EActivation_Activate);
```

The defaults are Jolt's.

```haxe
function new(?inShape:Shape, ?inPosition:RVec3, ?inRotation:Quat, ?inMotionType:EMotionType = EMotionType_Dynamic, ?inObjectLayer:Int = 0)
var mPosition:RVec3
var mRotation:Quat
var mLinearVelocity:Vec3
var mAngularVelocity:Vec3
var mUserData:Int
var mObjectLayer:Int
var mMotionType:EMotionType
var mAllowedDOFs:EAllowedDOFs
var mAllowDynamicOrKinematic:Bool
var mIsSensor:Bool
var mMotionQuality:EMotionQuality
var mAllowSleeping:Bool
var mFriction:Float
var mRestitution:Float
var mLinearDamping:Float
var mAngularDamping:Float
var mMaxLinearVelocity:Float
var mMaxAngularVelocity:Float
var mGravityFactor:Float
var mOverrideMassProperties:EOverrideMassProperties
var mMassPropertiesOverride:MassProperties
function GetShape():Null<Shape>
function SetShape(inShape:Shape):Void
```

- `new`: Creates settings for a body.
  - `inShape`: Optional. The shape; when omitted, set with `SetShape` before the body is created.
  - `inPosition`: Optional. The starting position; defaults to (0, 0, 0).
  - `inRotation`: Optional. The starting rotation; defaults to the identity.
  - `inMotionType`: Optional. How the body moves; defaults to `EMotionType_Dynamic`.
  - `inObjectLayer`: Optional. The object layer; defaults to 0.
- `mPosition`: Gets or sets the starting position, in meters.
- `mRotation`: Gets or sets the starting rotation.
- `mLinearVelocity`: Gets or sets the starting velocity, in meters a second.
- `mAngularVelocity`: Gets or sets the starting angular velocity, in radians a second about each axis.
- `mUserData`: Gets or sets a number the application stores with the body, such as an index into its own list. Defaults to 0.
- `mObjectLayer`: Gets or sets the body's object layer.
- `mMotionType`: Gets or sets how the body moves. Defaults to `EMotionType_Dynamic`.
- `mAllowedDOFs`: Gets or sets the directions the body may move and turn in. Defaults to `EAllowedDOFs_All`.
- `mAllowDynamicOrKinematic`: Gets or sets a value indicating whether a static body may later become kinematic or dynamic. Defaults to false.
- `mIsSensor`: Gets or sets a value indicating whether the body is a sensor: it doesn't collide with anything, and its contacts are reported. Defaults to false.
  A static sensor detects the awake dynamic and kinematic bodies in layers its own layer collides with. A body falling asleep inside a static sensor is reported as leaving it. A kinematic sensor detects sleeping bodies too.
- `mMotionQuality`: Gets or sets how the body's motion is tested for collisions. Defaults to `EMotionQuality_Discrete`.
- `mAllowSleeping`: Gets or sets a value indicating whether the body may sleep. Defaults to true.
- `mFriction`: Gets or sets the friction, 0 or more: 0 ice, 1 rubber. Defaults to 0.2.
- `mRestitution`: Gets or sets the bounce, 0 to 1. Defaults to 0.
- `mLinearDamping`: Gets or sets the share of the velocity lost each second, 0 to 1. Defaults to 0.05.
- `mAngularDamping`: Gets or sets the share of the angular velocity lost each second, 0 to 1. Defaults to 0.05.
- `mMaxLinearVelocity`: Gets or sets the fastest the body moves, in meters a second. Defaults to 500.
- `mMaxAngularVelocity`: Gets or sets the fastest the body turns, in radians a second. Defaults to 0.25 pi times 60.
- `mGravityFactor`: Gets or sets how much of the gravity the body falls by. Defaults to 1.
- `mOverrideMassProperties`: Gets or sets how the mass and inertia are found. Defaults to `EOverrideMassProperties_CalculateMassAndInertia`.
- `mMassPropertiesOverride`: Gets or sets the mass and inertia used as `mOverrideMassProperties` specifies.
- `GetShape`: Returns the shape.
  - returns: The shape, or null if there isn't one.
- `SetShape`: Sets the shape.
  - `inShape`: The shape.
