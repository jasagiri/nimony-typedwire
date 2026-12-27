// Until a program has connected, "elm-watch hot" writes only a stub that asks it for the real code. This
// connects once, so that the program of the test starts with compiled code.
globalThis.ELM_WATCH_FULL_RELOAD = () => {};
try {
  require("./build/main.js").Elm.Main.init();
} catch (error) {
  if (!error.elmWatchProxy) throw error; // the stub says so itself
}
setInterval(() => {}, 1000); // until test.sh stops it
