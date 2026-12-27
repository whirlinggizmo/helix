# GltfMaterial

[Back to the library](README.md)

*class* in [`libs/formats/src/helix/formats/gltf/GltfMaterial.hx`](../src/helix/formats/gltf/GltfMaterial.hx), `import helix.formats.gltf.GltfMaterial;`

Represents one material of a glTF model: its metallic-roughness factors and the images its textures sample.

Each texture is stored as the index of its image in `GltfFile.images`, the image its glTF texture's `source` names; a sampler, a texture coordinate set other than the first and a texture's transform are not read. Factors the file omits use glTF's defaults.

```haxe
final name:String
final hasPbrMetallicRoughness:Bool
final baseColorFactor:Array<Float>
final baseColorImageIndex:Int
final metallic:Float
final roughness:Float
final metallicRoughnessImageIndex:Int
final normalImageIndex:Int
final normalScale:Float
final occlusionImageIndex:Int
final occlusionStrength:Float
final emissiveFactor:Array<Float>
final emissiveStrength:Float
final emissiveImageIndex:Int
final unlit:Bool
final alphaMode:String
final alphaCutoff:Float
final extras:GltfExtras
```

- `name`: Gets the material's name: empty when the file doesn't have one.
- `hasPbrMetallicRoughness`: Gets whether the material has a `pbrMetallicRoughness` block, which contains its base color, metalness and roughness: when it hasn't, those are glTF's defaults.
- `baseColorFactor`: Gets the base color factor: red, green, blue and alpha, each 0 to 1, multiplying the base color image. Defaults to 1, 1, 1, 1.
- `baseColorImageIndex`: Gets the index of the base color image in `GltfFile.images`, or -1 when there isn't one.
- `metallic`: Gets the metalness factor, 0 to 1. Defaults to 1.
- `roughness`: Gets the roughness factor, 0 to 1. Defaults to 1.
- `metallicRoughnessImageIndex`: Gets the index of the metallic-roughness image in `GltfFile.images`, or -1 when there isn't one: roughness in its green channel, metalness in its blue.
- `normalImageIndex`: Gets the index of the normal map's image in `GltfFile.images`, or -1 when there isn't one.
- `normalScale`: Gets how strongly the normal map bends the normals: its x and y are multiplied by it. Defaults to 1.
- `occlusionImageIndex`: Gets the index of the occlusion image in `GltfFile.images`, or -1 when there isn't one: how much light reaches each point, in its red channel.
- `occlusionStrength`: Gets how much the occlusion image darkens, 0 (not at all) to 1. Defaults to 1.
- `emissiveFactor`: Gets the emissive factor: red, green and blue, each 0 to 1, multiplying the emissive image. Defaults to 0, 0, 0.
- `emissiveStrength`: Gets what the emissive factor and image are multiplied by, 0 or more, the `KHR_materials_emissive_strength` extension: a Blender material's emission strength. Above 1, the light may be brighter than white. Defaults to 1.
- `emissiveImageIndex`: Gets the index of the emissive image in `GltfFile.images`, or -1 when there isn't one.
- `unlit`: Gets whether the material is unlit, the `KHR_materials_unlit` extension: its base color is what it displays, and the rest is unused.
- `alphaMode`: Gets how the base color's alpha is read, glTF's `alphaMode`: `OPAQUE` (alpha ignored), `MASK` (cut out below `alphaCutoff`) or `BLEND` (blended). Defaults to `OPAQUE`.
- `alphaCutoff`: Gets the alpha below which a `MASK` material is cut out, 0 to 1. Defaults to 0.5; read only when `alphaMode` is `MASK`.
- `extras`: Gets the material's custom properties, its `extras`: a Blender material's custom properties. Empty when it doesn't have any.
