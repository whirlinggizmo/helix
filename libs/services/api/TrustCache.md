# TrustCache

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/assets/TrustCache.hx`](../src/helix/services/assets/TrustCache.hx), `import helix.services.assets.TrustCache;`, extends `AssetCache`
Types of other libraries it names: [`import helix.platform.IFileSystem;`](../../platform/api/IFileSystem.md).


Uses a copy without querying the server, however old it is. It suits files that never change, or a game that plays offline.

A file not stored yet is downloaded and stored; a file the server reports as missing (4xx) when it is downloaded removes its copy. Files aren't hashed.

```haxe
function new(fileSystem:IFileSystem)
```

- `new`: Creates the cache over a file system used for this cache alone, which `Assets.clearCache` empties.
  - `fileSystem`: Where copies are stored: natively a `NativeFileSystemAdapter` over `ISystem.getCacheDirectory()`, in a page a `BrowserFileSystemAdapter` named by it.
