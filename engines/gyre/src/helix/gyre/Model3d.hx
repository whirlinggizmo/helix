package helix.gyre;

import helix.geometry.Aabb3d;
import helix.geometry.MeshData;
import helix.gyre.renderer.ModelPass;
import helix.math.Matrix4;
import helix.math.Vector3;
import helix.services.models.ModelData;

/** Represents a model placed in a layer: its parts, each a mesh drawn with a material, lit by the layer's lights, and the pose of its
	skeleton when it has one.

	A model is an object, the application's own. A glTF file is an asset, and the meshes, materials, textures, skeleton and animations read
	from it are resources, shared by every model created with that file's data (`Resources.loadModelData`). The file is read once. A
	part's mesh or material is replaced on one model without a change to the others.

	Models with the same mesh and material are drawn as one instanced draw, so 200 of them cost little more than one.

	A skinned model is posed by animations, played by its animation layers (`base`, `createAnimationLayer`). The animations in its own data are played
	by name, and those of another file are added (`addAnimations`). A character built from several files, each a
	model of the same skeleton, is posed by one of them: the others are bound to it (`bindSkeleton`) and added under it. A
	weapon file of that skeleton, its mesh placed under the hand's bone, is bound in the same way.

	A glTF file's node and mesh names, and an OBJ file's object and group names, mark parts by their endings, as Godot's import reads them,
	and a glTF node's or mesh's custom properties (`MeshPart3d.extras`, Blender's custom properties) mark them too:

	- `-noimp`, or `import: false`: the part isn't created.
	- `-col`, or `collider: true`: the part is drawn, and `createMeshColliders` creates colliders for the marked parts alone.
	- `-colonly`: as `-col`, and the part isn't drawn (`MeshPart3d.visible` is false); `collider: true` with `visible: false`.
	- `-hidden`, Gyre's own, or `visible: false`: the part isn't drawn, and is there to be found by its name (`MeshPart3d.name`): a
	  trigger's volume, a spawn area, a camera's path.
	- `-navmesh`, or `navmesh: true`: the part is the level's walkable area (`MeshPart3d.isNavMesh`). It isn't drawn and doesn't have a
	  mesh collider.

	A node's property is read before its mesh's, so a node's `visible: true` draws a mesh marked `visible: false`. An ending marks the
	part whatever the properties.

	A skinned model is drawn in its file's bind pose until one of its skeleton's members is first read, which includes the skinning in
	the application. A mesh its file places under a bone is drawn at that bone from the frame its file has been read for the bone,
	a frame or two after the skeleton is first read.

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
	``` */
class Model3d extends Node3d {
	/** Creates a model.

		@param modelDataHandle  Optional. The handle of the model's data, from `Resources.loadModelData`. A model without one
			doesn't have parts. */
	public function new(?modelDataHandle:ResourceHandle<ModelData>) {
		super();
		ModelPass.install();
		drawsParts = true;
		if (modelDataHandle != null)
			this.modelDataHandle = modelDataHandle;
	}

	/** Gets or sets the data the model is created from, or `ResourceHandle.none`. When it is set, the parts are created again, and a material or a
		mesh replaced on a part is discarded. Data of the same skeleton, matched by bone name, retains the animation layers, their animations
		playing where they are, the animations added, and the models bound to this one, so an outfit's part is swapped without a
		jump. Data of another skeleton discards them. A model bound to another (`bindSkeleton`) remains bound when its own handle is
		set to data of the same skeleton. The parts exist as soon as the handle is assigned when its data is ready, and once it is
		ready otherwise. */
	public var modelDataHandle(default, set):ResourceHandle<ModelData> = ResourceHandle.none;

	/** Creates a model with one part: a mesh the application generated, drawn with a material. The part retains each.

		@param meshHandle  The mesh's handle, from `Resources.createMeshData`, such as `resources.createMeshData(MeshData.fromPlane(40, 40, 1, 1))`.
		@param materialHandle  Optional. The material's handle, from `Resources.createMaterial3d`. When omitted, a material is created
			with `createMaterial3d`'s defaults, used by this model alone and released with it.
		@return  The model. */
	public static function fromMesh(meshHandle:ResourceHandle<MeshData>, ?materialHandle:ResourceHandle<Material3d>):Model3d {
		var entry = ResourceTable.entryOf(meshHandle.toInt());
		if (entry == null)
			throw 'gyre: Model3d.fromMesh requires a mesh\'s handle, not ResourceHandle.none';
		var model = new Model3d();
		if (materialHandle != null && materialHandle != ResourceHandle.none)
			model.ownParts.push(new MeshPart3d(meshHandle, materialHandle));
		else {
			// A material of the model's own: the part's use is the only one.
			var registry = entry.registry;
			var own:ResourceHandle<Material3d> = new ResourceHandle(registry.createOwned(new Material3d(), m -> (m : Material3d).release()));
			model.ownParts.push(new MeshPart3d(meshHandle, own));
			registry.endUse(own);
		}
		return model;
	}

