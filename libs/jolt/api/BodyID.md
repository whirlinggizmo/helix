# BodyID

[Back to the library](README.md)

*abstract* in [`libs/jolt/src/helix/jolt/BodyID.hx`](../src/helix/jolt/BodyID.hx), `import helix.jolt.BodyID;`

Represents a body's id: its index in the system and a sequence number, so a destroyed body's id is never another body's. Doesn't retain a reference to any object. Two ids are compared with `==` and `!=`, by value.

```haxe
function GetIndex():Int
function GetIndexAndSequenceNumber():Int
function IsInvalid():Bool
```

- `GetIndex`: Returns the body's index in the system.
  - returns: The index.
- `GetIndexAndSequenceNumber`: Returns the id's whole value, the index and the sequence number together.
  - returns: The value.
- `IsInvalid`: Returns whether the id names a body. After a query that doesn't hit anything, its result's body id remains invalid.
  - returns: False for the invalid id.
