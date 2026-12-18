import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';
import { mockApi } from './src/dev/mock-api.js';

export default defineConfig({
  // MOCK_API=1 serves a fake API from src/dev/mock-api.js (development only).
  plugins: [react(), process.env.MOCK_API ? mockApi() : null].filter(Boolean),
  build: {
    rollupOptions: {
      output: {
        // Big libraries get their own long-cached files; gsap and three load only when used.
        manualChunks(id) {
          if (!id.includes('node_modules')) return undefined;
          if (id.includes('/three/')) return 'three';
          if (id.includes('/gsap/') || id.includes('/lenis/')) return 'motion';
          if (/\/(react|react-dom|scheduler)\//.test(id)) return 'react';
          if (id.includes('/lucide-react/')) return 'icons';
          return undefined;
        },
      },
    },
  },
  server: {
    port: 5173,
    strictPort: true,
    headers: {
      'Referrer-Policy': 'no-referrer-when-downgrade',
      'Cross-Origin-Opener-Policy': 'same-origin-allow-popups',
    },
    proxy: { '/api': { target: 'http://127.0.0.1:4000', changeOrigin: false } },
  },
  test: {
    environment: 'jsdom',
    setupFiles: './src/test/setup.js',
    clearMocks: true,
  },
});
