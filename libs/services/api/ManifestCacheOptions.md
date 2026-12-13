# ManifestCacheOptions

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/assets/ManifestCacheOptions.hx`](../src/helix/services/assets/ManifestCacheOptions.hx), `import helix.services.assets.ManifestCacheOptions;`
Types of other libraries it names: [`import helix.platform.IFileSystem;`](../../platform/api/IFileSystem.md).


Specifies how a `ManifestCache` locates manifests.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{?manifestName:String, ?shipped:Array<IFileSystem>}
```

```haxe
final manifestName:String = "manifest.json"
final shipped:Array<IFileSystem> = []
```

- `manifestName`: Gets each directory's manifest's file name. Defaults to "manifest.json", the name `AssetManifests` writes.
- `shipped`: Gets the file systems whose files may be read in place of a download, by their own manifests. Defaults to an empty list.
  List the same file systems as `FileSystemSource`s after the server, so they also provide the files offline.
