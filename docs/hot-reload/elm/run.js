// The host, never replaced. It runs the output of elm-watch in this Node.js process.
globalThis.ELM_WATCH_FULL_RELOAD = () => console.log("T reload");
const { Elm } = require("./build/main.js");
const app = Elm.Main.init();
let host = 0; // a counter that lives outside the replaced program
app.ports.report.subscribe(({ word, count, cart }) => {
  host++;
  console.log(
    `T pid=${process.pid} word=${word} count=${count} host=${host} price=${JSON.stringify(cart.price)} ` +
      `note=${JSON.stringify(cart.note)} fields=${Object.keys(cart)}`,
  );
});
