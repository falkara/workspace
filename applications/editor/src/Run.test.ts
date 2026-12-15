import { describe, expect, it } from '@effect/vitest';
import { Effect, Exit, Option, Rational, Schema } from 'effect';

import * as Design from '#src/Design';
import * as Diagnostics from '#src/Diagnostics';
import * as Run from '#src/Run';

import accumulatorDiagnostics from '../designs/Accumulator.wiring.diagnostics.json';
import accumulatorFile from '../designs/Accumulator.wiring.json';
import parityDiagnostics from '../designs/Parity.wiring.diagnostics.json';
import parityFile from '../designs/Parity.wiring.json';
import thresholdDiagnostics from '../designs/Threshold.wiring.diagnostics.json';
import thresholdFile from '../designs/Threshold.wiring.json';
import twiceDiagnostics from '../designs/Twice.wiring.diagnostics.json';
import twiceFile from '../designs/Twice.wiring.json';

/** A rational number as a design file writes it. */
const rational = { numerator: '2', denominator: '1' };

describe('run', () => {
  it.effect.each([
    {
      name: 'Accumulator',
      file: accumulatorFile,
      diagnostics: accumulatorDiagnostics,
      expected: ['1', '3', '5', '7', '9'],
    },
    {
      name: 'Twice',
      file: twiceFile,
      diagnostics: twiceDiagnostics,
      expected: ['2', '8', '18', '32', '50'],
    },
    {
      name: 'Threshold',
      file: thresholdFile,
      diagnostics: thresholdDiagnostics,
      expected: ['1', '3', '5', '0', '2'],
    },
    {
      name: 'Parity',
      file: parityFile,
      diagnostics: parityDiagnostics,
      expected: ['true', 'false', 'true', 'true', 'false'],
    },
  ])(
    'runs the term of $name by Falkara Simulation and gives the outputs the kernel of Lean gives, by its output box',
    ({ file, diagnostics, expected }) =>
      Effect.gen(function* () {
        const design = yield* Schema.decodeUnknownEffect(Design.Design)(file);
        const { run } = yield* Schema.decodeUnknownEffect(Diagnostics.Diagnostics)(diagnostics);
        const given = yield* Effect.fromOption(Option.fromNullishOr(run));
        const outputs = yield* Run.run(design, given);
        expect(Object.values(Run.outputsOf(design, outputs))).toEqual([expected]);
      }),
  );

  it.effect(
    'fails with a fault where the program gives another value than the kernel of Lean',
    () =>
      Effect.gen(function* () {
        const design = yield* Schema.decodeUnknownEffect(Design.Design)(accumulatorFile);
        const { run } = yield* Schema.decodeUnknownEffect(Diagnostics.Diagnostics)(
          accumulatorDiagnostics,
        );
        const given = yield* Effect.fromOption(Option.fromNullishOr(run));
        const exit = yield* Effect.exit(
          Run.run(design, {
            ...given,
            outputs: given.outputs.map((value, index) =>
              index === 2 ? Rational.fromBigInt(6n) : value,
            ),
          }),
        );
        expect(exit).toEqual(
          Exit.fail(
            new Run.Fault({
              reason:
                'The program gives another value than the kernel of Lean at output 3, so the editor shows none of its outputs.',
            }),
          ),
        );
      }),
  );

  it.effect(
    'fails with a fault where the kernel of Lean gives a boolean and the program a rational number',
    () =>
      Effect.gen(function* () {
        const design = yield* Schema.decodeEffect(Design.Design)(thresholdFile);
        const { run } = yield* Schema.decodeUnknownEffect(Diagnostics.Diagnostics)(
          thresholdDiagnostics,
        );
        const given = yield* Effect.fromOption(Option.fromNullishOr(run));
        const exit = yield* Effect.exit(
          Run.run(design, {
            ...given,
            outputs: given.outputs.map((value, index) => (index === 3 ? false : value)),
          }),
        );
        expect(exit).toEqual(
          Exit.fail(
            new Run.Fault({
              reason:
                'The program gives another value than the kernel of Lean at output 4, so the editor shows none of its outputs.',
            }),
          ),
        );
      }),
  );

  it.effect.each([
    {
      label: 'a power to a negative integer and to a positive one',
      primitive: 'Operation.power',
      first: { opening: [{ numerator: '-2', denominator: '3' }], rest: rational },
      second: { opening: [{ integer: '-3' }], rest: { integer: '3' } },
      outputs: [Rational.makeUnsafe(-27n, 8n), Rational.fromBigInt(8n)],
      expected: Exit.succeed(['-27/8', '8']),
    },
    {
      label: 'a power to an integer that no number of JavaScript holds exactly',
      primitive: 'Operation.power',
      first: { opening: [], rest: { numerator: '1', denominator: '1' } },
      second: { opening: [], rest: { integer: '9007199254740993' } },
      outputs: [Rational.fromBigInt(1n)],
      expected: Exit.fail(
        new Run.Fault({ reason: 'The program cannot compute `Power` at its operands.' }),
      ),
    },
    {
      label: 'a power to a rational number, which is no exponent',
      primitive: 'Operation.power',
      first: { opening: [], rest: rational },
      second: { opening: [], rest: rational },
      outputs: [Rational.fromBigInt(4n)],
      expected: Exit.fail(
        new Run.Fault({
          reason: 'A machine of the program meets a signal of another shape than it takes.',
        }),
      ),
    },
    {
      label: 'a square root to three decimal places and a root of the degree 0',
      primitive: 'Operation.root',
      first: { opening: [], rest: rational },
      second: { opening: [{ integer: '2' }], rest: { integer: '0' } },
      outputs: [Rational.makeUnsafe(1414n, 1000n), Rational.fromBigInt(0n)],
      expected: Exit.succeed(['707/500', '0']),
    },
    {
      label: 'a logarithm of a number below 1 and of a negative one',
      primitive: 'Operation.logarithm',
      first: { opening: [{ integer: '10' }], rest: { integer: '2' } },
      second: {
        opening: [{ numerator: '1', denominator: '100' }],
        rest: { numerator: '-5', denominator: '1' },
      },
      outputs: [-2n, 0n],
      expected: Exit.succeed(['-2', '0']),
    },
    {
      label: 'a modulo of a negative integer and one by zero',
      primitive: 'Operation.modulo',
      first: { opening: [{ integer: '-7' }], rest: { integer: '7' } },
      second: { opening: [{ integer: '3' }], rest: { integer: '0' } },
      outputs: [2n, 7n],
      expected: Exit.succeed(['2', '7']),
    },
    {
      label: 'a comparison of a lesser, an equal and a greater rational number',
      primitive: 'Operation.compare',
      first: {
        opening: [{ numerator: '1', denominator: '2' }, rational],
        rest: { numerator: '5', denominator: '2' },
      },
      second: { opening: [], rest: rational },
      outputs: [-1, 0, 1] as const,
      expected: Exit.succeed(['<', '=', '>']),
    },
  ])(
    'runs an operation upon the values of its input boxes: $label',
    ({ primitive, first, second, outputs, expected }) =>
      Effect.gen(function* () {
        const position = { x: 0, y: 0 };
        const design = yield* Schema.decodeEffect(Design.Design)({
          boxes: [
            {
              id: 'box-1',
              primitive: 'Wiring.input',
              position,
              parameters: {},
              values: { inputs: first },
            },
            {
              id: 'box-2',
              primitive: 'Wiring.input',
              position,
              parameters: {},
              values: { inputs: second },
            },
            // The places of a root, the one operation of three operands.
            {
              id: 'box-4',
              primitive: 'Wiring.input',
              position,
              parameters: {},
              values: { inputs: { opening: [], rest: { integer: '3' } } },
            },
            { id: 'box-3', primitive, position, parameters: {} },
          ],
          wires: [],
        });
        const exit = yield* Effect.exit(
          Run.run(design, {
            term: { _tag: 'Box', id: 'box-3' },
            state: { _tag: 'Box', id: 'box-3' },
            inputs:
              primitive === 'Operation.root' ? ['box-1', 'box-2', 'box-4'] : ['box-1', 'box-2'],
            outputs,
          }),
        );
        expect(Exit.map(exit, (outputs) => outputs.map(Run.textOf))).toEqual(expected);
      }),
  );

  it.effect('fails with a fault where a delay of the term has no value of its parameter', () =>
    Effect.gen(function* () {
      const design = yield* Schema.decodeEffect(Design.Design)(twiceFile);
      const { run } = yield* Schema.decodeUnknownEffect(Diagnostics.Diagnostics)(twiceDiagnostics);
      const given = yield* Effect.fromOption(Option.fromNullishOr(run));
      const exit = yield* Effect.exit(
        Run.run(
          {
            ...design,
            boxes: design.boxes.map((box) => (box.id === 'box-4' ? { ...box, values: {} } : box)),
          },
          given,
        ),
      );
      expect(exit).toEqual(
        Exit.fail(new Run.Fault({ reason: 'A box of the run takes no value of its parameter.' })),
      );
    }),
  );
});
