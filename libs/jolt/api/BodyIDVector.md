# BodyIDVector

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/BodyIDVector.hx`](../src/helix/jolt/BodyIDVector.hx), `import helix.jolt.BodyIDVector;`

Represents a list of body ids, populated by `PhysicsSystem.GetActiveBodies` and read by the bulk reads of `BodyInterface`. Reused from one step to the next, it allocates only when it grows.

```haxe
function new()
function size():Int
function at(inIndex:Int):BodyID
function push_back(inBodyID:BodyID):Void
function clear():Void
```

- `new`: Creates an empty list.
- `size`: Returns the number of ids.
  - returns: The count.
- `at`: Returns an id.
  - `inIndex`: The id's index, 0 to `size() - 1`.
  - returns: The id.
- `push_back`: Adds an id at the end.
  - `inBodyID`: The id.
- `clear`: Removes every id, retaining the memory.
