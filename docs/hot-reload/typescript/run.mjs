// The host: Vite's module runner runs main.ts in this process and applies Vite HMR to it.
import { createServer, createServerModuleRunner, version } from "vite";

console.log(`node: ${process.versions.node}`);
console.log(`vite: ${version}`);
const server = await createServer({
  configFile: false,
  root: process.cwd(),
  appType: "custom",
  logLevel: "info",
  optimizeDeps: { noDiscovery: true },
  server: { middlewareMode: true, ws: false },
});
const runner = createServerModuleRunner(server.environments.ssr);
await runner.import("/main.ts");
