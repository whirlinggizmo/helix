# Model3d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/Model3d.hx`](../src/helix/gyre/Model3d.hx), `import helix.gyre.Model3d;`, extends `Node3d`
Types of other libraries it names: [`import helix.geometry.MeshData;`](../../../libs/geometry/api/MeshData.md), [`import helix.math.Matrix4;`](../../../libs/math/api/Matrix4.md), [`import helix.math.Vector3;`](../../../libs/math/api/Vector3.md), [`import helix.services.models.ModelData;`](../../../libs/services/api/ModelData.md).


Represents a model placed in a layer: its parts, each a mesh drawn with a material, lit by the layer's lights, and the pose of its skeleton when it has one.

A model is an object, the application's own. A glTF file is an asset, and the meshes, materials, textures, skeleton and animations read from it are resources, shared by every model created with that file's data (`Resources.loadModelData`). The file is read once. A part's mesh or material is replaced on one model without a change to the others.

Models with the same mesh and material are drawn as one instanced draw, so 200 of them cost little more than one.

A skinned model is posed by animations, played by its animation layers (`base`, `createAnimationLayer`). The animations in its own data are played by name, and those of another file are added (`addAnimations`). A character built from several files, each a model of the same skeleton, is posed by one of them: the others are bound to it (`bindSkeleton`) and added under it. A weapon file of that skeleton, its mesh placed under the hand's bone, is bound in the same way.

A glTF file's node and mesh names, and an OBJ file's object and group names, mark parts by their endings, as Godot's import reads them, and a glTF node's or mesh's custom properties (`MeshPart3d.extras`, Blender's custom properties) mark them too:

- `-noimp`, or `import: false`: the part isn't created.
- `-col`, or `collider: true`: the part is drawn, and `createMeshColliders` creates colliders for the marked parts alone.
- `-colonly`: as `-col`, and the part isn't drawn (`MeshPart3d.visible` is false); `collider: true` with `visible: false`.
- `-hidden`, Gyre's own, or `visible: false`: the part isn't drawn, and is there to be found by its name (`MeshPart3d.name`): a trigger's volume, a spawn area, a camera's path.
- `-navmesh`, or `navmesh: true`: the part is the level's walkable area (`MeshPart3d.isNavMesh`). It isn't drawn and doesn't have a mesh collider.

A node's property is read before its mesh's, so a node's `visible: true` draws a mesh marked `visible: false`. An ending marks the part whatever the properties.

A skinned model is drawn in its file's bind pose until one of its skeleton's members is first read, which includes the skinning in the application. A mesh its file places under a bone is drawn at that bone from the frame its file has been read for the bone, a frame or two after the skeleton is first read.

```haxe
import helix.gyre.Model3d;

var warden = root.add(new Model3d(resources.loadModelData("assets/characters/Adventurer_Head.glb")));
var body = warden.add(new Model3d(resources.loadModelData("assets/characters/Adventurer_Body.glb")));
body.bindSkeleton(warden);
var sword = warden.add(new Model3d(resources.loadModelData("assets/characters/Sword.glb")));
sword.bindSkeleton(warden);
warden.addAnimations(resources.loadAnimationData("assets/characters/Animations.glb"));
warden.base.play("CharacterArmature|Run");
warden.createAnimationLayer("Abdomen").play("CharacterArmature|Sword_Slash", 0.2, false);
```

```haxe
function new(?modelDataHandle:ResourceHandle<ModelData>)
static function fromMesh(meshHandle:ResourceHandle<MeshData>, ?materialHandle:ResourceHandle<Material3d>):Model3d
var modelDataHandle(default, set):ResourceHandle<ModelData>
var parts(get, never):Array<MeshPart3d>
var tint:Int
var materialHandle(default, set):ResourceHandle<Material3d>
var base(get, never):AnimationLayer3d
var animationLayers(get, never):Array<AnimationLayer3d>
var animationNames(get, never):Array<String>
function addAnimations(animationDataHandle:ResourceHandle<AnimationData>):Void
function createAnimationLayer(?bone:String):AnimationLayer3d
function bindSkeleton(owner:Model3d):Bool
function createBoneNode(bone:String):Node3d
function createBoneColliders(?minSize:Float = 0):Array<Collider3d>
function createMeshColliders():Array<Collider3d>
var posedInSteps(default, set):Bool
function computeBoneWorld(bone:String, ?out:Matrix4):Matrix4
function setFloat(name:String, value:Float):Void
function getFloat(name:String):Float
function setVector(name:String, x:Float, y:Float, z:Float):Void
function getVector(name:String, ?out:Vector3):Vector3
function setColor(name:String, color:Int):Void
function getColor(name:String):Int
```

