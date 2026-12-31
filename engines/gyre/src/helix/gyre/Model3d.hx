package helix.gyre;

import helix.geometry.Aabb3d;
import helix.geometry.MeshData;
import helix.geometry.Skeleton3d;
import helix.gyre.renderer.ModelPass;
import helix.math.Matrix4;
import helix.math.Vector4;
import helix.services.models.ModelData;

/** Represents a model placed in a layer: its meshes, each a mesh's data drawn with a material, lit by the layer's lights, and the pose of
	its skeleton when it has one.

	A model is an object, the application's own. A glTF file is an asset, and the meshes, materials, textures, skeleton and animations read
	from it are resources, shared by every model created with that file's data (`Resources.loadModelData`). The file is read once. A
	mesh's data or material is replaced on one model without a change to the others.

	Models with the same mesh and material are drawn as one instanced draw, so 200 of them cost little more than one.

	A skinned model is posed by its animator (`animator`), which plays animations on its animation layers. The animations in its own data
	are played by name, and those of another file are added (`animations`). A character built from several files, each a
	model of the same skeleton, is posed by one of them: the others are bound to it (`bindSkeleton`) and added under it. A
	weapon file of that skeleton, its mesh placed under the hand's bone, is bound in the same way.

	A glTF file's node and mesh names, and an OBJ file's object and group names, mark meshes by their endings, as Godot's import reads
	them, and a glTF node's or mesh's custom properties (`Mesh3d.extras`, Blender's custom properties) mark them too:

	- `-noimp`, or `import: false`: the mesh isn't created.
	- `-col`, or `collider: true`: the mesh is drawn, and `createMeshColliders` creates colliders for the marked meshes alone
	  (`Mesh3d.hasCollider`).
	- `-colonly`: as `-col`, and the mesh isn't drawn (`Mesh3d.visible` is false); `collider: true` with `visible: false`.
	- `-hidden`, Gyre's own, or `visible: false`: the mesh isn't drawn, and is there to be found by its name (`Mesh3d.name`): a
	  trigger's volume, a spawn area, a camera's path.
	- `-navmesh`, or `navmesh: true`: the mesh is the level's walkable area (`Mesh3d.isNavMesh`). It isn't drawn and doesn't have a
	  mesh collider.

	A node's property is read before its mesh's, so a node's `visible: true` draws a mesh marked `visible: false`. An ending marks the
	mesh whatever the properties.

	A skinned model is drawn in its file's bind pose until one of its skeleton's members is first read, which includes the skinning in
	the application.

	A character's pieces are drawn with fewer draws once merged into one model (`fromModels`).

	```haxe
	import helix.gyre.Model3d;

	var warden = root.add(new Model3d(resources.loadModelData("assets/characters/Adventurer_Head.glb")));
	var body = warden.add(new Model3d(resources.loadModelData("assets/characters/Adventurer_Body.glb")));
	body.bindSkeleton(warden);
	var sword = warden.add(new Model3d(resources.loadModelData("assets/characters/Sword.glb")));
	sword.bindSkeleton(warden);
	warden.animations.addAnimations(resources.loadAnimationData("assets/characters/Animations.glb"));
	warden.animator.play("Run");
	warden.animator.createAnimationLayer("Abdomen").play("Sword_Slash", 0.2, false);
	``` */
class Model3d extends Node3d {
	/** Creates a model.

		@param modelHandle  Optional. The handle of the model's data, from `Resources.loadModelData`. A model without one
			doesn't have meshes. */
	public function new(?modelHandle:ResourceHandle<ModelData>) {
		super();
		ModelPass.install();
		drawsMeshes = true;
		if (modelHandle != null)
			this.modelHandle = modelHandle;
	}

	/** Gets or sets the data the model is created from, or `ResourceHandle.none`. When it is set, the meshes are created again, and a
		material or a mesh's data replaced on a mesh is discarded. Data of the same skeleton, matched by bone name, retains the animation layers, their animations
		playing where they are, the animations added, and the models bound to this one, so an outfit's piece is swapped without a
		jump. Data of another skeleton discards them. A model bound to another (`bindSkeleton`) remains bound when its own handle is
		set to data of the same skeleton. The meshes exist as soon as the handle is assigned when its data is ready, and once it is
		ready otherwise. */
	public var modelHandle(default, set):ResourceHandle<ModelData> = ResourceHandle.none;

