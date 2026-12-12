# DomClipboardAdapter

[Back to the library](README.md)

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/clipboard/dom/DomClipboardAdapter.hx`](../src/helix/platform/adapters/clipboard/dom/DomClipboardAdapter.hx), `import helix.platform.adapters.clipboard.dom.DomClipboardAdapter;`, implements `IClipboard`

Provides `IClipboard` in a browser page, over the Clipboard API (`navigator.clipboard`): text, and an image as `image/png`.

The browser may request permission before a read, and allows the page to write only while it has the keyboard, soon after a press. A page served without HTTPS (other than from localhost) doesn't have a clipboard, so every call fails, at the next `DomEventsAdapter` poll. Chromium re-encodes an image it places on the clipboard, so one read back is the same picture in another PNG.

```haxe
function new()
function requestText(read:String -> Void, ?failed:String -> Void):Bool
function setText(text:String, ?done:() -> Void, ?failed:String -> Void):Void
function requestImage(read:haxe.io.Bytes -> Void, ?failed:String -> Void):Bool
function setImage(png:haxe.io.Bytes, ?done:() -> Void, ?failed:String -> Void):Void
function dispose():Void
```

- `new`: Uses the page's clipboard.
