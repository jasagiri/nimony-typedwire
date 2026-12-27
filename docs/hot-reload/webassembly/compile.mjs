import { readFileSync, writeFileSync } from "node:fs";
import wabtInit from "wabt";

const wabt = await wabtInit();
for (const version of ["v1", "v2", "misfit"]) {
  const module = wabt.parseWat("shop.wat", readFileSync(`${version}/shop.wat`, "utf8"), { threads: true });
  writeFileSync(`${version}/shop.wasm`, module.toBinary({}).buffer);
}