	/** Gets the model's parts, one for each mesh. The array is the model's own. It is empty until the model's data is ready. */
	public var parts(get, never):Array<MeshPart3d>;

	/** Gets or sets the color the model's surfaces are multiplied by, `0xAARRGGBB`. White by default. With white, the materials are
		drawn as authored. The alpha is multiplied with the opacity of a material whose `blend` is `Alpha` or `Add`. */
	public var tint:Int = 0xffffffff;

	/** Gets or sets a material used for every part in place of the part's own, or `ResourceHandle.none` for each part's own, which is
		the default. The model retains it. */
	public var materialHandle(default, set):ResourceHandle<Material3d> = ResourceHandle.none;

	/** Gets the animation layer posing the whole skeleton, or null when the model doesn't have a skeleton or its data isn't ready. */
	public var base(get, never):AnimationLayer3d;

	/** Gets the animation layers created by `createAnimationLayer`, in the order they are applied, after `base`. The array is the
		model's own. It is changed only through `createAnimationLayer`. */
	public var animationLayers(get, never):Array<AnimationLayer3d>;

	/** Gets the names of the animations that may be played: those of the model's data, then those added, as the data has them. A
		layer also locates an animation by the part after its last `|` (`AnimationLayer3d.play`). The array is the model's own. It is
		changed only by `modelDataHandle` and `addAnimations`. */
	public var animationNames(get, never):Array<String>;

	/** Adds an asset's animations to those this model may play. An animation added earlier under the same name is replaced. They are
		added once the resource is ready, and added again when it is replaced.

		@param animationDataHandle  The animations' handle, from `Resources.loadAnimationData`. Their bones' names are matched to this model's. */
	public function addAnimations(animationDataHandle:ResourceHandle<AnimationData>):Void {
		if (!refused("addAnimations"))
			useSkeleton().addAnimations(animationDataHandle);
	}

	/** Creates an animation layer posing one bone and the bones under it, or every bone, over the animation layers before it. With
		an animation layer created for "Abdomen", an attack is played on the upper body while the legs are posed by `base`.

		@param bone  Optional. The name of the bone the animation layer starts at, or null for every bone. Null by default.
		@return  The animation layer, in the `Stopped` state, or null when the skeleton doesn't contain the bone or the model's data isn't ready. */
	public function createAnimationLayer(?bone:String):AnimationLayer3d {
		return refused("createAnimationLayer") ? null : useSkeleton().createAnimationLayer(bone);
	}

	/** Binds this model to another model's skeleton, so this model is drawn in the other's pose, matched by bone name: a skinned
		mesh by its skin, and a mesh its file places under a bone, such as a sword in a hand, by that bone. The model's own animation
		layers are then ignored. A model bound to itself, or with `null`, is posed by its own animation layers again, as is a model whose owner is disposed.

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

	/** Creates a collider for each bone that moves vertices, a box fitted to the vertices it moves the most, in the bone's own axes, on
		a node that follows the bone (`createBoneNode`): a robot's arm, a character's shin. They follow the model's pose, so a punch
		pushes the bodies in its way. Set `posedInSteps` so the pose they follow is the fixed step's.

		Each is a `Collider3d` as any other, of group 1 and solid: it stops and pushes bodies, and moves those standing on it. For hit
		boxes that bodies pass through, set `isTrigger` to true on each, and its group (`Collider3d.group`) to distinguish them. A body that
		the model is under doesn't meet them, so a character's own colliders don't stop it. Its triangles aren't met, only the boxes.

		@param minSize  Optional. The least size of each box's sides, in the model's units: 0 by default. A side whose vertices lie in
			one plane is a hundredth of the box's largest side at least.
		@return  The colliders, each named for its bone and a child of the bone's node, in the bones' order; empty when the model's
			data isn't ready or doesn't have a skin. */
	public function createBoneColliders(minSize:Float = 0):Array<Collider3d> {
		return refused("createBoneColliders") ? [] : BoneColliders.create(useSkeleton(), minSize);
	}

