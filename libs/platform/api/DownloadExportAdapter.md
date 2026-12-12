# DownloadExportAdapter

[Back to the library](README.md)

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/export/download/DownloadExportAdapter.hx`](../src/helix/platform/adapters/export/download/DownloadExportAdapter.hx), `import helix.platform.adapters.export.download.DownloadExportAdapter;`, implements `IExport`

Provides `IExport` in a page: the file is downloaded, as a link with the download attribute does it; the browser may request where, or store it in its downloads.

The page can't know whether the user saved it: `exported` reports only that the download began.

```haxe
function new()
function export(name:String, mimeType:String, bytes:haxe.io.Bytes, exported:(where:String) -> Void, failed:String -> Void):Void
```

- `new`: Creates the adapter, downloading through the page's document.
