import { NodeServices } from '@effect/platform-node';
import { describe, expect, it } from '@effect/vitest';
import * as Naming from '@falkara/project/Naming';
import { Cause, Effect, Exit, FileSystem, Path, Result } from 'effect';

import * as Falkara from '#src/Falkara';

import { free } from '../../project/test/Programs';
import { person } from '../test/Person';

const nowhere = new URL('nowhere/', import.meta.url);
const falkara = Falkara.command(
  { name: 'falkara', version: '1.2.3', description: 'The command line.' },
  { checker: { glue: nowhere, module: nowhere, image: nowhere }, selfHosted: nowhere },
);

const create = ['workspace', 'create'];
const all = ['--name', 'demo', '--owner', 'me', '--kind', 'private', '--no-install'];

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
        const { run, ran, work } = yield* person();
        const directory = path.join(work, 'deep', 'demo');
        const args = ['--name', '@me/Demo', '--owner', 'me', '--kind', kind, '--no-install'];
        const { exit, shown } = yield* run(falkara, [...create, ...args, '-d', directory]);

        expect(Exit.isSuccess(exit)).toBe(true);
        expect(shown).toContain(`cd ${directory}`);
        expect(shown).toContain('Not on GitHub yet');
        expect(ran).toEqual([]);
        expect(yield* fileSystem.readDirectory(path.dirname(directory))).toEqual(['demo']);
        const files = yield* fileSystem.readDirectory(directory, { recursive: true });
        expect(files).toEqual(
          expect.arrayContaining([
            '.gitignore',
            'README.md',
            'alchemy.run.ts',
            'tsconfig.json',
            main,
          ]),
        );
        const stack = yield* fileSystem.readFileString(path.join(directory, 'alchemy.run.ts'));
        expect(stack).toContain("owner: 'me',");
        expect(stack).toContain("name: 'demo',");
        expect(stack).not.toContain('{{');
        const manifest = JSON.parse(
          yield* fileSystem.readFileString(path.join(directory, 'package.json')),
        );
        expect(manifest.name).toBe('@me/Demo');
        expect(manifest).toHaveProperty(field);
        expect(manifest.scripts.deploy).toBe('alchemy deploy --stage production');
        // The platform of Alchemy is a dependency of an application already, and never named twice.
        const packages = [manifest.dependencies, manifest.devDependencies].flatMap((record) =>
          Object.keys(record ?? {}),
        );
        expect(packages).toEqual(
          expect.arrayContaining(['alchemy', '@alchemy.run/github', '@effect/platform-node']),
        );
        expect(new Set(packages).size).toBe(packages.length);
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
      const { run, ran, work } = yield* person();
      yield* fileSystem.writeFileString(path.join(work, 'README.md'), 'mine');
      const args = [...all.slice(0, 6), '--install', '--force', '--dry-run'];
      const { shown } = yield* run(falkara, [...create, ...args, '-d', work]);

      expect(ran).toEqual([]);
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
        [2, '--owner'],
        [4, '--kind'],
        [6, '--install'],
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
      const first = yield* run(falkara, [...create, '-d', path.join(work, 'first')], 'y\rme\r\rn');

      expect(first.asked).toEqual(['telemetry', 'name', 'owner', 'kind', 'install']);
      expect(first.shown).toContain(`by deleting ${decision}.`);
      expect(yield* fileSystem.readDirectory(work)).toEqual(['first']);
      const answer = yield* fileSystem.readFileString(decision);
      expect(JSON.parse(answer)).toMatchObject({ granted: true });

      const second = yield* run(falkara, [...create, '-d', path.join(work, 'second')], '\rme\r\rn');
      expect(second.asked).toEqual(['name', 'owner', 'kind', 'install']);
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
      const rest = ['--owner', 'me', '--kind', 'private', '--no-install'];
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

  it('takes for an owner only what GitHub takes for the name of an account', () => {
    const taken = (owner: string) => Result.isSuccess(Naming.validateOwner(owner));

    expect(['me', 'My-Org', 'a1', 'a'.repeat(39)].filter(taken)).toHaveLength(4);
    expect(
      ['', '-me', 'me-', 'a--b', "a'b", 'a/b', 'a b', 'a'.repeat(40), 'a-'.repeat(25)].filter(
        taken,
      ),
    ).toEqual([]);
  });
});

