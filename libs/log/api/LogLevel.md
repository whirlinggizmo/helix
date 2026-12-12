# LogLevel

[Back to the library](README.md)

*abstract* in [`libs/log/src/helix/log/LogLevel.hx`](../src/helix/log/LogLevel.hx), `import helix.log.LogLevel;`

Specifies how much a log message matters.

`Log.level` and a tag's own level permit what's at or above them. A level reads as its name when traced or interpolated.

- `LogLevel.Debug`: Detail for locating a fault, written in debug builds and not in a release build.
- `LogLevel.Info`: What happened, worth knowing.
- `LogLevel.Warning`: A problem occurred and the application continued.
- `LogLevel.Error`: Something failed that the application may not recover from.
- `LogLevel.Off`: Set as `Log.level` or a tag's level, doesn't permit any message.

```haxe
function toString():String
```

- `toString`: Returns the level's name.
  - returns: "Debug", "Info", "Warning", "Error" or "Off".
