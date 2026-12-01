import react from '@vitejs/plugin-react'
import { defineConfig } from 'vitest/config'
import { loadEnv } from 'vite'

// https://vite.dev/config/
export default defineConfig(({ command, mode }) => {
  const env = loadEnv(mode, process.cwd(), 'VITE_')
  const appMode = env.VITE_APP_MODE ?? (command === 'build' ? 'Hosted' : 'Local')
  if (!['Local', 'Hosted'].includes(appMode)) throw new Error('VITE_APP_MODE must be Local or Hosted.')
  if (appMode === 'Hosted' && env.VITE_API_BASE_URL) {
    throw new Error('Hosted UI requires same-origin API URLs; remove VITE_API_BASE_URL.')
  }
  if (appMode === 'Local' && env.VITE_API_BASE_URL) {
    const url = new URL(env.VITE_API_BASE_URL)
    if (url.protocol !== 'http:' || url.hostname !== '127.0.0.1' || !url.port ||
        url.username || url.password || url.pathname !== '/' || url.search || url.hash) {
      throw new Error('VITE_API_BASE_URL must be an http://127.0.0.1:<port> origin.')
    }
  }
  return {
    plugins: [react()],
    server: {
      strictPort: true,
    },
    test: {
      environment: 'jsdom',
      setupFiles: './src/test/setup.ts',
      restoreMocks: true,
      clearMocks: true,
    },
  }
})
