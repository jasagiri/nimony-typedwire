// The definitions that are replaced.
// Two counters that this file starts at 0: a plain assignment, and one that only starts a variable
// which is still nil.
~plainCount = 0;
~keptCount = ~keptCount ? 0;
~word = { "old" };
~tone = { SinOsc.ar(440, 0, 0.1) };
// Never return.
~loop = { var turns = 0; loop { turns = turns + 1; ~turns = turns; ~tdefWord = "old"; 0.05.wait } };
~plainLoop = { loop { ~plainWord = "old"; 0.05.wait } };