	/** Creates a collider of the triangles of each part (`MeshShape3d`), placed where the part is drawn at rest, as a child of the
		model, so it moves with it: a level, a building. Each is a `Collider3d` as any other, of group 1 and solid, named for its part's
		node.

		When any part is marked `-col`, `-colonly` or `collider: true` (the model's class states the marks), only those parts have
		colliders. Without a marked part, every part has a collider. A nav mesh (`MeshPart3d.isNavMesh`) doesn't have one. Models created with the same data share the shapes, so each mesh's triangles are read once.

		@return  The colliders, in the parts' order; empty when the model's data isn't ready. */
	public function createMeshColliders():Array<Collider3d> {
		return refused("createMeshColliders") ? [] : MeshColliders.create(this);
	}

	/** Gets or sets a value indicating whether the model's animations advance and pose it in each fixed step, before the bodies move
		that step, rather than once a frame after `Scene.update`. False by default.

		Set it for a model whose bones are followed by colliders (`createBoneColliders`, `createBoneNode`), so the bodies meet them where the pose
		is in that step, and the result doesn't depend on the frame rate. At several steps a frame it is posed at each; at a frame
		without a step it isn't posed. It is drawn between its last two steps' poses, each bone's place blended, as a node moved in the
		fixed steps is. The nodes following its bones are placed at each step, and drawn between their last two steps too.
		`computeBoneWorld` returns the last step's place in `fixedUpdate` and `update`. While the scene is paused it advances only when its mode is `Always`, on the
		real clock's steps, as a body does. A model bound to another's skeleton (`bindSkeleton`) follows that one's pose. */
	public var posedInSteps(default, set):Bool = false;