	/** Creates a model with one mesh: a mesh's data the application generated, drawn with a material. The mesh retains each.

		@param meshHandle  The mesh's data's handle, from `Resources.createMeshData`, such as `resources.createMeshData(MeshData.fromPlane(40, 40, 1, 1))`.
		@param materialHandle  Optional. The material's handle, from `Resources.createMaterial3d`. When omitted, a material is created
			with `createMaterial3d`'s defaults, used by this model alone and released with it.
		@return  The model. */
	public static function fromMesh(meshHandle:ResourceHandle<MeshData>, ?materialHandle:ResourceHandle<Material3d>):Model3d {
		var entry = ResourceTable.entryOf(meshHandle.toInt());
		if (entry == null)
			throw 'gyre: Model3d.fromMesh requires a mesh\'s handle, not ResourceHandle.none';
		var model = new Model3d();
		if (materialHandle != null && materialHandle != ResourceHandle.none)
			model.ownMeshes.push(new Mesh3d(meshHandle, materialHandle));
		else {
			// A material of the model's own: the mesh's use is the only one.
			var registry = entry.registry;
			var own:ResourceHandle<Material3d> = new ResourceHandle(registry.createOwned(new Material3d(), m -> (m : Material3d).release()));
			model.ownMeshes.push(new Mesh3d(meshHandle, own));
			registry.endUse(own);
		}
		model.ownMeshes[0].model = model;
		return model;
	}

	/** Creates one model from several, such as a character's body, head, legs and sword, so they are drawn with fewer draws: one for each
		material, with the pieces whose materials differ only in color sharing one.

		```haxe
		var hero = root.add(Model3d.fromModels([body, head, legs, sword], body));
		var town = root.add(Model3d.fromModels([house, barn, tower]));
		```

		The models don't have to be in the scene. They aren't changed, and may be disposed after the call. The new model doesn't have any
		meshes until every model's data is ready, as with a model still loading. When a model's data fails to load, the new model's
		`modelHandle` fails too. Its data is shared as a file's is: `new Model3d(hero.modelHandle)` is another model with the same meshes.

		With a skeleton, the new model has that model's bones, bind pose, animations and transform. The animations added to it
		(`Model3d.animations`) are added to the new one again. Each model's skinned meshes are bound to those bones by name, and its own
		skeleton isn't retained. A vertex that follows a bone the skeleton doesn't have follows the nearest parent of that bone the skeleton has, or the
		skeleton's first bone. A mesh its file places under a bone, such as a sword in a hand, follows that bone. A model without bones
		is placed by its transform, and isn't moved by the pose.

		Without a skeleton, each model is placed by its transform, as if they were all children of one node, and the new model has the
		identity transform. A model with a skeleton is then merged in its bind pose, which is logged as a warning, as the new model can't
		be animated.

		Each model's materials and its `tint` are read during the call, and the new model's materials are its own. Meshes whose materials
		differ in anything but color (a texture, roughness, a surface shader, a blend) remain separate meshes. A mesh the application
		hid isn't included. A mesh its file marks as hidden, a nav mesh or a collider alone isn't merged with others.

		A merged mesh is drawn whole when any of it is in view, so a large map is merged in blocks. Models of one file are drawn as one
		instanced draw already, so merging many copies of one uses more memory without fewer draws.

		@param models  The models.
		@param skeleton  Optional. The model whose skeleton the new model has, usually one of the models. When it isn't one of them, its
			meshes aren't included.
		@return  The new model.
		@throws String  A disposed model. */
	public static function fromModels(models:Array<Model3d>, ?skeleton:Model3d):Model3d
		return ModelMerge.start(models, skeleton);

	/** Gets the model's meshes, one for each mesh in its data. The array is the model's own. It is empty until the model's data is
		ready. */
	public var meshes(get, never):Array<Mesh3d>;

	/** Gets or sets the color the model's surfaces are multiplied by, `0xAARRGGBB`, for this model alone, as `setShaderValue` sets a
		value. White by default. With white, the materials are drawn as authored. The alpha is multiplied with the opacity of a material whose `blend` is `Alpha` or `Add`. */
	public var tint:Int = 0xffffffff;

