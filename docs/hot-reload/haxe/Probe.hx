/** The same in all versions. It keeps the object of the first version and writes what it sees. */
class Probe {
	static var cart:Dynamic;

	public static function start() {
		cart = new Cart();
	}

	static function fields(o:Dynamic):String {
		var names = Reflect.fields(o);
		for (n in Type.getInstanceFields(Type.getClass(o)))
			if (n != "new" && names.indexOf(n) < 0)
				names.push(n);
		names.sort(Reflect.compare);
		return [for (n in names) n + "=" + Std.string(Reflect.field(o, n))].join(",");
	}

	// one line for each call: tick, word, counter, static, old object, new object, loop, reloaded
	public static function line(tick:Int, state:{count:Int, loop:String}, reloaded:Bool) {
		var word = Shop.step(state);
		var all = [Std.string(tick), word, Std.string(state.count), Std.string(Shop.total), fields(cart), fields(new Cart()), state.loop, Std.string(reloaded)];
		var out = sys.io.File.append("app.log");
		out.writeString(all.join(";") + "\n");
		out.close();
	}
}
