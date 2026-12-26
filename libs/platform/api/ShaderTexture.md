# ShaderTexture

[Back to the library](README.md)

*typedef* in [`libs/platform/src/helix/platform/ShaderTexture.hx`](../src/helix/platform/ShaderTexture.hx), `import helix.platform.ShaderTexture;`

Represents a texture that a program samples, and its kind.

A texture is a plain 2D texture unless one of shadow, cube, array or data is true.

- `stage:String`: The stage that samples it: "vertex" or "fragment".
- `slot:Int`: The binding slot of the texture and its sampler.
- `shadow:Bool`: Whether it is a shadow map, which is a depth array read through a comparison sampler.
- `glslName:String`: The GLSL name of the texture and sampler pair.
- `data:Bool`: Whether the program never filters it.
- `cube:Bool`: Whether it is a cubemap.
- `array:Bool`: Whether it is an array of textures (`IGraphics.createTexture2dArray`). A shadow map isn't.
- `active:Bool`: Whether the program's code samples it, as glslang determines; one unsampled is still declared and bound.
