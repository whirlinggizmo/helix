# WavEncoding

[Back to the library](README.md)

*abstract* in [`libs/formats/src/helix/formats/wav/WavEncoding.hx`](../src/helix/formats/wav/WavEncoding.hx), `import helix.formats.wav.WavEncoding;`

Specifies how a WAV file's samples are stored.

- `WavEncoding.Pcm`: Integers: 8 bits unsigned, centered on 128; 16, 24, 32 or more bits signed.
- `WavEncoding.FloatingPoint`: IEEE floating point, 32 or 64 bits, from -1 to 1.
- `WavEncoding.ALaw`: G.711 A-law, a byte a sample.
- `WavEncoding.MuLaw`: G.711 mu-law, a byte a sample.
