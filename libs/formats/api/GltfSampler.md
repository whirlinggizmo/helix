# GltfSampler

[Back to the library](README.md)

*class* in [`libs/formats/src/helix/formats/gltf/GltfSampler.hx`](../src/helix/formats/gltf/GltfSampler.hx), `import helix.formats.gltf.GltfSampler;`

Represents a glTF animation sampler: keys at times, and how to go between them.

```haxe
final input:Array<Float>
final output:Array<Float>
final interpolation:String
```

- `input`: Gets the keys' times, in seconds, rising.
- `output`: Gets the keys' values, as floats, one value's components after another (for "CUBICSPLINE", each key's in-tangent, value and out-tangent); normalized integers scaled as `GltfPrimitive`'s are.
- `interpolation`: Gets how to go between keys: "LINEAR", "STEP" or "CUBICSPLINE".
