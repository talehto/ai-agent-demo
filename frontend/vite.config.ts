import react from '@vitejs/plugin-react'
import { defineConfig } from 'vite'

// https://vite.dev/config/
export default defineConfig({
  plugins: [react()],
  server: {
    // requirements.md 7: the dev server forwards API requests to the backend,
    // so CORS is not needed in development.
    proxy: {
      '/api': 'http://localhost:8000',
    },
  },
})
