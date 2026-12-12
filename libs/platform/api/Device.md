# Device

[Back to the library](README.md)

*class* in [`libs/platform/src/helix/platform/Device.hx`](../src/helix/platform/Device.hx), `import helix.platform.Device;`

Represents what the application runs on, as far as the platform reports it.

It distinguishes a browser from native, and names the operating system and the processor's architecture. It also reports whether there is a fine pointer. `ITouch.available` reports touch.

A game uses it to choose what it displays on each device, such as "tap" or "click" in a prompt, or a landscape lock.

```haxe
final browser:Bool
final os:String
final architecture:String
final finePointer:Bool
```

- `browser`: Gets a value indicating whether the application runs in a browser page rather than natively.
- `os`: Gets the operating system, in lowercase: "windows", "macos", "linux", "android", "ios" or "chromeos".
  It is "" when the platform doesn't report one.
- `architecture`: Gets the processor architecture the application runs as, in lowercase: "x86_64", "arm64" or "x86".
  Natively it is the architecture the application was built for. In a page it is the one the browser names, or "" when the browser doesn't name one. A browser may not name one, or may name the wrong one. Safari on Apple silicon reports Intel.
- `finePointer`: Gets a value indicating whether there is a fine pointer, such as a mouse, a trackpad or a pen.
  It is false on a phone or a tablet alone.
