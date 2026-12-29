import { NodeServices } from '@effect/platform-node';
import { describe, expect, it } from '@effect/vitest';
import { Cause, Effect, Exit, FileSystem, Path } from 'effect';

import * as Falkara from '#src/Falkara';
import * as Naming from '#src/Naming';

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
        const { exit, shown } = yield* run(falkara, [...create, ...args]);

        expect(Exit.isSuccess(exit)).toBe(true);
        expect(shown).toContain(`cd ${directory}`);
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

  it.effect('refuses a directory that holds a file of the project, and changes nothing in it', () =>
    Effect.gen(function* () {
      const fileSystem = yield* FileSystem.FileSystem;
      const path = yield* Path.Path;
      const { run, work } = yield* person();
      yield* fileSystem.writeFileString(path.join(work, 'package.json'), 'mine');
      const { exit, shown } = yield* run(falkara, [...create, ...all, '-d', work]);

      expect(Exit.isFailure(exit)).toBe(true);
      expect(shown).toContain(`package.json already exists in ${work}. Re-run with --force`);
      expect(yield* fileSystem.readDirectory(work)).toEqual(['package.json']);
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
      const files = yield* fileSystem.readDirectory(work);
      expect(files.filter((file) => file.includes('.falkara'))).toEqual([]);
    }).pipe(Effect.provide(NodeServices.layer)),
  );

  it.effect('puts everything back where a write fails', () =>
    Effect.gen(function* () {
      const fileSystem = yield* FileSystem.FileSystem;
      const path = yield* Path.Path;
      const { run, work } = yield* person();
      yield* fileSystem.writeFileString(path.join(work, 'README.md'), 'mine');
      // A directory that takes no file, which the run reaches after it has replaced `README.md`.
      yield* fileSystem.makeDirectory(path.join(work, 'src'));
      yield* fileSystem.chmod(path.join(work, 'src'), 0o555);
      const { exit, shown } = yield* run(falkara, [...create, ...all, '-d', work, '--force']);

      expect(Exit.isFailure(exit)).toBe(true);
      expect(shown).toContain('✖ Creating demo');
      expect((yield* fileSystem.readDirectory(work)).toSorted()).toEqual(['README.md', 'src']);
      expect(yield* fileSystem.readFileString(path.join(work, 'README.md'))).toBe('mine');
    }).pipe(Effect.provide(NodeServices.layer)),
  );

  it.effect('shows with --dry-run what it would do, and does nothing', () =>
    Effect.gen(function* () {
      const fileSystem = yield* FileSystem.FileSystem;
      const path = yield* Path.Path;
      const { run, work } = yield* person();
      yield* fileSystem.writeFileString(path.join(work, 'README.md'), 'mine');
      const args = ['--name', 'demo', '--kind', 'private', '--install', '--force', '--dry-run'];
      const { shown } = yield* run(falkara, [...create, ...args, '-d', work]);

      expect(shown).toContain('would replace README.md');
      expect(shown).toContain('would create package.json');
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
        expect(shown).toContain(`not a terminal. Pass ${missing} instead.`);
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

  it.effect('refuses a name or a directory that no path can hold, and asks again for a name', () =>
    Effect.gen(function* () {
      const fileSystem = yield* FileSystem.FileSystem;
      const path = yield* Path.Path;
      const { run, work } = yield* person();
      const rest = ['--kind', 'private', '--no-install'];
      for (const [name, directory, refused] of [
        ['a?b', path.join(work, 'demo'), '--name'],
        ['...', path.join(work, 'demo'), '--name'],
        ['demo', path.join(work, 'a|b'), '--directory'],
        ['demo', '..', '--directory'],
      ] as const) {
        const args = [...create, '--name', name, '-d', directory, ...rest];
        const { exit, shown } = yield* run(falkara, args);

        expect(Exit.isFailure(exit)).toBe(true);
        expect(shown).toContain(`Invalid value for flag ${refused}`);
      }

      const args = [...create, '-d', path.join(work, 'demo'), ...rest];
      const { exit, shown } = yield* run(falkara, args, 'n?\r^C');
      expect(shown).toContain('Name cannot contain');
      expect(Exit.isFailure(exit)).toBe(true);
      expect(yield* fileSystem.readDirectory(work)).toEqual([]);
    }).pipe(Effect.provide(NodeServices.layer)),
  );

  it('names the directory after the project', () => {
    expect(['My Demo', 'Ünïcode', 'Проект'].map(Naming.toDirectory)).toEqual([
      './my-demo',
      './unicode',
      './workspace',
    ]);
  });

  it.effect('says that --install does nothing yet', () =>
    Effect.gen(function* () {
      const path = yield* Path.Path;
      const { run, work } = yield* person();
      const args = ['--name', 'demo', '--kind', 'private', '--install'];
      const { exit, shown } = yield* run(falkara, [
        ...create,
        ...args,
        '-d',
        path.join(work, 'demo'),
      ]);

      expect(Exit.isSuccess(exit)).toBe(true);
      expect(shown).toContain('Installing dependencies is not implemented yet, and was skipped.');
    }).pipe(Effect.provide(NodeServices.layer)),
  );
});
