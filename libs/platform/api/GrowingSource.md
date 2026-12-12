# GrowingSource

[Back to the library](README.md)

*class* in [`libs/platform/src/helix/platform/GrowingSource.hx`](../src/helix/platform/GrowingSource.hx), `import helix.platform.GrowingSource;`

Represents a file arriving from a download, readable while it arrives.

The downloader appends each part as it arrives, and a native audio output reads what has arrived. The file's length is known, so room for the whole file is allocated at the start. The bytes therefore never move, and what has arrived is the first `received` of them. It must be used on the main thread only.

```haxe
function new(total:Int)
static function of(bytes:haxe.io.Bytes):GrowingSource
var bytes(default, null):haxe.io.Bytes
var received(default, null):Int
var total(default, null):Int
var done(default, null):Bool
var failure(default, null):Null<String>
function append(part:haxe.io.Bytes):Bool
function fail(message:String):Void
```

- `new`: Creates a source before any of its bytes have arrived.
  - `total`: The file's length in bytes, 0 or more.
- `of`: Returns a source with the whole of a file arrived.
  - `bytes`: The file.
  - returns: The source, done.
- `bytes`: Gets the file's bytes, `total` long. The first `received` of them have arrived, and the rest are zero.
- `received`: Gets how many bytes have arrived, 0 to `total`.
- `total`: Gets the file's length in bytes.
- `done`: Gets a value indicating whether the whole file has arrived.
- `failure`: Gets why the download failed, or null while it hasn't. Once it is set, bytes don't arrive any more.
- `append`: Adds a part after what has arrived.
  - `part`: The next bytes of the file.
  - returns: False, without adding anything, when the part extends past the file's length or the download has ended.

  The source is done once the file is whole.
- `fail`: Ends the download short.
  - `message`: Why the download failed.

  It doesn't do anything once the file is whole or the download has already failed.
