# ManifestCache

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/assets/ManifestCache.hx`](../src/helix/services/assets/ManifestCache.hx), `import helix.services.assets.ManifestCache;`, extends `AssetCache`
Types of other libraries it names: [`import helix.platform.IFileSystem;`](../../platform/api/IFileSystem.md).


Uses the server's manifests to determine whether a copy is current, so a run requests the root manifest alone.

A copy stored under the hash its manifest lists is used without querying the server. A shipped file that its own manifests list at that hash is read in place. Otherwise the file is downloaded and hashed once: bytes that don't have the listed hash aren't stored, and the load fails. The server is queried about a file its directory's manifest omits, and a copy of a name a newer manifest doesn't list any longer is removed when that manifest arrives. A server without a manifest is warned about once a run and treated as `RevalidateCache` treats it.

The manifests are the ones `AssetManifests` writes.

```haxe
function new(fileSystem:IFileSystem, ?options:ManifestCacheOptions)
```

- `new`: Creates the cache over a file system used for this cache alone.
  - `fileSystem`: Where copies are stored.
  - `options`: Optional. The manifests' file name, and the shipped file systems whose manifests indicate a file is already here.
