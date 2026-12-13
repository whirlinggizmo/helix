# ServerSource

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/assets/ServerSource.hx`](../src/helix/services/assets/ServerSource.hx), `import helix.services.assets.ServerSource;`, extends `AssetSource`
Types of other libraries it names: [`import helix.platform.IHttp;`](../../platform/api/IHttp.md).


Downloads files from an HTTP server, under a URL, and stores copies in its cache, as the cache decides. It is never written to.

A read of a download completes once its copy is written to the cache, so `Assets.listCache` lists it from then on. A copy the cache can't write is logged, and the read still delivers the bytes.

The URL is the directory the paths are under, and the source's root. In a page it may be relative to the page, and "" is the page's own directory. A path is read by URL rules: a relative path is resolved against the URL, a URL under the source's URL is under the root, and so is a path from the server's root under the URL's path (`/assets/a.png` for a source at `https://example.com/assets/`).

```haxe
function new(url:String, http:IHttp, cache:AssetCache)
```

- `new`: Creates the source.
  - `url`: The directory the paths are under.
  - `http`: The HTTP client that downloads the files.
  - `cache`: Decides whether a stored copy is current, and stores copies: a `RevalidateCache`, `TrustCache`, `MemoryCache` or `ManifestCache`.
