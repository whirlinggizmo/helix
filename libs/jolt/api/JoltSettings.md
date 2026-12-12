# JoltSettings

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/JoltSettings.hx`](../src/helix/jolt/JoltSettings.hx), `import helix.jolt.JoltSettings;`

Represents the settings a `JoltInterface` is constructed with: its limits and its collision layers.

The three layer fields must be set. `mObjectLayerPairFilter` decides which object layers collide, `mBroadPhaseLayerInterface` maps each object layer to a broad phase layer, and `mObjectVsBroadPhaseLayerFilter` decides which broad phase layers an object layer meets.

```haxe
function new()
var mMaxBodies:Int
var mMaxBodyPairs:Int
var mMaxContactConstraints:Int
var mObjectLayerPairFilter:ObjectLayerPairFilter
var mBroadPhaseLayerInterface:BroadPhaseLayerInterface
var mObjectVsBroadPhaseLayerFilter:ObjectVsBroadPhaseLayerFilter
```

- `new`: Creates settings with the default limits and without any layers.
- `mMaxBodies`: Gets or sets the most bodies the system contains. Defaults to 10240.
- `mMaxBodyPairs`: Gets or sets the most pairs of bodies whose bounds overlap in one step. Defaults to 65536.
- `mMaxContactConstraints`: Gets or sets the most contacts between bodies in one step. Defaults to 10240.
- `mObjectLayerPairFilter`: Gets or sets which object layers collide. Must be set.
- `mBroadPhaseLayerInterface`: Gets or sets which broad phase layer each object layer is in. Must be set.
- `mObjectVsBroadPhaseLayerFilter`: Gets or sets which broad phase layers each object layer meets. Must be set.
