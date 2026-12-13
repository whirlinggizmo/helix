# Assets

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/assets/Assets.hx`](../src/helix/services/assets/Assets.hx), `import helix.services.assets.Assets;`, implements `IPollable`
Types of other libraries it names: [`import helix.platform.StreamSource;`](../../platform/api/StreamSource.md).


Provides files by path, from file systems on this machine and from HTTP servers whose files it stores copies of, and writes files to the file systems that accept them.

It queries its sources in order, and the first that has the path responds. A file missing from one source is looked for in the next: a read of a file the application hasn't written yet queries the server after the data directory, and the server reports that it doesn't have the file. A game whose files never change lists its file system alone (`FileSystemSource`). A game that writes files of its own lists a writable file system over its data directory first, so a file it writes is the one it reads back. A game patched from a server lists the server first, with a `ManifestCache` provided the shipped files, and its shipped files after it. A shipped file that the server's manifest lists at the same hash is then read in place, and only what changed is downloaded. A page, whose files are on the server that served it, lists a `ServerSource` at "".

A path is passed to each source unchanged: a name (`levels/1.json`), a relative path (`./a.png`, `../b.png`), an absolute directory path, or a URL. Each source reads it by its own root's rules and resolves it against that root (`AssetSource.resolve`). A source the path isn't under is passed over. A relative path is under every root it doesn't climb above, and an absolute path or a URL is under the roots it is under. A source follows a path's `.` and `..`: `levels/../custom/1.json` reads `custom/1.json`. A path one file names relative to itself is constructed with `join`. A path not under any asset source's root is refused with "Invalid file path: <path> is outside every asset source's root", or the reason a subclass words (`outside`). The name a path resolves to under a root is the kind `IFileSystem` accepts (`FilePath`), from every source, so a name is refused alike on every target.

A failure names the path as passed. A file not found in any asset source fails with "<path>: file not found in any of the asset sources". Each call delivers its result once, on the main thread, in a later poll, never during the call. The failure callback is optional; when it is omitted, the failure is logged with the path.

The application polls the assets once a frame, with the HTTP client and file systems it was provided. Downloads and copies finish in their polls, and a result of Assets that doesn't wait on anything of theirs (a file stored in memory, a refused path) is delivered in its own. Assets that are never polled don't deliver any result.

A file can change while the application runs, as a development server's do. Assets doesn't watch for it: whatever detects a file's change calls `notifyChanged` with its path or the URL it was served at, and each `watch` of that file receives the new bytes. A page's development build wires hotreload-hx in one line, `reloader.assetsChanged = urls -> for (url in urls) assets.notifyChanged(url);`. Natively `notifyChanged` isn't called by anything, and there isn't a watcher.

```haxe
var httpClient:IHttp = new HaxeHttpAdapter();
var shipped:IFileSystem = new NativeFileSystemAdapter({directory: system.getApplicationDirectory(), readOnly: true});
var data:IFileSystem = new NativeFileSystemAdapter({directory: system.getDataDirectory()});
var downloads:IFileSystem = new NativeFileSystemAdapter({directory: system.getCacheDirectory()});

// The shipped files alone, never checked:
var assets = new Assets([new FileSystemSource(shipped)]);
// The game's own files first, written there, then the shipped files:
var assets = new Assets([new FileSystemSource(data, true), new FileSystemSource(shipped)]);
// The shipped files first, a server for what they don't have:
var assets = new Assets([new FileSystemSource(shipped), new ServerSource("https://example.com/game/", httpClient, new RevalidateCache(downloads))]);
// A server first, patching what shipped by its manifests:
var patching = new ManifestCache(downloads, {shipped: [shipped]});
var assets = new Assets([new ServerSource("https://example.com/game/", httpClient, patching), new FileSystemSource(shipped)]);
// In a page, the game's own files in a database, then the files beside the page:
var cache = new RevalidateCache(new BrowserFileSystemAdapter({name: system.getCacheDirectory()}));
var own = new BrowserFileSystemAdapter({name: system.getDataDirectory()});
var assets = new Assets([new FileSystemSource(own, true), new ServerSource("", new FetchApiHttpAdapter(), cache)]);

