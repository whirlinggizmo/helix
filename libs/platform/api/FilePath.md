# FilePath

[Back to the library](README.md)

*class* in [`libs/platform/src/helix/platform/FilePath.hx`](../src/helix/platform/FilePath.hx), `import helix.platform.FilePath;`

Provides the rule for the paths `IFileSystem` accepts, which every file system adapter checks, so a name is refused the same way on every target.

```haxe
static function isValid(path:String):Bool
static function whyInvalid(path:String):Null<String>
static function isDirectoryName(name:String):Bool
```

- `isValid`: Returns whether a path is one `IFileSystem` accepts: plain names of letters, digits, `_`, `-` and `.` joined by `/`, at most 256 characters, and each name isn't empty, `.` or `..`.
  - `path`: The path.
  - returns: True when it is.
- `whyInvalid`: Returns why a path isn't one `IFileSystem` accepts, or null when it is.
  - `path`: The path.
  - returns: "Invalid file path: <reason>", such as `Invalid file path: "my level.json" contains a character other than letters, digits, _, - and .`, or null.
- `isDirectoryName`: Returns whether a name can be one directory's on every OS, as an application's company and product are: 1 to 64 characters, not `.` or `..`, without `/ \\ : * ? " < > |` or control characters, and without a space or `.` at its end, which Windows removes.
  - `name`: The name.
  - returns: True when it can.