- `new`: Creates a model.
  - `modelDataHandle`: Optional. The handle of the model's data, from `Resources.loadModelData`. A model without one doesn't have parts.
- `fromMesh`: Creates a model with one part: a mesh the application generated, drawn with a material. The part retains each.
  - `meshHandle`: The mesh's handle, from `Resources.createMeshData`, such as `resources.createMeshData(MeshData.fromPlane(40, 40, 1, 1))`.
  - `materialHandle`: Optional. The material's handle, from `Resources.createMaterial3d`. When omitted, a material is created with `createMaterial3d`'s defaults, used by this model alone and released with it.
  - returns: The model.
- `modelDataHandle`: Gets or sets the data the model is created from, or `ResourceHandle.none`. When it is set, the parts are created again, and a material or a mesh replaced on a part is discarded. Data of the same skeleton, matched by bone name, retains the animation layers, their animations playing where they are, the animations added, and the models bound to this one, so an outfit's part is swapped without a jump. Data of another skeleton discards them. A model bound to another (`bindSkeleton`) remains bound when its own handle is set to data of the same skeleton. The parts exist as soon as the handle is assigned when its data is ready, and once it is ready otherwise.
- `parts`: Gets the model's parts, one for each mesh. The array is the model's own. It is empty until the model's data is ready.
- `tint`: Gets or sets the color the model's surfaces are multiplied by, `0xAARRGGBB`. White by default. With white, the materials are drawn as authored. The alpha is multiplied with the opacity of a material whose `blend` is `Alpha` or `Add`.
- `materialHandle`: Gets or sets a material used for every part in place of the part's own, or `ResourceHandle.none` for each part's own, which is the default. The model retains it.
- `base`: Gets the animation layer posing the whole skeleton, or null when the model doesn't have a skeleton or its data isn't ready.
- `animationLayers`: Gets the animation layers created by `createAnimationLayer`, in the order they are applied, after `base`. The array is the model's own. It is changed only through `createAnimationLayer`.
- `animationNames`: Gets the names of the animations that may be played: those of the model's data, then those added, as the data has them. A layer also locates an animation by the part after its last `|` (`AnimationLayer3d.play`). The array is the model's own. It is changed only by `modelDataHandle` and `addAnimations`.
- `addAnimations`: Adds an asset's animations to those this model may play. An animation added earlier under the same name is replaced. They are added once the resource is ready, and added again when it is replaced.
  - `animationDataHandle`: The animations' handle, from `Resources.loadAnimationData`. Their bones' names are matched to this model's.
- `createAnimationLayer`: Creates an animation layer posing one bone and the bones under it, or every bone, over the animation layers before it. With an animation layer created for "Abdomen", an attack is played on the upper body while the legs are posed by `base`.
  - `bone`: Optional. The name of the bone the animation layer starts at, or null for every bone. Null by default.
  - returns: The animation layer, in the `Stopped` state, or null when the skeleton doesn't contain the bone or the model's data isn't ready.
- `bindSkeleton`: Binds this model to another model's skeleton, so this model is drawn in the other's pose, matched by bone name: a skinned mesh by its skin, and a mesh its file places under a bone, such as a sword in a hand, by that bone. The model's own animation layers are then ignored. A model bound to itself, or with `null`, is posed by its own animation layers again, as is a model whose owner is disposed.
  - `owner`: The model whose pose is followed, or null.
  - returns: False when this model doesn't have a skin or a mesh under a bone, the owner's skeleton doesn't contain a bone its skins require, or either model's data isn't ready. In that case the model is unchanged.
- `createBoneNode`: Creates a node that follows a bone, for a node of the application's own in a hand, such as a light. Nodes added under it follow the bone through every animation. A weapon file of the same skeleton is bound with `bindSkeleton` instead.
  - `bone`: The bone's name.
  - returns: The node, a child of the model named for the bone, or null when the skeleton doesn't contain the bone or the model's data isn't ready.
