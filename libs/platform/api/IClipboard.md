# IClipboard

[Back to the library](README.md)

*interface* in [`libs/platform/src/helix/platform/IClipboard.hx`](../src/helix/platform/IClipboard.hx), `import helix.platform.IClipboard;`

Defines the system's clipboard: text, and an image as PNG.

Each call responds once, never during the call, as a page's clipboard does: natively at the next `IEvents.poll`. A page reads only with permission, which the browser may request, and writes only while it has the keyboard, soon after a key press, click or tap.

```haxe
function requestText(read:String -> Void, ?failed:String -> Void):Bool
function setText(text:String, ?done:() -> Void, ?failed:String -> Void):Void
function requestImage(read:haxe.io.Bytes -> Void, ?failed:String -> Void):Bool
function setImage(png:haxe.io.Bytes, ?done:() -> Void, ?failed:String -> Void):Void
function dispose():Void
```

- `requestText`: Requests the clipboard's text.
  - `read`: Receives the text; "" when the clipboard doesn't contain any.
  - `failed`: Optional. Receives why it couldn't be read, such as a page's permission refused.
  - returns: True, because it always requests.

  One of `read` or `failed` is called once, never during this call.
- `setText`: Places text on the clipboard.
  - `text`: The text.
  - `done`: Optional. Called once the text is on the clipboard.
  - `failed`: Optional. Receives why it couldn't be, such as a page without the keyboard.

  One of `done` or `failed` is called once, never during this call.
- `requestImage`: Requests the clipboard's image, as PNG.
  - `read`: Receives the PNG's bytes. A page's browser may return the same picture encoded anew.
  - `failed`: Optional. Receives why there isn't one: the clipboard doesn't contain an image, or a page's permission was refused.
  - returns: True, because it always requests.

  One of `read` or `failed` is called once, never during this call.
- `setImage`: Places an image on the clipboard.
  - `png`: The image, as a PNG file's bytes.
  - `done`: Optional. Called once the image is on the clipboard.
  - `failed`: Optional. Receives why it couldn't be.

  One of `done` or `failed` is called once, never during this call.
- `dispose`: Releases the adapter; the clipboard retains what was placed on it, where the system does.
