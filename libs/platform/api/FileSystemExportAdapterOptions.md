# FileSystemExportAdapterOptions

[Back to the library](README.md)

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/export/filesystem/FileSystemExportAdapterOptions.hx`](../src/helix/platform/adapters/export/filesystem/FileSystemExportAdapterOptions.hx), `import helix.platform.adapters.export.filesystem.FileSystemExportAdapterOptions;`

Represents where `FileSystemExportAdapter` writes.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{directory:String}
```

```haxe
final directory:String
```

- `directory`: Gets the directory files go to, created when first required.
