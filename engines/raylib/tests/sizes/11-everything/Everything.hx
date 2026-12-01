#if macro
import haxe.macro.Context;
import haxe.macro.Expr;
import haxe.macro.Type;
#end

/** Writes, as the application builds, a call to every function of `helix.raylib.Raylib`, `Raymath`, `Rlgl`, `Raygui` and
	`helix.raylib.extras` an application can call, read from the compiler's types of them, so the size ladder's last rung links all of
	helix-raylib. Each argument is `Everything.value` and each result is stored in `Everything.result`, both without a type, so what a
	call is provided or returns isn't known as the application builds and isn't folded away. The functions that refuse to compile (a
	section's `@:unsupported` or `@:unimplemented`) are omitted; the macro functions that wait (`LoadSound`) are called as the others
	are; those that choose a reader by a constant file name (DECISIONS 29) are called by hand in `Main`, once for each reader, and named
	in `BY_HAND`, so any other macro function added to helix-raylib and not called fails the build here. A build step (`BUILD_STEPS`) is
	omitted. It executes as a `--macro`, not in an application. */
class Everything {
	/** What every generated call is provided: unknown as the application builds. */
	public static var value:Dynamic = null;

	/** Where every generated call's result is stored, so the results aren't discarded as unused. */
	public static var result:Dynamic = null;

	#if macro
	/** The facades whose functions are called. */
	static final FACADES = [
		"helix.raylib.Raylib",
		"helix.raylib.Raymath",
		"helix.raylib.Rlgl",
		"helix.raylib.Raygui",
		"helix.raylib.Raylib6",
		"helix.raylib.extras.Models",
		"helix.raylib.extras.Lighting",
		"helix.raylib.extras.Materials",
		"helix.raylib.extras.VirtualGamepad",
		"helix.raylib.extras.Device",
		"helix.raylib.extras.GuiSkins",
		"helix.raylib.extras.Debug",
		"helix.raylib.extras.Sprites",
		"helix.raylib.extras.Particles",
		"helix.raylib.extras.Textures"
	];

	/** raylib's modules in helix-raylib, whose functions include the refusals' metadata. */
	static final SECTIONS = [
		"RAudio",
		"RAudioAsync",
		"RCore",
		"RDebug",
		"RDevice",
		"RFilesAsync",
		"RGui",
		"RGuiAsync",
		"RGuiControls",
		"RGuiSkins",
		"RLighting",
		"RLights",
		"RMaterials",
		"RMath",
		"RModels",
		"RModelsAsync",
		"RModelsPosed",
		"RModelsMerged",
		"RParticles",
		"RRenderTextureFit",
		"RRlgl",
		"RShapes",
		"RSprites",
		"RText",
		"RTextAsync",
		"RTextureAtlases",
		"RTextureDraws",
		"RTextureFills",
		"RTextures",
		"RTexturesAsync",
		"RVirtualGamepad",
		"RWindowAsync"
	];

	/** The section metadata that causes a function to refuse to compile. */
	static final REFUSALS = [":unsupported", ":unimplemented"];

	/** The macro functions a build executes as a `--macro`, which an application doesn't call. */
	static final BUILD_STEPS = ["CompileShaderFile"];

	/** The macro functions Main calls by hand, with a constant name of each extension their readers are chosen by. */
	static final BY_HAND = [
		"LoadModelAsync",
		"LoadImageAsync",
		"LoadImageFromMemoryAsync",
		"LoadTextureAsync",
		"EndDrawing",
		"LoadFontAsync",
		"LoadImageAnimAsync",
		"LoadImageAnimFromMemoryAsync",
		"LoadWaveAsync",
		"LoadWaveFromMemoryAsync",
		"LoadAutomationEventList",
		"LoadTextureAtlasAsync"
	];
	#end

	/** Returns a call to every function the facades have that an application can call and Main doesn't call by hand. With `-D
		everything-count`, prints how many it calls and how many refuse.

		@return  The calls, a block. */
	public static macro function calls():Expr {
		var refused = new Map<String, Bool>();
		for (section in SECTIONS)
			switch Context.getType('helix.raylib.modules.$section') {
				case TInst(_.get() => c, _):
					for (f in c.statics.get())
						if (Lambda.exists(REFUSALS, m -> f.meta.has(m)))
							refused[f.name] = true;
				case _:
			}
		var calls:Array<Expr> = [], counts:Array<String> = [], refusedCount = 0, byHand = 0;
		for (facade in FACADES) {
			var called = 0;
			switch Context.getType(facade) {
				case TInst(_.get() => c, _):
					for (f in c.statics.get()) {
						if (!f.isPublic)
							continue;
						switch f.kind {
							case FMethod(MethMacro):
								if (refused.exists(f.name)) refusedCount++; else if (BY_HAND.contains(f.name)) byHand++; else
									if (!BUILD_STEPS.contains(f.name)) {
									calls.push(waitingCall(facade, f));
									called++;
								}
							case FMethod(_):
								calls.push(call(facade, f));
								called++;
							case _:
						}
					}
				case _:
					Context.error('Everything: $facade is not a class', Context.currentPos());
			}
			counts.push('$facade $called');
		}
		if (Context.defined("everything-count"))
			Sys.println('Everything: ${counts.join(", ")} called; $byHand macro functions by hand in Main; $refusedCount refuse to compile');
		return macro $b{calls};
	}

	#if macro
	// A call to a facade's function with every argument Everything.value (a rest argument provided without values), its result stored.
	static function call(facade:String, f:ClassField):Expr {
		var path = facade.split(".").concat([f.name]);
		return switch Context.follow(f.type) {
			case TFun(args, ret):
				var values = [
					for (a in args)
						if (!isRest(a.t)) macro Everything.value
				];
				var e = macro $p{path}($a{values});
				isVoid(ret) ? e : macro Everything.result = $e;
			case _:
				Context.error('Everything: $facade.${f.name} is not a function', Context.currentPos());
		}
	}

	// A call to a facade's macro function that waits: one whose arguments and result have the types of their values (`ExprOf`).
	static function waitingCall(facade:String, f:ClassField):Expr {
		function isExpr(t:Type):Bool
			return StringTools.contains(haxe.macro.TypeTools.toString(t), "haxe.macro.Expr");
		return switch f.type {
			case TFun(args, ret) if (!isExpr(ret) && !Lambda.exists(args, a -> isExpr(a.t))):
				call(facade, f);
			case _:
				Context.error('Everything: $facade.${f.name} is a macro function Main doesn\'t call by hand', Context.currentPos());
		}
	}

	static function isRest(t:Type):Bool {
		return switch t {
			case TAbstract(_.get() => a, _): a.pack.join(".") == "haxe" && a.name == "Rest";
			case TType(_, _) | TLazy(_): isRest(Context.follow(t, true));
			case _: false;
		}
	}

	static function isVoid(t:Type):Bool {
		return switch Context.follow(t) {
			case TAbstract(_.get() => a, _): a.pack.length == 0 && a.name == "Void";
			case _: false;
		}
	}
	#end
}
