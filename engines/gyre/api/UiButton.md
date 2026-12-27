# UiButton

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/UiButton.hx`](../src/helix/gyre/UiButton.hx), `import helix.gyre.UiButton;`, extends `UiNode`
Types of other libraries it names: [`import helix.services.fonts.FontData;`](../../../libs/services/api/FontData.md).


Represents a button, which is pressed by a click, by a tap, or by the UI's actions while it has the focus.

Nodes added under a button (an icon, more labels) are drawn on it and are pressed with it, so a card is a button. The focus is moved among the visible, enabled, focusable buttons and sliders by the "ui-up", "ui-down", "ui-left" and "ui-right" actions, to the nearest one in that direction. The focused button is pressed by "ui-press".

```haxe
function new(text:String, ?skin:UiSkin, ?fontHandle:ResourceHandle<FontData>)
var text(get, set):String
var textColor:Int
var skin(default, set):UiSkin
var enabled:Bool
var onPress:() -> Void
var action(default, set):String
var focusable:Bool
var focused(get, never):Bool
function focus():Void
```

- `new`: Creates a button.
  - `text`: The text drawn centered on the button. Empty for a button that displays only the nodes under it.
  - `skin`: Optional. The skin, with its four states. A flat grey rectangle is drawn when omitted.
  - `fontHandle`: Optional. The handle of the text's font. The application's `defaultFontHandle` is used when omitted.
- `text`: Gets or sets the text drawn centered on the button.
- `textColor`: Gets or sets the text's color, `0xAARRGGBB`. White by default.
- `skin`: Gets or sets the skin, or null for a flat grey rectangle.
- `enabled`: Gets or sets a value indicating whether the button can be pressed. True by default. A button that can't be pressed is drawn in its disabled state and is skipped by the focus.
- `onPress`: Gets or sets the function called when the button is pressed, or null. It is called during the frame's input, before `Scene.update`.
- `action`: Gets or sets the name of an action that is down while the button is held, or null. Null by default. A touch button with an action behaves as a key bound to that action. A finger on the button isn't read as a touch of the play area.
- `focusable`: Gets or sets a value indicating whether the focus reaches the button. True by default. A touch button over play, such as a pause button with an `action`, is set to false, so the UI's actions don't focus and press it during play.
- `focused`: Gets a value indicating whether the button has the focus.
- `focus`: Moves the focus to this button.
