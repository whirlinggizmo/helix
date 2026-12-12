# B2TOIState

[Back to the library](README.md)

*abstract* in [`libs/box2d/src/helix/box2d/B2TOIState.hx`](../src/helix/box2d/B2TOIState.hx), `import helix.box2d.B2TOIState;`

The result of a time of impact computation, `B2TOIOutput.state`.

- `B2TOIState.b2_toiStateUnknown`: The computation didn't finish or hasn't executed.
- `B2TOIState.b2_toiStateFailed`: The root finder failed, and the fraction is the last time known to be safe.
- `B2TOIState.b2_toiStateOverlapped`: The shapes already overlap at the start of the sweep, and the fraction is 0.
- `B2TOIState.b2_toiStateHit`: The shapes arrive within the target separation, and the fraction is when.
- `B2TOIState.b2_toiStateSeparated`: The shapes stay separated for the whole sweep, and the fraction is the sweep's end.
