import { defineConfig } from 'vite-plus';

export default defineConfig({
  pack: {
    entry: 'src/Entrypoint.ts',
    // Files that the commands read from beside the bundle.
    copy: [
      { from: '../project/src/templates', to: 'dist' },
      // For `export`, built by `lake build Export checker` in `theory` and `make -C applications/checker/wasm`.
      { from: '../../applications/checker/build/checker.mjs', to: 'dist/checker' },
      { from: '../../applications/checker/build/checker.wasm', to: 'dist/checker' },
      { from: '../../applications/checker/assets/Simulation.export', to: 'dist/checker' },
      // For `edit`, written by `applications/checker/scripts/SelfHosted.ts` after the editor is built.
      { from: '../../applications/checker/build/self-hosted', to: 'dist' },
    ],
  },
  test: {
    // The copies of the templates, whose tests run in `libraries/project/src/templates` already.
    exclude: ['dist/**', 'node_modules/**'],
  },
});
