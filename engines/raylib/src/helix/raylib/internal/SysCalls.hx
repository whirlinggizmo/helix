package helix.raylib.internal;

#if macro
import haxe.macro.Compiler;
import haxe.macro.Context;
import haxe.macro.Type;

/** With `-D helix-raylib-portable-sys`, adds a `Sys` to a page and restricts an application to what a page can provide: the `Sys` calls
	a page doesn't provide, Haxe's file calls (`sys.io.File`, `sys.FileSystem`), `sys.io.Process` and the type `Single` are refused on
	every target, each refusal naming what to use, so an application that builds natively builds for the page. A page's `Sys` is the
	library's `_std/Sys.js.hx` (the application's options from the URL's query, the console and the clock), and its `Single`, placed on
	the class path for JS, where Haxe doesn't have one. For JS the `sys` package is allowed, so an application naming it receives the
	refusal; any other part of it is refused there too. Without the define a build is Haxe's as shipped. Executed by the library's
	`extraParams.hxml`. */
class SysCalls {
	/** Adds a page's `Sys` and the refusals to a build with `-D helix-raylib-portable-sys`. */
	public static function register():Void {
		if (!Context.defined("helix-raylib-portable-sys"))
			return;
		if (Context.defined("js")) {
			// The library's _std/, beside its src/.
			var here = haxe.io.Path.directory(Context.resolvePath("helix/raylib/internal/SysCalls.hx"));
			Compiler.addClassPath(haxe.io.Path.normalize(here + "/../../../../_std"));
			Compiler.allowPackage("sys");
		}
		Context.onAfterTyping(refuse);
	}

	// Each refused Sys call, with what to do instead.
	static final REFUSED = [
		"putEnv" => "The environment can't be changed.",
		"sleep" => "Use WaitTime(seconds:Float) instead.",
		"getCwd" => "Files are named relative to the application.",
		"setCwd" => "Files are named relative to the application.",
		"systemName" => "The application runs the same everywhere.",
		"command" => "Other executables can't be run.",
		"exit" => "End the application's loop, and what follows it runs.",
		"executablePath" => "Files are named relative to the application.",
		"programPath" => "Files are named relative to the application.",
		"getChar" => "Read keys with IsKeyPressed and GetCharPressed.",
		"stdin" => "Read keys with IsKeyPressed and GetCharPressed.",
		"stdout" => "Write with Sys.println or TraceLog.",
		"stderr" => "Write with Sys.println or TraceLog."
	];

	static inline final LOAD_TEXT = "Use LoadFileText(fileName:String):Null<String> instead.";
	static inline final LOAD_DATA = "Use LoadFileData(fileName:String):Null<haxe.io.Bytes> instead.";
	static inline final SAVE_TEXT = "Use SaveFileText(fileName:String, text:String):Bool instead.";
	static inline final SAVE_DATA = "Use SaveFileData(fileName:String, data:haxe.io.Bytes, dataSize:Int):Bool instead.";
	static inline final SAVE_OVER = "A file can't be removed or renamed. Save over it with SaveFileText(fileName:String, text:String):Bool or SaveFileData(fileName:String, data:haxe.io.Bytes, dataSize:Int):Bool.";

	// Each refused sys.io.File call, with what to do instead.
	static final FILE = [
		"getContent" => LOAD_TEXT,
		"getBytes" => LOAD_DATA,
		"read" => LOAD_DATA,
		"saveContent" => SAVE_TEXT,
		"saveBytes" => SAVE_DATA,
		"write" => SAVE_DATA,
		"update" => SAVE_DATA,
		"append" =>
		"A file is written whole. Load it with LoadFileData(fileName:String):Null<haxe.io.Bytes>, add to it, and save it with SaveFileData(fileName:String, data:haxe.io.Bytes, dataSize:Int):Bool.",
		"copy" =>
		"Load the file with LoadFileData(fileName:String):Null<haxe.io.Bytes> and save the copy with SaveFileData(fileName:String, data:haxe.io.Bytes, dataSize:Int):Bool."
	];

