# SceneLayer

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/SceneLayer.hx`](../src/helix/gyre/SceneLayer.hx), `import helix.gyre.SceneLayer;`

Represents one tree of a scene and the camera it is drawn through. A scene's layers are drawn first to last, and the UI is drawn over them all.

A layer is created as its kind, `SceneLayer3d` or `SceneLayer2d`, and added to a scene with `Scene.addSceneLayer`. A later layer is drawn over an earlier one: a 3D layer clears the depth before it is drawn, and a 2D layer doesn't test or write the depth. A layer in a scene is disposed with the scene's nodes, and a layer removed with `Scene.removeSceneLayer` isn't disposed.

```haxe
var name:String
var visible:Bool
var processMode:ProcessMode
```

- `name`: Gets or sets the layer's name. Empty by default.
- `visible`: Gets or sets a value indicating whether the layer is drawn. True by default. The nodes of a layer that isn't visible aren't walked or drawn, and their animations and particles continue.
- `processMode`: Gets or sets the layer's process mode: whether the animations and particles of the layer's nodes, and its 2D camera's follow and shake, stop while the scene is paused, as a node's `processMode` does for the nodes under it. `Inherit` by default, which runs as `Pausable`.
  The layer's `root` and the nodes under it at `Inherit` run as the layer does. `Always` is set on a layer that runs while the scene is paused, such as a pause menu's 3D preview.
