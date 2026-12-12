# BodyInterface

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/BodyInterface.hx`](../src/helix/jolt/BodyInterface.hx), `import helix.jolt.BodyInterface;`

Provides the calls that create, change and read bodies, by their ids. Returned by `PhysicsSystem.GetBodyInterface`.

```haxe
var id = bodyInterface.CreateAndAddBody(settings, EActivation_Activate);
var position = new RVec3();
jolt.Step(1 / 60, 1);
bodyInterface.GetPosition(id, position);
```

A call on an id that doesn't name a body is skipped, and one returning a value returns zero, the identity or false.

```haxe
function CreateBody(inSettings:BodyCreationSettings):Body
function CreateAndAddBody(inSettings:BodyCreationSettings, inActivationMode:EActivation):BodyID
function DestroyBody(inBodyID:BodyID):Void
function AddBody(inBodyID:BodyID, inActivationMode:EActivation):Void
function RemoveBody(inBodyID:BodyID):Void
function IsAdded(inBodyID:BodyID):Bool
function CreateConstraint(inSettings:TwoBodyConstraintSettings<CreateConstraint.T>, inBodyID1:BodyID, inBodyID2:BodyID):CreateConstraint.T
function GetShape(inBodyID:BodyID):Shape
function SetShape(inBodyID:BodyID, inShape:Shape, inUpdateMassProperties:Bool, inActivationMode:EActivation):Void
function SetObjectLayer(inBodyID:BodyID, inLayer:Int):Void
function GetObjectLayer(inBodyID:BodyID):Int
function SetPositionAndRotation(inBodyID:BodyID, inPosition:RVec3, inRotation:Quat, inActivationMode:EActivation):Void
function GetPositionAndRotation(inBodyID:BodyID, outPosition:RVec3, outRotation:Quat):Void
function SetPosition(inBodyID:BodyID, inPosition:RVec3, inActivationMode:EActivation):Void
function GetPosition(inBodyID:BodyID, ?out:RVec3):RVec3
function SetRotation(inBodyID:BodyID, inRotation:Quat, inActivationMode:EActivation):Void
function GetRotation(inBodyID:BodyID, ?out:Quat):Quat
function GetWorldTransform(inBodyID:BodyID, ?out:RMat44):RMat44
function GetCenterOfMassTransform(inBodyID:BodyID, ?out:RMat44):RMat44
function MoveKinematic(inBodyID:BodyID, inTargetPosition:RVec3, inTargetRotation:Quat, inDeltaTime:Float):Void
function SetLinearVelocity(inBodyID:BodyID, inLinearVelocity:Vec3):Void
function GetLinearVelocity(inBodyID:BodyID, ?out:Vec3):Vec3
function AddLinearVelocity(inBodyID:BodyID, inLinearVelocity:Vec3):Void
function SetAngularVelocity(inBodyID:BodyID, inAngularVelocity:Vec3):Void
function GetAngularVelocity(inBodyID:BodyID, ?out:Vec3):Vec3
function GetPointVelocity(inBodyID:BodyID, inPoint:RVec3, ?out:Vec3):Vec3
function AddForce(inBodyID:BodyID, inForce:Vec3, ?inPoint:RVec3, inActivationMode:EActivation):Void
function AddTorque(inBodyID:BodyID, inTorque:Vec3, inActivationMode:EActivation):Void
function AddImpulse(inBodyID:BodyID, inImpulse:Vec3, ?inPoint:RVec3):Void
function AddAngularImpulse(inBodyID:BodyID, inAngularImpulse:Vec3):Void
function ActivateBody(inBodyID:BodyID):Void
function DeactivateBody(inBodyID:BodyID):Void
function IsActive(inBodyID:BodyID):Bool
function SetMotionType(inBodyID:BodyID, inMotionType:EMotionType, inActivationMode:EActivation):Void
function GetMotionType(inBodyID:BodyID):EMotionType
function SetMotionQuality(inBodyID:BodyID, inMotionQuality:EMotionQuality):Void
function SetRestitution(inBodyID:BodyID, inRestitution:Float):Void
function GetRestitution(inBodyID:BodyID):Float
function SetFriction(inBodyID:BodyID, inFriction:Float):Void
function GetFriction(inBodyID:BodyID):Float
function SetGravityFactor(inBodyID:BodyID, inFactor:Float):Void
function GetGravityFactor(inBodyID:BodyID):Float
function SetIsSensor(inBodyID:BodyID, inIsSensor:Bool):Void
function IsSensor(inBodyID:BodyID):Bool
function GetUserData(inBodyID:BodyID):Int
function SetUserData(inBodyID:BodyID, inUserData:Int):Void
function GetTransformedShape(inBodyID:BodyID, ?out:TransformedShape):TransformedShape
function GetPositionsAndRotations(inBodyIDs:BodyIDVector, outValues:haxe.io.Float32Array):Int
function GetWorldTransforms(inBodyIDs:BodyIDVector, outTransforms:Array<Mat44>):Int
```

- `CreateBody`: Creates a body, not yet in the simulation.
  - `inSettings`: What the body is created from, read once.
  - returns: The body, or null when the system contains `JoltSettings.mMaxBodies` already.

  `AddBody` places the body in the simulation. See `CreateAndAddBody` for creating and adding a body in one call.
- `CreateAndAddBody`: Creates a body and adds it to the simulation.
  - `inSettings`: What the body is created from, read once.
  - `inActivationMode`: Whether the body wakes.
  - returns: The body's id, invalid when the system contains `JoltSettings.mMaxBodies` already.
- `DestroyBody`: Destroys a body, which must have been removed. Its id doesn't name a body after.
  - `inBodyID`: The body.
- `AddBody`: Adds a body to the simulation.
  - `inBodyID`: The body.
  - `inActivationMode`: Whether the body wakes.
- `RemoveBody`: Removes a body from the simulation, retaining it to add again.
  - `inBodyID`: The body.
- `IsAdded`: Returns whether a body is in the simulation.
  - `inBodyID`: The body.
  - returns: True after `AddBody` and before `RemoveBody`.
- `CreateConstraint`: Creates a constraint between two bodies, not yet acting.
  - `inSettings`: The constraint's kind and settings, read once.
  - `inBodyID1`: The first body.
  - `inBodyID2`: The second body.
  - returns: The constraint, of the kind the settings create (a `HingeConstraint` from `HingeConstraintSettings`), or null when both ids are invalid.

  `PhysicsSystem.AddConstraint` applies it. An invalid id for either body, such as `JoltInterface.sGetFixedToWorldBody().GetID()`, fixes the other body to the world.

  ```haxe
  var door = bodyInterface.CreateConstraint(hingeSettings, JoltInterface.sGetFixedToWorldBody().GetID(), doorID);
  physicsSystem.AddConstraint(door);
  door.SetMotorState(EMotorState_Velocity);
  ```
- `GetShape`: Returns a body's shape.
  - `inBodyID`: The body.
  - returns: The shape.
- `SetShape`: Replaces a body's shape.
  - `inBodyID`: The body.
  - `inShape`: The shape.
  - `inUpdateMassProperties`: Whether the mass and inertia are worked out again from the shape.
  - `inActivationMode`: Whether the body wakes.
- `SetObjectLayer`: Moves a body to another object layer.
  - `inBodyID`: The body.
  - `inLayer`: The object layer.
- `GetObjectLayer`: Returns a body's object layer.
  - `inBodyID`: The body.
  - returns: The object layer.
- `SetPositionAndRotation`: Places a body.
  - `inBodyID`: The body.
  - `inPosition`: The position, in meters.
  - `inRotation`: The rotation.
  - `inActivationMode`: Whether the body wakes.

  A body set somewhere moves there at once, through what is between. See `MoveKinematic` for moving a kinematic body that pushes what it meets.
- `GetPositionAndRotation`: Reads where a body is.
  - `inBodyID`: The body.
  - `outPosition`: Receives the position, in meters.
  - `outRotation`: Receives the rotation.
- `SetPosition`: Moves a body.
  - `inBodyID`: The body.
  - `inPosition`: The position, in meters.
  - `inActivationMode`: Whether the body wakes.
- `GetPosition`: Returns a body's position.
  - `inBodyID`: The body.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The position, in meters.
- `SetRotation`: Turns a body.
  - `inBodyID`: The body.
  - `inRotation`: The rotation.
  - `inActivationMode`: Whether the body wakes.
- `GetRotation`: Returns a body's rotation.
  - `inBodyID`: The body.
  - `out`: Optional. The quaternion to populate; a new one when omitted.
  - returns: The rotation.
- `GetWorldTransform`: Returns a body's transform: its rotation and position, for drawing it.
  - `inBodyID`: The body.
  - `out`: Optional. The transform to populate; a new one when omitted.
  - returns: The transform.
- `GetCenterOfMassTransform`: Returns the transform of a body's center of mass.
  - `inBodyID`: The body.
  - `out`: Optional. The transform to populate; a new one when omitted.
  - returns: The transform.
- `MoveKinematic`: Moves a kinematic body to a place over a step, pushing the dynamic bodies it meets.
  - `inBodyID`: The body.
  - `inTargetPosition`: Where the body arrives, in meters.
  - `inTargetRotation`: The rotation it arrives at.
  - `inDeltaTime`: The seconds of the next step, as passed to `JoltInterface.Step`.

  Called before `JoltInterface.Step`: the body arrives at the place at the end of that step.
- `SetLinearVelocity`: Sets a body's velocity.
  - `inBodyID`: The body.
  - `inLinearVelocity`: The velocity, in meters a second.
- `GetLinearVelocity`: Returns a body's velocity.
  - `inBodyID`: The body.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The velocity, in meters a second.
- `AddLinearVelocity`: Adds to a body's velocity.
  - `inBodyID`: The body.
  - `inLinearVelocity`: The velocity added, in meters a second.
- `SetAngularVelocity`: Sets a body's angular velocity.
  - `inBodyID`: The body.
  - `inAngularVelocity`: The angular velocity, in radians a second about each axis.
- `GetAngularVelocity`: Returns a body's angular velocity.
  - `inBodyID`: The body.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The angular velocity, in radians a second about each axis.
- `GetPointVelocity`: Returns the velocity of a point on a body.
  - `inBodyID`: The body.
  - `inPoint`: The point, in the world, in meters.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The velocity, in meters a second.
- `AddForce`: Adds a force through a body's center of mass, or at a point, for the next step.
  - `inBodyID`: The body.
  - `inForce`: The force, in newtons.
  - `inPoint`: Optional. Where the force pushes, in the world, in meters; the center of mass when omitted.
  - `inActivationMode`: Whether the body wakes.
- `AddTorque`: Adds a torque for the next step.
  - `inBodyID`: The body.
  - `inTorque`: The torque, in newton meters.
  - `inActivationMode`: Whether the body wakes.
- `AddImpulse`: Adds an impulse through a body's center of mass, or at a point, changing its velocity at once.
  - `inBodyID`: The body.
  - `inImpulse`: The impulse, in kilogram meters a second.
  - `inPoint`: Optional. Where the impulse pushes, in the world, in meters; the center of mass when omitted.
- `AddAngularImpulse`: Adds an angular impulse, changing a body's angular velocity at once.
  - `inBodyID`: The body.
  - `inAngularImpulse`: The angular impulse, in kilogram square meters a second.
- `ActivateBody`: Wakes a body.
  - `inBodyID`: The body.
- `DeactivateBody`: Puts a body to sleep.
  - `inBodyID`: The body.
- `IsActive`: Returns whether a body is awake.
  - `inBodyID`: The body.
  - returns: True when the body is awake.
- `SetMotionType`: Changes how a body moves.
  - `inBodyID`: The body.
  - `inMotionType`: How the body moves.
  - `inActivationMode`: Whether the body wakes.

  A body created static becomes kinematic or dynamic only when created with `BodyCreationSettings.mAllowDynamicOrKinematic`.
- `GetMotionType`: Returns how a body moves.
  - `inBodyID`: The body.
  - returns: The motion type.
- `SetMotionQuality`: Sets how a body's motion is tested for collisions.
  - `inBodyID`: The body.
  - `inMotionQuality`: The motion quality.
- `SetRestitution`: Sets a body's bounce.
  - `inBodyID`: The body.
  - `inRestitution`: The bounce, 0 to 1.
- `GetRestitution`: Returns a body's bounce.
  - `inBodyID`: The body.
  - returns: The bounce, 0 to 1.
- `SetFriction`: Sets a body's friction.
  - `inBodyID`: The body.
  - `inFriction`: The friction, 0 or more.
- `GetFriction`: Returns a body's friction.
  - `inBodyID`: The body.
  - returns: The friction.
- `SetGravityFactor`: Sets how much of the gravity a body falls by.
  - `inBodyID`: The body.
  - `inFactor`: The factor: 0 floats, 1 falls.
- `GetGravityFactor`: Returns how much of the gravity a body falls by.
  - `inBodyID`: The body.
  - returns: The factor.
- `SetIsSensor`: Sets a body as a sensor or a solid body. `BodyCreationSettings.mIsSensor` describes what a sensor detects.
  - `inBodyID`: The body.
  - `inIsSensor`: Whether the body is a sensor.
- `IsSensor`: Returns whether a body is a sensor.
  - `inBodyID`: The body.
  - returns: True for a sensor.
- `GetUserData`: Returns the number an application stores with a body.
  - `inBodyID`: The body.
  - returns: The number.
- `SetUserData`: Sets the number an application stores with a body.
  - `inBodyID`: The body.
  - `inUserData`: The number.
- `GetTransformedShape`: Returns a body's shape where the body is, for querying the shape about a query's hit.
  - `inBodyID`: The body.
  - `out`: Optional. The transformed shape to populate; a new one when omitted.
  - returns: The transformed shape.
- `GetPositionsAndRotations`: Reads where many bodies are, in one call: an extra of helix-jolt's, for drawing what moved.
  - `inBodyIDs`: The bodies, such as `PhysicsSystem.GetActiveBodies` populates.
  - `outValues`: Receives 7 floats a body: the floats from index `7 * i` are the body `inBodyIDs.at(i)`'s position x, y and z, then its rotation's x, y, z and w.
  - returns: The number of bodies read: fewer than `inBodyIDs` lists when `outValues` accommodates fewer.

  The bodies cross from the module in one copy, where `GetPositionAndRotation` crosses once a body. Only the floats of the bodies listed are written.
- `GetWorldTransforms`: Reads many bodies' transforms, in one call: an extra of helix-jolt's, for drawing them instanced.
  - `inBodyIDs`: The bodies.
  - `outTransforms`: Receives a transform a body, in the order of `inBodyIDs`. Transforms in the array are populated in place, and ones are added when it is shorter.
  - returns: The number of bodies read.

  The transforms suit helix-raylib's `DrawMeshInstanced`.
