# ShaderValue

[Back to the library](README.md)

*enum* in [`libs/services/src/helix/services/shaders/ShaderValue.hx`](../src/helix/services/shaders/ShaderValue.hx), `import helix.services.shaders.ShaderValue;`
Types of other libraries it names: [`import helix.math.Matrix4;`](../../math/api/Matrix4.md), [`import helix.platform.Sampling;`](../../platform/api/Sampling.md).


Specifies a uniform's value for `ShaderUniformValues.write`, for code that stores values as data (a material's table of them).

Each is written as its method writes it: `Vector` as `writeVector`, `Color` as `writeColor`, `LinearColor` as `writeLinearColor`.

- `Float(value:Float)`: A float.
- `Vector(x:Float, y:Float, z:Float, w:Float)`: A vector's components, as many as the uniform has.
- `Color(color:Int)`: A color, 0xAARRGGBB, its channels over 255.
- `LinearColor(color:Int)`: A color, 0xAARRGGBB, decoded from sRGB to linear light.
- `Rgb(rgb:Int)`: A color without alpha, 0xRRGGBB, as stored (`writeRgb`).
- `LinearRgb(rgb:Int, scale:Float)`: A color without alpha, 0xRRGGBB, decoded to linear light and multiplied by a scale (`writeLinearRgb`).
- `Texture(texture:Int, ?sampling:Sampling)`: A texture and how it is sampled, for a sampler (`IShaderValues.writeSamplerValue`); `write` refuses it.
- `Bool(value:Bool)`: A `bool`.
- `Matrix(matrix:Matrix4)`: A `mat4`.
- `Floats(values:Array<Float>)`: Floats in GLSL's order: a vector's components, a matrix's by columns, elements one after another.
- `Int(value:Int)`: An integer.
- `Ints(values:Array<Int>)`: Integers in order: an `ivecN`'s components, elements one after another.
