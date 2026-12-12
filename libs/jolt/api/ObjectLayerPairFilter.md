# ObjectLayerPairFilter

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/ObjectLayerPairFilter.hx`](../src/helix/jolt/ObjectLayerPairFilter.hx), `import helix.jolt.ObjectLayerPairFilter;`

Represents which object layers collide, set as `JoltSettings.mObjectLayerPairFilter`. Created as an `ObjectLayerPairFilterTable`.

```haxe
function ShouldCollide(inLayer1:Int, inLayer2:Int):Bool
```

- `ShouldCollide`: Returns whether two object layers collide.
  - `inLayer1`: One layer.
  - `inLayer2`: The other layer.
  - returns: True when bodies in the two layers collide.
