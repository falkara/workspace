import { existsSync } from 'node:fs';

import { NodeServices } from '@effect/platform-node';
import { describe, expect, it, layer } from '@effect/vitest';
import accumulator from '@falkara/editor/designs/Accumulator.wiring.json' with { type: 'json' };
import { Kernel } from '@falkara/kernel';
import { Effect, Exit, FileSystem, Layer, Option, Path } from 'effect';
import { TestConsole } from 'effect/testing';

import * as Catalog from '#src/Catalog';
import * as Check from '#src/Check';
import * as Checker from '#src/Checker';
import * as Format from '#src/Format';

const checker = new URL('../../../applications/checker/', import.meta.url);
const module = new URL('build/checker.wasm', checker);

/** Writes a design into a directory of its own, giving its path. */
const written = Effect.fnUntraced(function* (design: unknown) {
  const fileSystem = yield* FileSystem.FileSystem;
  const path = yield* Path.Path;
  const file = path.join(yield* fileSystem.makeTempDirectoryScoped(), 'Sum.wiring.json');
  yield* fileSystem.writeFileString(file, JSON.stringify(design));
  return file;
});

describe('check', () => {
  it.effect('shows every refusal at the box and the port that it names, and fails', () =>
    Effect.gen(function* () {
      const exit = yield* Effect.exit(Check.handler({ design: yield* written({}) }));

      expect(Exit.isFailure(exit)).toBe(true);
      expect((yield* TestConsole.errorLines).join('\n')).toBe(
        'Sum is refused:\n  sum.first: No wire.\n  No output.',
      );
    }).pipe(
      Effect.scoped,
      Effect.provide([
        NodeServices.layer,
        Layer.mock(Kernel)({
          image: 'image',
          check: () =>
            Effect.succeed({
              design: 'Sum',
              accepted: false,
              refusals: [
                { kind: 'missingInput', box: 'sum', port: 'first', message: 'No wire.' },
                { kind: 'noOutput', message: 'No output.' },
              ],
              types: {},
              terms: {},
            }),
        }),
      ]),
    ),
  );
});

// Git does not hold the build of the checker, so the kernel runs only where it was built.
describe.skipIf(!existsSync(module))('check with the kernel of Lean', () => {
  layer(
    Checker.layer({
      glue: new URL('build/checker.mjs', checker),
      module,
      image: new URL('assets/Simulation.export', checker),
    }).pipe(Layer.provideMerge(NodeServices.layer)),
    { timeout: '60 seconds' },
  )((it) => {
    it.effect('accepts the example of the format, and shows its values', () =>
      Effect.gen(function* () {
        yield* Check.handler({ design: yield* written(Format.format.example) });

        expect((yield* TestConsole.logLines).join('\n')).toBe(
          'Sum is accepted.\n  box-4: 1, 3, 5, 7, 9',
        );
      }),
    );

    it.effect('tells the values of several output boxes apart', () =>
      Effect.gen(function* () {
        const [input] = accumulator.boxes;
        const output = (id: string) => ({
          id,
          primitive: 'Wiring.output',
          name: id,
          position: { x: 0, y: 0 },
          parameters: {},
        });
        const wire = (id: string) => ({
          from: { box: input?.id, port: 'signal' },
          to: { box: id, port: 'signal' },
        });
        const { outputs } = yield* Check.check(
          yield* written({
            boxes: [...accumulator.boxes, output('second'), output('third')],
            wires: [...accumulator.wires, wire('second'), wire('third')],
          }),
        );
        const given = [1n, 2n, 2n, 2n, 2n].map((numerator) =>
          expect.objectContaining({ numerator, denominator: 1n }),
        );

        expect(Object.keys(outputs)).toEqual(['box-4', 'second', 'third']);
        expect(outputs['box-4']?.[1]).toMatchObject({ numerator: 3n });
        expect(outputs['second']).toEqual(given);
        expect(outputs['third']).toEqual(given);
      }),
    );
  });
});

describe('catalog', () => {
  it.effect('shows the primitives that hold a text, or says that there are none', () =>
    Effect.gen(function* () {
      yield* Catalog.handler({ search: Option.some('Wiring.delay') });
      yield* Catalog.handler({ search: Option.some('no such thing') });

      expect(yield* TestConsole.logLines).toEqual([
        expect.stringMatching(/^Wiring\.delay \{ initial: \?\w+ \}\n {2}\(input: .*→ \(output: /u),
        'No primitive holds the text.',
      ]);
    }),
  );
});
