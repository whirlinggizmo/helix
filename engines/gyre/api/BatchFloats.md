# BatchFloats

[Back to the library](README.md)

*abstract* in [`engines/gyre/src/helix/gyre/BatchFloats.hx`](../src/helix/gyre/BatchFloats.hx), `import helix.gyre.BatchFloats;`

Represents an array of a batch's values in floats, such as `UiImageBatch.positions`, read and written by index.

An application sets the batch's `quadCount`, then reads and writes each quad's values by index, as an `Array<Float>`'s are. The batch notices the writes, and writes its quads to the GPU at its next draw. A `for` loop reads the values of the batch's quads.

The length is the number of values the batch has room for. The length grows with the batch's `quadCount` and shrinks at its `trim`.

```haxe
var length(get, never):Int
function get(index:Int):Float
function set(index:Int, value:Float):Float
function iterator():BatchFloatsIterator
function fill(value:Float):Void
function copyFrom(source:Array<Float>, start:Int, count:Int):Bool
```

- `length`: Gets the number of values: the quads the batch has room for, times the values of a quad.
- `get`: Returns the value at an index.
  - `index`: The value's index, 0 to `length` less one.
  - returns: The value.
- `set`: Sets the value at an index, and marks the array written.
  - `index`: The value's index, 0 to `length` less one.
  - `value`: The value.
  - returns: The value.
- `iterator`: Returns an iterator over the values of the batch's quads, first to last, for a `for` loop.
  - returns: The iterator.

  The values past the batch's `quadCount` are left out. A `for` loop over the array is compiled to a loop over the indices, without an iterator object.
- `fill`: Sets every value of the batch's quads to a value, and marks the array written. The values past the batch's `quadCount` are unchanged.
  - `value`: The value.
- `copyFrom`: Copies values from the start of an array into the array at an index, and marks the array written.
  - `source`: The values to copy.
  - `start`: The index of the first value written, 0 or more.
  - `count`: The number of values copied, 0 or more.
  - returns: False when `start` and `count` reach outside the values of the batch's quads, or when `count` is more than the source's length. In that case the array is unchanged.
