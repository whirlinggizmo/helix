# BroadPhaseLayer

[Back to the library](README.md)

*abstract* in [`libs/jolt/src/helix/jolt/BroadPhaseLayer.hx`](../src/helix/jolt/BroadPhaseLayer.hx), `import helix.jolt.BroadPhaseLayer;`

Represents a broad phase layer: a group of object layers stored in a tree of their own, such as the bodies that never move. Doesn't retain a reference to any object.

```haxe
function GetValue():Int
```

- `GetValue`: Returns the layer's number.
  - returns: The number.
