# ShaderVertexLayout

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/shaders/ShaderVertexLayout.hx`](../src/helix/services/shaders/ShaderVertexLayout.hx), `import helix.services.shaders.ShaderVertexLayout;`
Types of other libraries it names: [`import helix.platform.VertexBuffer;`](../../platform/api/VertexBuffer.md).


Represents how a mesh's vertex buffers store its attributes, by name, for any shader drawing it: each buffer's stride, whether it steps per instance, and where each attribute is; and what an attribute not fed by any buffer reads.

It is created once, for a kind of mesh, and passed to `ShaderPrograms.getPipeline`, which resolves it for each shader (slots, a matrix a slot a column) once, again after a replacement, and retains the result: a draw doesn't create anything. An attribute a shader reads not fed by any buffer reads its constant, or (0, 0, 0, 1) when the layout doesn't have one (platform proposal 8); a constant for an attribute the shader doesn't read is skipped. A buffer where the shader doesn't read any of its placements is a gap: the pipeline doesn't read anything from it, and a draw may pass 0 for it. An attribute is floats unless its placement names another `VertexFormat`: a normal as four signed bytes, the weights as four unsigned shorts, below.

```haxe
var skinnedMesh = new ShaderVertexLayout([{stride: 40, placements: [
	{name: "position", offset: 0}, {name: "normal", offset: 12, format: Byte4Norm, optional: true},
	{name: "joints", offset: 16, optional: true}, {name: "weights", offset: 32, format: UShort4Norm, optional: true}
]}], [{name: "color", values: [1, 1, 1, 1]}]);
```

```haxe
function new(buffers:Array<{stride:Int, placements:Array<ShaderVertexPlacement>, instanced:Null<Bool>}>, ?constants:Array<ShaderVertexConstant>)
static function fromAttributes(source:IShaderHandles, names:Array<String>, ?instanced:Bool = false):ShaderVertexLayout
final buffers:Array<{stride:Int, placements:Array<ShaderVertexPlacement>, instanced:Null<Bool>}>
final constants:Array<ShaderVertexConstant>
function computeBuffers(shader:Shader):Array<VertexBuffer>
```

- `new`: Creates a layout.
  - `buffers`: Each buffer's stride in bytes, whether it steps per instance (false when omitted), and its placements.
  - `constants`: Optional. What attributes not fed by any buffer read; empty by default.
- `fromAttributes`: Returns a one-buffer layout packing some attributes as floats in the order provided, as `Shader.computeVertexBuffer` packs them, for a buffer an application populates (a sprite batch's): from a shader, or from a set, whose variants share the attributes' types.
  - `source`: The shader or variants declaring the attributes.
  - `names`: The attributes, in their order in a record.
  - `instanced`: Optional. Whether the buffer steps once an instance; defaults to false.
  - returns: The layout: its stride the sum of the attributes' sizes.
  - throws `String`: A name that isn't declared, or an integer attribute.
- `buffers`: Gets the buffers, by their index in a draw's buffers.
- `constants`: Gets the values read by attributes not fed by any buffer.
- `computeBuffers`: Returns the layout as one shader reads it, in the platform's form: placements the shader doesn't read omitted, a matrix a `VertexAttribute` a column.
  - `shader`: The shader.
  - returns: The buffers' layouts, as `PipelineDesc.buffers` stores them.
  - throws `String`: A placement the shader doesn't read and isn't `optional`, an integer attribute, or one that extends past its stride.
