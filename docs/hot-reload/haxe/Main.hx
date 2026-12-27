/**
 * The same in all versions. Main.main is running all the time and does not use the type that
 * changes: the VM of the master branch delays a reload while a running function uses it.
 */
class Main {
	static function main() {
		var state = {count: 0, loop: ""};
		Probe.start();
		sys.thread.Thread.create(() -> Shop.loop(state));
		var reloaded = false;
		var tick = 0;
		while (!sys.FileSystem.exists("stop")) {
			if (hl.Api.checkReload())
				reloaded = true;
			Probe.line(++tick, state, reloaded);
			Sys.sleep(0.2);
		}
		Sys.exit(0);
	}
}
