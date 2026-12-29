# UiModel3d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/UiModel3d.hx`](../src/helix/gyre/UiModel3d.hx), `import helix.gyre.UiModel3d;`, extends `UiNode`
Types of other libraries it names: [`import helix.services.models.ModelData;`](../../../libs/services/api/ModelData.md).


Represents a 3D model shown in the UI: an item in an inventory, or the hero beside it.

The model is drawn over what is behind the node, at the node's size on the screen, so it is sharp at every size of the UI. It is in a layer of its own (`layer`), with its own lights and camera, and isn't lit by the scene's. By default it is drawn once and shown as an image from then on, which costs as little as an icon. With `live`, it is drawn each frame. The node isn't drawn while its model loads.

```haxe
import helix.gyre.UiModel3d;

var item = bag.add(new UiModel3d(resources.loadModelData("assets/items/sword.glb")));
item.setRectangle(0, 0, 64, 192);
var hero = panel.add(new UiModel3d(heroHandle));
hero.setRectangle(0, 0, 300, 500);
hero.live = true;
hero.model.animator.play("Idle", 0);
```

```haxe
function new(modelHandle:ResourceHandle<ModelData>)
var model(default, null):Model3d
var layer(default, null):SceneLayer3d
var live:Bool
var framed(default, set):Bool
var margin(default, set):Float
function redraw():Void
```

- `new`: Creates a node displaying a model from its front, its size 0 by 0.
  - `modelHandle`: The handle of the model's data, from `Resources.loadModelData`.
- `model`: Gets the model shown, to turn, tint, pose or add other nodes under. Its front, +z in its file, faces the viewer.
- `layer`: Gets the layer the model is in, with its camera, a `DirectionalLight3d` named "light" and a `HemisphereLight` named "ambient", which `layer.root.findChild` returns. Its bloom and grading, and its models' outlines, aren't drawn.
- `live`: Gets or sets a value indicating whether the model is drawn each frame, for one that moves. False by default: it is drawn once it has loaded, then again when the node's size on the screen changes, and at each `redraw`.
- `framed`: Gets or sets a value indicating whether the camera is placed so that all of the model, with the nodes under it, is in the node's rectangle. True by default. It is placed when the model has loaded, when the node's size on the screen changes, and at each `redraw`, not as the model moves. With false, the camera is placed by the application.
- `margin`: Gets or sets how much of the node's rectangle is empty on each side of the model while it is `framed`, as a part of the rectangle, from 0 to 0.45, clamped. 0.07 by default.
- `redraw`: Draws the model again at the next frame, after a change to it, its lights or its camera. It isn't required while `live`.
