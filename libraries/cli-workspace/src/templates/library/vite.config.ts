import { workspace } from '@falkara/workspace/vite';
import { defineConfig, mergeConfig } from 'vite-plus';

// The configuration of Falkara Workspace, which a new version of `@falkara/workspace` changes, with the settings of this project merged into it.
export default defineConfig(
  mergeConfig(workspace, {
    pack: {
      // The entry point of the library, packed by Vite+ with its declarations.
      entry: ['src/Entrypoint.ts'],
      // The declarations emitted by the config of the source, as `tsconfig.json` only references the config of each environment.
      tsconfig: 'tsconfig.app.json',
      // Declarations written by the tsrs of Vite+, as the package `typescript` serves the editor alone.
      dts: { generator: 'tsrs' },
    },
    test: {
      // Type tests checked by tsrs beside the tests Vitest runs.
      typecheck: {
        enabled: true,
        checker: 'tsrs',
        include: ['**/*.test.ts'],
        tsconfig: 'tsconfig.test.json',
      },
    },
  }),
);