	/** Gets or sets the color of the line around the model, `0xAARRGGBB`. 0 by default, whose alpha is 0: the model isn't outlined. The alpha fades
		the line.

		The line surrounds the model's shape as it is drawn, posed and cut by a surface shader, and not around each of its meshes. What is in
		front of the model hides its line, so a model behind a wall isn't outlined. The layer's bloom and grading don't change the color. Two
		models beside each other whose lines are as wide and as opaque have one line around both. */
	public var outlineColor(default, set):Int = 0;

	/** Gets or sets the width of the line, in design pixels, from 0 to 16, clamped. 2 by default. It is as wide near the camera as far from it. */
	public var outlineWidth(default, set):Float = 2;

	/** Gets or sets the shadow the model casts from the lights that cast shadows. `Mesh` by default. The shadows of others fall on the model
		whatever it casts. */
	public var castShadowType:CastShadowType = Mesh;

	/** Gets or sets the data of the model that casts the shadow in place of this model's own meshes, or
		`ResourceHandle.none`, the default. It follows this model's pose, its bones matched by name, and isn't
		drawn itself. This model's own meshes cast until the data is ready. It is used while `castShadowType` is `Mesh`. */
	public var shadowModelHandle(default, set):ResourceHandle<ModelData> = ResourceHandle.none;

	/** Gets or sets the light layers the model is in, a bit for each of 32. 1 by default: the first layer alone. A light lights the model when
		one of them is in its `Light3d.lightMask`. A model that a light doesn't light still casts that light's shadows. */
	public var lightLayers:Int = 1;

	/** Gets or sets the decal layers the model is in, a bit for each of 32. 1 by default: the first layer alone. A decal is laid on the
		model when one of them is in its `Decal3d.decalMask`. */
	public var decalLayers:Int = 1;

	/** Gets or sets a material used for every mesh in place of the mesh's own, or `ResourceHandle.none` for each mesh's own, which is
		the default. The model retains it. */
	public var materialHandle(default, set):ResourceHandle<Material3d> = ResourceHandle.none;

	/** Gets the skeleton of the model's data: its bones, located by name with `findBone`. Null when the data doesn't have a skeleton or
		isn't ready. Reading it installs the skinning, as reading `animator` does. */
	public var skeleton(get, never):Null<Skeleton3d>;

	/** Gets the animations the model may play: its data's, then those added (`AnimationLibrary.addAnimations`). */
	public var animations(get, never):AnimationLibrary;

	/** Gets the model's animator, which plays the model's animations on its animation layers and poses its skeleton. */
	public var animator(get, never):Animator3d;

	/** Binds this model to another model's skeleton, so this model is drawn in the other's pose, matched by bone name: a skinned
		mesh by its skin, and a mesh its file places under a bone, such as a sword in a hand, by that bone. The model's own animator
		is then ignored. A model bound to itself, or with `null`, is posed by its own animator again, as is a model whose owner is disposed.

		@param owner  The model whose pose is followed, or null.
		@return  False when this model doesn't have a skin or a mesh under a bone, the owner's skeleton doesn't contain a bone its skins
			require, or either model's data isn't ready. In that case the model is unchanged. */
	public function bindSkeleton(owner:Model3d):Bool {
		if (refused("bindSkeleton"))
			return false;
		return useSkeleton().bind(owner == null || owner == this ? null : owner.useSkeleton());
	}

	/** Creates a node that follows a bone, for a node of the application's own in a hand, such as a light. Nodes added under it
		follow the bone through every animation. A weapon file of the same skeleton is bound with `bindSkeleton` instead.

		@param bone  The bone's name.
		@return  The node, a child of the model named for the bone, or null when the skeleton doesn't contain the bone or the model's
			data isn't ready. */
	public function createBoneNode(bone:String):Node3d {
		return refused("createBoneNode") ? null : useSkeleton().createBoneNode(bone);
	}

