import { existsSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

import { NodeServices } from '@effect/platform-node';
import { describe, expect, it } from '@effect/vitest';
import { Effect, FileSystem, Path, Schema } from 'effect';
import { ChildProcess, ChildProcessSpawner } from 'effect/process';

const libraries = fileURLToPath(new URL('../../', import.meta.url));

// The build of the checker, which Git does not hold and which only `falkara` ships.
const built = [
  '../../../applications/checker/build/checker.wasm',
  '../../../applications/checker/build/self-hosted/wrangler.json',
].every((file) => existsSync(new URL(file, import.meta.url)));

const Report = Schema.fromJsonString(
  Schema.Record(
    Schema.String,
    Schema.Struct({ files: Schema.Array(Schema.Struct({ path: Schema.String })) }),
  ),
);

/** Packs a library as npm publishes it, giving the paths of its files. */
const pack = Effect.fnUntraced(function* (library: string) {
  const path = yield* Path.Path;
  const spawner = yield* ChildProcessSpawner.ChildProcessSpawner;
  const output = yield* spawner.string(
    ChildProcess.make('npm', ['pack', '--dry-run', '--json'], {
      cwd: path.join(libraries, library),
    }),
  );
  // The output of `vp pack`, which npm runs first, comes before the report.
  const report = yield* Schema.decodeEffect(Report)(output.slice(output.indexOf('\n{\n')));
  return Object.values(report).flatMap(({ files }) => files.map((file) => file.path));
});

/** Every template, by the path a command reads it from. */
const templates = Effect.gen(function* () {
  const fileSystem = yield* FileSystem.FileSystem;
  const path = yield* Path.Path;
  const root = path.join(libraries, 'falkara', 'src', 'templates');
  const files = yield* fileSystem.glob('**/*.*', { root });
  return [...files, 'common/gitignore'].map((file) => `dist/templates/${file}`);
});

describe('pack', () => {
  it.effect(
    'ships the bundle and every template in create-falkara',
    () =>
      Effect.gen(function* () {
        expect((yield* pack('create-falkara')).toSorted()).toEqual(
          [
            'LICENSE',
            'README.md',
            'dist/Entrypoint.mjs',
            'package.json',
            ...(yield* templates),
          ].toSorted(),
        );
      }).pipe(Effect.provide(NodeServices.layer)),
    60_000,
  );

  it.effect.skipIf(!built)(
    'ships the bundle, every template, the checker, and the editor in falkara',
    () =>
      Effect.gen(function* () {
        expect(yield* pack('falkara')).toEqual(
          expect.arrayContaining([
            'LICENSE',
            'README.md',
            'dist/Entrypoint.mjs',
            'dist/checker/Simulation.export',
            'dist/checker/checker.mjs',
            'dist/checker/checker.wasm',
            'dist/self-hosted/wrangler.json',
            ...(yield* templates),
          ]),
        );
      }).pipe(Effect.provide(NodeServices.layer)),
    60_000,
  );
});
