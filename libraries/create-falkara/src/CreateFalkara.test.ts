import { NodeServices } from '@effect/platform-node';
import { describe, expect, it } from '@effect/vitest';
import { Effect, Exit, FileSystem, Path } from 'effect';

import * as CreateFalkara from '#src/CreateFalkara';

import { person } from '../../falkara/test/Person';
import { free } from '../../project/test/Programs';

const createFalkara = CreateFalkara.command({
  name: 'create-falkara',
  version: '1.2.3',
  description: 'The starting point.',
});

describe('create-falkara', () => {
  it.effect('greets, then asks for the product and everything the product needs', () =>
    Effect.gen(function* () {
      const fileSystem = yield* FileSystem.FileSystem;
      const { run, work, decision } = yield* person(free);
      // Left at the last question, as a run that ends would write into the directory of the test.
      const { shown, asked } = yield* run(createFalkara, [], '\rme\r\r\rn^C');

      expect(asked).toEqual(['product', 'owner', 'name', 'kind', 'install', 'telemetry']);
      expect(shown.indexOf('(o o)')).toBeLessThan(shown.indexOf('What do you create?'));
      expect(shown.split('(o o)')).toHaveLength(2);
      expect(yield* fileSystem.exists(decision)).toBe(false);
      expect(yield* fileSystem.readDirectory(work)).toEqual([]);
    }).pipe(Effect.provide(NodeServices.layer)),
  );

  it.effect('names the command of a product where there is no terminal to ask in', () =>
    Effect.gen(function* () {
      const { run } = yield* person();
      const { exit, shown } = yield* run(createFalkara, []);

      expect(Exit.isFailure(exit)).toBe(true);
      expect(shown).toContain('Run `create-falkara workspace` instead.');
    }).pipe(Effect.provide(NodeServices.layer)),
  );
});

describe('create-falkara workspace', () => {
  it.effect('greets, asks about telemetry last, and then creates the project', () =>
    Effect.gen(function* () {
      const fileSystem = yield* FileSystem.FileSystem;
      const path = yield* Path.Path;
      const { run, work, decision } = yield* person(free);
      const args = ['workspace', '-d', path.join(work, 'demo')];
      const { exit, shown, asked } = yield* run(createFalkara, args, 'me\r\r\rnn');

      expect(Exit.isSuccess(exit)).toBe(true);
      expect(asked).toEqual(['owner', 'name', 'kind', 'install', 'telemetry']);
      expect(shown.indexOf('(o o)')).toBeLessThan(shown.indexOf('Which GitHub account owns it?'));
      expect(shown.indexOf('Send anonymous usage data?')).toBeLessThan(shown.indexOf('Creating'));
      expect(yield* fileSystem.exists(path.join(work, 'demo', 'package.json'))).toBe(true);
      expect(yield* fileSystem.exists(decision)).toBe(true);
    }).pipe(Effect.provide(NodeServices.layer)),
  );
});
