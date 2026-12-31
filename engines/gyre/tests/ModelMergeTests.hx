import helix.geometry.Bone3d;
import helix.geometry.MeshData;
import helix.geometry.Skeleton3d;
import helix.geometry.Skin3d;
import helix.gyre.Material3d;
import helix.gyre.Model3d;
import helix.gyre.ModelSkeleton;
import helix.gyre.ResourceHandle;
import helix.gyre.ResourceTable;
import helix.gyre.renderer.ModelPass;
import helix.math.Matrix4;
import helix.math.Transform3d;
import helix.services.models.ModelData;

/** Checks `Model3d.fromModels` over the platform's fakes and a stand-in GPU: a character's pieces merged on a skeleton, posed as the
	pieces bound to it are, vertex by vertex, a mesh under a bone included; bones of other indices matched by name, a bone the skeleton
	doesn't have, and a skeleton bound elsewhere; models without a skeleton placed by their transforms; the materials that merge and those
	that don't, the colors and the tints; the marks and the colliders; a merge that waits for its files, one that fails, and one disposed
	while it waits; the draws; and the pieces' data released. The files are `SkinnedFiles`'. */
@:access(helix.gyre)
@:access(SkinningTests)
class ModelMergeTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	static function near(a:Float, b:Float, tolerance = 1e-4):Bool
		return Math.abs(a - b) <= tolerance;

	// Every drawn mesh's vertices as posed, in the model's space, in order.
	static function posed(model:Model3d):Array<Float> {
		var skeleton:ModelSkeleton = model.useSkeleton();
		skeleton.refresh();
		var points = [];
		for (i => mesh in model.meshes) {
			var data = mesh.meshHandle.resource, skin = skeleton.skinOf(i);
			var placed = skin >= 0 ? null : skeleton.placePart(i, new Matrix4());
			var moved = skin >= 0 ? data.computeSkinned(skeleton.computeSkin(skin)) : placed == null ? data : data.transform(placed);
			points = points.concat(moved.positions);
		}
		return points;
	}

	static function same(a:Array<Float>, b:Array<Float>):Bool {
		if (a.length != b.length)
			return false;
		for (i in 0...a.length)
			if (!near(a[i], b[i], 1e-3))
				return false;
		return true;
	}

	static function box(color:Int, x:Float, ?change:Material3d->Void):Model3d {
		var resources = SkinningTests.app.resources;
		var material = resources.createMaterial3d();
		material.resource.color = color;
		if (change != null)
			change(material.resource);
		var model = Model3d.fromMesh(resources.createMeshData(MeshData.fromBox(1, 1, 1)), material);
		model.transform.position.set(x, 0, 0);
		return model;
	}

	// A vertex's color as drawn: the material's times the vertex's, in linear light.
	static function drawnColor(model:Model3d, mesh:Int, vertex:Int):Array<Float> {
		var part = model.meshes[mesh];
		var color = part.materialHandle.resource.color,
			colors = part.meshHandle.resource.colors;
		return [
			for (k in 0...3)
				ModelPass.linear((color >> (16 - k * 8)) & 0xff) * (colors == null ? 1 : colors[vertex * 4 + k])
		];
	}

	static function isColor(found:Array<Float>, color:Int):Bool {
		for (k in 0...3)
			if (!near(found[k], ModelPass.linear((color >> (16 - k * 8)) & 0xff), 1e-3))
				return false;
		return true;
	}

	static function character():Void {
		var scene = SkinningTests.started();
		var warden = new Model3d(SkinningTests.data("warden.gltf")),
			outfit = new Model3d(SkinningTests.data("outfit.gltf")),
			shifted = new Model3d(SkinningTests.data("other.gltf"));
		check(warden.modelHandle.resource.meshBoneIndices.join(",") == "2,-1", "a mesh under a bone names it, and a skinned one doesn't");
		var hero = Model3d.fromModels([warden, outfit, shifted], warden);
		check(hero.modelHandle.ready && hero.meshes.length == 1, 'pieces whose materials are alike are one mesh at once (${hero.meshes.length})');
		check(hero.meshes[0].meshHandle.resource.vertexCount == 4 + 3 + 4 + 4, "with every piece's vertices, the sword's included");
		check(hero.animations.animationNames.join(",") == "Wave,Lift", "the skeleton's animations are the merged model's");
		for (model in [warden, outfit, shifted, hero])
			scene.world.root.add(model).transform.position.set(0, 0, -5);
		// The last has a bone the skeleton doesn't, so it can't be bound to it: its mesh is the outfit's, its bones' indices
		// others.
		check(outfit.bindSkeleton(warden) && !shifted.bindSkeleton(warden), "a piece is bound to the skeleton to compare");
		for (name in ["Wave", "Lift"]) {
			warden.animator.base.play(name, 0);
			hero.animator.base.play(name, 0);
			for (_ in 0...3) {
				SkinningTests.frame(.2);
				check(same(posed(hero), posed(warden).concat(posed(outfit)).concat(posed(outfit))), 'the merged model in $name is posed as its pieces are');
			}
		}
		for (model in [warden, outfit, shifted])
			model.visible = false;
		var draws = SkinningTests.drawn();
		check(draws.length == 1 && SkinningTests.skinned(draws[0]), 'it is one skinned draw (${draws.length})');
		var twin = scene.world.root.add(new Model3d(hero.modelHandle));
		twin.transform.position.set(1, 0, -5);
		twin.animator.base.play("Lift", 0);
		draws = SkinningTests.drawn();
		check(draws.length == 1 && draws[0].instanceCount == 2, "a second model of its data is another instance of that draw");
	}

	// A skeleton of one bone, Root, at rest at a height, and a skin that binds it there.
	static function stump(height:Float):Model3d {
		var rest = new Transform3d();
		rest.position.set(0, height, 0);
		var bind = Matrix4.fromTranslation(0, -height, 0);
		var data = @:privateAccess new ModelData("", [], [], [], [], [], [], [], [], [], [], [], new Skeleton3d([new Bone3d("Root", -1, rest)]),
			[new Skin3d("", [0], [bind])], [], [], []);
		var resources = SkinningTests.app.resources;
		helix.gyre.ModelParts.registerMerged(resources, data, []);
		return new Model3d(new ResourceHandle(resources.create(data, _ -> {})));
	}

	static function otherSkeletons():Void {
		SkinningTests.started();
		var warden = new Model3d(SkinningTests.data("warden.gltf"));
		var rest = posed(warden);
		var hero = Model3d.fromModels([warden], stump(0));
		check(hero.meshes.length == 1 && hero.skeleton.bones.length == 1, "the merged model has the skeleton passed, not its piece's");
		check(same(posed(hero), rest), "a vertex of a bone it doesn't have follows that bone's parent, where it was at rest");
		var raised = [for (i => v in rest) i % 3 == 1 ? v + .5 : v];
		check(same(posed(Model3d.fromModels([warden], stump(.5))), raised), "bound where the skeleton is bound, the vertices follow its bone's place");
		var prop = box(0xffffffff, 2);
		var both = Model3d.fromModels([warden, prop], stump(0));
		check(both.meshes.length == 2, "a model without bones isn't merged with those that follow them");
		check(near(both.meshes[1].meshHandle.resource.computeBounds().minX, 1.5), "and is placed by its transform");
		// Relative to the skeleton's model, whose transform the merged model has.
		var owner = stump(0);
		owner.transform.position.set(2, 0, 0);
		both = Model3d.fromModels([prop], owner);
		check(near(both.transform.position.x, 2) && near(both.meshes[0].meshHandle.resource.computeBounds().minX, -.5),
			"the merged model has the skeleton's model's transform");
	}

	static function props():Void {
		SkinningTests.started();
		var red = box(0xffc04020, -2), blue = box(0xff102040, 2);
		blue.transform.scale.set(2, 2, 2);
		blue.tint = 0xff808080;
		var town = Model3d.fromModels([red, blue]);
		check(town.meshes.length == 1 && town.modelHandle.resource.skeleton == null, "models that differ in color are one mesh");
		var bounds = town.computeBounds();
		check(near(bounds.minX, -2.5) && near(bounds.maxX, 3) && near(bounds.maxY, 1), "each placed and scaled by its transform");
		check(isColor(drawnColor(town, 0, 0), 0xffc04020), "the first's color");
		var tinted = drawnColor(town, 0, 24);
		check(near(tinted[2], ModelPass.linear(0x40) * ModelPass.linear(0x80), 1e-3), "the second's, times its tint");
		check(red.meshes[0].meshHandle.resource.colors == null && red.materialHandle == ResourceHandle.none, "the models aren't changed");
		var alone = Model3d.fromModels([box(0xff102040, 0), box(0xff102040, 1)]);
		check(alone.meshes[0].meshHandle.resource.colors == null && alone.meshes[0].materialHandle.resource.color == 0xff102040,
			"one color stays the material's");
		// What leaves a mesh separate.
		var changes:Array<Material3d->Void> = [
			m -> m.roughness = .5,
			m -> m.metallic = 1,
			m -> m.emissive = 0xffff0000,
			m -> m.emissiveIntensity = 2,
			m -> m.lit = false,
			m -> m.blend = Alpha,
			m -> m.normalImageHandle = SkinningTests.app.resources.createImageData(helix.services.images.ImageData.filled(1, 1, 0xff8080ff)),
			m -> m.occlusionStrength = .5,
			m -> m.emissiveImageHandle = SkinningTests.app.resources.createImageData(helix.services.images.ImageData.filled(1, 1, 0xffffffff))
		];
		for (i => change in changes)
			check(Model3d.fromModels([box(0xffffffff, 0), box(0xffffffff, 1, change)]).meshes.length == 2, 'a material that differs in more than color ($i)');
		var same = Model3d.fromModels([
			box(0xffffffff, 0, m -> m.roughness = .5),
			box(0xffffffff, 1),
			box(0xffff0000, 2, m -> m.roughness = .5)
		]);
		check(same.meshes.length == 2 && same.meshes[0].meshHandle.resource.vertexCount == 48, "those alike merge past one that isn't");
		var hidden = box(0xffffffff, 1);
		hidden.meshes[0].visible = false;
		check(Model3d.fromModels([box(0xffffffff, 0), hidden]).meshes[0].meshHandle.resource.vertexCount == 24, "a mesh the application hid isn't included");
		var painted = box(0xffffffff, 0);
		var material = SkinningTests.app.resources.createMaterial3d();
		material.resource.color = 0xff00ff00;
		painted.materialHandle = material;
		check(isColor(drawnColor(Model3d.fromModels([painted]), 0, 0), 0xff00ff00), "a model's material in place of its meshes' is the one read");
		check(Model3d.fromModels([]).meshes.length == 0, "an empty list is an empty model");
		check(town.createMeshColliders().length == 1, "a merged mesh has a collider");
	}

	static function bindPose():Void {
		SkinningTests.started();
		var warden = new Model3d(SkinningTests.data("warden.gltf"));
		warden.transform.position.set(3, 0, 0);
		var statue = Model3d.fromModels([warden]);
		var data = statue.modelHandle.resource;
		check(statue.meshes.length == 1 && data.skins.length == 0 && data.meshes[0].jointIndices == null,
			"without a skeleton, a model is merged in its bind pose");
		check(near(statue.computeBounds().minX, 3) && near(statue.computeBounds().maxY, 2), "placed by its transform");
	}

	static function waiting():Void {
		SkinningTests.started();
		var resources = SkinningTests.app.resources;
		SkinningTests.files.files.set("late.gltf", haxe.io.Bytes.ofString(SkinnedFiles.model()));
		var late = new Model3d(resources.loadModelData("late.gltf"));
		var hero = Model3d.fromModels([late, new Model3d(SkinningTests.data("outfit.gltf"))], late);
		late.dispose();
		check(!hero.modelHandle.ready && hero.meshes.length == 0 && hero.animator.base == null, "a merge waits for its files, without any meshes");
		for (_ in 0...6)
			SkinningTests.frame();
		check(hero.modelHandle.ready && hero.meshes.length == 1 && hero.animator.base.play("Wave"), "then it is there, after its pieces are disposed");
		check(resources.waiting.length == 0, "and doesn't wait any longer");
		hero = Model3d.fromModels([new Model3d(resources.loadModelData("missing.gltf"))]);
		for (_ in 0...6)
			SkinningTests.frame();
		check(hero.modelHandle.failed && hero.meshes.length == 0 && resources.waiting.length == 0, "it fails with a file that can't be read");
		SkinningTests.files.files.set("later.gltf", haxe.io.Bytes.ofString(SkinnedFiles.model()));
		hero = Model3d.fromModels([new Model3d(resources.loadModelData("later.gltf"))]);
		var pending = resources.pendingCount;
		hero.dispose();
		check(resources.waiting.length == 0 && resources.pendingCount == pending - 1, "disposed while it waits, it stops");
		for (_ in 0...6)
			SkinningTests.frame();
		var refused = try {
			Model3d.fromModels([hero]);
			false;
		} catch (e:String)
			true;
		check(refused, "a disposed model is refused");
	}

	static function releases():Void {
		SkinningTests.started();
		var resources = SkinningTests.app.resources;
		var red = box(0xffff0000, 0), blue = box(0xff0000ff, 1);
		var before = resources.entries.length,
			uses = ResourceTable.entryOf(red.meshes[0].meshHandle.toInt()).uses;
		var town = Model3d.fromModels([red, blue]);
		check(ResourceTable.entryOf(red.meshes[0].meshHandle.toInt()).uses == uses, "the pieces' data isn't retained once merged");
		check(resources.entries.length == before + 3, "the merged data, its mesh and its material are resources");
		town.dispose();
		check(resources.entries.length == before, "released with the model");
		check(resources.pendingCount == 0, "a merge that was ready at once isn't counted as pending once more as it is released");
	}

	static function main():Void {
		for (test in [character, otherSkeletons, props, bindPose, waiting, releases])
			test();
		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