	/** Returns the model's node for a node of its file, such as a chest's lid, a door, or the socket for a sword in a hand. Moving it
		moves its meshes and the file's nodes under it, for this model alone, and hiding it hides them. A node under a bone follows the bone
		through every animation, as `createBoneNode`'s does.

		```haxe
		var lid = chest.findFileNode("Lid");
		lid.transform.pitch(-1.8);
		hero.findFileNode("grip_r").add(sword);
		```

		The node is created at the first call, at its place in the file, under a node for each one above it there. Every call returns the
		same one. When the model's data changes, the node moves the new data's node of that name. A skinned mesh is moved by its bones
		alone. A collider of `createMeshColliders` doesn't follow the node, and a model merged by `fromModels` doesn't have any.

		@param name  The node's name in the file, or an OBJ file's object's.
		@return  The node, the file's first of that name, or null when the file doesn't have it, it is a bone, or the model's data isn't
			ready. */
	public function findFileNode(name:String):Null<Node3d> {
		if (refused("findFileNode"))
			return null;
		if (placer == null)
			placer = new ModelNodes(this);
		return (cast placer : ModelNodes).find(name);
	}

	// Places the meshes that the file's nodes move, created by the first findFileNode. Without an initial value, as posing.
	@:allow(helix.gyre)
	var placer:Null<MeshPlacer>;

	/** Creates a collider for each bone that moves vertices, a box fitted to the vertices it moves the most, in the bone's own axes, on
		a node that follows the bone (`createBoneNode`): a robot's arm, a character's shin. They follow the model's pose, so a punch
		pushes the bodies in its way. Set `Animator3d.posesInSteps` so the pose they follow is the fixed step's.

		Each is a `Collider3d` as any other, of group 1 and solid: it stops and pushes bodies, and moves those standing on it. For hit
		boxes that bodies pass through, set `isTrigger` to true on each, and its group (`Collider3d.group`) to distinguish them. A body that
		the model is under doesn't meet them, so a character's own colliders don't stop it. Its triangles aren't met, only the boxes.

		@param minSize  Optional. The least size of each box's sides, in the model's units: 0 by default. A side whose vertices lie in
			one plane is a hundredth of the box's largest side at least.
		@param out  Optional. The array written to. It is emptied first. Created when omitted.
		@return  The colliders, each named for its bone and a child of the bone's node, in the bones' order; empty when the model's
			data isn't ready or doesn't have a skin. */
	public function createBoneColliders(minSize:Float = 0, ?out:Array<Collider3d>):Array<Collider3d> {
		if (out == null)
			out = [];
		else
			out.resize(0);
		if (!refused("createBoneColliders"))
			BoneColliders.create(useSkeleton(), minSize, out);
		return out;
	}

	/** Creates a collider for each mesh whose `Mesh3d.hasCollider` is true, with `Mesh3d.createCollider`: the colliders of a level.

		@param out  Optional. The array written to. It is emptied first. Created when omitted.
		@return  The colliders, in the meshes' order; empty when the model's data isn't ready. */
	public function createMeshColliders(?out:Array<Collider3d>):Array<Collider3d> {
		if (out == null)
			out = [];
		else
			out.resize(0);
		if (refused("createMeshColliders"))
			return out;
		for (mesh in meshes)
			if (mesh.hasCollider)
				out.push(mesh.createCollider());
		return out;
	}

	/** Computes a bone's world transform in the current pose, as a matrix.

		@param bone  The bone's name.
		@param out  Optional. The matrix written to. Created when omitted.
		@return  The matrix, or null when the skeleton doesn't contain the bone. In that case the out is unchanged. */
	public function computeBoneWorld(bone:String, ?out:Matrix4):Matrix4 {
		if (refused("computeBoneWorld"))
			return null;
		var skeleton = useSkeleton();
		skeleton.refresh();
		var index = skeleton.findBone(bone);
		if (index < 0)
			return null;
		if (boneScratch == null)
			boneScratch = new Matrix4();
		var world = computeWorld(boneScratch);
		return Matrix4.compose(skeleton.boneWorld(index), world, out == null ? new Matrix4() : out);
	}

	// The model's world matrix computeBoneWorld composes a bone's place with, shared.
	static var boneScratch:Null<Matrix4> = null;

	/** Sets an `instance uniform` of this model's surface shaders for this model alone. The material doesn't change, and models with the
		same mesh's data and material are still drawn as one instanced draw. The shader reads the components its declaration states: `x`
		for a `float`, `x`, `y` and `z` for a `vec3`, all four for a `vec4`. A model bound to this one's skeleton (`bindSkeleton`) uses this value too,
		unless it sets its own. A name the shader doesn't declare as an instance uniform is ignored.

		@param name  The instance uniform's name in the shader.
		@param x  The first component.
		@param y  Optional. The second component: 0 by default.
		@param z  Optional. The third component: 0 by default.
		@param w  Optional. The fourth component: 0 by default. */
	public function setShaderValue(name:String, x:Float, y:Float = 0, z:Float = 0, w:Float = 0):Void {
		useValues().set(name, x, y, z, w, 0);
	}