assets.read("levels/1.json", bytes -> start(bytes));
assets.write("progress.json", Bytes.ofString(progress));
// each frame, with the platform's other polls:
httpClient.poll();
data.poll();
downloads.poll();
shipped.poll();
assets.poll();
```

```haxe
function new(sources:Array<AssetSource>)
static function join(from:String, path:String):String
function setSources(sources:Array<AssetSource>):Void
function read(path:String, read:haxe.io.Bytes -> Void, ?missing:() -> Void, ?failed:String -> Void):() -> Void
function write(path:String, bytes:haxe.io.Bytes, ?written:() -> Void, ?failed:String -> Void):() -> Void
function list(path:String, listed:Array<String> -> Void, ?failed:String -> Void):() -> Void
function listCache(path:String, listed:(Array<{url:String, path:String}>) -> Void, ?failed:String -> Void):() -> Void
function watch(path:String, changed:haxe.io.Bytes -> Void):() -> Void
function notifyChanged(path:String):Void
function locate(path:String, located:(source:StreamSource, release:() -> Void) -> Void, ?failed:String -> Void):() -> Void
function clearCache(?cleared:() -> Void, ?failed:String -> Void):Void
function deleteCopy(path:String, ?deleted:() -> Void, ?failed:String -> Void):Void
function poll():Void
function dispose():Void
```

- `new`: Creates the assets over their sources, queried in order.
  - `sources`: The places files are found. A file missing from one source is looked for in the next.
- `join`: Returns the path a file names relative to itself, as a link in a page does: the path joined to the directory of the file naming it. Its `.` and `..` are retained, for the sources to follow.
  - `from`: The path of the file naming the other, as passed to `read`.
  - `path`: The path it names. An absolute path or a URL is returned as it is.
  - returns: The path to pass to `read`.

  `join("levels/1.json", "../custom/1.json")` returns `"levels/../custom/1.json"`, which reads `custom/1.json`.
- `setSources`: Sets the sources, as an application does when a player enables a mod. Every call issued from now on queries them.
  - `sources`: The places files are found, queried in order.

  A call in flight completes from the sources it was issued over. Poll their HTTP clients and file systems until it is.
- `read`: Reads a whole file.
  - `path`: The file's path: a name, a relative or absolute directory path, or a URL.
  - `read`: Receives the file's bytes.
  - `missing`: Optional. Called when the file is not found in any asset source, or the path is invalid, and the reason is logged. When omitted, either is a failure.
  - `failed`: Optional. Receives why the file can't be read: the last source queried failed, or, when `missing` is omitted, the file is not found in any asset source or the path is invalid.
  - returns: The abort: the call's callbacks aren't called after it.
- `write`: Writes a whole file, to the first source that resolves the path and is writable, and passes the bytes to each `watch` of it.
  - `path`: The file's path: a name, or a relative or absolute directory path.
  - `bytes`: The file's bytes.
  - `written`: Optional. Called once the file is written.
  - `failed`: Optional. Receives why it wasn't: the path is not under any asset source's root, "<path>: not under any writable asset source's root", or the file system's failure.
  - returns: The abort: the call's callbacks aren't called after it, though the write may still finish.

  A file written is read back from that source, unless a source before it has the path too.
- `list`: Lists a directory's files and subdirectories in every file system source that resolves it, as one sorted list.
  - `path`: The directory's path: a name, a relative or absolute directory path, or "" for every root.
  - `listed`: Receives the names, a subdirectory's ending in `/`, such as `["1.json", "bonus/"]`. A name in two sources is listed once. A directory not found in any file system source is listed as `[]`.
  - `failed`: Optional. Receives why the directory can't be listed: the path is not under any asset source's root, or a file system's failure.
  - returns: The abort: the call's callbacks aren't called after it.

  A server source's files aren't listed, since a server can't list a directory. Each server source that resolves the directory is logged at INFO: "<path>: files served from <url> aren't listed". Its cache's copies are listed by `listCache`.
- `listCache`: Lists the files currently cached under a path.
  - `path`: The directory's path: a name, a relative or absolute directory path, a URL, or "" for every root.
  - `listed`: Receives the copies, sorted by path. Each has its path from its server source's root, the form `read` accepts (`levels/1.json` for `listCache("levels")`), and the URL it was downloaded from.
  - `failed`: Optional. Receives why a cache can't be listed.
  - returns: The abort: the call's callbacks aren't called after it.
- `watch`: Calls a function with a file's new bytes each time a change of it is retrieved (`notifyChanged`) or written (`write`), until the returned function is called.
  - `path`: The file's path: a name, a relative or absolute directory path, or a URL.
  - `changed`: Receives the file's bytes, each time a change delivers a new copy.
  - returns: A function that stops the watch; changed isn't called after it.

  Two paths are the same file when a source resolves them to the same location, so a change notified or written by one reaches a watch of the other: a watch of `levels/../custom/1.json` receives a change of `custom/1.json`, and the other way round.

  The file isn't read now: a path watched and never changed is never read by the watch.
- `notifyChanged`: Retrieves a file again because it changed, past every cache, and passes the new bytes to each `watch` of it.
  - `path`: The file's path: a name, a relative or absolute directory path, or a URL. A URL a development server reports is one: `reloader.assetsChanged = urls -> for (url in urls) assets.notifyChanged(url);`.

  The file is requested from the sources in order, as `read` requests it: a server's past the browser's HTTP cache (no-store) and past the copy its cache stores, the new copy then stored in its place, so a later `read` receives it. A file that can't be retrieved retains the old copy, and the file's watches aren't called; the failure is logged with the path. The watches aren't called during the call.

  A file a file system source has is read again from it, and a written file's watches already received it from `write`. A file that isn't in any source is logged with its path, and the file's watches don't receive anything.

  In a page at `https://example.com/game/` with a `ServerSource` at "", `notifyChanged("https://example.com/game/levels/2.json")`, `notifyChanged("/game/levels/2.json")` and `notifyChanged("levels/2.json")` each reach a watch of `levels/2.json`.
