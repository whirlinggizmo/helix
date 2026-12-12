# BrowserFileSystemAdapter

[Back to the library](README.md)

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/filesystem/browser/BrowserFileSystemAdapter.hx`](../src/helix/platform/adapters/filesystem/browser/BrowserFileSystemAdapter.hx), `import helix.platform.adapters.filesystem.browser.BrowserFileSystemAdapter;`, implements `IFileSystem`

Provides `IFileSystem` in a page: Files in an IndexedDB database, each a Blob keyed by its path that stores when it was written, and a located file a Blob's URL, released by revoking it.

A directory is the paths that start with its name and a `/`. Operations requested before the database opens wait for it.

```haxe
function new(options:BrowserFileSystemAdapterOptions)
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

- `new`: Opens an IndexedDB database, creating it if required; operations fail if it can't open.
  - `options`: The database's name.
- `poll`: Doesn't do anything: IndexedDB's callbacks already execute on the main thread.
