# MemoryCache

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/assets/MemoryCache.hx`](../src/helix/services/assets/MemoryCache.hx), `import helix.services.assets.MemoryCache;`, extends `AssetCache`

Doesn't retain anything between runs. Each file is downloaded once a run and stored in memory. It is meant for development.

Its downloads bypass the HTTP caches, so a run receives the server's files as they are now.

```haxe
function new()
```

- `new`: Creates the cache.
