package helix.gyre.macros;

#if macro
import haxe.macro.Context;
import haxe.macro.Expr.Position;
import haxe.macro.Type;
import haxe.macro.TypeTools;
import haxe.macro.TypedExprTools;
#end

/** Refuses null where a `ResourceHandle` is expected, on every target: `handle = null`, a variable or a field initialized to null, null
	passed as an argument that isn't optional, returned, or written in an object's field. hxcpp refuses it already, as a handle is an
	integer, while JS and the interpreter accept it. `ResourceHandle.none` is the handle that doesn't refer to any resource. Read from the
	compiler's typed code, after typing. Executed by the library's `extraParams.hxml`. */
@:noCompletion
class NullHandles {
	#if macro
	static var done = false;

	/** Looks at the typed code once it is typed. */
	public static function register():Void {
		Context.onAfterTyping(types -> {
			if (done)
				return;
			done = true;
			for (type in types) {
				var c = switch type {
					case TClassDecl(_.get() => c): c;
					case TAbstract(_.get() => a) if (a.impl != null): a.impl.get();
					case _: null;
				}
				if (c == null || c.isExtern || !mayName(c))
					continue;
				var fields = c.statics.get().concat(c.fields.get());
				if (c.constructor != null)
					fields.push(c.constructor.get());
				for (f in fields) {
					var e = f.expr();
					if (e == null)
						continue;
					switch f.kind {
						case FVar(_, _):
							expect(f.type, e, e.pos);
						case _:
					}
					walk(e, null);
				}
				if (c.init != null)
					walk(c.init, null);
			}
		});
	}

	// Whether a class's code may name a handle: Haxe's standard library, and helix's libraries below Gyre, which don't reach it, are
	// passed over, as reading every class's code would slow every build.
	static function mayName(c:ClassType):Bool {
		if (c.pack.length > 0 && c.pack[0] == "helix")
			return c.pack.length > 1 && c.pack[1] == "gyre";
		if (c.pack.length > 0 && [
			"haxe", "js", "cpp", "sys", "eval", "hl", "neko", "python", "lua", "php", "jvm", "java", "cs", "flash"
		].indexOf(c.pack[0]) >= 0)
			return false;
		if (standard == null)
			standard = haxe.io.Path.normalize(haxe.io.Path.directory(Context.resolvePath("StdTypes.hx")));
		return !StringTools.startsWith(haxe.io.Path.normalize(sys.FileSystem.fullPath(Context.getPosInfos(c.pos).file)), standard);
	}

	static var standard:Null<String> = null;

	// Each place a value is written to a type, checked, with the return type of the function the expression is in.
	static function walk(e:TypedExpr, returned:Null<Type>):Void {
		switch e.expr {
			case TFunction(f):
				walk(f.expr, f.t);
				return;
			case TVar(v, init) if (init != null):
				expect(v.t, init, init.pos);
			case TBinop(OpAssign, target, value):
				expect(target.t, value, value.pos);
			case TReturn(value) if (value != null && returned != null):
				expect(returned, value, value.pos);
			case TCall(callee, args):
				arguments(callee.t, args);
			case TNew(c, params, args):
				var constructor = c.get().constructor;
				if (constructor != null)
					arguments(TypeTools.applyTypeParameters(constructor.get().type, c.get().params, params), args);
			case TObjectDecl(fields):
				switch TypeTools.follow(e.t) {
					case TAnonymous(_.get() => a):
						for (field in fields)
							for (declared in a.fields)
								if (declared.name == field.name)
									expect(declared.type, field.expr, field.expr.pos);
					case _:
				}
			case _:
		}
		TypedExprTools.iter(e, inner -> walk(inner, returned));
	}

	// Each argument written to its parameter's type.
	static function arguments(callee:Type, args:Array<TypedExpr>):Void
		switch TypeTools.follow(callee) {
			case TFun(params, _):
				for (i in 0...Std.int(Math.min(params.length, args.length)))
					if (!params[i].opt)
						expect(params[i].t, args[i], args[i].pos);
			case _:
		}

	// A null written to a handle's type is refused. A Null<ResourceHandle<T>>, such as an optional argument's, accepts it.
	static function expect(t:Type, value:TypedExpr, pos:Position):Void
		if (isHandle(t) && isNull(value))
			Context.reportError('null isn\'t a ResourceHandle. ResourceHandle.none is the handle that doesn\'t refer to any resource', pos);

	// Whether a type is a handle, through typedefs and the compiler's own type variables, and not through Null.
	static function isHandle(t:Type):Bool
		return switch t {
			case TAbstract(_.get() => {pack: ["helix", "gyre"], name: "ResourceHandle"}, _): true;
			case TMono(_.get() => bound) if (bound != null): isHandle(bound);
			case TLazy(f): isHandle(f());
			case TType(_, _): isHandle(TypeTools.follow(t, true));
			case _: false;
		}

	// Whether an expression is the constant null, or a branch of it is.
	static function isNull(e:TypedExpr):Bool
		return switch e.expr {
			case TConst(TNull): true;
			case TParenthesis(inner) | TMeta(_, inner) | TCast(inner, null): isNull(inner);
			case TIf(_, then, otherwise): isNull(then) || (otherwise != null && isNull(otherwise));
			case TBlock(exprs) if (exprs.length > 0): isNull(exprs[exprs.length - 1]);
			case _: false;
		}
	#end
}