	/** Returns a value set on this model alone (`setShaderValue`).

		@param name  The instance uniform's name in the shader.
		@param out  Optional. The vector written to. Created when omitted.
		@return  The vector, its components as set, or zero for a name that wasn't set on this model. */
	public function getShaderValue(name:String, ?out:Vector4):Vector4 {
		if (values == null)
			return out == null ? new Vector4() : out.set(0, 0, 0, 0);
		return values.getVector4(name, out);
	}

	/** Sets an `instance uniform` of this model's surface shaders for this model alone, from a color, which is converted to linear
		light. The material doesn't change, and models with the same mesh's data and material are still drawn as one instanced draw. A
		model bound to this one's skeleton (`bindSkeleton`) uses this value too, unless it sets its own. A name the shader doesn't declare
		as an instance uniform is ignored.

		@param name  The instance uniform's name in the shader, a `vec4`.
		@param color  The color, `0xAARRGGBB`. */
	public function setShaderColor(name:String, color:Int):Void {
		useValues().setColor(name, color);
	}

	/** Returns a color set on this model alone (`setShaderColor`).

		@param name  The instance uniform's name in the shader.
		@return  The color, `0xAARRGGBB`, or 0 for a name that wasn't set on this model as a color. */
	public function getShaderColor(name:String):Int {
		return values == null ? 0 : values.getColor(name);
	}

	// The values set on this model alone, created by the first one set, which each record of its meshes drawn through a surface shader
	// contains for the shader's instance uniforms.
	@:allow(helix.gyre)
	var values:Null<SurfaceValues> = null;

	function useValues():SurfaceValues {
		if (values == null)
			values = new SurfaceValues();
		return values;
	}

	// The meshes created from the model's data, or by fromMesh, and the data's meshes they were created from and that meshes' version.
	final ownMeshes:Array<Mesh3d> = [];
	var meshesFrom:Null<ModelParts> = null;
	var meshesVersion = -1;
	// The data's material of each mesh as last assigned to the mesh, by its index: a mesh whose material is still that one is assigned its
	// new material when the data is loaded again.
	final meshesMaterials:Array<ResourceHandle<Material3d>> = [];

	function get_meshes():Array<Mesh3d> {
		if (modelHandle == ResourceHandle.none || disposed)
			return ownMeshes;
		var from = ModelParts.of(modelHandle.resource);
		if (from == meshesFrom && (from == null || from.version == meshesVersion))
			return ownMeshes;
		if (from == meshesFrom && from.meshHandles.length == ownMeshes.length) {
			// The data loaded again with as many meshes: each mesh retained, its data replaced in place, and a mesh whose material the
			// application didn't replace is assigned its material in the new data.
			meshesVersion = from.version;
			for (i in 0...ownMeshes.length) {
				var mesh = ownMeshes[i], material = from.partMaterials[i];
				describe(mesh, from, i);
				if (mesh.materialHandle == meshesMaterials[i])
					mesh.materialHandle = material;
				meshesMaterials[i] = material;
			}
			return ownMeshes;
		}
		endMeshes();
		meshesFrom = from;
		if (from != null) {
			meshesVersion = from.version;
			for (i in 0...from.meshHandles.length) {
				var mesh = new Mesh3d(from.meshHandles[i], from.partMaterials[i]);
				mesh.model = this;
				mesh.index = i;
				describe(mesh, from, i);
				mesh.visible = from.isDrawn(i);
				ownMeshes.push(mesh);
				meshesMaterials.push(from.partMaterials[i]);
			}
		}
		return ownMeshes;
	}

	// A mesh's name, properties and marks from its data, by its index.
	function describe(mesh:Mesh3d, from:ModelParts, i:Int):Void {
		mesh.name = from.partName(i);
		mesh.extras = from.partExtras(i);
		mesh.isNavMesh = from.isNavMesh(i);
		mesh.hasCollider = from.anyCollider() ? from.isCollider(i) : !mesh.isNavMesh;
	}

