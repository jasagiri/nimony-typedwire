// The host: an unchanged Vite dev server with @vitejs/plugin-react, and happy-dom as the browser that
// loads the page from it. HMR and React Fast Refresh work as in a browser.
import react from "@vitejs/plugin-react";
import { Browser } from "happy-dom";
import { createServer, version } from "vite";

console.log(`node: ${process.versions.node}`);
console.log(`vite: ${version}`);
const server = await createServer({
  configFile: false,
  root: process.cwd(),
  plugins: [react({ include: ["**/*.res.mjs"] })],
  server: { host: "127.0.0.1", port: 0, watch: { ignored: ["**/out", "**/build.out", "**/lib/**"] } },
});
await server.listen();
const browser = new Browser({
  console: globalThis.console,
  settings: { enableJavaScriptEvaluation: true, suppressInsecureJavaScriptEnvironmentWarning: true },
});
await browser.newPage().goto(server.resolvedUrls.local[0]);
