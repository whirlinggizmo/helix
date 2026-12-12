# JoltInterface

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/JoltInterface.hx`](../src/helix/jolt/JoltInterface.hx), `import helix.jolt.JoltInterface;`

Represents a physics world: a `PhysicsSystem` with the memory and the thread it steps on.

```haxe
var jolt = new JoltInterface(settings);
var bodyInterface = jolt.GetPhysicsSystem().GetBodyInterface();
// each frame:
jolt.Step(1 / 60, 1);
```

`Jolt.destroy` destroys the world and what is in it.

```haxe
function new(inSettings:JoltSettings)
static function sGetFixedToWorldBody():Body
static function sGetTotalMemory():Int
static function sGetFreeMemory():Int
function Step(inDeltaTime:Float, inCollisionSteps:Int):Void
function GetPhysicsSystem():PhysicsSystem
function GetObjectLayerPairFilter():ObjectLayerPairFilter
function GetBroadPhaseLayerInterface():BroadPhaseLayerInterface
function GetObjectVsBroadPhaseLayerFilter():ObjectVsBroadPhaseLayerFilter
```

- `new`: Creates a world.
  - `inSettings`: The limits and the layers. Read once. The layer objects are retained.
- `sGetFixedToWorldBody`: Returns the body standing for the world, which a constraint fixes a body to.
  - returns: The body.

  Its id (`GetID`) is the invalid id, which `BodyInterface.CreateConstraint` reads as the world.
- `sGetTotalMemory`: Returns the bytes the module has reserved.
  - returns: The bytes.

  Natively, 0, as Jolt allocates from the application's own memory.
- `sGetFreeMemory`: Returns the bytes of the module's reserved memory not in use.
  - returns: The bytes.

  Natively, 0, as Jolt allocates from the application's own memory.
- `Step`: Advances the world.
  - `inDeltaTime`: The seconds to advance. A fixed step (1 / 60) maintains the world's determinism.
  - `inCollisionSteps`: The collision steps the time is split into; 1 at 60 steps a second, more for a longer step.

  Contact events recorded by a `ContactEventQueue` set on the system are cleared, then refilled during the step.
- `GetPhysicsSystem`: Returns the world's physics system.
  - returns: The system.
- `GetObjectLayerPairFilter`: Returns the filter deciding which object layers collide.
  - returns: The filter from the settings.
- `GetBroadPhaseLayerInterface`: Returns the map from object layers to broad phase layers.
  - returns: The map from the settings.
- `GetObjectVsBroadPhaseLayerFilter`: Returns the filter deciding which broad phase layers each object layer meets.
  - returns: The filter from the settings.
