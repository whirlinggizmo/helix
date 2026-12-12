# EContactEventType

[Back to the library](README.md)

*abstract* in [`libs/jolt/src/helix/jolt/EContactEventType.hx`](../src/helix/jolt/EContactEventType.hx), `import helix.jolt.EContactEventType;`

Specifies what happened between two bodies in a step: an extra of helix-jolt's, read from a `ContactEvent`.

- `EContactEventType.EContactEventType_Added`: The bodies started touching, as Jolt's `ContactListener.OnContactAdded` reports. A sensor's body entering it.
- `EContactEventType.EContactEventType_Persisted`: The bodies were touching and still are, as Jolt's `ContactListener.OnContactPersisted` reports.
- `EContactEventType.EContactEventType_Removed`: The bodies stopped touching, as Jolt's `ContactListener.OnContactRemoved` reports. A sensor's body leaving it.
