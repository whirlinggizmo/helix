# PlayState

[Back to the library](README.md)

*enum* in [`engines/gyre/src/helix/gyre/PlayState.hx`](../src/helix/gyre/PlayState.hx), `import helix.gyre.PlayState;`

Specifies the state of something that plays over time: an animation layer, a particle emitter, an audio player.

- `Stopped`: It hasn't been started, or it was stopped.
- `Playing`: It is playing.
- `Paused`: It was paused by its own `pause`, and remains where it was. The scene's pause doesn't change the state, and it remains `Paused` after the scene's pause ends.
- `Complete`: Its end was reached and it isn't looping.
