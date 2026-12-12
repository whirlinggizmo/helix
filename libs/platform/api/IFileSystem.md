# IFileSystem

[Back to the library](README.md)

*interface* in [`libs/platform/src/helix/platform/IFileSystem.hx`](../src/helix/platform/IFileSystem.hx), `import helix.platform.IFileSystem;`, extends `IPollable`

Defines files on this machine under one root, read and written whole by path.

Natively the root is a directory on disk. In a page it is an IndexedDB database. A file on a server is read through `IHttp` instead.

A file is reached by its path. It is read whole or located for streaming, and written whole or not at all, without seeking. Its size and when it was last written are retrieved with `getInfo`, and a directory's files and subdirectories with `list`. A directory is created by writing a file under it, as a page doesn't have directories of its own; the interface doesn't have a call that creates or deletes one. These are a page's limits, maintained natively so an application works the same on both.

A path is plain names joined by `/`, such as `audio/music.ogg`. Names use letters, digits, `_`, `-` and `.`, and the path is at most 256 characters. An absolute path, an empty name, `.` or `..` is refused through `failed`, with the reason `FilePath.whyInvalid` returns.

One of each call's callbacks is called once, on the main thread, never during the call. `missing` is called when the file isn't there, and `failed` receives why for anything else.

```haxe
files.read("levels/1.json", 1 << 20, bytes -> start(bytes), () -> trace("no level 1"), why -> trace(why));
```

```haxe
var root(get, never):String
var canWrite(get, never):Bool
function read(path:String, maxBytes:Int, loaded:haxe.io.Bytes -> Void, missing:() -> Void, failed:String -> Void):() -> Void
function write(path:String, bytes:haxe.io.Bytes, written:() -> Void, failed:String -> Void):Void
function deleteFile(path:String, deleted:() -> Void, failed:String -> Void):Void
function deleteFiles(deleted:() -> Void, failed:String -> Void):Void
function getInfo(path:String, found:(size:Int, modified:Float) -> Void, missing:() -> Void, failed:String -> Void):Void
function list(directory:String, listed:Array<String> -> Void, missing:() -> Void, failed:String -> Void):Void
function locate(path:String, located:(location:String, release:() -> Void) -> Void, missing:() -> Void, failed:String -> Void):Void
function poll():Void
function dispose():Void
```

- `root`: Gets the root as the adapter received it, which is a directory or a database's name.
- `canWrite`: Gets a value indicating whether files can be written here.
  It is false when the file system was opened read-only, as over the files an application ships with.
- `read`: Reads a whole file.
  - `path`: The file's path under the root.
  - `maxBytes`: The largest file to read; a larger one fails.
  - `loaded`: Receives the file's bytes.
  - `missing`: Called when a file doesn't exist at the path.
  - `failed`: Receives why it can't be read.
  - returns: The abort: the callbacks aren't called after it.
- `write`: Writes a whole file, replacing what is there.
  - `path`: The file's path under the root.
  - `bytes`: The file's contents.
  - `written`: Called once the file is stored.
  - `failed`: Receives why the file can't be written: a root that can't be written (`canWrite`), a lack of room, or the platform's reason.

  A reader never receives half of it. The directories above the file are created.
- `deleteFile`: Deletes a file.
  - `path`: The file's path under the root.
  - `deleted`: Called once the file is deleted.
  - `failed`: Receives why the file can't be deleted.

  Deleting a file that isn't there succeeds.
- `deleteFiles`: Deletes every file under the root, as when clearing a cache.
  - `deleted`: Called once the files are deleted.
  - `failed`: Receives why the files can't be deleted.

  A link under the root is deleted as an entry, and what it points to is retained, as `rm -r` retains it. A path naming a file through a link reads, writes and deletes that file.
- `getInfo`: Determines a file's size and when it was last written.
  - `path`: The file's path under the root.
  - `found`: Receives the file's size, in bytes, and when it was last written, in seconds since the Unix epoch.
  - `missing`: Called when a file doesn't exist at the path.
  - `failed`: Receives why it can't be located.

  A directory isn't a file, so its path is missing here. In a page, a file written before the adapter recorded write times was last written at 0.
- `list`: Lists a directory's files' names, and its subdirectories' names ending in `/`.
  - `directory`: The directory's path under the root, or "" for the root.
  - `listed`: Receives the names, such as `["1.json", "bonus/"]`; an empty list for an empty directory or a root not yet written.
  - `missing`: Called when a directory doesn't exist at the path, including when a file is there.
  - `failed`: Receives why it can't be listed.

  Only the directory's own entries are listed, sorted, not its subdirectories' entries. Natively a name that a path can't name (one with a space, for example) is listed too, though a call can't reach it. In a page a directory exists while a file is under it.
- `locate`: Locates a file, so it can be played as it is read without loading it whole.
  - `path`: The file's path under the root.
  - `located`: Receives the location and a function that releases it. That function is called once, when the location is no longer read.
  - `missing`: Called when a file doesn't exist at the path.
  - `failed`: Receives why it can't be located.

  Natively the location is the file's path. In a page it is a URL the audio output plays, retained until `release` is called.
- `poll`: Delivers what finished on the platform's threads since the last poll. The application calls it once a frame.
- `dispose`: Closes the file system. What is still in progress finishes without calling back.
