# Sdl3SystemAdapter

[Back to the library](README.md)

*class*, native (cpp) in [`libs/platform/src/helix/platform/adapters/system/sdl3/Sdl3SystemAdapter.hx`](../src/helix/platform/adapters/system/sdl3/Sdl3SystemAdapter.hx), `import helix.platform.adapters.system.sdl3.Sdl3SystemAdapter;`, implements `ISystem`

Provides `ISystem` on SDL3, natively: the platform SDL names, options from HELIX_ environment variables, SDL's monotonic clock, the application's directory as SDL locates it, and the OS's directories by each OS's rules.

A mouse is assumed. The directories follow the rules SDL's `SDL_GetPrefPath` does for data, without its creating the directory, and the same OS conventions for the cache, which SDL doesn't have a call for. Each originates from its environment variable when that's set, and from the OS when it isn't (the user database's home directory, Windows' shell folders); an empty one counts as unset. A variable set to a path that isn't absolute throws, naming it, where the XDG specification would ignore it: someone set it, and quietly writing elsewhere would hide the mistake.

```haxe
function new()
var company(default, null):String
var product(default, null):String
var device(get, never):Device
function getOption(name:String):Null<String>
function getTime():Float
function getMemoryBytes():Float
function getApplicationDirectory():String
function getDataDirectory():String
function openUrl(url:String):Bool
function getCacheDirectory():String
```

- `new`: Creates the system's facts for the application the `helix-company` and `helix-product` defines name.
