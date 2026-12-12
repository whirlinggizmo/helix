# BatchIntsIterator

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/BatchIntsIterator.hx`](../src/helix/gyre/BatchIntsIterator.hx), `import helix.gyre.BatchIntsIterator;`

Represents a `for` loop's place in the values of a `BatchInts`. A loop over a `BatchInts` calls the iterator's inlined members, and the compiler retains the iterator's fields in locals.

```haxe
function new(values:Array<Int>, valueCount:Int)
function hasNext():Bool
function next():Int
```

- `new`: Creates an iterator over the first values of an array.
  - `values`: The values.
  - `valueCount`: The number of values read.
- `hasNext`: Returns whether a value remains.
  - returns: True while a value remains.
- `next`: Returns the next value, and moves past the value.
  - returns: The value.
