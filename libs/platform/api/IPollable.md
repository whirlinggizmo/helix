# IPollable

[Back to the library](README.md)

*interface* in [`libs/platform/src/helix/platform/IPollable.hx`](../src/helix/platform/IPollable.hx), `import helix.platform.IPollable;`

Defines an interface that responds later, delivering what was requested of it in its `poll` on the main thread, and never at another time.

The application calls `poll` once a frame on each pollable it created. One that isn't polled never responds. A service never polls the pollables it was provided, so the application polls the `IFileSystem` or `IAudio` a service is built over.

`IEvents`, `IHttp`, `IWebSocket`, `IFileSystem`, `IAudio`, `IAudioDecoder` and `IImageDecoder` are pollable. A layer above them that responds later is pollable too, and is polled the same way.

```haxe
function poll():Void
```

- `poll`: Delivers what finished since the last poll. The application calls it once a frame.
