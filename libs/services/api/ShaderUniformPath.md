# ShaderUniformPath

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/shaders/ShaderUniformPath.hx`](../src/helix/services/shaders/ShaderUniformPath.hx), `import helix.services.shaders.ShaderUniformPath;`

Represents a uniform path as GLSL and three.js write it (`pointLights[1].color`, `bones[3]`), turned once into the uniform and the element it names.

`getUniformPath` and `findUniformPath` (`IShaderHandles`) return it, the same object for the same path, so a layer that sets values by such names parses each once: `values.writeColor(path.uniform, color, path.elementIndex)`.

```haxe
final path:String
final uniform:ShaderUniform
final elementIndex:Int
```

- `path`: Gets the path as provided.
- `uniform`: Gets the uniform it names (`pointLights.color`).
- `elementIndex`: Gets the index of the element it names: the index in its brackets, or 0.
