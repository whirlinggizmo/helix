# Saves

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/saves/Saves.hx`](../src/helix/services/saves/Saves.hx), `import helix.services.saves.Saves;`, implements `IPollable`
Types of other libraries it names: [`import helix.platform.IFileSystem;`](../../platform/api/IFileSystem.md).


Provides small values a game stores between runs, by key, in one file.

`load` reads the file once. After that, values are read and set in memory, without waiting. A change is written at the next `poll`: everything set in a frame as one file, one write at a time. A value set, or deleted, before the read has finished is retained and applied once it has, so it wins over what the file contained: an application can save as it starts, before it has requested anything back.

Set a value when it changes, not as the application ends. A page's end doesn't allow a write any time to finish, so what is set there is lost. A native application exiting its loop flushes first, and exits when the flush completes.

```haxe
saves.load(() -> {
	x = saves.getFloat("x", 0);
	y = saves.getFloat("y", 0);
});
// as the position changes
saves.setFloat("x", x);
saves.setFloat("y", y);

// natively, ending: the loop continues until running is false
case CloseRequested: saves.flush(() -> running = false, error -> running = false);
```

```haxe
function new(fileSystem:IFileSystem, ?name:String = "saves.json")
function load(loaded:() -> Void, ?failed:String -> Void):Void
var loaded(default, null):Bool
function hasKey(key:String):Bool
function getKeys(?out:Array<String>):Array<String>
function getString(key:String, fallback:String):String
function getInt(key:String, fallback:Int):Int
function getFloat(key:String, fallback:Float):Float
function getBool(key:String, fallback:Bool):Bool
function setString(key:String, value:String):Void
function setInt(key:String, value:Int):Void
function setFloat(key:String, value:Float):Void
function setBool(key:String, value:Bool):Void
function deleteKey(key:String):Void
function deleteKeys():Void
var pending(get, never):Bool
function flush(?written:() -> Void, ?failed:String -> Void):Void
function poll():Void
function dispose():Void
```

- `new`: Creates the saves over a file system, empty until `load`.
  - `fileSystem`: The file system the file is stored in. Construct it over `ISystem.getDataDirectory`: a `NativeFileSystemAdapter` natively, and a `BrowserFileSystemAdapter` in a page.
  - `name`: Optional. The file's path in the file system. Defaults to "saves.json".
- `load`: Reads the file. A file that doesn't exist yet loads as an empty set of values.
  - `loaded`: Called once the values can be read.
  - `failed`: Optional. Receives why the file can't be read or doesn't contain saves. When omitted, the failure is logged.

  Calling it again completes too: with the first load's outcome while that is in flight, and at the next `poll` once it has finished.
- `loaded`: Gets a value indicating whether `load` has finished, so values can be read and set.
- `hasKey`: Returns whether a key has a value.
  - `key`: The key.
  - returns: True when a value was set or loaded, and not deleted since.
- `getKeys`: Returns the keys that have a value, sorted.
  - `out`: Optional. The array written to. It is emptied first. Created when omitted.
  - returns: The keys.
  - throws `String`: Before `load` has finished.
- `getString`: Returns a key's value as a string.
  - `key`: The key.
  - `fallback`: The value to return when the key doesn't have a value, or has one that isn't a string.
  - returns: The value, or the fallback.
  - throws `String`: Before `load` has finished.
- `getInt`: Returns a key's value as a whole number.
  - `key`: The key.
  - `fallback`: The value to return when the key doesn't have a value, or has one that isn't a whole number in Int's range.
  - returns: The value, or the fallback.
  - throws `String`: Before `load` has finished.
- `getFloat`: Returns a key's value as a number.
  - `key`: The key.
  - `fallback`: The value to return when the key doesn't have a value, or has one that isn't a finite number.
  - returns: The value, or the fallback.
  - throws `String`: Before `load` has finished.
- `getBool`: Returns a key's value as true or false.
  - `key`: The key.
  - `fallback`: The value to return when the key doesn't have a value, or has one that isn't true or false.
  - returns: The value, or the fallback.
  - throws `String`: Before `load` has finished.
- `setString`: Sets a key to a string, stored at the next `poll`.
  - `key`: The key.
  - `value`: The value.
- `setInt`: Sets a key to a whole number, stored at the next `poll`.
  - `key`: The key.
  - `value`: The value.
- `setFloat`: Sets a key to a number, stored at the next `poll`.
  - `key`: The key.
  - `value`: The value. Must be finite.
  - throws `String`: When the value isn't finite.
- `setBool`: Sets a key to true or false, stored at the next `poll`.
  - `key`: The key.
  - `value`: The value.
- `deleteKey`: Deletes a key and its value, stored at the next `poll`. Ignored for a key without a value.
  - `key`: The key.
- `deleteKeys`: Deletes every key, stored at the next `poll`, resetting the saves.
  Only the saves file changes. The saves don't own anything else in the file system.
- `pending`: Gets a value indicating whether a change isn't stored yet, because it was set since the last write or is being written.
- `flush`: Starts writing the current values without waiting for the next `poll`. Never blocks.
  - `written`: Optional. Called once the values are stored, or at the next `poll` when there wasn't a change pending.
  - `failed`: Optional. Receives why the values can't be written. When omitted, the failure is logged.

  Before `load`, there isn't a change pending. A write that has started still finishes when the saves or their file system are disposed straight after, but then the callbacks aren't called.
- `poll`: Starts writing what was set since the last write, unless a write is still in flight.
  Call it once a frame. After a failed write, it waits for another change before trying again.
- `dispose`: Releases the values. A write in flight still finishes.
  Call it before disposing the file system it was provided.
