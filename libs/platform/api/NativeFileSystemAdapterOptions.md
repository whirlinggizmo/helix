# NativeFileSystemAdapterOptions

[Back to the library](README.md)

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/filesystem/native/NativeFileSystemAdapterOptions.hx`](../src/helix/platform/adapters/filesystem/native/NativeFileSystemAdapterOptions.hx), `import helix.platform.adapters.filesystem.native.NativeFileSystemAdapterOptions;`

Represents the directory `NativeFileSystemAdapter` stores files in, and how.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{directory:String, ?readOnly:Bool}
```

```haxe
final directory:String
final readOnly:Bool = false
```

- `directory`: Gets the directory, created when first written.
- `readOnly`: Gets a value indicating whether writing, removing and clearing are refused, as for the files an application ships with; false by default.
