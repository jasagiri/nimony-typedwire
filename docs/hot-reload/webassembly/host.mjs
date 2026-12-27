// The host. It owns the memory and the table, and instantiates shop.wasm again when the file is
// replaced: the element segment of the new instance writes its functions into the table.
import { readFileSync, statSync } from "node:fs";
import { Worker } from "node:worker_threads";

const memory = new WebAssembly.Memory({ initial: 1, maximum: 1, shared: true });
const table = new WebAssembly.Table({ element: "anyfunc", initial: 6 });
const imports = { env: { memory, table } };
const cells = new Int32Array(memory.buffer);

let seen = 0;
const load = () => {
  const module = new WebAssembly.Module(readFileSync("shop.wasm"));
  seen = statSync("shop.wasm").mtimeMs;
  return { module, instance: new WebAssembly.Instance(module, imports) };
};
const first = load();
first.instance.exports.init();

// The loop runs in a thread of its own, with the first instance and the same memory. The thread never
// gets back to its event loop, so nothing can be told to it.
new Worker(
  `const { workerData: { module, memory } } = require("node:worker_threads");
   const table = new WebAssembly.Table({ element: "anyfunc", initial: 6 });
   new WebAssembly.Instance(module, { env: { memory, table } }).exports.loop();`,
  { eval: true, workerData: { module: first.module, memory } },
).unref();

console.log(`node: ${process.versions.node}`);
setInterval(() => {
  if (statSync("shop.wasm").mtimeMs !== seen) {
    try {
      load();
      console.log("loaded");
    } catch (error) {
      console.log(`refused ${error.message}`);
    }
  }
  const [word, tick, own, price, discount, kept] = [0, 1, 2, 3, 4, 5].map((slot) => table.get(slot));
  const count = tick();
  console.log(
    `T pid=${process.pid} word=${word()} count=${count} own=${own()} kept=${kept()} loop=${Atomics.load(cells, 1)} ` +
      `price=${price()} discount=${discount()}`,
  );
}, 100);
