# BodyLockInterfaceNoLock

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/BodyLockInterfaceNoLock.hx`](../src/helix/jolt/BodyLockInterfaceNoLock.hx), `import helix.jolt.BodyLockInterfaceNoLock;`

Provides the bodies by their ids, returned by `PhysicsSystem.GetBodyLockInterfaceNoLock`. The module executes on one thread, so a body is read without a lock.

```haxe
function TryGetBody(inBodyID:BodyID):Null<Body>
```

- `TryGetBody`: Returns a body by its id.
  - `inBodyID`: The body's id.
  - returns: The body, or null when the id doesn't name a body.

  The `Body` returned for an id is the same object each time, so a call doesn't allocate anything.
