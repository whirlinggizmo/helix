# ShaderSnapshot

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/shaders/ShaderSnapshot.hx`](../src/helix/services/shaders/ShaderSnapshot.hx), `import helix.services.shaders.ShaderSnapshot;`
Types of other libraries it names: [`import helix.platform.Sampling;`](../../platform/api/Sampling.md).


Represents a copy of values as a draw would read them now, for a batcher that records draws and submits them later.

A draw through `IGraphics.draw` reads the values during the call, so a draw performed at once doesn't require any of this. A recorded draw requires it: `ShaderValues.capture` populates a snapshot with the bytes, textures and samplings as they are, and the recorded draw submits the snapshot's arrays. A snapshot reuses its bytes and arrays from one capture to the next, so a batcher retaining a pool of them doesn't allocate anything per draw once they have grown.

A snapshot is of the layout it was captured in. Replacements apply only at a frame's start (`Shaders.prepareFrame`, then `ShaderPrograms.prepareFrame`), so a snapshot captured and submitted within one frame always meets the program it was captured for; one retained across frames is captured again.

```haxe
function new()
final uniforms:Array<Null<haxe.io.Bytes>>
final textures:Array<Int>
final samplings:Array<Sampling>
```

- `new`: Creates an empty snapshot.
- `uniforms`: Gets each block's bytes as captured, by slot, as `IGraphics.draw`'s `uniforms`.
- `textures`: Gets the textures as captured, by slot.
- `samplings`: Gets the samplings as captured, by slot.
