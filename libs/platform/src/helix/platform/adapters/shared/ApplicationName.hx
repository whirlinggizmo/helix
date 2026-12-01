package helix.platform.adapters.shared;

#if macro
import haxe.macro.Context;
import haxe.macro.Expr;
#end

/** Provides the application's company and product, from the `helix-company` and `helix-product` defines, for the system adapters' directories
	and SDL's name for the application. Both are required: a build without either fails, stating what to add (`Defines` checks each is a
	directory's name). */
@:noCompletion
class ApplicationName {
	/** Returns the company: the `helix-company` define. */
	public static macro function company():ExprOf<String>
		return macro $v{name("helix-company")};

	/** Returns the product: the `helix-product` define. */
	public static macro function product():ExprOf<String>
		return macro $v{name("helix-product")};

	#if macro
	// A define's value, failing the build when it isn't defined.
	static function name(define:String):String {
		var value = Context.definedValue(define);
		if (value == null)
			Context.fatalError('$define isn\'t defined. Every application names its company and product with two defines, as '
				+ '-D helix-company=<company> -D helix-product=<product> (in an hxml, or on the haxe command line). They name where the '
				+ 'application\'s saves and cache are stored (natively <company>/<product> in the user\'s data and cache directories, in a page '
				+ 'the browser\'s databases "<company>/<product>/data" and "/cache"), so two applications remain separate, and natively the '
				+ 'name the system displays for the application.',
				Context.currentPos());
		return value;
	}
	#end
}
