import { describe, expect, expectTypeOf, it } from '@effect/vitest';
import { type EffectFunctor, MooreMachine } from '@falkara/simulation';
import { Effect, HashSet, Stream } from 'effect';

import { type Board, generation } from './GameOfLife';

describe('MooreMachine', () => {
  it.effect('counts the living cells of the board before every move and after the last', () =>
    Effect.gen(function* () {
      const system = MooreMachine.make({
        structure: (board: Board) => ({
          output: HashSet.size(board),
          next: (cell: string) => generation(HashSet.add(board, cell)),
        }),
      });

      const outputs = yield* Stream.runCollect(
        Stream.make('1,1').pipe(MooreMachine.behavior(system, HashSet.make('0,1', '2,1'))),
      );

      expect(outputs).toStrictEqual([2, 3]);
    }),
  );

  it('infers the inputs, the outputs, and the state space from the coalgebra structure', () => {
    const system = MooreMachine.make({
      structure: (even: boolean) => ({
        output: even,
        next: (bit: 0 | 1) => (bit === 1 ? !even : even),
      }),
    });

    expectTypeOf(system).toEqualTypeOf<MooreMachine.MooreMachine<0 | 1, boolean, boolean>>();
  });

  it('passes on the failure and the requirements of the stream of inputs', () => {
    const system = MooreMachine.make({
      structure: (even: boolean) => ({
        output: even,
        next: (bit: 0 | 1) => (bit === 1 ? !even : even),
      }),
    });

    const parities = (bits: Stream.Stream<0 | 1, 'Disconnected', 'Sensor'>) =>
      MooreMachine.behavior(system, true, bits);
    const pipedParities = (bits: Stream.Stream<0 | 1, 'Disconnected', 'Sensor'>) =>
      bits.pipe(MooreMachine.behavior(system, true));

    expectTypeOf(parities).returns.toEqualTypeOf<
      Stream.Stream<boolean, 'Disconnected', 'Sensor'>
    >();
    expectTypeOf(pipedParities).returns.toEqualTypeOf<
      Stream.Stream<boolean, 'Disconnected', 'Sensor'>
    >();
  });

  it('unites the failure and the requirements of its transitions with those of the inputs', () => {
    const system = MooreMachine.makeEffect({
      structure: (even: boolean) => ({
        output: even,
        next: (bit: 0 | 1) => (bit === 1 ? Effect.fail('Noise' as const) : Effect.succeed(even)),
      }),
    });

    const parities = (bits: Stream.Stream<0 | 1, 'Disconnected', 'Sensor'>) =>
      bits.pipe(MooreMachine.behaviorEffect(system, true));

    expectTypeOf(parities).returns.toEqualTypeOf<
      Stream.Stream<boolean, 'Disconnected' | 'Noise', 'Sensor'>
    >();
  });

  it('maps the outputs and the inputs of a machine with effects and keeps its effects', () => {
    const system = MooreMachine.makeEffect({
      structure: (even: boolean) => ({
        output: even,
        next: (bit: 0 | 1) => Effect.succeed(bit === 1 ? !even : even),
      }),
    });
    const mapped = system.pipe(
      MooreMachine.mapInput((flip: boolean) => (flip ? 1 : 0)),
      MooreMachine.mapOutput((even) => (even ? 'even' : 'odd')),
    );

    expectTypeOf(mapped).toEqualTypeOf<
      MooreMachine.MooreMachine<
        boolean,
        'even' | 'odd',
        boolean,
        EffectFunctor.EffectFunctor<never, never>
      >
    >();
  });
});
