# FetchApiHttpAdapter

[Back to the library](README.md)

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/http/fetchapi/FetchApiHttpAdapter.hx`](../src/helix/platform/adapters/http/fetchapi/FetchApiHttpAdapter.hx), `import helix.platform.adapters.http.fetchapi.FetchApiHttpAdapter;`, implements `IHttp`

Provides `IHttp` in a page over `fetch`: the body read as it arrives, aborted through an `AbortController`.

Conditional headers (`If-None-Match`, `If-Modified-Since`) to another origin would require a CORS preflight the server may refuse, so there they are omitted and the browser revalidates its own copy instead (cache `no-cache`), returning 200.

A body cut short of its `Content-Length` fails. Browsers fail most of those themselves, but not all: Chromium treats a connection closed partway through the head as a whole head and an empty body, and Firefox a compressed body cut short as a whole one. So a body that ends is checked against its `Content-Length`: by the bytes the browser's Resource Timing entry for the request reports as arrived, where the entry can be read (from the page's origin, or a server that sends `Timing-Allow-Origin`); or else by the bytes read, where the response is from the page's origin and isn't compressed. Where both checks are unavailable, a response from another origin without `Timing-Allow-Origin`, `done` is called unchecked. A 204 or 304 response doesn't have a body to check. A status below 100, which Chromium produces from a status line cut short, fails without `head`.

A browser opens at most six connections to a server over HTTP/1.1 and queues the requests past them, so a request behind six others of this adapter's to the same origin isn't timed until one of them ends; the page's other requests aren't counted.

The page's Resource Timing buffer is raised whenever it becomes full, so each request's entry is retained, until `dispose`.

```haxe
function new()
function get(url:String, noCache:Bool, headers:Map<String, String>, head:(status:Int, headers:Map<String, String>) -> Void, body:haxe.io.Bytes -> Void, done:() -> Void, failed:String -> Void, ?idleTimeout:Float):() -> Void
function poll():Void
function dispose():Void
```

- `new`: Creates the adapter.
- `poll`: Doesn't do anything: the page's callbacks already execute on the main thread.