describe('falkara workspace create --install', () => {
  const install = [...create, ...all.slice(0, 6), '--install'];

  it.effect('has Alchemy create the repository, and pushes the files of the project to it', () =>
    Effect.gen(function* () {
      const fileSystem = yield* FileSystem.FileSystem;
      const path = yield* Path.Path;
      const { run, ran, work } = yield* person(free);
      yield* fileSystem.writeFileString(path.join(work, 'notes.md'), 'mine');
      const { exit, shown } = yield* run(falkara, [...install, '-d', work]);

      expect(Exit.isSuccess(exit)).toBe(true);
      expect(shown).not.toContain('Not on GitHub yet');
      const lines = ran.map(({ line }) => line);
      expect(lines.map((line) => line.split(' ').slice(0, 2).join(' '))).toEqual([
        'git ls-remote',
        'npm install',
        'npm run',
        'git init',
        'git add',
        'git commit',
        'git remote',
        'git push',
      ]);
      expect(lines[0]).toBe('git ls-remote git@github.com:me/demo.git');
      expect(lines[2]).toBe('npm run deploy -- --yes');
      expect(lines[4]).toContain('alchemy.run.ts');
      expect(lines[4]).toContain('package-lock.json');
      expect(lines[4]).not.toContain('notes.md');
      expect(ran.slice(1).every(({ directory }) => directory === work)).toBe(true);
      // Nobody said yes to telemetry, so Alchemy sends none either.
      expect(ran[2]?.environment).toEqual({ DO_NOT_TRACK: '1' });
    }).pipe(Effect.provide(NodeServices.layer)),
  );

  it.effect('leaves a repository alone that is already there, and writes nothing', () =>
    Effect.gen(function* () {
      const fileSystem = yield* FileSystem.FileSystem;
      const { run, ran, work } = yield* person();
      const { exit, shown } = yield* run(falkara, [...install, '-d', work]);

      expect(Exit.isFailure(exit)).toBe(true);
      expect(shown).toContain('me/demo already exists on GitHub.');
      expect(ran).toHaveLength(1);
      expect(yield* fileSystem.readDirectory(work)).toEqual([]);
    }).pipe(Effect.provide(NodeServices.layer)),
  );

  it.effect('says what Git says where it cannot reach GitHub, and writes nothing', () =>
    Effect.gen(function* () {
      const fileSystem = yield* FileSystem.FileSystem;
      const { run, work } = yield* person(() => ({
        exitCode: 128,
        output: 'git@github.com: Permission denied (publickey).',
      }));
      const { exit, shown } = yield* run(falkara, [...install, '-d', work]);

      expect(Exit.isFailure(exit)).toBe(true);
      expect(shown).toContain('`git ls-remote` failed.');
      expect(shown).toContain('Permission denied (publickey).');
      expect(yield* fileSystem.readDirectory(work)).toEqual([]);
    }).pipe(Effect.provide(NodeServices.layer)),
  );

  it.effect('stops at the program that fails, and keeps the project', () =>
    Effect.gen(function* () {
      const fileSystem = yield* FileSystem.FileSystem;
      const { run, ran, work } = yield* person((line) =>
        line.startsWith('npm run') ? { exitCode: 1, output: '' } : free(line),
      );
      const { exit, shown } = yield* run(falkara, [...install, '-d', work]);

      expect(Exit.isFailure(exit)).toBe(true);
      expect(shown).toContain('`npm run deploy` failed.');
      expect(ran.at(-1)?.line).toContain('npm run deploy');
      expect(yield* fileSystem.readDirectory(work)).toContain('package.json');
    }).pipe(Effect.provide(NodeServices.layer)),
  );
});
