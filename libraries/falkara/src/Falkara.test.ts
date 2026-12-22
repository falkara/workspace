import { NodeServices } from '@effect/platform-node';
import { describe, expect, it } from '@effect/vitest';
import { Cause, Effect, Exit, FileSystem, Path, Runtime } from 'effect';

import * as Falkara from '#src/Falkara';

import { person } from '../test/Person';

const nowhere = new URL('nowhere/', import.meta.url);
const falkara = Falkara.command(
  { name: 'falkara', version: '1.2.3', description: 'The command line.' },
  { checker: { glue: nowhere, module: nowhere, image: nowhere }, selfHosted: nowhere },
);

const create = ['workspace', 'create'];
const all = ['--name', 'demo', '--kind', 'private', '--no-install'];

describe('falkara', () => {
  it.effect('says its version', () =>
    Effect.gen(function* () {
      const { run } = yield* person();

      expect((yield* run(falkara, [])).shown).toContain('Falkara 1.2.3');
    }).pipe(Effect.provide(NodeServices.layer)),
  );
});

describe('falkara workspace create', () => {
  for (const [kind, main, field] of [
    ['library', 'src/Entrypoint.ts', 'peerDependencies'],
    ['application', 'src/Entrypoint.ts', 'bin'],
    ['private', 'src/Program.ts', 'private'],
  ] as const) {
    it.effect(`creates a project of the kind ${kind}, and leaves nothing else behind`, () =>
      Effect.gen(function* () {
        const fileSystem = yield* FileSystem.FileSystem;
        const path = yield* Path.Path;
        const { run, work } = yield* person();
        const directory = path.join(work, 'deep', 'demo');
        const args = ['--name', 'demo', '--kind', kind, '--no-install', '-d', directory];
        const { exit, shown, started } = yield* run(falkara, [...create, ...args]);

        expect(Exit.isSuccess(exit)).toBe(true);
        expect(shown).toContain(`cd ${directory}`);
        expect(started).toEqual([]);
        expect(yield* fileSystem.readDirectory(path.dirname(directory))).toEqual(['demo']);
        const files = yield* fileSystem.readDirectory(directory, { recursive: true });
        expect(files).toEqual(
          expect.arrayContaining(['.gitignore', 'README.md', 'tsconfig.json', main]),
        );
        const manifest = JSON.parse(
          yield* fileSystem.readFileString(path.join(directory, 'package.json')),
        );
        expect(manifest.name).toBe('demo');
        expect(manifest).toHaveProperty(field);
      }).pipe(Effect.provide(NodeServices.layer)),
    );
  }

  it.effect(
    'refuses a directory that holds files of the project, names them, and changes none',
    () =>
      Effect.gen(function* () {
        const fileSystem = yield* FileSystem.FileSystem;
        const path = yield* Path.Path;
        const { run, work } = yield* person();
        yield* fileSystem.writeFileString(path.join(work, 'README.md'), 'mine');
        yield* fileSystem.writeFileString(path.join(work, 'package.json'), 'mine');
        const { exit, shown } = yield* run(falkara, [...create, ...all, '-d', work]);

        expect(Exit.isFailure(exit)).toBe(true);
        expect(shown).toContain('README.md\n    package.json\n');
        expect(shown).toContain('--force');
        expect((yield* fileSystem.readDirectory(work)).toSorted()).toEqual([
          'README.md',
          'package.json',
        ]);
      }).pipe(Effect.provide(NodeServices.layer)),
  );

  it.effect('replaces the files of the project alone with --force', () =>
    Effect.gen(function* () {
      const fileSystem = yield* FileSystem.FileSystem;
      const path = yield* Path.Path;
      const { run, work } = yield* person();
      yield* fileSystem.writeFileString(path.join(work, 'README.md'), 'mine');
      yield* fileSystem.writeFileString(path.join(work, 'notes.md'), 'mine');
      const { exit } = yield* run(falkara, [...create, ...all, '-d', work, '--force']);

      expect(Exit.isSuccess(exit)).toBe(true);
      expect(yield* fileSystem.readFileString(path.join(work, 'README.md'))).toContain('# demo');
      expect(yield* fileSystem.readFileString(path.join(work, 'notes.md'))).toBe('mine');
    }).pipe(Effect.provide(NodeServices.layer)),
  );

  it.effect('shows with --dry-run what it would do, and does nothing', () =>
    Effect.gen(function* () {
      const fileSystem = yield* FileSystem.FileSystem;
      const path = yield* Path.Path;
      const { run, work } = yield* person();
      yield* fileSystem.writeFileString(path.join(work, 'README.md'), 'mine');
      const args = ['--name', 'demo', '--kind', 'private', '--install', '--force', '--dry-run'];
      const { shown, started } = yield* run(falkara, [...create, ...args, '-d', work]);

      expect(shown).toContain('would replace README.md');
      expect(shown).toContain('would create package.json');
      expect(shown).toContain('would run npm install');
      expect(started).toEqual([]);
      expect(yield* fileSystem.readDirectory(work)).toEqual(['README.md']);
    }).pipe(Effect.provide(NodeServices.layer)),
  );

  it.effect('names the flag that is missing where there is no terminal to ask in', () =>
    Effect.gen(function* () {
      const { run } = yield* person();
      for (const [given, missing] of [
        [0, '--name'],
        [2, '--kind'],
        [4, '--install'],
      ] as const) {
        const { exit, shown, asked } = yield* run(falkara, [...create, ...all.slice(0, given)]);

        expect(Exit.isFailure(exit)).toBe(true);
        expect(shown).toContain(`Missing required flag: ${missing}`);
        expect(asked).toEqual([]);
      }
    }).pipe(Effect.provide(NodeServices.layer)),
  );

  it.effect('asks about telemetry first and once, and keeps the answer', () =>
    Effect.gen(function* () {
      const fileSystem = yield* FileSystem.FileSystem;
      const path = yield* Path.Path;
      const { run, work, decision } = yield* person();
      const first = yield* run(falkara, [...create, '-d', path.join(work, 'first')], 'y\r\rn');

      expect(first.asked).toEqual(['telemetry', 'name', 'kind', 'install']);
      expect(first.shown).toContain(`by deleting ${decision}.`);
      expect(yield* fileSystem.readDirectory(work)).toEqual(['first']);
      const answer = yield* fileSystem.readFileString(decision);
      expect(JSON.parse(answer)).toMatchObject({ granted: true });

      const second = yield* run(falkara, [...create, '-d', path.join(work, 'second')], '\r\rn');
      expect(second.asked).toEqual(['name', 'kind', 'install']);
      expect(yield* fileSystem.readFileString(decision)).toBe(answer);
    }).pipe(Effect.provide(NodeServices.layer)),
  );

  it.effect('takes no answer on telemetry for a yes but a yes', () =>
    Effect.gen(function* () {
      const fileSystem = yield* FileSystem.FileSystem;
      const path = yield* Path.Path;
      const { run, work, decision } = yield* person();
      const args = [...create, ...all, '-d', path.join(work, 'demo')];

      expect((yield* run(falkara, args, '\r')).asked).toEqual(['telemetry']);
      expect(JSON.parse(yield* fileSystem.readFileString(decision))).toMatchObject({
        granted: false,
      });
    }).pipe(Effect.provide(NodeServices.layer)),
  );

  it.effect('ends without an error and writes nothing where a person leaves a question', () =>
    Effect.gen(function* () {
      const fileSystem = yield* FileSystem.FileSystem;
      const { run, work, decision } = yield* person();
      for (const keys of ['^C', 'n^C', 'n\r^C']) {
        const { exit, shown } = yield* run(falkara, create, keys);

        expect(Exit.isFailure(exit) && Cause.hasInterruptsOnly(exit.cause)).toBe(true);
        expect(shown).not.toContain('Missing required flag');
        yield* fileSystem.remove(decision, { force: true });
      }
      expect(yield* fileSystem.readDirectory(work)).toEqual([]);
    }).pipe(Effect.provide(NodeServices.layer)),
  );

  it.effect('refuses a name that some system cannot hold, and asks again for one', () =>
    Effect.gen(function* () {
      const fileSystem = yield* FileSystem.FileSystem;
      const path = yield* Path.Path;
      const { run, work } = yield* person();
      const rest = ['--kind', 'private', '--no-install'];
      for (const [name, directory, refused] of [
        ['CON', path.join(work, 'demo'), '--name'],
        ['a/b', path.join(work, 'demo'), '--name'],
        ['demo', path.join(work, 'nul.txt'), '--directory'],
        ['demo', '..', '--directory'],
      ] as const) {
        const args = [...create, '--name', name, '-d', directory, ...rest];
        const { exit, shown } = yield* run(falkara, args);

        expect(Exit.isFailure(exit)).toBe(true);
        expect(shown).toContain(`Invalid value for flag ${refused}`);
      }

      const args = [...create, '-d', path.join(work, 'demo'), ...rest];
      const { exit, shown } = yield* run(falkara, args, 'n?\r^C');
      expect(shown).toContain('none that Windows reserves');
      expect(Exit.isFailure(exit)).toBe(true);
      expect(yield* fileSystem.readDirectory(work)).toEqual([]);
    }).pipe(Effect.provide(NodeServices.layer)),
  );

  it.effect('installs the dependencies in the new directory, and reports where npm fails', () =>
    Effect.gen(function* () {
      const fileSystem = yield* FileSystem.FileSystem;
      const path = yield* Path.Path;
      const args = ['--name', 'demo', '--kind', 'private', '--install', '-d'];
      const lucky = yield* person();
      const directory = path.join(lucky.work, 'demo');
      const installed = yield* lucky.run(falkara, [...create, ...args, directory]);

      expect(Exit.isSuccess(installed.exit)).toBe(true);
      expect(installed.started).toEqual([{ command: 'npm', args: ['install'], directory }]);

      const unlucky = yield* person(7);
      const failed = yield* unlucky.run(falkara, [
        ...create,
        ...args,
        path.join(unlucky.work, 'demo'),
      ]);
      expect(failed.shown).toContain('npm install failed with exit code 7');
      expect(failed.shown).not.toContain('Ready.');
      expect(
        Exit.isFailure(failed.exit) && Runtime.getErrorExitCode(Cause.squash(failed.exit.cause)),
      ).toBe(7);
      expect(yield* fileSystem.exists(path.join(unlucky.work, 'demo', 'package.json'))).toBe(true);
    }).pipe(Effect.provide(NodeServices.layer)),
  );
});
