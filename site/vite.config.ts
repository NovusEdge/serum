import { defineConfig } from "vite";

export default defineConfig({
  // GitHub Pages serves the project site at /serum/; the deploy job passes the path in.
  base: process.env.BASE_PATH ?? "/",
  // Real 404s for missing files, as on Pages; the default SPA fallback answers them with index.html.
  appType: "mpa",
});
