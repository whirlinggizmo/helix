# Sdl3ClipboardAdapter

[Back to the library](README.md)

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/clipboard/sdl3/Sdl3ClipboardAdapter.hx`](../src/helix/platform/adapters/clipboard/sdl3/Sdl3ClipboardAdapter.hx), `import helix.platform.adapters.clipboard.sdl3.Sdl3ClipboardAdapter;`, implements `IClipboard`

Provides `IClipboard` on SDL3, natively: the system's clipboard, its text and an image as `image/png`. SDL reads and writes during the call, and the result arrives at the next `Sdl3EventsAdapter` poll. It is created after the window, as SDL's clipboard requires its video.

```haxe
function new()
function requestText(read:String -> Void, ?failed:String -> Void):Bool
function setText(text:String, ?done:() -> Void, ?failed:String -> Void):Void
function requestImage(read:haxe.io.Bytes -> Void, ?failed:String -> Void):Bool
function setImage(png:haxe.io.Bytes, ?done:() -> Void, ?failed:String -> Void):Void
function dispose():Void
```

- `new`: Uses SDL's clipboard.