	// The model's skeleton as its layers pose it (ModelSkeleton), created by the first read of one of the skeleton's members, which
	// installs the skinning. Typed Any and without an initial value, so an application that doesn't read a skeleton doesn't link it.
	@:allow(helix.gyre)
	var posing:Any;

	// The model's skeleton, created and the skinning installed at the first call.
	function useSkeleton():ModelSkeleton {
		if (posing == null) {
			ModelSkeleton.install();
			posing = new ModelSkeleton(this);
		}
		return cast posing;
	}

	// The box of a part of a posed model, its index among the parts, in the world, added to a box: set by the skinning's installation
	// (ModelSkeleton.install). Returns false for a part it doesn't place: one that isn't skinned or under a bone. Without an initial value,
	// as the renderer's hooks. The part's index is posedMesh, as hxcpp boxes an integer past 255 passed through a function value.
	static var posedBounds:Null<(model:Model3d, world:Matrix4, box:Aabb3d) -> Bool>;
	static var posedMesh:Int;

	function get_skeleton():Null<Skeleton3d> {
		if (refused("skeleton"))
			return null;
		var skeleton = useSkeleton();
		skeleton.refresh();
		return skeleton.skeleton;
	}

	// The model's animations and animator, created by the first read. Typed Any, as posing is.
	var library:Any;
	var playing:Any;

	function get_animations():AnimationLibrary {
		if (library == null)
			library = new AnimationLibrary(this);
		return cast library;
	}

	function get_animator():Animator3d {
		if (playing == null)
			playing = new Animator3d(this);
		return cast playing;
	}

	function set_modelHandle(value:ResourceHandle<ModelData>):ResourceHandle<ModelData> {
		if (refused("modelHandle") || value == modelHandle)
			return modelHandle;
		Resources.beginObjectUse(value);
		Resources.endObjectUse(modelHandle);
		endMeshes();
		meshesFrom = null;
		meshesVersion = -1;
		return modelHandle = value;
	}

	function set_materialHandle(value:ResourceHandle<Material3d>):ResourceHandle<Material3d> {
		if (refused("materialHandle") || value == materialHandle)
			return materialHandle;
		Resources.beginObjectUse(value);
		Resources.endObjectUse(materialHandle);
		return materialHandle = value;
	}

	// The model that casts this one's shadow, created by the first shadowModelHandle set (ShadowModel).
	@:allow(helix.gyre)
	var shadowModel:Null<Model3d> = null;

	function set_shadowModelHandle(value:ResourceHandle<ModelData>):ResourceHandle<ModelData> {
		if (refused("shadowModelHandle") || value == shadowModelHandle)
			return shadowModelHandle;
		if (value == ResourceHandle.none) {
			shadowModel.dispose();
			shadowModel = null;
		} else if (shadowModel == null)
			shadowModel = new ShadowModel(value);
		else
			shadowModel.modelHandle = value;
		return shadowModelHandle = value;
	}

	// The model whose meshes cast a model's shadow, this one being its shadowModel (ShadowModel).

	@:allow(helix.gyre)
	function casterFor(model:Model3d):Model3d
		return model;

	// The meshes' uses ended, and the meshes discarded.
	function endMeshes():Void {
		for (mesh in ownMeshes) {
			mesh.endUses();
			mesh.model = null;
		}
		ownMeshes.resize(0);
		meshesMaterials.resize(0);
	}

	function set_outlineColor(value:Int):Int {
		outlineColor = value;
		helix.gyre.renderer.Outlines.change(this);
		return value;
	}

	function set_outlineWidth(value:Float):Float
		return outlineWidth = value > 0 ? value < 16 ? value : 16 : 0;

	override function disposeTree():Void {
		endMeshes();
		Resources.endObjectUse(modelHandle);
		Resources.endObjectUse(materialHandle);
		if (shadowModel != null)
			shadowModel.dispose();
		super.disposeTree();
	}

	override function testRay(world:Matrix4):Void
		helix.gyre.renderer.Pick3d.testModel(this, world);

