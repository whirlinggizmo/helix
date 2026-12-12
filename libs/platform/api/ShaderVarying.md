# ShaderVarying

[Back to the library](README.md)

*typedef* in [`libs/platform/src/helix/platform/ShaderVarying.hx`](../src/helix/platform/ShaderVarying.hx), `import helix.platform.ShaderVarying;`

Represents a value one stage of a program passes to the next: an output of the vertex stage, or an input of the fragment stage.

It is read from the compiled program, so it is what the stage declares, built-ins (`gl_Position`, `gl_FragCoord`) omitted.

- `type:String`: Its GLSL type: `float`, `vec2`, `vec3`, `vec4`, `int`, `ivecN`, `uint`, `uvecN` or `matN`.
- `location:Int`: The location it is passed at. A matrix occupies a location a column, from its own.
- `glslName:String`: Its GLSL name.
