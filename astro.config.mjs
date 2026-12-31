import { defineConfig } from "astro/config";
import vue from "@astrojs/vue";

export default defineConfig({
  integrations: [vue()],
  output: "static",
  server: { port: 4321, host: "127.0.0.1" },
  vite: {
    server: {
      proxy: {
        "/api": "http://127.0.0.1:8080",
        "/docs": "http://127.0.0.1:8080",
      },
    },
  },
});
