# SubShapeID

[Back to the library](README.md)

*abstract* in [`libs/jolt/src/helix/jolt/SubShapeID.hx`](../src/helix/jolt/SubShapeID.hx), `import helix.jolt.SubShapeID;`

Represents the part of a shape a query hit: a compound's child, a mesh's triangle. Doesn't retain a reference to any object, and compares by value.

```haxe
function GetValue():Int
```

- `GetValue`: Returns the id's value.
  - returns: The value.
