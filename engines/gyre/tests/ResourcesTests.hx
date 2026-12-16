import haxe.io.Bytes;
import helix.geometry.MeshData;
import helix.gyre.ResourceHandle;
import helix.gyre.Resources;
import helix.log.Log;
import helix.log.LogLevel;
import helix.gyre.Application;
import helix.gyre.ApplicationPlatform;
import helix.services.assets.FileSystemSource;
import helix.services.audio.AudioData;
import helix.services.audio.AudioStream;
import helix.services.images.ImageData;
import helix.services.shaders.Shader;

/** Checks Gyre's `Resources` over the services' fakes, in an application over the platform's: each part installed by the first load
	that uses it (the assets by a text, the images by an image, the fonts, the models and the audio by theirs); one handle for each path, valid at once and ready once the services deliver; a
	failed load logged with its path; a BMFont read through the assets and the images without installing the fonts, its pages stacked, a
	missing page and a .fnt without a page failing, an sdf distance field read as a Distance font (the distanceField line and fontgen's sdf line) and an msdf one failing, and a changed .fnt replaced in place; a font for each path and size; a stream for each request; models by extension, a glTF's animations
	and a text's UTF-8; resources created in code (meshes, sounds and surface shaders), retained while their scene runs, until
	`release`, and while an object uses them, and one created before any scene retained until `release`; the materials' creation refused
	until the renderer is built; a released handle's use refused, its slot's next handle apart; a scene change retaining what both scenes request and
	releasing the rest through their services, a load in flight aborted; a changed asset loaded beside the old and swapped at the poll,
	a failed change retaining the old, and a failed asset becoming ready once changed; and `dispose` releasing every resource. */
@:access(helix.gyre)
@:access(helix.services.audio)
class ResourcesTests {
	static var checks = 0;

	static function check(value:Bool, message:String):Void {
		if (!value)
			throw message;
		checks++;
	}

	// Whether a call is refused with an exception.
	static function refused(f:Void->Void):Bool {
		try
			f()
		catch (e:Dynamic)
			return true;
		return false;
	}

	// A rig in one .gltf: an armature above a hip and a knee, a skinned triangle, and an animation "Kick" turning the knee.
	static function rig():String {
		var b = new haxe.io.BytesOutput();
		for (v in [0., 0, 0, 1, 0, 0, 0, 1, 0])
			b.writeFloat(v);
		for (j in [0, 1, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0])
			b.writeByte(j);
		for (w in [.5, .5, 0, 0, 1, 0, 0, 0, .25, .75, 0, 0])
			b.writeFloat(w);
		for (t in [0., 2])
			b.writeFloat(t);
		for (r in [0., 0, 0, 1, 0, 0, 1, 0])
			b.writeFloat(r);
		var document:Dynamic = {
			asset: {version: "2.0"},
			scene: 0,
			scenes: [{nodes: [0]}],
			nodes: ([
				{name: "armature", children: [1, 3]},
				{name: "hip", translation: [0, 1, 0], children: [2]},
				{name: "knee", translation: [0, 1, 0]},
				{name: "body", mesh: 0, skin: 0}
			] : Array<Dynamic>),
			skins: [{joints: [2, 1]}],
			meshes: [
				{primitives: [({attributes: {POSITION: 0, JOINTS_0: 1, WEIGHTS_0: 2}} : Dynamic)]}
			],
			animations: [
				{
					name: "Kick",
					channels: [{sampler: 0, target: {node: 2, path: "rotation"}}],
					samplers: [{input: 3, output: 4}]
				}
			],
			buffers: [
				{byteLength: 136, uri: "data:application/octet-stream;base64," + haxe.crypto.Base64.encode(b.getBytes())}
			],
			bufferViews: ([
				{buffer: 0, byteOffset: 0, byteLength: 36},
				{buffer: 0, byteOffset: 36, byteLength: 12},
				{buffer: 0, byteOffset: 48, byteLength: 48},
				{buffer: 0, byteOffset: 96, byteLength: 8},
				{buffer: 0, byteOffset: 104, byteLength: 32}
			] : Array<Dynamic>),
			accessors: ([
				{
					bufferView: 0,
					componentType: 5126,
					count: 3,
					type: "VEC3"
				},
				{
					bufferView: 1,
					componentType: 5121,
					count: 3,
					type: "VEC4"
				},
				{
					bufferView: 2,
					componentType: 5126,
					count: 3,
					type: "VEC4"
				},
				{
					bufferView: 3,
					componentType: 5126,
					count: 2,
					type: "SCALAR"
				},
				{
					bufferView: 4,
					componentType: 5126,
					count: 2,
					type: "VEC4"
				}
			] : Array<Dynamic>)
		};
		return haxe.Json.stringify(document);
	}

