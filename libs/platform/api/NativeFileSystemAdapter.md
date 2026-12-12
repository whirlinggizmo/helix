# NativeFileSystemAdapter

[Back to the library](README.md)

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/filesystem/native/NativeFileSystemAdapter.hx`](../src/helix/platform/adapters/filesystem/native/NativeFileSystemAdapter.hx), `import helix.platform.adapters.filesystem.native.NativeFileSystemAdapter;`, implements `IFileSystem`

Provides `IFileSystem` natively: files under a directory on disk, each operation on a worker thread.

A write is whole or not at all (`AtomicFile`), so a reader never observes half a file. A located file is its path, and doesn't require a release. A file's information is its stat: its size, and its modification time to the second or finer, as the OS stores it.

```haxe
function new(options:NativeFileSystemAdapterOptions)
var root(get, never):String
var canWrite(get, never):Bool
function read(path:String, maxBytes:Int, loaded:haxe.io.Bytes -> Void, missing:() -> Void, failed:String -> Void):() -> Void
function write(path:String, bytes:haxe.io.Bytes, written:() -> Void, failed:String -> Void):Void
function deleteFile(path:String, deleted:() -> Void, failed:String -> Void):Void
function deleteFiles(deleted:() -> Void, failed:String -> Void):Void
function getInfo(path:String, found:(size:Int, modified:Float) -> Void, missing:() -> Void, failed:String -> Void):Void
function list(path:String, listed:Array<String> -> Void, missing:() -> Void, failed:String -> Void):Void
function locate(path:String, located:(location:String, release:() -> Void) -> Void, missing:() -> Void, failed:String -> Void):Void
function poll():Void
function dispose():Void
```

- `new`: Creates a file system over a directory, created when first written.
  - `options`: The directory, and whether it is read-only.
- `dispose`: Doesn't do anything to close: a worker still running finishes on its own, and its result is discarded.
