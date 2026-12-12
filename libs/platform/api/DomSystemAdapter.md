# DomSystemAdapter

[Back to the library](README.md)

*class*, for the browser (js) in [`libs/platform/src/helix/platform/adapters/system/dom/DomSystemAdapter.hx`](../src/helix/platform/adapters/system/dom/DomSystemAdapter.hx), `import helix.platform.adapters.system.dom.DomSystemAdapter;`, implements `ISystem`

Provides `ISystem` in a browser page: the device as the browser describes it, and options from the URL's query.

The system originates from the user agent (an iPad's from its touch points), a fine pointer from the any-pointer media query.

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
