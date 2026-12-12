# VertexFormat

[Back to the library](README.md)

*abstract* in [`libs/platform/src/helix/platform/VertexFormat.hx`](../src/helix/platform/VertexFormat.hx), `import helix.platform.VertexFormat;`

Specifies how a vertex attribute's values are stored in a buffer's records.

Every format is read by a float input (`float`, `vecN`, a matrix's column): floats and half floats as they are, a normalized format's integers as floats from 0 to 1 (unsigned) or -1 to 1 (signed, the lowest value reading -1 as the next one up does, 0 reading 0). These are the formats every graphics adapter has; an input of more components than its format reads the rest as 0, 0, 1 as (0, 0, 0, 1) has them, and one of fewer reads the first ones.

- `VertexFormat.Float1`: One float, 4 bytes.
- `VertexFormat.Float2`: Two floats, 8 bytes.
- `VertexFormat.Float3`: Three floats, 12 bytes.
- `VertexFormat.Float4`: Four floats, 16 bytes.
- `VertexFormat.UByte4Norm`: Four unsigned bytes, each read as its value over 255: 4 bytes, a color as RGBA8 stores it.
- `VertexFormat.Byte4Norm`: Four signed bytes, each read as its value over 127, -128 reading -1: 4 bytes.
- `VertexFormat.UShort2Norm`: Two unsigned 16-bit integers, little-endian, each read as its value over 65535: 4 bytes.
- `VertexFormat.Short2Norm`: Two signed 16-bit integers, little-endian, each read as its value over 32767, -32768 reading -1: 4 bytes.
- `VertexFormat.UShort4Norm`: Four unsigned 16-bit integers, little-endian, each read as its value over 65535: 8 bytes.
- `VertexFormat.Short4Norm`: Four signed 16-bit integers, little-endian, each read as its value over 32767, -32768 reading -1: 8 bytes.
- `VertexFormat.Half2`: Two half floats (IEEE binary16, little-endian): 4 bytes.
- `VertexFormat.Half4`: Four half floats (IEEE binary16, little-endian): 8 bytes.

```haxe
var bytes(get, never):Int
var componentCount(get, never):Int
function toString():String
```

- `bytes`: Gets the bytes one value occupies in a record: 4, 8, 12 or 16.
- `componentCount`: Gets the number of components one value contains, 1 to 4.
- `toString`: Returns the value's name as written (Float1, Float2): what Std.string, interpolation and trace show.
