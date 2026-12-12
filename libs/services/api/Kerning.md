# Kerning

[Back to the library](README.md)

*typedef* in [`libs/services/src/helix/services/fonts/Kerning.hx`](../src/helix/services/fonts/Kerning.hx), `import helix.services.fonts.Kerning;`

Represents a kerning pair of a font: how far the pen moves when one character follows another, beyond the first's advance.

- `second:Int`: The character following it.
- `first:Int`: The first character.
- `amount:Float`: How far the pen moves right between them, in pixels at the font's size: negative to close up.
