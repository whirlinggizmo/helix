# GltfChannel

[Back to the library](README.md)

*class* in [`libs/formats/src/helix/formats/gltf/GltfChannel.hx`](../src/helix/formats/gltf/GltfChannel.hx), `import helix.formats.gltf.GltfChannel;`

Represents one channel of a glTF animation: which node's property it moves, by which sampler.

```haxe
final nodeIndex:Int
final path:String
final samplerIndex:Int
```

- `nodeIndex`: Gets the index of the node it moves into `GltfFile.nodes`, or -1 when the file doesn't name one.
- `path`: Gets the property: "translation", "rotation" (a quaternion, x, y, z, w), "scale" or "weights" (morph targets).
- `samplerIndex`: Gets the index of its sampler in its animation's `samplers`.
