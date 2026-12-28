// Written by the translator from `Falkara.Simulation.Coalgebra.MooreMachine`, so every change by hand is lost when the translator runs.
import { describe, expect, it } from '@effect/vitest';
import { Effect, Function, Option, Rational, Result, Schema, Stream } from 'effect';

import * as MealyMachine from '#src/Coalgebra/MealyMachine';
import * as MooreMachine from '#src/Coalgebra/MooreMachine';

describe('Coalgebra/MooreMachine', () => {
  /** A schema of the table of a function from three values, its value at each of them. */
  const tableOf = <Value extends Schema.Constraint>(value: Value) =>
    Schema.Tuple([value, value, value]);

  /** In every lawful monad, the behavior of the machine that maps every output of a Moore machine maps every output of the behavior of the machine. */
  it.prop(
    'MooreMachine.behaviorM_mapOutput',
    {
      machineTable: tableOf(
        Schema.Struct({
          output: Schema.Literals([0, 1, 2]),
          next: tableOf(Schema.Result(Schema.Literals([0, 1, 2]), Schema.Literals([0, 1, 2]))),
        }),
      ),
      f: tableOf(Schema.Literals([0, 1, 2])),
      state: Schema.Literals([0, 1, 2]),
      inputs: Schema.Array(Schema.Literals([0, 1, 2])),
      count: Schema.Literals([0, 1, 2, 3, 4]),
    },
    ({ machineTable, f, state, inputs, count }) => {
      const machine = MooreMachine.makeEffect({
        structure: (state: 0 | 1 | 2) => ({
          output: machineTable[state].output,
          next: (input: 0 | 1 | 2) => Effect.fromResult(machineTable[state].next[input]),
        }),
      });
      const actual = Effect.runSync(
        Effect.result(
          Stream.runCollect(
            Stream.take(
              Stream.take(
                MooreMachine.behaviorEffect(
                  MooreMachine.mapOutput(machine, (output: 0 | 1 | 2) => f[output]),
                  state,
                  Stream.fromIterable(inputs),
                ),
                count,
              ),
              inputs.length,
            ),
          ),
        ),
      );
      const expected = Effect.runSync(
        Effect.result(
          Stream.runCollect(
            Stream.take(
              Stream.take(
                Stream.map(
                  MooreMachine.behaviorEffect(machine, state, Stream.fromIterable(inputs)),
                  (output: 0 | 1 | 2) => f[output],
                ),
                count,
              ),
              inputs.length,
            ),
          ),
        ),
      );
      expect(actual).toEqual(expected);
    },
  );

  /** In every lawful monad, the behavior of the machine that maps every input of a Moore machine is the behavior of the machine upon the mapped inputs. */
  it.prop(
    'MooreMachine.behaviorM_mapInput',
    {
      machineTable: tableOf(
        Schema.Struct({
          output: Schema.Literals([0, 1, 2]),
          next: tableOf(Schema.Result(Schema.Literals([0, 1, 2]), Schema.Literals([0, 1, 2]))),
        }),
      ),
      f: tableOf(Schema.Literals([0, 1, 2])),
      state: Schema.Literals([0, 1, 2]),
      inputs: Schema.Array(Schema.Literals([0, 1, 2])),
      count: Schema.Literals([0, 1, 2, 3, 4]),
    },
    ({ machineTable, f, state, inputs, count }) => {
      const machine = MooreMachine.makeEffect({
        structure: (state: 0 | 1 | 2) => ({
          output: machineTable[state].output,
          next: (input: 0 | 1 | 2) => Effect.fromResult(machineTable[state].next[input]),
        }),
      });
      const actual = Effect.runSync(
        Effect.result(
          Stream.runCollect(
            Stream.take(
              Stream.take(
                MooreMachine.behaviorEffect(
                  MooreMachine.mapInput(machine, (input: 0 | 1 | 2) => f[input]),
                  state,
                  Stream.fromIterable(inputs),
                ),
                count,
              ),
              inputs.length,
            ),
          ),
        ),
      );
      const expected = Effect.runSync(
        Effect.result(
          Stream.runCollect(
            Stream.take(
              Stream.take(
                MooreMachine.behaviorEffect(
                  machine,
                  state,
                  Stream.map(Stream.fromIterable(inputs), (input: 0 | 1 | 2) => f[input]),
                ),
                count,
              ),
              inputs.length,
            ),
          ),
        ),
      );
      expect(actual).toEqual(expected);
    },
  );

  /**
   * The behavior of a Moore machine at a state upon a stream of inputs opens with the output of the state and goes on with the behavior at the state that the first input leads to upon the rest of the inputs.
   *
   * @see https://doi.org/10.1017/CBO9781316823187 Exercise 2.2.8.1 on streams rather than lists
   */
  it.prop(
    'MooreMachine.behavior_eq',
    {
      machineTable: tableOf(
        Schema.Struct({
          output: Schema.Literals([0, 1, 2]),
          next: tableOf(Schema.Literals([0, 1, 2])),
        }),
      ),
      state: Schema.Literals([0, 1, 2]),
      inputs: Schema.NonEmptyArray(Schema.Literals([0, 1, 2])),
    },
    ({ machineTable, state, inputs }) => {
      const machine = MooreMachine.make({
        structure: (state: 0 | 1 | 2) => ({
          output: machineTable[state].output,
          next: (input: 0 | 1 | 2) => machineTable[state].next[input],
        }),
      });
      const step = machine.structure(state);
      const actual = Effect.runSync(
        Stream.runCollect(
          Stream.take(
            MooreMachine.behavior(machine, state, Stream.fromIterable(inputs)),
            inputs.length,
          ),
        ),
      );
      const expected = Effect.runSync(
        Stream.runCollect(
          Stream.take(
            Stream.prepend(
              MooreMachine.behavior(
                machine,
                step.next(inputs[0]),
                Stream.drop(Stream.fromIterable(inputs), 1),
              ),
              [step.output],
            ),
            inputs.length,
          ),
        ),
      );
      expect(actual).toHaveLength(inputs.length);
      expect(actual).toEqual(expected);
    },
  );

  /** The behavior of the machine that maps every output of a Moore machine maps every output of the behavior of the machine. */
  it.prop(
    'MooreMachine.behavior_mapOutput',
    {
      machineTable: tableOf(
        Schema.Struct({
          output: Schema.Literals([0, 1, 2]),
          next: tableOf(Schema.Literals([0, 1, 2])),
        }),
      ),
      f: tableOf(Schema.Literals([0, 1, 2])),
      state: Schema.Literals([0, 1, 2]),
      inputs: Schema.Array(Schema.Literals([0, 1, 2])),
    },
    ({ machineTable, f, state, inputs }) => {
      const machine = MooreMachine.make({
        structure: (state: 0 | 1 | 2) => ({
          output: machineTable[state].output,
          next: (input: 0 | 1 | 2) => machineTable[state].next[input],
        }),
      });
      const actual = Effect.runSync(
        Stream.runCollect(
          Stream.take(
            MooreMachine.behavior(
              MooreMachine.mapOutput(machine, (output: 0 | 1 | 2) => f[output]),
              state,
              Stream.fromIterable(inputs),
            ),
            inputs.length,
          ),
        ),
      );
      const expected = Effect.runSync(
        Stream.runCollect(
          Stream.take(
            Stream.map(
              MooreMachine.behavior(machine, state, Stream.fromIterable(inputs)),
              (output: 0 | 1 | 2) => f[output],
            ),
            inputs.length,
          ),
        ),
      );
      expect(actual).toHaveLength(inputs.length);
      expect(actual).toEqual(expected);
    },
  );

  /** The behavior of the machine that maps every input before a Moore machine takes it is the behavior of the machine upon the mapped inputs. */
  it.prop(
    'MooreMachine.behavior_mapInput',
    {
      machineTable: tableOf(
        Schema.Struct({
          output: Schema.Literals([0, 1, 2]),
          next: tableOf(Schema.Literals([0, 1, 2])),
        }),
      ),
      f: tableOf(Schema.Literals([0, 1, 2])),
      state: Schema.Literals([0, 1, 2]),
      inputs: Schema.Array(Schema.Literals([0, 1, 2])),
    },
    ({ machineTable, f, state, inputs }) => {
      const machine = MooreMachine.make({
        structure: (state: 0 | 1 | 2) => ({
          output: machineTable[state].output,
          next: (input: 0 | 1 | 2) => machineTable[state].next[input],
        }),
      });
      const actual = Effect.runSync(
        Stream.runCollect(
          Stream.take(
            MooreMachine.behavior(
              MooreMachine.mapInput(machine, (input: 0 | 1 | 2) => f[input]),
              state,
              Stream.fromIterable(inputs),
            ),
            inputs.length,
          ),
        ),
      );
      const expected = Effect.runSync(
        Stream.runCollect(
          Stream.take(
            MooreMachine.behavior(
              machine,
              state,
              Stream.map(Stream.fromIterable(inputs), (input: 0 | 1 | 2) => f[input]),
            ),
            inputs.length,
          ),
        ),
      );
      expect(actual).toHaveLength(inputs.length);
      expect(actual).toEqual(expected);
    },
  );

  /** The Mealy machine of a Moore machine behaves upon every stream of inputs as the Moore machine. */
  it.prop(
    'MooreMachine.behavior_toMealyMachine',
    {
      machineTable: tableOf(
        Schema.Struct({
          output: Schema.Literals([0, 1, 2]),
          next: tableOf(Schema.Literals([0, 1, 2])),
        }),
      ),
      state: Schema.Literals([0, 1, 2]),
      inputs: Schema.Array(Schema.Literals([0, 1, 2])),
    },
    ({ machineTable, state, inputs }) => {
      const machine = MooreMachine.make({
        structure: (state: 0 | 1 | 2) => ({
          output: machineTable[state].output,
          next: (input: 0 | 1 | 2) => machineTable[state].next[input],
        }),
      });
      const actual = Effect.runSync(
        Stream.runCollect(
          Stream.take(
            MealyMachine.behavior(
              MooreMachine.toMealyMachine(machine),
              state,
              Stream.fromIterable(inputs),
            ),
            inputs.length,
          ),
        ),
      );
      const expected = Effect.runSync(
        Stream.runCollect(
          Stream.take(
            MooreMachine.behavior(machine, state, Stream.fromIterable(inputs)),
            inputs.length,
          ),
        ),
      );
      expect(actual).toHaveLength(inputs.length);
      expect(actual).toEqual(expected);
    },
  );

  /** Checks the value that the kernel of Lean computes for the outputs of the machine of doubled sums from 1 upon 1, 2, and then 3 without end. */
  it('behavior', () => {
    const actual = Effect.runSync(
      Stream.runCollect(
        Stream.take(
          MooreMachine.behavior(
            MooreMachine.make({
              structure: (state: Rational.Rational) => ({
                output: Rational.multiply(state, Rational.fromBigInt(2n)),
                next: (input: Rational.Rational) => Rational.sum(state, input),
              }),
            }),
            Rational.fromBigInt(1n),
            Stream.prepend(
              Stream.prepend(Stream.forever(Stream.succeed(Rational.fromBigInt(3n))), [
                Rational.fromBigInt(2n),
              ]),
              [Rational.fromBigInt(1n)],
            ),
          ),
          3,
        ),
      ),
    );
    const expected = [Rational.fromBigInt(2n), Rational.fromBigInt(4n), Rational.fromBigInt(8n)];
    expect(actual).toEqual(expected);
  });

  /** Checks the value that the kernel of Lean computes for the outputs of the machine of doubled sums from 1, each less 1, upon 1, 2, and then 3 without end. */
  it('mapOutput', () => {
    const actual = Effect.runSync(
      Stream.runCollect(
        Stream.take(
          MooreMachine.behavior(
            MooreMachine.mapOutput(
              MooreMachine.make({
                structure: (state: Rational.Rational) => ({
                  output: Rational.multiply(state, Rational.fromBigInt(2n)),
                  next: (input: Rational.Rational) => Rational.sum(state, input),
                }),
              }),
              (output: Rational.Rational) => Rational.subtract(output, Rational.fromBigInt(1n)),
            ),
            Rational.fromBigInt(1n),
            Stream.prepend(
              Stream.prepend(Stream.forever(Stream.succeed(Rational.fromBigInt(3n))), [
                Rational.fromBigInt(2n),
              ]),
              [Rational.fromBigInt(1n)],
            ),
          ),
          3,
        ),
      ),
    );
    const expected = [Rational.fromBigInt(1n), Rational.fromBigInt(3n), Rational.fromBigInt(7n)];
    expect(actual).toEqual(expected);
  });

  /** Checks the value that the kernel of Lean computes for the outputs of the machine of doubled sums from 1 upon 1, 2, and then 3 without end, each tripled before the machine takes it. */
  it('mapInput', () => {
    const actual = Effect.runSync(
      Stream.runCollect(
        Stream.take(
          MooreMachine.behavior(
            MooreMachine.mapInput(
              MooreMachine.make({
                structure: (state: Rational.Rational) => ({
                  output: Rational.multiply(state, Rational.fromBigInt(2n)),
                  next: (input: Rational.Rational) => Rational.sum(state, input),
                }),
              }),
              (input: Rational.Rational) => Rational.multiply(input, Rational.fromBigInt(3n)),
            ),
            Rational.fromBigInt(1n),
            Stream.prepend(
              Stream.prepend(Stream.forever(Stream.succeed(Rational.fromBigInt(3n))), [
                Rational.fromBigInt(2n),
              ]),
              [Rational.fromBigInt(1n)],
            ),
          ),
          3,
        ),
      ),
    );
    const expected = [Rational.fromBigInt(2n), Rational.fromBigInt(8n), Rational.fromBigInt(20n)];
    expect(actual).toEqual(expected);
  });

  /** Checks the value that the kernel of Lean computes for the outputs of the Mealy machine of the machine of doubled sums from 1 upon 1, 2, and then 3 without end. */
  it('toMealyMachine', () => {
    const actual = Effect.runSync(
      Stream.runCollect(
        Stream.take(
          MealyMachine.behavior(
            MooreMachine.toMealyMachine(
              MooreMachine.make({
                structure: (state: Rational.Rational) => ({
                  output: Rational.multiply(state, Rational.fromBigInt(2n)),
                  next: (input: Rational.Rational) => Rational.sum(state, input),
                }),
              }),
            ),
            Rational.fromBigInt(1n),
            Stream.prepend(
              Stream.prepend(Stream.forever(Stream.succeed(Rational.fromBigInt(3n))), [
                Rational.fromBigInt(2n),
              ]),
              [Rational.fromBigInt(1n)],
            ),
          ),
          3,
        ),
      ),
    );
    const expected = [Rational.fromBigInt(2n), Rational.fromBigInt(4n), Rational.fromBigInt(8n)];
    expect(actual).toEqual(expected);
  });

  /** Checks the value that the kernel of Lean computes for the outputs of the Mealy machine of the machine of doubled sums from 1 whose every transition is a computation upon 1, 2, and then none, which fails with its state upon none. */
  it('toMealyMachineEffect', () => {
    const actual = [0, 1, 2, 3, 4].map((count) =>
      Effect.runSync(
        Effect.result(
          Stream.runCollect(
            Stream.take(
              MealyMachine.behaviorEffect(
                MooreMachine.toMealyMachineEffect(
                  MooreMachine.makeEffect({
                    structure: (state: Rational.Rational) => ({
                      output: Rational.multiply(state, Rational.fromBigInt(2n)),
                      next: (input: Option.Option<Rational.Rational>) =>
                        Option.getOrElse(
                          Option.map(input, (number: Rational.Rational) =>
                            Effect.succeed(Rational.sum(state, number)),
                          ),
                          Function.constant(Effect.fail(state)),
                        ),
                    }),
                  }),
                ),
                Rational.fromBigInt(1n),
                Stream.prepend(
                  Stream.prepend(Stream.forever(Stream.succeed(Option.none())), [
                    Option.some(Rational.fromBigInt(2n)),
                  ]),
                  [Option.some(Rational.fromBigInt(1n))],
                ),
              ),
              count,
            ),
          ),
        ),
      ),
    );
    const expected = [
      Result.succeed([]),
      Result.succeed([Rational.fromBigInt(2n)]),
      Result.succeed([Rational.fromBigInt(2n), Rational.fromBigInt(4n)]),
      Result.fail(Rational.fromBigInt(4n)),
      Result.fail(Rational.fromBigInt(4n)),
    ];
    expect(actual).toEqual(expected);
  });

  /** Checks the value that the kernel of Lean computes for the outputs of the machine of doubled sums from 1 whose every transition is a computation upon 1, 2, and then none, which fails with its state upon none. */
  it('behaviorM', () => {
    const actual = [0, 1, 2, 3, 4].map((count) =>
      Effect.runSync(
        Effect.result(
          Stream.runCollect(
            Stream.take(
              MooreMachine.behaviorEffect(
                MooreMachine.makeEffect({
                  structure: (state: Rational.Rational) => ({
                    output: Rational.multiply(state, Rational.fromBigInt(2n)),
                    next: (input: Option.Option<Rational.Rational>) =>
                      Option.getOrElse(
                        Option.map(input, (number: Rational.Rational) =>
                          Effect.succeed(Rational.sum(state, number)),
                        ),
                        Function.constant(Effect.fail(state)),
                      ),
                  }),
                }),
                Rational.fromBigInt(1n),
                Stream.prepend(
                  Stream.prepend(Stream.forever(Stream.succeed(Option.none())), [
                    Option.some(Rational.fromBigInt(2n)),
                  ]),
                  [Option.some(Rational.fromBigInt(1n))],
                ),
              ),
              count,
            ),
          ),
        ),
      ),
    );
    const expected = [
      Result.succeed([]),
      Result.succeed([Rational.fromBigInt(2n)]),
      Result.succeed([Rational.fromBigInt(2n), Rational.fromBigInt(4n)]),
      Result.succeed([Rational.fromBigInt(2n), Rational.fromBigInt(4n), Rational.fromBigInt(8n)]),
      Result.fail(Rational.fromBigInt(4n)),
    ];
    expect(actual).toEqual(expected);
  });
});
