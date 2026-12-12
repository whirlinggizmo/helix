# UiPanel

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/UiPanel.hx`](../src/helix/gyre/UiPanel.hx), `import helix.gyre.UiPanel;`, extends `UiNode`

Represents a rectangle drawn with a nine-slice skin, or filled with a color: a menu's background, a card.

```haxe
function new(?skin:UiSkin)
var skin(default, set):UiSkin
var color:Int
```

- `new`: Creates a panel.
  - `skin`: Optional. The skin. The panel is filled with `color` when omitted.
- `skin`: Gets or sets the skin, or null to fill the panel with `color`. A skin with states is drawn in its first.
- `color`: Gets or sets the color that the skin is multiplied by, or that the panel is filled with, `0xAARRGGBB`. White by default.
