# GltfAnimation

[Back to the library](README.md)

*class* in [`libs/formats/src/helix/formats/gltf/GltfAnimation.hx`](../src/helix/formats/gltf/GltfAnimation.hx), `import helix.formats.gltf.GltfAnimation;`

Represents a glTF animation: channels, each moving one property of one node by a sampler's keys.

```haxe
final name:String
final channels:Array<GltfChannel>
final samplers:Array<GltfSampler>
```

- `name`: Gets its name: empty when the file doesn't have one.
- `channels`: Gets its channels.
- `samplers`: Gets its samplers, which the channels name by index.
