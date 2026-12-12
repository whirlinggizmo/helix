# MtlMaterial

[Back to the library](README.md)

*class* in [`libs/formats/src/helix/formats/obj/MtlMaterial.hx`](../src/helix/formats/obj/MtlMaterial.hx), `import helix.formats.obj.MtlMaterial;`

Represents one material of an .mtl file: its colors, factors and the textures it names, as paths resolved against the file's directory and normalized as `ObjFile`'s are (null when there isn't one). A value the file doesn't set is null, and its `computeX` method returns the default to draw with. Its colors are arrays the material contains, and the defaults' are shared: read them, don't change them. A texture line's options (`-s`, `-o`, `-bm` and the rest) are read past; only the path is retained.

Besides the classic statements, it reads the PBR extension Blender and others write (`Pr`, `Pm`, `map_Pr`, `map_Pm`, `norm`), whose values are absent from older files. Each color is three values, red, green and blue, each usually 0 to 1; a color written with one value is that value three times, as the format has it.

```haxe
static final DEFAULT(default, null):MtlMaterial
final name:String
final defined:Bool
final ambient:Null<haxe.ds.ReadOnlyArray<Float>>
final diffuse:Null<haxe.ds.ReadOnlyArray<Float>>
final specular:Null<haxe.ds.ReadOnlyArray<Float>>
final emission:Null<haxe.ds.ReadOnlyArray<Float>>
final transmission:Null<haxe.ds.ReadOnlyArray<Float>>
final shininess:Null<Float>
final opticalDensity:Null<Float>
final opacity:Null<Float>
final illumination:Null<Int>
final roughness:Null<Float>
final metalness:Null<Float>
final ambientTexturePath:Null<String>
final diffuseTexturePath:Null<String>
final specularTexturePath:Null<String>
final shininessTexturePath:Null<String>
final emissionTexturePath:Null<String>
final opacityTexturePath:Null<String>
final bumpTexturePath:Null<String>
final displacementTexturePath:Null<String>
final normalTexturePath:Null<String>
final roughnessTexturePath:Null<String>
final metalnessTexturePath:Null<String>
function computeAmbient():haxe.ds.ReadOnlyArray<Float>
function computeDiffuse():haxe.ds.ReadOnlyArray<Float>
function computeSpecular():haxe.ds.ReadOnlyArray<Float>
function computeEmission():haxe.ds.ReadOnlyArray<Float>
function computeTransmission():haxe.ds.ReadOnlyArray<Float>
function computeShininess():Float
function computeOpticalDensity():Float
function computeOpacity():Float
function computeIllumination():Int
function computeRoughness():Float
function computeMetalness():Float
function computeNormalTexturePath():Null<String>
function findTexturePath(statements:Array<String>):Null<String>
```

- `DEFAULT`: The material a face uses when it doesn't name one: named "", not `defined`, without any value or texture, so each `computeX` returns its default (white, opaque).
- `name`: Gets the name, as `newmtl` writes it.
- `defined`: Gets whether a library defines it: false for `DEFAULT` and for the stand-in `ObjFile.computeMaterials` creates for a name that isn't defined by any library.
- `ambient`: Gets the ambient color (`Ka`), or null when the file doesn't have one: `computeAmbient` returns one either way.
- `diffuse`: Gets the diffuse color (`Kd`), or null when the file doesn't have one: `computeDiffuse` returns one either way.
- `specular`: Gets the specular color (`Ks`), or null when the file doesn't have one: `computeSpecular` returns one either way.
- `emission`: Gets the emissive color (`Ke`), or null when the file doesn't have one: `computeEmission` returns one either way.
- `transmission`: Gets the transmission filter (`Tf`), or null when the file doesn't have one: `computeTransmission` returns one either way.
- `shininess`: Gets the specular exponent (`Ns`), usually 0 to 1000, or null when the file doesn't have one: `computeShininess` returns one either way.
- `opticalDensity`: Gets the optical density (`Ni`), the material's index of refraction, or null when the file doesn't have one: `computeOpticalDensity` returns one either way.
- `opacity`: Gets the opacity, 0 to 1: `d`, or 1 minus `Tr` when only that is set (`d` wins when both are); null when the file doesn't have either: `computeOpacity` returns one either way.
- `illumination`: Gets the illumination model (`illum`), 0 to 10, or null when the file doesn't have one: `computeIllumination` returns one either way.
- `roughness`: Gets the roughness (`Pr`), 0 to 1, or null when the file doesn't have one: `computeRoughness` returns one either way.
- `metalness`: Gets the metalness (`Pm`), 0 to 1, or null when the file doesn't have one: `computeMetalness` returns one either way.
- `ambientTexturePath`: Gets the ambient texture's path (`map_Ka`).
- `diffuseTexturePath`: Gets the diffuse texture's path (`map_Kd`).
- `specularTexturePath`: Gets the specular texture's path (`map_Ks`).
- `shininessTexturePath`: Gets the specular exponent texture's path (`map_Ns`).
- `emissionTexturePath`: Gets the emissive texture's path (`map_Ke`).
- `opacityTexturePath`: Gets the opacity texture's path (`map_d`): the opacity on its own, apart from any alpha the diffuse texture has.
- `bumpTexturePath`: Gets the bump texture's path (the last `map_bump`, `map_Bump` or `bump` line's): a height map, or a normal map in many files (Blender writes its normal maps here); `computeNormalTexturePath` selects the normal map either way.
- `displacementTexturePath`: Gets the displacement texture's path (`disp`).
- `normalTexturePath`: Gets the normal map's path (`norm`, the PBR extension).
- `roughnessTexturePath`: Gets the roughness texture's path (`map_Pr`).
- `metalnessTexturePath`: Gets the metalness texture's path (`map_Pm`).
- `computeAmbient`: Returns the ambient color to draw with: the file's (`ambient`), or 0, 0, 0 when it doesn't have one.
  - returns: Its red, green and blue.
