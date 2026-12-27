// The part of the program that is never replaced: the server, the object, the counter and the tick.
(
Server.program = "SCSYNTH";
Server.default.options.ugenPluginsPath = "PLUGINS";
Server.default.waitForBoot {
	~count = 0;
	~cart = Cart.new;
	"v1/change.scd".load;
	Ndef(\tone, ~tone);
	Tdef(\loop, ~loop).play;
	// Loops that are not told of a change.
	~plain = Routine(~plainLoop).play;
	Routine({
		loop {
			~count = ~count + 1;
			~plainCount = ~plainCount + 1;
			~keptCount = ~keptCount + 1;
			("T word=" ++ ~word.value ++ " count=" ++ ~count ++ " own=" ++ ~plainCount ++ " kept=" ++ ~keptCount ++ " tdef=" ++ ~tdefWord ++ " turns=" ++ ~turns
				++ " plain=" ++ ~plainWord ++ " price=" ++ ~cart.price ++ " bus=" ++ Ndef(\tone).bus.index
				++ " playing=" ++ Server.default.numSynths).postln;
			0.1.wait;
		}
	}).play;
};
)
