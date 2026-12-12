import react from "@vitejs/plugin-react";
import { defineConfig, loadEnv } from "vite";

export default defineConfig(({ mode }) => {
  const env = loadEnv(mode, ".", "");
  return {
    base: "./",
    plugins: [react()],
    build: {
      outDir: "dist",
      emptyOutDir: true,
      sourcemap: false,
      target: "es2022",
    },
    server: {
      // Dev/preview hosts are derived from the environment so a proxied
      // sandbox preview or a LAN device can load the console; production
      // builds are served by the Android app and are unaffected.
      allowedHosts: env.VITE_ALLOWED_HOSTS
        ? env.VITE_ALLOWED_HOSTS.split(",").map((host) => host.trim())
        : [".e2b.app"],
      proxy: {
        "/webchat/api": {
          target: env.VITE_WEBCHAT_PROXY_TARGET || "http://127.0.0.1:8080",
          changeOrigin: true,
        },
      },
    },
  };
});
