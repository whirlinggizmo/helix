# VirtualGamepadOptions

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/input/VirtualGamepadOptions.hx`](../src/helix/services/input/VirtualGamepadOptions.hx), `import helix.services.input.VirtualGamepadOptions;`
Types of other libraries it names: [`import helix.geometry.Aabb2d;`](../../geometry/api/Aabb2d.md).


Represents how a `VirtualGamepad` starts. Every field has a default, so options set only what they change. Its placement and dead zone are both sticks' defaults. A field set in a stick's own options replaces it for that stick. Positions and sizes are framebuffer pixels.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{?basePlacement:VirtualStickBase, ?deadZone:Float, ?blockedBounds:Array<Aabb2d>, ?left:VirtualStickOptions, ?right:VirtualStickOptions, ?buttons:Array<VirtualButtonOptions>}
```

```haxe
final basePlacement:Null<VirtualStickBase>
final deadZone:Null<Float>
final blockedBounds:Null<Array<Aabb2d>>
final left:Null<VirtualStickOptions>
final right:Null<VirtualStickOptions>
final buttons:Null<Array<VirtualButtonOptions>>
```

- `basePlacement`: Gets where each stick's base is placed. Defaults to `Floating`.
- `deadZone`: Gets how far each stick's knob moves before the stick reads, as a share of the radius. Defaults to 0.12.
- `blockedBounds`: Gets bounds where a landing finger stays free, even within a stick's touch zone.
- `left`: Gets the left stick.
- `right`: Gets the right stick.
- `buttons`: Gets the buttons. Defaults to an empty array.
