# ShaderUniformValues

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/shaders/ShaderUniformValues.hx`](../src/helix/services/shaders/ShaderUniformValues.hx), `import helix.services.shaders.ShaderUniformValues;`
Types of other libraries it names: [`import helix.math.Matrix4;`](../../math/api/Matrix4.md).


Provides writing uniform values by handle, which `ShaderValues`, `ShaderBlockValues` and `ShaderVariantValues` share.

Each `write` method accepts a `ShaderUniform`, retrieved once (`getUniform`), and writes the value at its std140 offset at once, so it doesn't look up or convert anything when it draws. Every name here starts with `write`, so a typed class's generated `setX` members (`ShaderValueClasses`) never meet one, whatever a uniform is called.

A value of the wrong kind for the uniform's type (a float for a `mat4`, an element past its end) throws, naming the uniform: it is the application's mistake. A handle the values' shader doesn't declare now (`ShaderUniform.declared` false, in a variant without it or after a reload removed it) is retained and written once the shader declares it.

Colors: `writeColor` writes 0xAARRGGBB's channels as stored, each over 255, so 0 to 1 and still sRGB-encoded, as raylib and a 2D tint expect; `writeLinearColor` decodes red, green and blue from sRGB to linear light first (alpha as stored), as three.js's color management does with a hex color. A color without alpha (0xRRGGBB) is written with `writeRgb` or `writeLinearRgb`, the latter with a scale (a light's color times its intensity); `writeColor` would read its top byte as alpha 0. A color above 1 otherwise is written with `writeVector3` or `writeVector`.

A values created over a base (`ShaderValues.base`) reads, for each uniform it hasn't written, its base's value now: a block it hasn't written into is the base's bytes by reference, and its first write into one copies it (copy on write).

```haxe
function write(uniform:ShaderUniform, value:ShaderValue, ?elementIndex:Int = 0):Void
function writeFloat(uniform:ShaderUniform, value:Float, ?elementIndex:Int = 0):Void
function writeVector(uniform:ShaderUniform, x:Float, y:Float, z:Float, w:Float, ?elementIndex:Int = 0):Void
function writeVector3(uniform:ShaderUniform, x:Float, y:Float, z:Float, ?elementIndex:Int = 0):Void
function writeVector2(uniform:ShaderUniform, x:Float, y:Float, ?elementIndex:Int = 0):Void
function writeColor(uniform:ShaderUniform, color:Int, ?elementIndex:Int = 0):Void
function writeRgb(uniform:ShaderUniform, rgb:Int, ?elementIndex:Int = 0):Void
function writeLinearRgb(uniform:ShaderUniform, rgb:Int, ?scale:Float = 1, ?elementIndex:Int = 0):Void
function writeLinearColor(uniform:ShaderUniform, color:Int, ?elementIndex:Int = 0):Void
function writeBool(uniform:ShaderUniform, value:Bool, ?elementIndex:Int = 0):Void
function writeMatrix(uniform:ShaderUniform, matrix:Matrix4, ?elementIndex:Int = 0):Void
function writeFloats(uniform:ShaderUniform, values:Array<Float>, ?firstElementIndex:Int = 0):Void
function writeInt(uniform:ShaderUniform, value:Int, ?elementIndex:Int = 0):Void
function writeInts(uniform:ShaderUniform, values:Array<Int>, ?firstElementIndex:Int = 0):Void
```

- `write`: Writes a uniform from a value stored as data.
  - `uniform`: The uniform.
  - `value`: The value, written as its method writes it; a `Texture` is refused (it is a sampler's, `writeSamplerValue`).
  - `elementIndex`: Optional. The index of the array element written first; defaults to 0.
- `writeFloat`: Writes a float uniform, or an element of one.
  - `uniform`: The uniform.
  - `value`: The value.
  - `elementIndex`: Optional. The index of the array element written; defaults to 0.
- `writeVector`: Writes a `vec2`, `vec3` or `vec4` uniform's components, as many as it has, or an element of one.
  - `uniform`: The uniform.
  - `x`: The first component.
  - `y`: The second component.
  - `z`: The third component, for a `vec3` or `vec4`.
  - `w`: The fourth component, for a `vec4`.
  - `elementIndex`: Optional. The index of the array element written; defaults to 0.
- `writeVector3`: Writes a `vec3` uniform, or an element of one.
  - `uniform`: The uniform.
  - `x`: The first component.
  - `y`: The second component.
  - `z`: The third component.
  - `elementIndex`: Optional. The index of the array element written; defaults to 0.
- `writeVector2`: Writes a `vec2` uniform, or an element of one.
  - `uniform`: The uniform.
  - `x`: The first component.
  - `y`: The second component.
  - `elementIndex`: Optional. The index of the array element written; defaults to 0.
- `writeColor`: Writes a `vec4` uniform as a color's red, green, blue and alpha, or a `vec3` as its red, green and blue, or an element of one.
  - `uniform`: The uniform.
  - `color`: The color, as 0xAARRGGBB.
  - `elementIndex`: Optional. The index of the array element written; defaults to 0.
- `writeRgb`: Writes a `vec3` or `vec4` uniform's red, green and blue from 0xRRGGBB as stored, each over 255, leaving a `vec4`'s fourth component as it was, or an element of one: a color without alpha, as three.js writes one (`0xff8040`), which `writeColor` would read as alpha 0.
  - `uniform`: The uniform.
  - `rgb`: The color, as 0xRRGGBB.
  - `elementIndex`: Optional. The index of the array element written; defaults to 0.
- `writeLinearRgb`: Writes a `vec3` or `vec4` uniform's red, green and blue from 0xRRGGBB decoded from sRGB to linear light and multiplied by a scale, leaving a `vec4`'s fourth component as it was, or an element of one: three.js's `color.setHex(hex)` times a light's intensity.
  - `uniform`: The uniform.
  - `rgb`: The color, as 0xRRGGBB, sRGB-encoded.
  - `scale`: Optional. What each linear channel is multiplied by; defaults to 1.
  - `elementIndex`: Optional. The index of the array element written; defaults to 0.
- `writeLinearColor`: Writes a `vec4` uniform as a color decoded from sRGB to linear light (red, green and blue; alpha as stored), or a `vec3` as its red, green and blue so decoded, or an element of one.
  - `uniform`: The uniform.
  - `color`: The color, as 0xAARRGGBB, sRGB-encoded.
  - `elementIndex`: Optional. The index of the array element written; defaults to 0.
- `writeBool`: Writes a `bool` uniform, as 1 or 0, or an element of one.
  - `uniform`: The uniform.
  - `value`: The value.
  - `elementIndex`: Optional. The index of the array element written; defaults to 0.
- `writeMatrix`: Writes a `mat4` uniform, or an element of one.
  - `uniform`: The uniform.
  - `matrix`: The matrix.
  - `elementIndex`: Optional. The index of the array element written; defaults to 0.
- `writeFloats`: Writes a float uniform from its floats in GLSL's order, packed: each element its type's floats one after another, without padding (3 for a `vec3`, 9 for a `mat3` by columns), whatever std140 pads them to in the block.
  - `uniform`: The uniform.
  - `values`: The floats, a whole number of elements, which must not run past the uniform's last element: a write past it throws, without writing anything.
  - `firstElementIndex`: Optional. The index of the first element written; defaults to 0.
- `writeInt`: Writes an integer uniform (`int`, `uint` as the value's bits, `bool` as 0 or not), or the first component of an integer vector, or an element of one.
  - `uniform`: The uniform.
  - `value`: The value.
  - `elementIndex`: Optional. The index of the array element written; defaults to 0.
- `writeInts`: Writes an integer, unsigned or `bool` uniform from integers in order, packed as `writeFloats` packs floats: an `ivecN`'s or `bvecN`'s components, elements one after another (a `bool` 0 or not).
  - `uniform`: The uniform.
  - `values`: The integers, a whole number of elements, which must not run past the uniform's last element: a write past it throws, without writing anything.
  - `firstElementIndex`: Optional. The index of the first element written; defaults to 0.