	function set_posedInSteps(value:Bool):Bool {
		if (refused("posedInSteps"))
			return posedInSteps;
		if (value)
			helix.gyre.collision.PosedSteps.take(this);
		else
			helix.gyre.collision.PosedSteps.release(this);
		return posedInSteps = value;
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

	/** Sets an `instance uniform` of this model's surface shaders for this model alone. Models with the same mesh and material are
		drawn as one instanced draw, whatever their values. A model bound to this one's skeleton (`bindSkeleton`) uses this value too,
		unless it sets its own. A name the shader doesn't declare as an instance uniform is ignored.

		@param name  The instance uniform's name in the shader, a `float`.
		@param value  The value. */
	public function setFloat(name:String, value:Float):Void {
		useValues().set(name, value, 0, 0, 0, 0);
	}

	/** Returns a float set on this model alone (`setFloat`).

		@param name  The instance uniform's name in the shader.
		@return  The value, or 0 for a name that wasn't set on this model. */
	public function getFloat(name:String):Float {
		return values == null ? 0 : values.getFloat(name);
	}

	/** Sets an `instance uniform` of this model's surface shaders for this model alone. Models with the same mesh and material are
		drawn as one instanced draw, whatever their values. A model bound to this one's skeleton (`bindSkeleton`) uses this value too,
		unless it sets its own. A name the shader doesn't declare as an instance uniform is ignored.

		@param name  The instance uniform's name in the shader, a `vec3`.
		@param x  The first component.
		@param y  The second component.
		@param z  The third component. */
	public function setVector(name:String, x:Float, y:Float, z:Float):Void {
		useValues().set(name, x, y, z, 0, 0);
	}

	/** Returns a vector set on this model alone (`setVector`).

		@param name  The instance uniform's name in the shader.
		@param out  Optional. The vector written to. Created when omitted.
		@return  The vector, which is zero for a name that wasn't set on this model. */
	public function getVector(name:String, ?out:Vector3):Vector3 {
		return values == null ? (out == null ? new Vector3() : out.set(0, 0, 0)) : values.getVector(name, out);
	}

	/** Sets an `instance uniform` of this model's surface shaders for this model alone, from a color, which is converted to linear
		light. Models with the same mesh and material are drawn as one instanced draw, whatever their values. A model bound to this one's
		skeleton (`bindSkeleton`) uses this value too, unless it sets its own. A name the shader doesn't declare as an instance uniform
		is ignored.

		@param name  The instance uniform's name in the shader, a `vec4`.
		@param color  The color, `0xAARRGGBB`. */
	public function setColor(name:String, color:Int):Void {
		useValues().setColor(name, color);
	}

	/** Returns a color set on this model alone (`setColor`).

		@param name  The instance uniform's name in the shader.
		@return  The color, `0xAARRGGBB`, or 0 for a name that wasn't set on this model as a color. */
	public function getColor(name:String):Int {
		return values == null ? 0 : values.getColor(name);
	}

	// The values set on this model alone, created by the first one set, which each record of its parts drawn through a surface shader
	// contains for the shader's instance uniforms.
	@:allow(helix.gyre)
	var values:Null<SurfaceValues> = null;

	function useValues():SurfaceValues {
		if (values == null)
			values = new SurfaceValues();
		return values;
	}

	// The parts created from the model's data, or by fromMesh, and the data's parts they were created from and that parts' version.
	final ownParts:Array<MeshPart3d> = [];
	var partsFrom:Null<ModelParts> = null;
	var partsVersion = -1;
	// The data's material of each part as last assigned to the part, by its index: a part whose material is still that one is assigned its mesh's
	// new material when the data is loaded again.
	final partsMaterials:Array<ResourceHandle<Material3d>> = [];

	function get_parts():Array<MeshPart3d> {
		if (modelDataHandle == ResourceHandle.none || disposed)
			return ownParts;
		var from = ModelParts.of(modelDataHandle.resource);
		if (from == partsFrom && (from == null || from.version == partsVersion))
			return ownParts;
		if (from == partsFrom && from.meshHandles.length == ownParts.length) {
			// The data loaded again with as many meshes: each part retained, its meshes replaced in place, and a part whose material the
			// application didn't replace is assigned its mesh's material in the new data.
			partsVersion = from.version;
			for (i in 0...ownParts.length) {
				var part = ownParts[i], material = from.partMaterials[i];
				part.name = from.partName(i);
				part.extras = from.partExtras(i);
				part.isNavMesh = from.isNavMesh(i);
				if (part.materialHandle == partsMaterials[i])
					part.materialHandle = material;
				partsMaterials[i] = material;
			}
			return ownParts;
		}
		endParts();
		partsFrom = from;
		if (from != null) {
			partsVersion = from.version;
			for (i in 0...from.meshHandles.length) {
				var part = new MeshPart3d(from.meshHandles[i], from.partMaterials[i]);
				part.name = from.partName(i);
				part.extras = from.partExtras(i);
				part.isNavMesh = from.isNavMesh(i);
				part.visible = from.isDrawn(i);
				ownParts.push(part);
				partsMaterials.push(from.partMaterials[i]);
			}
		}
		return ownParts;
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
	// as the renderer's hooks. The part's index is posedPart, as hxcpp boxes an integer past 255 passed through a function value.
	static var posedBounds:Null<(model:Model3d, world:Matrix4, box:Aabb3d) -> Bool>;
	static var posedPart:Int;

	function get_base():AnimationLayer3d
		return refused("base") ? null : useSkeleton().base();

	function get_animationLayers():Array<AnimationLayer3d> {
		var skeleton = useSkeleton();
		skeleton.refresh();
		return skeleton.layers;
	}

	function get_animationNames():Array<String> {
		var skeleton = useSkeleton();
		skeleton.refresh();
		return skeleton.animationNames;
	}

	function set_modelDataHandle(value:ResourceHandle<ModelData>):ResourceHandle<ModelData> {
		if (refused("modelDataHandle") || value == modelDataHandle)
			return modelDataHandle;
		Resources.beginObjectUse(value);
		Resources.endObjectUse(modelDataHandle);
		endParts();
		partsFrom = null;
		partsVersion = -1;
		return modelDataHandle = value;
	}

	function set_materialHandle(value:ResourceHandle<Material3d>):ResourceHandle<Material3d> {
		if (refused("materialHandle") || value == materialHandle)
			return materialHandle;
		Resources.beginObjectUse(value);
		Resources.endObjectUse(materialHandle);
		return materialHandle = value;
	}

	// The parts' uses ended, and the parts discarded.
	function endParts():Void {
		for (part in ownParts)
			part.endUses();
		ownParts.resize(0);
		partsMaterials.resize(0);
	}

	override function disposeTree():Void {
		endParts();
		Resources.endObjectUse(modelDataHandle);
		Resources.endObjectUse(materialHandle);
		super.disposeTree();
	}

	override function testRay(world:Matrix4):Void
		helix.gyre.renderer.Pick3d.testModel(this, world);

	override function addBounds(world:Matrix4, box:Aabb3d, depth:Int):Bool {
		var drawn = super.addBounds(world, box, depth);
		var parts = this.parts;
		for (index in 0...parts.length) {
			var part = parts[index];
			var bounds = part.visible ? boundsOf(part.meshHandle) : null;
			if (bounds == null)
				continue;
			if (posing != null && posedBounds != null)
				posedPart = index;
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
		for (corner in 0...8) {
			var x = corner & 1 == 0 ? local.minX : local.maxX,
				y = corner & 2 == 0 ? local.minY : local.maxY,
				z = corner & 4 == 0 ? local.minZ : local.maxZ;
			box.expand(world.m0 * x
				+ world.m4 * y
				+ world.m8 * z
				+ world.m12, world.m1 * x
				+ world.m5 * y
				+ world.m9 * z
				+ world.m13,
				world.m2 * x
				+ world.m6 * y
				+ world.m10 * z
				+ world.m14);
		}
}
