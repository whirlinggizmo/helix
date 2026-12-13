# FileSystemSource

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/assets/FileSystemSource.hx`](../src/helix/services/assets/FileSystemSource.hx), `import helix.services.assets.FileSystemSource;`, extends `AssetSource`
Types of other libraries it names: [`import helix.platform.IFileSystem;`](../../platform/api/IFileSystem.md).


Reads files as they are from a file system, and writes them there when it is writable.

Natively the shipped files are usually a read-only `NativeFileSystemAdapter` over `ISystem.getApplicationDirectory()`. Its files are never checked: they are what shipped. A game's own files are a `NativeFileSystemAdapter` over `ISystem.getDataDirectory()`, constructed as writable, or in a page a `BrowserFileSystemAdapter` named for it.

Its root is the file system's (`IFileSystem.root`). Natively, when the root is a directory, a path is read as a directory path: `\` is a separator on Windows, where a drive letter's case is ignored, and `..` climbs a directory. A page's database stores names alone: a relative path's `.` and `..` are followed, and an absolute path is not under any database's root.

A link under the root is followed: a file reached through it is read and written, even when it is outside the root.

```haxe
function new(fileSystem:IFileSystem, ?writable:Bool = false)
```

- `new`: Creates the source over a file system.
  - `fileSystem`: The file system the files are read from.
  - `writable`: Optional, false by default. Whether `Assets.write` writes files to it.
