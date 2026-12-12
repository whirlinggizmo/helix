# Random

[Back to the library](README.md)

*class* in [`libs/math/src/helix/math/Random.hx`](../src/helix/math/Random.hx), `import helix.math.Random;`

Represents a seeded random number generator that produces the same sequence on every target.

It is xoshiro128**, its state produced from the seed by SplitMix64, as raylib's rprand is, so a seed produces raylib's numbers. It is written in 32-bit integer arithmetic, so the interpreter, JS and hxcpp agree bit for bit. A simulation that must replay alike, such as a recorded run or a lockstep game, draws from one. An application maintains one generator per stream (play, and a title screen's decoration), so that drawing from one doesn't change another's sequence.

```haxe
var random = new Random(42);
var angle = random.nextRange(0, 2 * Math.PI);
var card = random.pick(deck);
```

The points, directions, rotations and bell-shaped numbers it produces agree on every target too, computed with `Trig` and arithmetic alone.

Natively the generated C++ is compiled with `-fwrapv` and `-ffp-contract=off` on GCC and clang. Haxe's Int wraps on overflow, and C++'s int doesn't, so without `-fwrapv` a compiler may change the sequence. Without `-ffp-contract=off` fused multiply-adds may change a number's rounding.

```haxe
function new(?seed:Int = 12345)
var seed(default, set):Int
var state(get, set):Array<Int>
function nextBits():Int
function next():Int
function nextInt(max:Int):Int
function nextFloat():Float
function nextRange(min:Float, max:Float):Float
function nextBool(?chance:Float = .5):Bool
function pick(items:Array<T>):Null<T>
function pickWeighted(weights:Array<Float>):Int
function shuffle(items:Array<T>):Array<T>
function nextGaussian(?mean:Float = 0., ?deviation:Float = 1.):Float
function nextInCircle(?radius:Float = 1., ?out:Vector2):Vector2
function nextOnCircle(?radius:Float = 1., ?out:Vector2):Vector2
function nextInSphere(?radius:Float = 1., ?out:Vector3):Vector3
function nextOnSphere(?radius:Float = 1., ?out:Vector3):Vector3
function nextInCone(direction:Vector3, radians:Float, ?out:Vector3):Vector3
function nextRotation(?out:Quaternion):Quaternion
```

- `new`: Creates a generator.
  - `seed`: Optional. The seed, read as unsigned; defaults to 12345.
- `seed`: Gets or sets the seed the sequence last started from.
  Setting it starts the sequence again from that seed. Every seed, 0 among them, produces a sequence of its own.
- `state`: Gets or sets where the sequence is now, as xoshiro128**'s four 32-bit words.
  - throws `String`: When set to anything but four words, or to four zeros, from which the sequence would be zeros alone.

  Reading it and setting it back later continues the sequence from that point, so one generator can serve two streams in turn. The words are copied both ways.
- `nextBits`: Returns the next 32 bits.
  - returns: Any whole number a 32-bit Int contains, read as unsigned where a range is computed from it.
- `next`: Returns the next whole number.
  - returns: A number from 0 to 2147483647: the next 32 bits' top 31.
- `nextInt`: Returns the next whole number below a maximum.
  - `max`: The maximum, excluded.
  - returns: A number from 0 to max - 1.

  It is the next 32 bits, unsigned, modulo max, as raylib's `GetRandomValue(0, max - 1)` is. A maximum of 1 or less returns 0, a number drawn all the same.
- `nextFloat`: Returns the next number from 0 up to 1.
  - returns: A number from 0, included, to 1, excluded.

  It has 24 bits, exact in a float on every target.
- `nextRange`: Returns the next number in a range.
  - `min`: The lower bound, included.
  - `max`: The upper bound, excluded.
  - returns: A number from min up to max, or min when they're equal.

  Bounds provided in the wrong order are swapped.
- `nextBool`: Returns true with a chance.
  - `chance`: Optional. The chance, from 0 to 1; defaults to 0.5.
  - returns: True with that chance.
- `pick`: Returns one of the items, each equally likely.
  - `items`: The items.
  - returns: An item, or null if there aren't any.
- `pickWeighted`: Returns the index of one of the weights, each as likely as its weight.
  - `weights`: The weights.
  - returns: The index, or -1 if there isn't any weight over 0.

  A weight of 0 or less is never selected.
- `shuffle`: Shuffles items in place, every order equally likely.
  - `items`: The items.
  - returns: The same array, shuffled.
- `nextGaussian`: Returns a number from a normal (bell-shaped) distribution.
  - `mean`: Optional. The middle of the bell; defaults to 0.
  - `deviation`: Optional. The bell's standard deviation; defaults to 1.
  - returns: The number.
- `nextInCircle`: Returns a point inside a circle around the origin, every place as likely as another.
  - `radius`: Optional. The circle's radius; defaults to 1.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The point.
- `nextOnCircle`: Returns a point on a circle around the origin: a direction in 2D at radius 1.
  - `radius`: Optional. The circle's radius; defaults to 1.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The point.
- `nextInSphere`: Returns a point inside a sphere around the origin, every place as likely as another.
  - `radius`: Optional. The sphere's radius; defaults to 1.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The point.
- `nextOnSphere`: Returns a point on a sphere around the origin: a direction in 3D at radius 1.
  - `radius`: Optional. The sphere's radius; defaults to 1.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The point.
- `nextInCone`: Returns a direction within an angle of another, every direction in that cone as likely as another.
  - `direction`: The cone's middle; it needn't be of length 1.
  - `radians`: The most the direction strays from the middle, clamped to 0 to pi.
  - `out`: Optional. The vector to populate; a new one when omitted. It may be the middle.
  - returns: The direction, of length 1; of length 0 when the middle is.
- `nextRotation`: Returns a rotation, every rotation as likely as another.
  - `out`: Optional. The rotation to populate; a new one when omitted.
  - returns: The rotation.
