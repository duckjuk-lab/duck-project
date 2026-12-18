import { fileURLToPath } from 'node:url';
import react from '@vitejs/plugin-react';
import { defineConfig } from 'vite';

/**
 * react-native 화면(packages/ui·features)을 react-native-web 으로 브라우저에 그린다.
 * .web.* 파일을 먼저 찾아서 react-native-svg·safe-area-context 의 웹 구현을 쓴다.
 */
const extensions = ['.web.tsx', '.web.ts', '.web.js', '.tsx', '.ts', '.jsx', '.js', '.mjs', '.json'];

export default defineConfig({
  plugins: [react()],
  resolve: {
    // 'react-native' 만 정확히 바꾼다 (react-native-svg 같은 이름까지 바꾸지 않게)
    alias: [{ find: /^react-native$/, replacement: fileURLToPath(new URL('./src/react-native-shim.tsx', import.meta.url)) }],
    extensions,
  },
  define: {
    __DEV__: 'false',
    'process.env.NODE_ENV': JSON.stringify(process.env.NODE_ENV ?? 'production'),
    global: 'globalThis',
  },
  optimizeDeps: {
    esbuildOptions: { resolveExtensions: extensions, loader: { '.js': 'jsx' } },
  },
  build: { outDir: 'dist', sourcemap: false },
});
