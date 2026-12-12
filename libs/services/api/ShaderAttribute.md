# ShaderAttribute

[Back to the library](README.md)

*typedef* in [`libs/services/src/helix/services/shaders/ShaderAttribute.hx`](../src/helix/services/shaders/ShaderAttribute.hx), `import helix.services.shaders.ShaderAttribute;`

Represents one of a shader's vertex attributes: the vertex stage's input at a slot, which a pipeline's `VertexAttribute` feeds.

- `type:ShaderValueType`: Its type, which specifies how many floats a record contains for it (`Vec3` three).
- `slot:Int`: Its slot, its `layout(location = n)`: what `VertexAttribute.slot` names. A matrix uses a slot a column from it, each column fed as an attribute of its own.
- `glslName:String`: The input's name in the GLSL.
- `active:Bool`: Whether the vertex stage's code reads it, as the compiler determines; one unread is still reflected and fed.
