# Jolt

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/Jolt.hx`](../src/helix/jolt/Jolt.hx), `import helix.jolt.Jolt;`

Provides the Jolt Physics module: loading the module, and destroying what an application created in it.

An application loads the module once, before it constructs anything in this package:

```haxe
import helix.jolt.*;
import helix.jolt.Jolt.*;

Jolt.loadAsync(() -> {
	var settings = new JoltSettings();
	settings.mObjectLayerPairFilter = objectFilter;
	settings.mBroadPhaseLayerInterface = broadPhaseLayers;
	settings.mObjectVsBroadPhaseLayerFilter = new ObjectVsBroadPhaseLayerFilterTable(broadPhaseLayers, 2, objectFilter, 2);
	jolt = new JoltInterface(settings);
});
```

Natively, Jolt is compiled into the application, and `loadAsync` calls `loaded` before returning. In a page, `loadAsync` fetches the module (`jolt.wasm`) and calls `loaded` once the module executes.

The build of Jolt the module contains is single precision, single threaded, and cross-platform deterministic: the same steps from the same state produce the same bits natively and in a page.

Jolt's value types (`Vec3`, `Quat`, the settings, a query's results) are Haxe objects, which the garbage collector frees. What Jolt stores (a `JoltInterface`, a body, a shape, a constraint) lives in the module until it is destroyed or released.

Jolt's constants are on this class, as JoltPhysics.js has them on its module: `Jolt.EMotionType_Dynamic`, or `EMotionType_Dynamic` after `import helix.jolt.Jolt.*;`.

```haxe
static inline var EActivation_Activate:EActivation
static inline var EActivation_DontActivate:EActivation
static inline var EAllowedDOFs_TranslationX:EAllowedDOFs
static inline var EAllowedDOFs_TranslationY:EAllowedDOFs
static inline var EAllowedDOFs_TranslationZ:EAllowedDOFs
static inline var EAllowedDOFs_RotationX:EAllowedDOFs
static inline var EAllowedDOFs_RotationY:EAllowedDOFs
static inline var EAllowedDOFs_RotationZ:EAllowedDOFs
static inline var EAllowedDOFs_Plane2D:EAllowedDOFs
static inline var EAllowedDOFs_All:EAllowedDOFs
static inline var EBackFaceMode_IgnoreBackFaces:EBackFaceMode
static inline var EBackFaceMode_CollideWithBackFaces:EBackFaceMode
static inline var EBodyType_RigidBody:EBodyType
static inline var EBodyType_SoftBody:EBodyType
static inline var EConstraintSpace_LocalToBodyCOM:EConstraintSpace
static inline var EConstraintSpace_WorldSpace:EConstraintSpace
static inline var EConstraintSubType_Fixed:EConstraintSubType
static inline var EConstraintSubType_Point:EConstraintSubType
static inline var EConstraintSubType_Hinge:EConstraintSubType
static inline var EConstraintSubType_Slider:EConstraintSubType
static inline var EConstraintSubType_Distance:EConstraintSubType
static inline var EConstraintSubType_Cone:EConstraintSubType
static inline var EConstraintSubType_SwingTwist:EConstraintSubType
static inline var EConstraintSubType_SixDOF:EConstraintSubType
static inline var EConstraintType_Constraint:EConstraintType
static inline var EConstraintType_TwoBodyConstraint:EConstraintType
static inline var EContactEventType_Added:EContactEventType
static inline var EContactEventType_Persisted:EContactEventType
static inline var EContactEventType_Removed:EContactEventType
static inline var EMotionQuality_Discrete:EMotionQuality
static inline var EMotionQuality_LinearCast:EMotionQuality
static inline var EMotionType_Static:EMotionType
static inline var EMotionType_Kinematic:EMotionType
static inline var EMotionType_Dynamic:EMotionType
static inline var EMotorState_Off:EMotorState
static inline var EMotorState_Velocity:EMotorState
static inline var EMotorState_Position:EMotorState
static inline var EMotorState_PositionAndVelocity:EMotorState
static inline var EOverrideMassProperties_CalculateMassAndInertia:EOverrideMassProperties
static inline var EOverrideMassProperties_CalculateInertia:EOverrideMassProperties
static inline var EOverrideMassProperties_MassAndInertiaProvided:EOverrideMassProperties
static inline var EShapeSubType_Sphere:EShapeSubType
static inline var EShapeSubType_Box:EShapeSubType
static inline var EShapeSubType_Capsule:EShapeSubType
static inline var EShapeSubType_TaperedCapsule:EShapeSubType
static inline var EShapeSubType_Cylinder:EShapeSubType
static inline var EShapeSubType_TaperedCylinder:EShapeSubType
static inline var EShapeSubType_ConvexHull:EShapeSubType
static inline var EShapeSubType_StaticCompound:EShapeSubType
static inline var EShapeSubType_MutableCompound:EShapeSubType
static inline var EShapeSubType_RotatedTranslated:EShapeSubType
static inline var EShapeSubType_Scaled:EShapeSubType
static inline var EShapeSubType_OffsetCenterOfMass:EShapeSubType
static inline var EShapeSubType_Mesh:EShapeSubType
static inline var EShapeSubType_HeightField:EShapeSubType
static inline var EShapeSubType_Plane:EShapeSubType
static inline var EShapeSubType_Empty:EShapeSubType
static inline var EShapeType_Convex:EShapeType
static inline var EShapeType_Compound:EShapeType
static inline var EShapeType_Decorated:EShapeType
static inline var EShapeType_Mesh:EShapeType
static inline var EShapeType_HeightField:EShapeType
static inline var EShapeType_Plane:EShapeType
static inline var EShapeType_Empty:EShapeType
static inline var ESpringMode_FrequencyAndDamping:ESpringMode
static inline var ESpringMode_StiffnessAndDamping:ESpringMode
static inline var ESpringMode_MassNormalizedStiffnessAndDamping:ESpringMode
static inline var SixDOFConstraintSettings_EAxis_TranslationX:SixDOFConstraintSettings_EAxis
static inline var SixDOFConstraintSettings_EAxis_TranslationY:SixDOFConstraintSettings_EAxis
static inline var SixDOFConstraintSettings_EAxis_TranslationZ:SixDOFConstraintSettings_EAxis
static inline var SixDOFConstraintSettings_EAxis_RotationX:SixDOFConstraintSettings_EAxis
static inline var SixDOFConstraintSettings_EAxis_RotationY:SixDOFConstraintSettings_EAxis
static inline var SixDOFConstraintSettings_EAxis_RotationZ:SixDOFConstraintSettings_EAxis
static function loadAsync(loaded:() -> Void, ?failed:String -> Void, ?wasmUrl:String):Void
static function isLoaded():Bool
static function destroy(inJoltInterface:JoltInterface):Void
static macro function copyWasm(directory:String):Void
```

- `EActivation_Activate`: The `EActivation` value EActivation_Activate: Wakes the body.
- `EActivation_DontActivate`: The `EActivation` value EActivation_DontActivate: Doesn't change whether the body is asleep or awake.
- `EAllowedDOFs_TranslationX`: The `EAllowedDOFs` value EAllowedDOFs_TranslationX: Moving along x.
- `EAllowedDOFs_TranslationY`: The `EAllowedDOFs` value EAllowedDOFs_TranslationY: Moving along y.
- `EAllowedDOFs_TranslationZ`: The `EAllowedDOFs` value EAllowedDOFs_TranslationZ: Moving along z.
- `EAllowedDOFs_RotationX`: The `EAllowedDOFs` value EAllowedDOFs_RotationX: Turning about x.
- `EAllowedDOFs_RotationY`: The `EAllowedDOFs` value EAllowedDOFs_RotationY: Turning about y.
- `EAllowedDOFs_RotationZ`: The `EAllowedDOFs` value EAllowedDOFs_RotationZ: Turning about z.
- `EAllowedDOFs_Plane2D`: The `EAllowedDOFs` value EAllowedDOFs_Plane2D: Moving along x and y and turning about z: a body in 2D.
- `EAllowedDOFs_All`: The `EAllowedDOFs` value EAllowedDOFs_All: Moving and turning freely.
- `EBackFaceMode_IgnoreBackFaces`: The `EBackFaceMode` value EBackFaceMode_IgnoreBackFaces: Only a face's front is hit.
- `EBackFaceMode_CollideWithBackFaces`: The `EBackFaceMode` value EBackFaceMode_CollideWithBackFaces: Both sides of a face are hit.
- `EBodyType_RigidBody`: The `EBodyType` value EBodyType_RigidBody: A rigid body.
- `EBodyType_SoftBody`: The `EBodyType` value EBodyType_SoftBody: A soft body, which this module doesn't create.
- `EConstraintSpace_LocalToBodyCOM`: The `EConstraintSpace` value EConstraintSpace_LocalToBodyCOM: Each body's own, from its center of mass.
- `EConstraintSpace_WorldSpace`: The `EConstraintSpace` value EConstraintSpace_WorldSpace: The world's, as the bodies are placed when the constraint is created.
- `EConstraintSubType_Fixed`: The `EConstraintSubType` value EConstraintSubType_Fixed: Created by `FixedConstraintSettings`.
- `EConstraintSubType_Point`: The `EConstraintSubType` value EConstraintSubType_Point: Created by `PointConstraintSettings`.
- `EConstraintSubType_Hinge`: The `EConstraintSubType` value EConstraintSubType_Hinge: Created by `HingeConstraintSettings`.
- `EConstraintSubType_Slider`: The `EConstraintSubType` value EConstraintSubType_Slider: Created by `SliderConstraintSettings`.
- `EConstraintSubType_Distance`: The `EConstraintSubType` value EConstraintSubType_Distance: Created by `DistanceConstraintSettings`.
- `EConstraintSubType_Cone`: The `EConstraintSubType` value EConstraintSubType_Cone: Created by `ConeConstraintSettings`.
- `EConstraintSubType_SwingTwist`: The `EConstraintSubType` value EConstraintSubType_SwingTwist: A swing twist constraint, for a ragdoll's joints.
- `EConstraintSubType_SixDOF`: The `EConstraintSubType` value EConstraintSubType_SixDOF: Created by `SixDOFConstraintSettings`.
- `EConstraintType_Constraint`: The `EConstraintType` value EConstraintType_Constraint: A constraint on one body.
- `EConstraintType_TwoBodyConstraint`: The `EConstraintType` value EConstraintType_TwoBodyConstraint: A constraint between two bodies.
- `EContactEventType_Added`: The `EContactEventType` value EContactEventType_Added: The bodies started touching, as Jolt's `ContactListener.OnContactAdded` reports. A sensor's body entering it.
- `EContactEventType_Persisted`: The `EContactEventType` value EContactEventType_Persisted: The bodies were touching and still are, as Jolt's `ContactListener.OnContactPersisted` reports.
- `EContactEventType_Removed`: The `EContactEventType` value EContactEventType_Removed: The bodies stopped touching, as Jolt's `ContactListener.OnContactRemoved` reports. A sensor's body leaving it.
- `EMotionQuality_Discrete`: The `EMotionQuality` value EMotionQuality_Discrete: Tested where the body is at each step, so a fast, thin body may pass through another.
- `EMotionQuality_LinearCast`: The `EMotionQuality` value EMotionQuality_LinearCast: Cast along its motion each step, so a fast body stops at what it would pass through: a bullet.
- `EMotionType_Static`: The `EMotionType` value EMotionType_Static: Never moves: the ground, a wall.
- `EMotionType_Kinematic`: The `EMotionType` value EMotionType_Kinematic: Moved by the application (`BodyInterface.MoveKinematic`), pushing dynamic bodies aside.
- `EMotionType_Dynamic`: The `EMotionType` value EMotionType_Dynamic: Moved by the simulation: falling, pushed, thrown.
- `EMotorState_Off`: The `EMotorState` value EMotorState_Off: The motor is off.
- `EMotorState_Velocity`: The `EMotorState` value EMotorState_Velocity: A target velocity.
- `EMotorState_Position`: The `EMotorState` value EMotorState_Position: A target position or angle.
- `EMotorState_PositionAndVelocity`: The `EMotorState` value EMotorState_PositionAndVelocity: A target position or angle, at a target velocity.
- `EOverrideMassProperties_CalculateMassAndInertia`: The `EOverrideMassProperties` value EOverrideMassProperties_CalculateMassAndInertia: Both from the shape and its density.
- `EOverrideMassProperties_CalculateInertia`: The `EOverrideMassProperties` value EOverrideMassProperties_CalculateInertia: The mass from `BodyCreationSettings.mMassPropertiesOverride`, the inertia from the shape scaled to it.
- `EOverrideMassProperties_MassAndInertiaProvided`: The `EOverrideMassProperties` value EOverrideMassProperties_MassAndInertiaProvided: Both from `BodyCreationSettings.mMassPropertiesOverride`.
- `EShapeSubType_Sphere`: The `EShapeSubType` value EShapeSubType_Sphere: `SphereShape`.
- `EShapeSubType_Box`: The `EShapeSubType` value EShapeSubType_Box: `BoxShape`.
- `EShapeSubType_Capsule`: The `EShapeSubType` value EShapeSubType_Capsule: `CapsuleShape`.
- `EShapeSubType_TaperedCapsule`: The `EShapeSubType` value EShapeSubType_TaperedCapsule: A shape created by `TaperedCapsuleShapeSettings`.
- `EShapeSubType_Cylinder`: The `EShapeSubType` value EShapeSubType_Cylinder: `CylinderShape`.
- `EShapeSubType_TaperedCylinder`: The `EShapeSubType` value EShapeSubType_TaperedCylinder: A tapered cylinder, which this module doesn't create.
- `EShapeSubType_ConvexHull`: The `EShapeSubType` value EShapeSubType_ConvexHull: A shape created by `ConvexHullShapeSettings`.
- `EShapeSubType_StaticCompound`: The `EShapeSubType` value EShapeSubType_StaticCompound: A shape created by `StaticCompoundShapeSettings`.
- `EShapeSubType_MutableCompound`: The `EShapeSubType` value EShapeSubType_MutableCompound: A mutable compound, which this module doesn't create.
- `EShapeSubType_RotatedTranslated`: The `EShapeSubType` value EShapeSubType_RotatedTranslated: A shape created by `RotatedTranslatedShapeSettings`.
- `EShapeSubType_Scaled`: The `EShapeSubType` value EShapeSubType_Scaled: `ScaledShape`.
- `EShapeSubType_OffsetCenterOfMass`: The `EShapeSubType` value EShapeSubType_OffsetCenterOfMass: `OffsetCenterOfMassShape`.
- `EShapeSubType_Mesh`: The `EShapeSubType` value EShapeSubType_Mesh: A shape created by `MeshShapeSettings`.
- `EShapeSubType_HeightField`: The `EShapeSubType` value EShapeSubType_HeightField: A shape created by `HeightFieldShapeSettings`.
- `EShapeSubType_Plane`: The `EShapeSubType` value EShapeSubType_Plane: `PlaneShape`.
- `EShapeSubType_Empty`: The `EShapeSubType` value EShapeSubType_Empty: `EmptyShape`.
- `EShapeType_Convex`: The `EShapeType` value EShapeType_Convex: A convex shape: box, sphere, capsule, cylinder, hull.
- `EShapeType_Compound`: The `EShapeType` value EShapeType_Compound: Shapes combined.
- `EShapeType_Decorated`: The `EShapeType` value EShapeType_Decorated: A shape changed by another: scaled, moved, its center of mass offset.
- `EShapeType_Mesh`: The `EShapeType` value EShapeType_Mesh: Triangles.
- `EShapeType_HeightField`: The `EShapeType` value EShapeType_HeightField: A grid of heights.
- `EShapeType_Plane`: The `EShapeType` value EShapeType_Plane: A plane.
- `EShapeType_Empty`: The `EShapeType` value EShapeType_Empty: An empty shape.
- `ESpringMode_FrequencyAndDamping`: The `ESpringMode` value ESpringMode_FrequencyAndDamping: By `SpringSettings.mFrequency` and `mDamping`.
- `ESpringMode_StiffnessAndDamping`: The `ESpringMode` value ESpringMode_StiffnessAndDamping: By `SpringSettings.mStiffness` and `mDamping`.
- `ESpringMode_MassNormalizedStiffnessAndDamping`: The `ESpringMode` value ESpringMode_MassNormalizedStiffnessAndDamping: By `SpringSettings.mStiffness` divided by the mass, and `mDamping`.
- `SixDOFConstraintSettings_EAxis_TranslationX`: The `SixDOFConstraintSettings_EAxis` value SixDOFConstraintSettings_EAxis_TranslationX: Moving along x.
- `SixDOFConstraintSettings_EAxis_TranslationY`: The `SixDOFConstraintSettings_EAxis` value SixDOFConstraintSettings_EAxis_TranslationY: Moving along y.
- `SixDOFConstraintSettings_EAxis_TranslationZ`: The `SixDOFConstraintSettings_EAxis` value SixDOFConstraintSettings_EAxis_TranslationZ: Moving along z.
- `SixDOFConstraintSettings_EAxis_RotationX`: The `SixDOFConstraintSettings_EAxis` value SixDOFConstraintSettings_EAxis_RotationX: Turning about x.
- `SixDOFConstraintSettings_EAxis_RotationY`: The `SixDOFConstraintSettings_EAxis` value SixDOFConstraintSettings_EAxis_RotationY: Turning about y.
- `SixDOFConstraintSettings_EAxis_RotationZ`: The `SixDOFConstraintSettings_EAxis` value SixDOFConstraintSettings_EAxis_RotationZ: Turning about z.
- `loadAsync`: Asynchronously loads the module.
  - `loaded`: Called once the module is ready.
  - `failed`: Optional. Receives why the module couldn't be loaded; when omitted, it is thrown.
  - `wasmUrl`: Optional. In a page, the module's URL; defaults to `jolt.wasm`. Ignored natively.

  Calling it again after the module has loaded calls `loaded` again.

  _Note that in a page the module is `jolt.wasm` beside the page unless `wasmUrl` names another. The build copies it there with a line in the build's hxml:_

  ```hxml
  --macro helix.jolt.Jolt.copyWasm("web")
  ```
- `isLoaded`: Returns whether the module has loaded.
  - returns: True once `loaded` has been called.
- `destroy`: Destroys a `JoltInterface`, its `PhysicsSystem`, and every body, shape and constraint created in it, whether the application references them or not.
  - `inJoltInterface`: The interface to destroy.

  A call on what was destroyed (`Release` among them) is skipped after.
- `copyWasm`: Copies the module (`jolt.wasm`) into a directory as the application builds: a build macro, called from the build's hxml.
  - `directory`: The page's directory, relative to the build's working directory.

  Skipped natively, where Jolt is compiled into the application.
