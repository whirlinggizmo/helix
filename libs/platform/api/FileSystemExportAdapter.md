# FileSystemExportAdapter

[Back to the library](README.md)

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/export/filesystem/FileSystemExportAdapter.hx`](../src/helix/platform/adapters/export/filesystem/FileSystemExportAdapter.hx), `import helix.platform.adapters.export.filesystem.FileSystemExportAdapter;`, implements `IExport`

Provides `IExport` natively: the file is written into a directory, created when first required, whole or not at all (`AtomicFile`).

```haxe
function new(options:FileSystemExportAdapterOptions)
function export(name:String, mimeType:String, bytes:haxe.io.Bytes, exported:(where:String) -> Void, failed:String -> Void):Void
```

- `new`: Creates the adapter.
  - `options`: The directory files go to.
