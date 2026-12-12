# GifDisposal

[Back to the library](README.md)

*abstract* in [`libs/formats/src/helix/formats/gif/GifDisposal.hx`](../src/helix/formats/gif/GifDisposal.hx), `import helix.formats.gif.GifDisposal;`

Specifies what becomes of a GIF frame's rectangle before the next frame is drawn, as its graphic control block specifies.

- `GifDisposal.Unspecified`: Not specified: the frame stays, as with `Keep`. A file's reserved values (4 to 7) are read as this.
- `GifDisposal.Keep`: The frame stays, and the next is drawn over it.
- `GifDisposal.Background`: The frame's rectangle is cleared, to transparent, as browsers clear it.
- `GifDisposal.Previous`: The frame's rectangle is restored to its state before the frame was drawn.
