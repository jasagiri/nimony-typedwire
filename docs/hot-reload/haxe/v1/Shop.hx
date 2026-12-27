class Shop {
	public static var total = 0;

	public static function step(state:{count:Int, loop:String}):String {
		state.count++;
		total++;
		return "old";
	}

	public static function loop(state:{count:Int, loop:String}):Void {
		while (true) {
			state.loop = "old";
			Sys.sleep(0.01);
		}
	}
}
