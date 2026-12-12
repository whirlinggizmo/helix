# BatchFloatsIterator

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/BatchFloatsIterator.hx`](../src/helix/gyre/BatchFloatsIterator.hx), `import helix.gyre.BatchFloatsIterator;`

Represents a `for` loop's place in the values of a `BatchFloats`. A loop over a `BatchFloats` calls the iterator's inlined members, and the compiler retains the iterator's fields in locals.

```haxe
function new(values:Array<Float>, valueCount:Int)
function hasNext():Bool
function next():Float
```

- `new`: Creates an iterator over the first values of an array.
  - `values`: The values.
  - `valueCount`: The number of values read.
- `hasNext`: Returns whether a value remains.
  - returns: True while a value remains.
- `next`: Returns the next value, and moves past the value.
  - returns: The value.