- `createBoneColliders`: Creates a collider for each bone that moves vertices, a box fitted to the vertices it moves the most, in the bone's own axes, on a node that follows the bone (`createBoneNode`): a robot's arm, a character's shin. They follow the model's pose, so a punch pushes the bodies in its way. Set `posedInSteps` so the pose they follow is the fixed step's.
  - `minSize`: Optional. The least size of each box's sides, in the model's units: 0 by default. A side whose vertices lie in one plane is a hundredth of the box's largest side at least.
  - returns: The colliders, each named for its bone and a child of the bone's node, in the bones' order; empty when the model's data isn't ready or doesn't have a skin.

  Each is a `Collider3d` as any other, of group 1 and solid: it stops and pushes bodies, and moves those standing on it. For hit boxes that bodies pass through, set `isTrigger` to true on each, and its group (`Collider3d.group`) to distinguish them. A body that the model is under doesn't meet them, so a character's own colliders don't stop it. Its triangles aren't met, only the boxes.
- `createMeshColliders`: Creates a collider of the triangles of each part (`MeshShape3d`), placed where the part is drawn at rest, as a child of the model, so it moves with it: a level, a building. Each is a `Collider3d` as any other, of group 1 and solid, named for its part's node.
  - returns: The colliders, in the parts' order; empty when the model's data isn't ready.

  When any part is marked `-col`, `-colonly` or `collider: true` (the model's class states the marks), only those parts have colliders. Without a marked part, every part has a collider. A nav mesh (`MeshPart3d.isNavMesh`) doesn't have one. Models created with the same data share the shapes, so each mesh's triangles are read once.
- `posedInSteps`: Gets or sets a value indicating whether the model's animations advance and pose it in each fixed step, before the bodies move that step, rather than once a frame after `Scene.update`. False by default.
  Set it for a model whose bones are followed by colliders (`createBoneColliders`, `createBoneNode`), so the bodies meet them where the pose is in that step, and the result doesn't depend on the frame rate. At several steps a frame it is posed at each; at a frame without a step it isn't posed. It is drawn between its last two steps' poses, each bone's place blended, as a node moved in the fixed steps is. The nodes following its bones are placed at each step, and drawn between their last two steps too. `computeBoneWorld` returns the last step's place in `fixedUpdate` and `update`. While the scene is paused it advances only when its mode is `Always`, on the real clock's steps, as a body does. A model bound to another's skeleton (`bindSkeleton`) follows that one's pose.
- `computeBoneWorld`: Computes a bone's world transform in the current pose, as a matrix.
  - `bone`: The bone's name.
  - `out`: Optional. The matrix written to. Created when omitted.
  - returns: The matrix, or null when the skeleton doesn't contain the bone. In that case the out is unchanged.
- `setFloat`: Sets an `instance uniform` of this model's surface shaders for this model alone. Models with the same mesh and material are drawn as one instanced draw, whatever their values. A model bound to this one's skeleton (`bindSkeleton`) uses this value too, unless it sets its own. A name the shader doesn't declare as an instance uniform is ignored.
  - `name`: The instance uniform's name in the shader, a `float`.
  - `value`: The value.
- `getFloat`: Returns a float set on this model alone (`setFloat`).
  - `name`: The instance uniform's name in the shader.
  - returns: The value, or 0 for a name that wasn't set on this model.
- `setVector`: Sets an `instance uniform` of this model's surface shaders for this model alone. Models with the same mesh and material are drawn as one instanced draw, whatever their values. A model bound to this one's skeleton (`bindSkeleton`) uses this value too, unless it sets its own. A name the shader doesn't declare as an instance uniform is ignored.
  - `name`: The instance uniform's name in the shader, a `vec3`.
  - `x`: The first component.
  - `y`: The second component.
  - `z`: The third component.
- `getVector`: Returns a vector set on this model alone (`setVector`).
  - `name`: The instance uniform's name in the shader.
  - `out`: Optional. The vector written to. Created when omitted.
  - returns: The vector, which is zero for a name that wasn't set on this model.
- `setColor`: Sets an `instance uniform` of this model's surface shaders for this model alone, from a color, which is converted to linear light. Models with the same mesh and material are drawn as one instanced draw, whatever their values. A model bound to this one's skeleton (`bindSkeleton`) uses this value too, unless it sets its own. A name the shader doesn't declare as an instance uniform is ignored.
  - `name`: The instance uniform's name in the shader, a `vec4`.
  - `color`: The color, `0xAARRGGBB`.
- `getColor`: Returns a color set on this model alone (`setColor`).
  - `name`: The instance uniform's name in the shader.
  - returns: The color, `0xAARRGGBB`, or 0 for a name that wasn't set on this model as a color.
