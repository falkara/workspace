#!/usr/bin/env node
import { NodeRuntime } from '@effect/platform-node';

import manifest from '#package.json' with { type: 'json' };
import * as Binary from '#src/Binary';
import * as Falkara from '#src/Falkara';

NodeRuntime.runMain(
  Binary.run(
    manifest,
    Falkara.command(manifest, {
      // Copied beside the bundle by the pack.
      checker: {
        glue: new URL('checker/checker.mjs', import.meta.url),
        module: new URL('checker/checker.wasm', import.meta.url),
        image: new URL('checker/Simulation.export', import.meta.url),
      },
      selfHosted: new URL('self-hosted/', import.meta.url),
    }),
  ),
);
