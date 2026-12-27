class Shop {
	public static var total = 0;

	public static function step(state:{count:Int, loop:String}):String {
		state.count++;
		total++;
		return "new";
	}

	public static function loop(state:{count:Int, loop:String}):Void {
		while (true) {
			state.loop = "new";
			Sys.sleep(0.01);
		}
	}
}