- `locate`: Locates a file to be played as it is read, without loading it whole, in the form `IAudio.openStream` accepts.
  - `path`: The file's path: a name, a relative or absolute directory path, or a URL.
  - `located`: Receives the source, and a release function to call once when the source isn't read any longer.
  - `failed`: Optional. Receives why the file can't be found.
  - returns: The abort: the call's callbacks aren't called after it.

  A file system's file is located where it is. A server's file is its stored copy when there is one. Otherwise, natively, it plays as it downloads, and the copy is stored; in a page it is located once it is stored. A native download requests the file's last 64 KiB first and then the rest, so the stream's length can be read before it has all arrived, as a browser's media element does. A server that doesn't accept range requests sends the whole file at the first request.
- `clearCache`: Empties each server source's cache, so its files are downloaded again.
  - `cleared`: Optional. Called once the caches are empty.
  - `failed`: Optional. Receives why a cache can't be emptied. When omitted, the failure is logged.
- `deleteCopy`: Deletes every server source's stored copy of a file, and its record, so the next load downloads it.
  - `path`: The file's path: a name, a relative or absolute directory path, or a URL.
  - `deleted`: Optional. Called once the copies are deleted.
  - `failed`: Optional. Receives why a copy can't be deleted. When omitted, the failure is logged with the path.

  A file system source's file remains unchanged. A copy that isn't there is already deleted.
- `poll`: Delivers the results of calls that finished without waiting on anything of the platform's: a file stored in memory, a refused path, a clearCache or deleteCopy.
  The application calls it once a frame, with the HTTP client's and file systems' polls.
- `dispose`: Aborts every call in flight.
  Call it before disposing the HTTP client and file systems it was provided.
