# VirtualStickOptions

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/input/VirtualStickOptions.hx`](../src/helix/services/input/VirtualStickOptions.hx), `import helix.services.input.VirtualStickOptions;`
Types of other libraries it names: [`import helix.geometry.Aabb2d;`](../../geometry/api/Aabb2d.md), [`import helix.math.Vector2;`](../../math/api/Vector2.md).


Represents how one stick of a `VirtualGamepad` starts. An omitted field uses the gamepad's options, or their default.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{?enabled:Bool, ?touchZone:Aabb2d, ?tilt:Bool, ?basePlacement:VirtualStickBase, ?fixedBasePosition:Vector2, ?radius:Float, ?deadZone:Float}
```

```haxe
final enabled:Null<Bool>
final touchZone:Null<Aabb2d>
final tilt:Null<Bool>
final basePlacement:Null<VirtualStickBase>
final fixedBasePosition:Null<Vector2>
final radius:Null<Float>
final deadZone:Null<Float>
```

- `enabled`: Gets a value indicating whether the stick is enabled. Defaults to true.
- `touchZone`: Gets where the stick captures a landing finger.
- `tilt`: Gets a value indicating whether the stick reads the tilt in place of a finger (`VirtualStick.tilt`). Defaults to false.
- `basePlacement`: Gets where the base is placed.
- `fixedBasePosition`: Gets where the base stays with `Fixed` placement.
- `radius`: Gets how far the knob travels for a full push. Defaults to 60 times the window's pixel ratio.
- `deadZone`: Gets how far the knob moves before the stick reads, as a share of the radius.