- `computeDiffuse`: Returns the diffuse color to draw with: the file's (`diffuse`), or 1, 1, 1 when it doesn't have one.
  - returns: Its red, green and blue.
- `computeSpecular`: Returns the specular color to draw with: the file's (`specular`), or 0, 0, 0 when it doesn't have one.
  - returns: Its red, green and blue.
- `computeEmission`: Returns the emissive color to draw with: the file's (`emission`), or 0, 0, 0 when it doesn't have one.
  - returns: Its red, green and blue.
- `computeTransmission`: Returns the transmission filter to draw with: the file's (`transmission`), or 1, 1, 1 when it doesn't have one, transmitting all light.
  - returns: Its red, green and blue.
- `computeShininess`: Returns the specular exponent to draw with: the file's (`shininess`), or 0 when it doesn't have one.
  - returns: The exponent.
- `computeOpticalDensity`: Returns the optical density to draw with: the file's (`opticalDensity`), or 1 when it doesn't have one, as light passes through air.
  - returns: The index of refraction.
- `computeOpacity`: Returns the opacity to draw with, 0 to 1 as the file writes it: its own (`opacity`), or 1, opaque, when it doesn't have one.
  - returns: The opacity.
- `computeIllumination`: Returns the illumination model to draw with: the file's (`illumination`), or 0 when it doesn't have one.
  - returns: The model.
- `computeRoughness`: Returns the roughness to draw with, 0 to 1: the file's (`roughness`), or one computed from the specular exponent when it doesn't have one, `1 - sqrt(computeShininess() / 1000)` clamped to 0 to 1, as Blender reads older files: the shinier, the smoother.
  - returns: The roughness.
- `computeMetalness`: Returns the metalness to draw with, 0 to 1: the file's (`metalness`), or 0 when it doesn't have one, as older files don't describe metals.
  - returns: The metalness.
- `computeNormalTexturePath`: Returns the normal map to draw with: the file's normal map (`norm`), or its bump texture when it doesn't have one, as most exporters write normal maps there; null when it doesn't have either.
  - returns: The path, or null.
- `findTexturePath`: Returns the path the last of some texture statements names, in the file's order: for a reader that uses some of the statements a field joins and not others (`bumpTexturePath` is the last of `bump`, `map_bump` and `map_Bump`).
  - `statements`: The statements, as the file writes them (case counts): any of `map_Ka`, `map_Kd`, `map_Ks`, `map_Ns`, `map_Ke`, `map_d`, `map_bump`, `map_Bump`, `bump`, `disp`, `norm`, `map_Pr` and `map_Pm`.
  - returns: The path, resolved as the fields' are, or null when the material doesn't have any of them.