	static function main():Void {
		var files = new FakeFileSystem();
		for (path => text in [
			"hero.png" => "2x2",
			"bad.png" => "junk",
			"late.png" => "1x1",
			"other.png" => "5x5",
			"ui.ttf" => "font",
			"jump.wav" => "jump",
			"music.ogg" => "music",
			"notes.json" => "{}",
			"house.obj" => "v 0 0 0\nv 1 0 0\nv 0 1 0\nf 1 2 3\n",
			"rig.gltf" => rig(),
			// A BMFont of two pages, as FontsTests' fixture: a kerning pair, an invalid-character glyph, a character on each page.
			"fonts/pixel.fnt" =>
			'info face="Pixel" size=8\ncommon lineHeight=10 base=8 scaleW=4 scaleH=4 pages=2\npage id=0 file="pixel_0.png"\npage id=1 file="pixel_1.png"\nkernings count=1\nkerning first=65 second=66 amount=-1\nchars count=3\nchar id=-1 x=0 y=0 width=2 height=3 xoffset=0 yoffset=3 xadvance=3 page=0 chnl=15\nchar id=65 x=0 y=0 width=3 height=4 xoffset=1 yoffset=2 xadvance=4 page=0 chnl=15\nchar id=66 x=1 y=1 width=2 height=2 xoffset=0 yoffset=3 xadvance=3 page=1 chnl=15\n',
			"fonts/pixel_0.png" => "4x4",
			"fonts/pixel_1.png" => "4x4",
			"fonts/torn.fnt" => 'common lineHeight=10 base=8 scaleW=4 scaleH=4 pages=1\npage id=0 file="gone.png"\n',
			"fonts/blank.fnt" => 'common lineHeight=10 base=8 scaleW=4 scaleH=4\n',
			// Distance fields: an sdf at a range of 4, from the distanceField line and fontgen's sdf line, and an msdf one.
			"fonts/sdf.fnt" => 'common lineHeight=10 base=8 scaleW=4 scaleH=4\npage id=0 file="pixel_0.png"\ndistanceField fieldType=sdf distanceRange=4\n',
			"fonts/fontgen.fnt" =>
			'common lineHeight=10 base=8 scaleW=4 scaleH=4\r\npage id=0 file="pixel_0.png"\r\nchars count=0\r\nkernings count=0\r\nsdf mode=sdf size=4',
			"fonts/msdf.fnt" => 'common lineHeight=10 base=8 scaleW=4 scaleH=4\npage id=0 file="pixel_0.png"\ndistanceField fieldType=msdf distanceRange=4\n'
		])
			files.files.set(path, Bytes.ofString(text));
		var text = Bytes.ofString("h\u00E9llo");
		var level = Bytes.alloc(3 + text.length);
		level.set(0, 0xEF);
		level.set(1, 0xBB);
		level.set(2, 0xBF);
		level.blit(3, text, 0, text.length);
		files.files.set("level.txt", level);
		var binary = Bytes.alloc(3);
		binary.set(0, 0x41);
		binary.set(1, 0xFF);
		binary.set(2, 0x41);
		files.files.set("binary.txt", binary);
		var decoder = new FakeImageDecoder();
		var rasterizer = new FakeFontRasterizer();
		var output = new FakeAudio();
		Application.createPlatform = _ -> ({
			window: new FakeWindow(),
			events: new FakeEvents(),
			graphics: new FakeGraphics(),
			system: new FakeSystem(),
			polled: [files],
			output: output,
			audioDecoder: output,
			imageDecoder: decoder,
			rasterizer: rasterizer,
			sources: [new FileSystemSource(files)]
		} : ApplicationPlatform);
		var app = new Application({title: "Resources", designWidth: 320, designHeight: 180});
		var resources = app.resources;
		check(app.installedAssets == null && app.installedImages == null && app.installedAudio == null,
			"an application doesn't install any part before a load");
		function pump()
			for (_ in 0...8)
				app.pollServices();
		var warnings:Array<String> = [];
		Log.listen((level, line) -> if (level == LogLevel.Warning) warnings.push(line));
		var released:Array<{handle:Int, resource:Null<Any>}> = [];
		resources.releaseListeners.push((handle, resource) -> released.push({handle: handle.toInt(), resource: resource}));
		var replaced:Array<{handle:Int, old:Null<Any>}> = [];
		resources.replaceListeners.push((handle, old) -> replaced.push({handle: handle.toInt(), old: old}));

		// Before any scene's requests: retained while the application runs.
		var notes = resources.loadTextData("notes.json");
		var early = MeshData.fromBox(2, 2, 2);
		var earlyHandle = resources.createMeshData(early);
		check(app.installedAssets != null && app.installedImages == null, "a text installs the assets alone");

		var first = resources.beginSceneRequests();
		var hero = resources.loadImageData("hero.png");
		check(app.installedImages != null && app.installedFonts == null && app.installedModels == null && app.installedAudio == null,
			"an image installs the images alone");
		check(hero.toInt() != 0, "a handle isn't 0");
		check(resources.loadImageData("hero.png") == hero, "a second request for the same path returns the same handle");
		check(!hero.ready && !hero.failed && hero.resource == null, "a handle is valid at once, not ready and without data");
		check(resources.pendingCount == 2, "the text and the image are pending, counted once each");
		var none:ResourceHandle<ImageData> = ResourceHandle.none;
		check(none.toInt() == 0 && !none.ready && !none.failed && none.resource == null, "ResourceHandle.none doesn't refer to any resource");
		pump();
		check(hero.ready && !hero.failed && hero.resource.width == 2, "ready once the services deliver");
		check(notes.ready && notes.resource.text == "{}", "a text read");
		check(resources.pendingCount == 0, "the count is 0 once both are delivered");

		// A failed load.
		var bad = resources.loadImageData("bad.png");
		var missing = resources.loadAudioData("missing.wav");
		pump();
		check(bad.failed && !bad.ready && bad.resource == null, "a failed load is failed, without data");
		check(missing.failed, "a missing asset fails");
		check(warnings.filter(w -> w.indexOf("bad.png") >= 0).length == 1, "the failure is logged with the path");
		check(warnings.filter(w -> w.indexOf("missing.wav") >= 0).length == 1, "a missing asset is logged with the path");
		check(resources.pendingCount == 0, "a failed load isn't pending");

		// A font baked into a BMFont, read without the rasterizer.
		var pixel = resources.loadBmFontData("fonts/pixel.fnt");
		check(app.installedImages != null && app.installedFonts == null, "a BMFont installs the assets and the images, not the fonts");
		check(resources.loadBmFontData("fonts/pixel.fnt") == pixel, "a second request for the same .fnt returns the same handle");
		check(!pixel.ready && resources.pendingCount == 1, "a BMFont is pending until its pages are decoded");
		var torn = resources.loadBmFontData("fonts/torn.fnt");
		var blank = resources.loadBmFontData("fonts/blank.fnt");
		var sdf = resources.loadBmFontData("fonts/sdf.fnt"),
			fontgen = resources.loadBmFontData("fonts/fontgen.fnt"),
			msdf = resources.loadBmFontData("fonts/msdf.fnt");
		pump();
		check(sdf.ready && sdf.resource.kind == Distance, "a BMFont with an sdf distance field of range 4 is a Distance font");
		check(fontgen.ready && fontgen.resource.kind == Distance, "a BMFont with fontgen's sdf line of mode sdf and size 4 is a Distance font");
		check(msdf.failed && warnings.filter(w -> w.indexOf("fonts/msdf.fnt") >= 0 && w.indexOf("msdf") >= 0).length == 1,
			"an msdf distance field fails, logged with its path and its type");
		check(pixel.ready && pixel.resource.atlas.width == 4 && pixel.resource.atlas.height == 8, "a BMFont's two pages stacked onto one atlas");
		var b = pixel.resource.getGlyph(66);
		check(b.x == 1 && b.y == 5 && b.offsetY == -5 && b.advance == 3, "a character on the second page: below the first, offset from the baseline");
		check(pixel.resource.size == 10 && pixel.resource.ascent == 8 && pixel.resource.descent == -2, "its size its line height, its ascent its base");
		check(pixel.resource.kind == Coverage && pixel.resource.getKerning(65, 66) == -1 && pixel.resource.notdef.advance == 3,
			"its kerning pairs and its invalid-character glyph");
		check(torn.failed
			&& warnings.filter(w -> w.indexOf("gone.png") >= 0).length == 1, "a missing page fails the font, logged with the page's path");
		check(blank.failed
			&& warnings.filter(w -> w.indexOf("fonts/blank.fnt") >= 0).length == 1, "a .fnt without a page fails, logged with its path");
		check(app.installedFonts == null && resources.pendingCount == 0, "the fonts remain uninstalled");

		// A font for each path and size.
		var small = resources.loadFontData("ui.ttf", 16);
		check(app.installedFonts != null && app.installedModels == null, "a font installs the fonts");
		var large = resources.loadFontData("ui.ttf", 24);
		check(resources.loadFontData("ui.ttf", 16) == small, "the same path and size share a handle");
		check(small != large, "another size is another resource");
		pump();
		check(small.ready && small.resource.size == 16 && large.resource.size == 24, "each font rasterized at its size");
		check(small.resource.getGlyph("A".code) != null
			&& small.resource.getGlyph(0xE9) != null, "printable ASCII and Latin-1 rasterized");

		// A stream for each request; sound data shared.
		var music = resources.loadAudioStream("music.ogg");
		check(app.installedAudio != null && app.installedModels == null, "a stream installs the audio");
		var again = resources.loadAudioStream("music.ogg");
		var jump = resources.loadAudioData("jump.wav");
		check(music != again, "each stream request is its own resource");
		check(resources.loadAudioData("jump.wav") == jump, "sound data is shared");
		pump();
		check(music.ready && again.ready && music.resource != again.resource, "two streams opened");
		check(jump.ready && jump.resource.path == "jump.wav", "sound data decoded");

		// Text, models and animations.
		var levelText = resources.loadTextData("level.txt");
		var junk = resources.loadTextData("binary.txt");
		var house = resources.loadModelData("house.obj");
		check(app.installedModels != null, "a model installs the models");
		var rigged = resources.loadModelData("rig.gltf");
		var kicks = resources.loadAnimationData("rig.gltf");
		check(refused(() -> resources.loadModelData("house.fbx")), "a model of another extension is refused");
		check(refused(() -> resources.loadAnimationData("house.obj")), "animations are read from glTF alone");
		pump();
		check(levelText.ready && levelText.resource.text == "h\u00E9llo", "a text decoded as UTF-8, its byte-order mark skipped");
		check(junk.failed && warnings.filter(w -> w.indexOf("binary.txt") >= 0).length == 1, "bytes that aren't UTF-8 fail the load");
		check(house.ready && house.resource.meshes.length == 1, "an OBJ model read");
		check(rigged.ready && rigged.resource.skeleton != null, "a glTF model read");
		check(kicks.ready
			&& kicks.resource.animations.length == 1
			&& kicks.resource.animations[0].name == "Kick", "a glTF's animations read");
		check(kicks.toInt() != rigged.toInt(), "a file's animations and its model are resources apart");

		// Resources created in code.
		var sphere = MeshData.fromSphere(1, 8, 6);
		var mesh = resources.createMeshData(sphere);
		check(mesh.ready && mesh.resource == sphere, "a created resource is ready at once");
		check(resources.createMeshData(sphere) == mesh, "the same mesh returns the same handle");
		check(refused(() -> resources.release(hero)), "release refuses a loaded resource's handle");
		resources.release(mesh);
		check(refused(() -> mesh.ready), "a released resource's handle is refused");
		check(released.length == 1
			&& released[0].handle == mesh.toInt()
			&& (released[0].resource : MeshData) == sphere, "the release listeners are called");
		check(refused(() -> resources.release(mesh)), "a released handle is refused by release");
		var box = MeshData.fromBox(1, 1, 1);
		var boxHandle = resources.createMeshData(box);
		check(boxHandle.toInt() != mesh.toInt(), "the slot's next handle isn't the released one");
		check(refused(() -> mesh.resource), "the released handle remains refused once its slot is reused");
		resources.beginUse(boxHandle);
		resources.release(boxHandle);
		check(boxHandle.ready, "a created resource an object uses is retained after release");
		check(refused(() -> resources.release(boxHandle)), "a second release is refused");
		check(!refused(() -> boxHandle.ready), "a release refused leaves the resource retained");
		resources.endUse(boxHandle);
		check(refused(() -> boxHandle.ready), "released once the object stops using it");
		check(refused(() -> resources.endUse(hero)), "endUse without beginUse is refused");
		var clipHandle = resources.createAudioData(Bytes.alloc(16), 1);
		var clip = clipHandle.resource;
		check(clipHandle.ready && clip.channelCount == 1, "a sound created from samples is ready at once");
		var another = resources.createAudioData(Bytes.alloc(16), 1);
		check(another != clipHandle, "each call creates another sound");
		resources.release(another);
		resources.release(clipHandle);
		check(clip.unloaded, "created sound data is unloaded through the audio once released");
		var flash:Shader = helix.gyre.Material3d.compileSurface("shaders/flash.glsl");
		var flashHandle = resources.createShader(flash);
		check(flashHandle.ready && flashHandle.resource == flash, "a surface shader is ready at once");
		check(resources.createShader(flash) == flashHandle, "the same shader returns the same handle");
		check(refused(() -> resources.createShader(Type.createEmptyInstance(Shader))), "a shader that isn't a surface shader is refused");
		var flashing = resources.createMaterial3d(flashHandle);
		check(flashing.ready && flashing.resource.shaderHandle == flashHandle, "a material with a surface shader is ready at once");
		check(resources.createMaterial3d().ready, "a material without a shader is ready at once");
		var kept = MeshData.fromPlane(1, 1, 1, 1);
		var keptHandle = resources.createMeshData(kept);
		var dropped = MeshData.fromPlane(2, 2, 1, 1);
		var droppedHandle = resources.createMeshData(dropped);

		// A scene change: the next scene's requests, then the first's end.
		resources.beginUse(house);
		var heroImage = hero.resource;
		var second = resources.beginSceneRequests();
		check(resources.loadImageData("hero.png") == hero
			&& hero.ready
			&& hero.resource == heroImage, "a resource both scenes request isn't loaded again");
		check(resources.createMeshData(kept) == keptHandle, "a mesh created again by the next scene returns the same handle");
		check(resources.pendingCount == 0, "it isn't pending");
		released.resize(0);
		resources.endSceneRequests(first);
		check(hero.ready, "a resource the next scene requested is retained");
		check(house.ready, "a resource an object uses is retained");
		check(notes.ready, "a resource requested before any scene is retained");
		check(refused(() -> jump.ready) && refused(() -> music.ready) && refused(() -> kicks.ready) && refused(() -> pixel.ready),
			"the first scene's other resources are released");
		check(keptHandle.ready, "a resource both scenes create is retained");
		check(refused(() -> droppedHandle.ready) && refused(() -> flashHandle.ready), "the first scene's created resources are released with it");
		check(released.filter(r -> r.handle == droppedHandle.toInt()).length == 1, "the release listeners are called for a created resource");
		check(earlyHandle.ready, "a resource created before any scene is retained");
		check(released.filter(r -> r.handle == jump.toInt()).length == 1, "the release listeners are called for each");
		check((released.filter(r -> r.handle == jump.toInt())[0].resource : AudioData).unloaded, "sound data is unloaded through the audio");
		check((released.filter(r -> r.handle == music.toInt())[0].resource : AudioStream).unloaded, "a stream is unloaded through the audio");
		var jumpAgain = resources.loadAudioData("jump.wav");
		check(jumpAgain != jump && !jumpAgain.ready && resources.pendingCount == 1, "a released path requested again loads again");
		pump();
		check(jumpAgain.ready, "and is ready once delivered");
		resources.endUse(house);
		check(refused(() -> house.ready), "released once the object stops using it");
		var third = resources.beginSceneRequests();
		var late = resources.loadImageData("late.png");
		resources.endSceneRequests(third);
		check(refused(() -> late.ready) && resources.pendingCount == 0, "a load in flight is aborted when it is released");
		pump();
		check(refused(() -> resources.endSceneRequests(third)), "a scene's requests end once");

		// A changed asset loaded again, swapped at the poll.
		files.files.set("hero.png", Bytes.ofString("3x3"));
		app.assets.notifyChanged("hero.png");
		pump();
		check(hero.resource.width == 2, "the old data remains until the poll");
		resources.poll();
		check(hero.resource.width == 3 && hero.ready, "the handle refers to the new data after the poll");
		check(replaced.length == 1
			&& replaced[0].handle == hero.toInt()
			&& (replaced[0].old : ImageData).width == 2, "the replace listeners are called");
		files.files.set("hero.png", Bytes.ofString("junk"));
		app.assets.notifyChanged("hero.png");
		pump();
		resources.poll();
		check(hero.resource.width == 3 && hero.ready && !hero.failed, "a failed change retains the old data");
		check(warnings.filter(w -> w.indexOf("hero.png") >= 0 && w.indexOf("retains") >= 0).length == 1, "a failed change is logged with the path");
		var broken = resources.loadImageData("bad.png");
		pump();
		check(broken.failed, "a failed asset");
		files.files.set("bad.png", Bytes.ofString("4x4"));
		app.assets.notifyChanged("bad.png");
		pump();
		resources.poll();
		check(broken.ready && !broken.failed && broken.resource.width == 4, "a failed asset becomes ready once changed");
		var title = resources.loadBmFontData("fonts/pixel.fnt");
		pump();
		var titleFont = title.resource;
		files.files.set("fonts/pixel.fnt",
			Bytes.ofString('common lineHeight=12 base=9 scaleW=4 scaleH=4 pages=1\npage id=0 file="pixel_0.png"\nchar id=65 x=0 y=0 width=3 height=4 xoffset=1 yoffset=2 xadvance=4 page=0\n'));
		app.assets.notifyChanged("fonts/pixel.fnt");
		pump();
		check(title.resource == titleFont, "a changed BMFont retains its data until the poll");
		replaced.resize(0);
		resources.poll();
		check(title.ready && title.resource.size == 12 && title.resource.atlas.height == 4, "a changed BMFont is read again and replaced in place");
		check(replaced.length == 1 && replaced[0].old == (titleFont : Any), "the replace listeners are called with the old font");
		files.files.set("level.txt", Bytes.ofString("again"));
		app.assets.notifyChanged("level.txt");
		pump();
		resources.poll();
		check(refused(() -> levelText.ready), "a released resource isn't loaded again");

		resources.release(earlyHandle);
		check(refused(() -> earlyHandle.ready), "release ends the application's use of a resource created before any scene");

		// The application ends.
		released.resize(0);
		resources.dispose();
		check(refused(() -> hero.ready) && refused(() -> notes.ready) && refused(() -> jumpAgain.ready), "dispose releases every resource");
		check(refused(() -> keptHandle.ready), "dispose releases a created resource");
		check(released.length == 6, "the release listeners are called for each");

		var report = haxe.Json.stringify({passed: true, checks: checks});
		#if js
		js.Syntax.code("console.log({0})", report);
		#else
		Sys.println(report);
		#end
	}
}
