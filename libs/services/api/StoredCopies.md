# StoredCopies

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/assets/StoredCopies.hx`](../src/helix/services/assets/StoredCopies.hx), `import helix.services.assets.StoredCopies;`
Types of other libraries it names: [`import helix.platform.IFileSystem;`](../../platform/api/IFileSystem.md).


Represents the copies a server's files are stored as in a file system, each with its record, which `RevalidateCache`, `TrustCache` and `ManifestCache` store their copies in.

An application constructs one over a cache's file system to list or empty every server's copies without a server source, as a settings screen displaying the cache does. Several caches can store their copies in one file system, and emptying one empties them all.

A server's copies are under a directory of its own: the bytes at `files/<path>`, the record at `records/<path>`, and the server's URL in `url`. The pair is updated in an order in which a record never resides beside bytes it doesn't describe: a replacement deletes the old record, writes the bytes, then writes the record; a removal deletes the record, then the bytes. A copy is read only with its record, and only when it has the record's byte count; otherwise both are deleted and the file is downloaded again.

```haxe
function new(fileSystem:IFileSystem)
final fileSystem:IFileSystem
function listCopies(directory:String, listed:(Array<{url:String, path:String}>) -> Void, failed:String -> Void):Void
function clearCopies(cleared:() -> Void, failed:String -> Void):Void
```

- `new`: Creates the copies over a file system used for these copies alone.
  - `fileSystem`: Where the copies are stored.
- `fileSystem`: Gets the file system the copies are stored in.
- `listCopies`: Lists every server's copies under a directory, its subdirectories' too, whatever server sources use the file system now.
  - `directory`: The directory, from each server's root. "" lists every copy.
  - `listed`: Receives the copies, sorted by path and then by URL. Each is its path from its server's root, and the URL it was downloaded from. The URL is the path alone when the server's URL isn't recorded.
  - `failed`: Receives why the copies can't be listed.

  It responds in the file system's polls.
- `clearCopies`: Deletes every server's copies and records.
  - `cleared`: Called once the file system is empty.
  - `failed`: Receives why the copies can't be deleted.

  It responds in the file system's polls.
