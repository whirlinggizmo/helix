# HaxeHttpAdapter

[Back to the library](README.md)

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/http/haxehttp/HaxeHttpAdapter.hx`](../src/helix/platform/adapters/http/haxehttp/HaxeHttpAdapter.hx), `import helix.platform.adapters.http.haxehttp.HaxeHttpAdapter;`, implements `IHttp`

Provides `IHttp` natively over `sys.Http`, on a worker thread for each transfer.

It fetches http and https URLs only, failing others; `noCache` doesn't have a cache to bypass; an abort stops a transfer at its next part of the body, not while it connects. The idle timeout applies to each wait on the connection: its connect, each read and each write. Looking up the server's name isn't timed; the system's resolver times out on its own.

```haxe
function new()
function get(url:String, noCache:Bool, headers:Map<String, String>, head:(status:Int, headers:Map<String, String>) -> Void, body:haxe.io.Bytes -> Void, done:() -> Void, failed:String -> Void, ?idleTimeout:Float):() -> Void
function poll():Void
function dispose():Void
```

- `new`: Creates the adapter.
