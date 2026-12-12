# ContactEvent

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/ContactEvent.hx`](../src/helix/jolt/ContactEvent.hx), `import helix.jolt.ContactEvent;`

Represents a contact between two bodies in a step, read from a `ContactEventQueue`: an extra of helix-jolt's.

```haxe
function new()
var mType:EContactEventType
var mBodyID1:BodyID
var mBodyID2:BodyID
var mSubShapeID1:SubShapeID
var mSubShapeID2:SubShapeID
var mWorldSpaceNormal:Vec3
var mContactPoint:RVec3
var mPenetrationDepth:Float
```

- `new`: Creates an empty event.
- `mType`: Gets or sets what happened.
- `mBodyID1`: Gets or sets the first body. Of a sensor and another body, the sensor is the first. Of two other bodies, the one of the lower index (`BodyID.GetIndex`) is the first.
- `mBodyID2`: Gets or sets the second body.
- `mSubShapeID1`: Gets or sets the part of the first body's shape.
- `mSubShapeID2`: Gets or sets the part of the second body's shape.
- `mWorldSpaceNormal`: Gets or sets the normal from the first body to the second, of length 1. (0, 0, 0) when `mType` is `EContactEventType_Removed`.
- `mContactPoint`: Gets or sets the middle of the contact points on the first body, in the world, in meters. (0, 0, 0) when `mType` is `EContactEventType_Removed`.
- `mPenetrationDepth`: Gets or sets how deep the bodies overlap, in meters. 0 when `mType` is `EContactEventType_Removed`.
