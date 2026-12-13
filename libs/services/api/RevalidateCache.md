# RevalidateCache

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/assets/RevalidateCache.hx`](../src/helix/services/assets/RevalidateCache.hx), `import helix.services.assets.RevalidateCache;`, extends `AssetCache`
Types of other libraries it names: [`import helix.platform.IFileSystem;`](../../platform/api/IFileSystem.md).


Uses a copy without querying the server while the server's Cache-Control states it is fresh, and queries the server about any other copy.

A copy is identified by the server's ETag and Last-Modified. An unchanged file retains its copy, a changed one replaces it, and a file the server reports as missing (4xx) removes it. When the server doesn't respond, the copy is used. Files aren't hashed.

```haxe
function new(fileSystem:IFileSystem)
```

- `new`: Creates the cache over a file system used for this cache alone, which `Assets.clearCache` empties.
  - `fileSystem`: Where copies are stored: natively a `NativeFileSystemAdapter` over `ISystem.getCacheDirectory()`, in a page a `BrowserFileSystemAdapter` named by it.
