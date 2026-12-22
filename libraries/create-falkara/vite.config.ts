import { defineConfig } from 'vite-plus';

export default defineConfig({
  pack: {
    entry: 'src/Entrypoint.ts',
    // The templates, which the command reads from beside the bundle.
    copy: [{ from: '../falkara/src/templates', to: 'dist' }],
  },
  test: {
    // The copies of the templates, whose tests run in `libraries/falkara/src/templates` already.
    exclude: ['dist/**', 'node_modules/**'],
  },
});