	// Each refused sys.FileSystem call, with what to do instead.
	static final FILE_SYSTEM = [
		"exists" => "Use FileExists(fileName:String):Bool instead.",
		"isDirectory" => "Use DirectoryExists(dirPath:String):Bool instead.",
		"readDirectory" => "Use LoadDirectoryFiles(dirPath:String):FilePathList instead.",
		"createDirectory" => "Directories are created by raylib. See MakeDirectory(dirPath:String):Int.",
		"stat" => "Use GetFileLength(fileName:String):Int and GetFileModTime(fileName:String):Int instead.",
		"fullPath" => "Files are named relative to the application.",
		"absolutePath" => "Files are named relative to the application.",
		"deleteFile" => SAVE_OVER,
		"deleteDirectory" => SAVE_OVER,
		"rename" => SAVE_OVER
	];

	static inline final SINGLE = "Single: Unsupported. Use Float instead.";

	// Refuses a refused call in the application's classes; the libraries' own (package helix, Haxe's standard library) aren't refused.
	static function refuse(types:Array<ModuleType>):Void {
		var js = Context.defined("js");
		for (type in types)
			switch type {
				case TClassDecl(ref):
					var c = ref.get();
					if (c.isExtern || c.name == "Sys" || (c.pack.length > 0 && LIBRARY_PACKAGES.indexOf(c.pack[0]) >= 0))
						continue;
					for (field in c.statics.get().concat(c.fields.get()).concat(c.constructor == null ? [] : [c.constructor.get()])) {
						if (single(field.type))
							refuseSingle(field.pos);
						switch field.expr() {
							case null:
							case body:
								search(body, js);
						}
					}
				case _:
			}
	}

	static final LIBRARY_PACKAGES = [
		"helix", "haxe", "sys", "js", "cpp", "eval", "hl", "neko", "python", "lua", "php", "jvm", "java", "cs", "flash"
	];

	static function search(e:TypedExpr, js:Bool):Void {
		switch e.expr {
			case TField(_, FStatic(c, field)) if (c.get().name == "Sys" && c.get().pack.length == 0 && REFUSED.exists(field.get().name)):
				var name = field.get().name;
				Context.reportError('Sys.$name: Unsupported. ${REFUSED[name]}', e.pos);
			case TField(_, FStatic(c, field)) if (path(c.get()) == "sys.io.File" && FILE.exists(field.get().name)):
				Context.reportError('sys.io.File.${field.get().name}: ${FILE[field.get().name]}', e.pos);
			case TField(_, FStatic(c, field)) if (path(c.get()) == "sys.FileSystem" && FILE_SYSTEM.exists(field.get().name)):
				Context.reportError('sys.FileSystem.${field.get().name}: ${FILE_SYSTEM[field.get().name]}', e.pos);
			case TNew(c, _, _) if (path(c.get()) == "sys.io.Process"):
				Context.reportError('sys.io.Process: Unsupported. ${REFUSED["command"]}', e.pos);
			// For JS the rest of the sys package, which Haxe refused there before it was allowed.
			case TField(_, FStatic(c, _)) | TNew(c, _, _) if (js && c.get().pack[0] == "sys"):
				Context.reportError('${path(c.get())}: Unsupported.', e.pos);
			case TTypeExpr(TClassDecl(c)) if (js && c.get().pack[0] == "sys"):
				Context.reportError('${path(c.get())}: Unsupported.', e.pos);
			case TVar(v, init) if (single(v.t)):
				refuseSingle(e.pos);
				if (init != null)
					search(init, js);
			case TFunction(f) if (Lambda.exists(f.args, a -> single(a.v.t)) || single(f.t)):
				refuseSingle(e.pos);
				search(f.expr, js);
			case _:
				haxe.macro.TypedExprTools.iter(e, search.bind(_, js));
		}
	}

	static final singles:Map<String, Bool> = [];

	// Refuses Single where it is named, once for each place: a method's type and its function are at the same place.
	static function refuseSingle(pos:haxe.macro.Expr.Position):Void {
		var key = Std.string(pos);
		if (singles.exists(key))
			return;
		singles.set(key, true);
		Context.reportError(SINGLE, pos);
	}

	// Whether a type is or contains Haxe's Single, which a page doesn't have.
	static function single(t:Type):Bool {
		return switch t {
			case TAbstract(_.get() => {name: "Single", pack: []}, _) | TType(_.get() => {name: "Single", pack: []}, _): true;
			case TAbstract(_, params) | TInst(_, params) | TType(_, params) | TEnum(_, params): Lambda.exists(params, single);
			case TFun(args, ret): Lambda.exists(args, a -> single(a.t)) || single(ret);
			case TLazy(f): single(f());
			case _: false;
		}
	}

	// A class's dotted path.
	static function path(c:ClassType):String
		return c.pack.concat([c.name]).join(".");
}
#end