	override function addBounds(world:Matrix4, box:Aabb3d, depth:Int):Bool {
		var drawn = super.addBounds(world, box, depth);
		var meshes = this.meshes;
		for (index in 0...meshes.length) {
			var mesh = meshes[index];
			var bounds = mesh.visible ? boundsOf(mesh.meshHandle) : null;
			if (bounds == null)
				continue;
			if (posing != null && posedBounds != null)
				posedMesh = index;
			if (placer != null) {
				var placed = placer.place(index, world, false);
				if (placed == null)
					continue;
				if (placed != world) {
					addBox(bounds, placed, box);
					drawn = true;
					continue;
				}
			}
			if (posing == null || posedBounds == null || !posedBounds(this, world, box))
				addBox(bounds, world, box);
			drawn = true;
		}
		return drawn;
	}

	// A mesh's bounds, computed once for each mesh its resource contains (a changed file's mesh replaces it under the same handle) and
	// retained with the resource; null for a mesh without vertices or a handle that isn't ready.

	@:allow(helix.gyre)
	static function boundsOf(meshHandle:ResourceHandle<MeshData>):Null<Aabb3d> {
		var entry = ResourceTable.entryOf(meshHandle.toInt());
		var mesh:Null<MeshData> = entry != null ? entry.resource : null;
		if (mesh == null || mesh.vertexCount == 0)
			return null;
		if (entry.boundsOf != mesh) {
			entry.bounds = mesh.computeBounds(entry.bounds);
			entry.boundsOf = mesh;
		}
		return entry.bounds;
	}

	// A box's eight corners placed by a matrix, added to another box.

	@:allow(helix.gyre)
	static function addBox(local:Aabb3d, world:Matrix4, box:Aabb3d):Void
		addCorners(local.minX, local.minY, local.minZ, local.maxX, local.maxY, local.maxZ, world, box);

	// The eight corners of a box of these coordinates placed by a matrix, added to another box. Along each axis the least corner is the
	// sum of each column's lesser product, and the most of each one's greater: the box of the eight corners placed, to the bit, as a
	// rounded sum doesn't decrease when a term increases, in a quarter of the products.

	@:allow(helix.gyre)
	static function addCorners(minX:Float, minY:Float, minZ:Float, maxX:Float, maxY:Float, maxZ:Float, m:Matrix4, box:Aabb3d):Void {
		var x0 = m.m0 * minX,
			x1 = m.m0 * maxX,
			x2 = m.m4 * minY,
			x3 = m.m4 * maxY,
			x4 = m.m8 * minZ,
			x5 = m.m8 * maxZ;
		var leastX = (x0 < x1 ? x0 : x1) + (x2 < x3 ? x2 : x3) + (x4 < x5 ? x4 : x5) + m.m12;
		var mostX = (x0 < x1 ? x1 : x0) + (x2 < x3 ? x3 : x2) + (x4 < x5 ? x5 : x4) + m.m12;
		if (leastX < box.minX)
			box.minX = leastX;
		if (mostX > box.maxX)
			box.maxX = mostX;
		var y0 = m.m1 * minX,
			y1 = m.m1 * maxX,
			y2 = m.m5 * minY,
			y3 = m.m5 * maxY,
			y4 = m.m9 * minZ,
			y5 = m.m9 * maxZ;
		var leastY = (y0 < y1 ? y0 : y1) + (y2 < y3 ? y2 : y3) + (y4 < y5 ? y4 : y5) + m.m13;
		var mostY = (y0 < y1 ? y1 : y0) + (y2 < y3 ? y3 : y2) + (y4 < y5 ? y5 : y4) + m.m13;
		if (leastY < box.minY)
			box.minY = leastY;
		if (mostY > box.maxY)
			box.maxY = mostY;
		var z0 = m.m2 * minX,
			z1 = m.m2 * maxX,
			z2 = m.m6 * minY,
			z3 = m.m6 * maxY,
			z4 = m.m10 * minZ,
			z5 = m.m10 * maxZ;
		var leastZ = (z0 < z1 ? z0 : z1) + (z2 < z3 ? z2 : z3) + (z4 < z5 ? z4 : z5) + m.m14;
		var mostZ = (z0 < z1 ? z1 : z0) + (z2 < z3 ? z3 : z2) + (z4 < z5 ? z5 : z4) + m.m14;
		if (leastZ < box.minZ)
			box.minZ = leastZ;
		if (mostZ > box.maxZ)
			box.maxZ = mostZ;
	}

	override function needShaders(renderer:helix.gyre.renderer.Renderer, need:helix.gyre.renderer.LayerNeeds):Void
		ModelPass.needModel(renderer, this, need);
}
