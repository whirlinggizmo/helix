# TweenSequence

[Back to the library](README.md)

*class* in [`libs/tweens/src/helix/tweens/TweenSequence.hx`](../src/helix/tweens/TweenSequence.hx), `import helix.tweens.TweenSequence;`, extends `Tween`

Represents tweens placed in time: one after another, together, or each at a time of its own, with waits and calls between them.

A sequence is a tween, so a sequence repeats, reverses and seeks as one, and can be placed in another sequence. The sequence steps the tweens in it: an application steps the sequence alone.

```haxe
var intro = new TweenSequence();
intro.append(logoFade).join(logoGrow).appendDelay(0.5).append(titleSlide).appendCall(showMenu);
// each frame
intro.update(dt);
```

```haxe
function new()
function append(tween:Tween):TweenSequence
function join(tween:Tween):TweenSequence
function insert(seconds:Float, tween:Tween):TweenSequence
function appendDelay(seconds:Float):TweenSequence
function appendCall(call:() -> Void):TweenSequence
function insertCall(seconds:Float, call:() -> Void):TweenSequence
```

- `new`: Creates an empty sequence.
- `append`: Places a tween after everything placed before it.
  - `tween`: The tween, or another sequence.
  - returns: This sequence.
  - throws `String`: A tween already placed in a sequence.

  The tween lasts the time its delay, its duration and its repeats add up to when it is placed, at its `timeScale` then. A tween or call placed after a tween that repeats for ever is never reached.
- `join`: Places a tween to start when the tween placed before it starts.
  - `tween`: The tween, or another sequence.
  - returns: This sequence.
  - throws `String`: A tween already placed in a sequence.
- `insert`: Places a tween at a time of its own, which may overlap the others.
  - `seconds`: The time the tween starts at, from the sequence's start, 0 or more.
  - `tween`: The tween, or another sequence.
  - returns: This sequence.
  - throws `String`: A tween already placed in a sequence.
- `appendDelay`: Places a wait after everything placed before it.
  - `seconds`: The seconds to wait, 0 or more.
  - returns: This sequence.
- `appendCall`: Places a call after everything placed before it.
  - `call`: The function, called each time the sequence passes the call's time, forwards or backwards.
  - returns: This sequence.
- `insertCall`: Places a call at a time of its own.
  - `seconds`: The time of the call, from the sequence's start, 0 or more.
  - `call`: The function, called each time the sequence passes the call's time, forwards or backwards.
  - returns: This sequence.
