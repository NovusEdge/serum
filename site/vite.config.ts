import { defineConfig } from "vite";

export default defineConfig({
  // Served at the root of blshaders.khimani.dev (public/CNAME); BASE_PATH is for a project-path host.
  base: process.env.BASE_PATH ?? "/",
  // Real 404s for missing files, as on Pages; the default SPA fallback answers them with index.html.
  appType: "mpa",
});
