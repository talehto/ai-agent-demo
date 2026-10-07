import react from '@vitejs/plugin-react'
import { defineConfig } from 'vite'

// testing-standards.md 5.5: the proxy target can be overridden with the
// API_PROXY_TARGET environment variable (e.g. a test backend on port 8001).
// Without it, development uses the default backend on port 8000.
const apiProxyTarget = process.env.API_PROXY_TARGET || 'http://localhost:8000'

// https://vite.dev/config/
export default defineConfig({
  plugins: [react()],
  server: {
    // requirements.md 7: the dev server forwards API requests to the backend,
    // so CORS is not needed in development.
    proxy: {
      '/api': apiProxyTarget,
    },
  },
})
