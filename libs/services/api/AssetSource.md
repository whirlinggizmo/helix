# AssetSource

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/assets/AssetSource.hx`](../src/helix/services/assets/AssetSource.hx), `import helix.services.assets.AssetSource;`

Specifies a place where `Assets` locates files. Construct a `FileSystemSource` or a `ServerSource`.

```haxe
function resolve(path:String):Null<String>
var writable(get, never):Bool
```

- `resolve`: Returns where this source reads a path from: the path, its `.` and `..` followed by the rules of this source's root, joined to the root when it is relative, or as it is when it is absolute and under the root.
  - `path`: The path as passed to `Assets`.
  - returns: The location, or null when the path is not under this source's root.
- `writable`: Gets a value indicating whether `Assets.write` writes to this source.
