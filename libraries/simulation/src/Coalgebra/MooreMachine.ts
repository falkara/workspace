// Written by the translator from `Falkara.Simulation.Coalgebra.MooreMachine`, so every change by hand is lost when the translator runs.
import { Effect, Function, type HKT, Stream } from 'effect';

import * as Coalgebra from '#src/Coalgebra';
import * as MealyMachine from '#src/Coalgebra/MealyMachine';
import type * as Functor from '#src/Functor';
import type * as BinaryProductFunctor from '#src/Functor/BinaryProductFunctor';
import type * as EffectFunctor from '#src/Functor/EffectFunctor';
import type * as ExponentFunctor from '#src/Functor/ExponentFunctor';

/**
 * A Moore machine, also called a deterministic automaton, which gives from every state an output and the next state upon every input in a monad.
 *
 * @see https://doi.org/10.1017/CBO9781316823187 Section 2.2.3
 */
export interface MooreMachine<
  in Input,
  out Output,
  in out State,
  out Monad extends HKT.TypeLambda = Functor.Id,
> extends Coalgebra.Coalgebra<
  Functor.Comp<
    Functor.Comp<Monad, ExponentFunctor.ExponentFunctor<Input>>,
    BinaryProductFunctor.BinaryProductFunctor<Output>
  >,
  State
> {
  /** structure morphism of the coalgebra */
  readonly structure: (state: State) => {
    readonly output: Output;
    readonly next: (input: Input) => HKT.Kind<Monad, never, never, never, State>;
  };
}

/**
 * Creates a `MooreMachine` through its smart constructor.
 *
 * @see https://doi.org/10.1017/CBO9781316823187 Section 2.2.3
 */
export const make = <Input, Output, State>(fields: {
  /** structure morphism of the coalgebra */
  readonly structure: (state: State) => {
    readonly output: Output;
    readonly next: (input: Input) => HKT.Kind<Functor.Id, never, never, never, State>;
  };
}): MooreMachine<Input, Output, State> => of(fields);

/**
 * Creates a `MooreMachine` through its data constructor.
 *
 * @see https://doi.org/10.1017/CBO9781316823187 Section 2.2.3
 */
export const of = <Input, Output, State, Monad extends HKT.TypeLambda = Functor.Id>(fields: {
  /** structure morphism of the coalgebra */
  readonly structure: (state: State) => {
    readonly output: Output;
    readonly next: (input: Input) => HKT.Kind<Monad, never, never, never, State>;
  };
}): MooreMachine<Input, Output, State, Monad> => Coalgebra.of(fields);

/**
 * The type that `MooreMachine` takes as its `Input`.
 *
 * @see https://doi.org/10.1017/CBO9781316823187 Section 2.2.3
 */
export type Input<T> =
  T extends MooreMachine<infer _Input, infer _Output, infer _State, infer _Monad> ? _Input : never;

/**
 * The type that `MooreMachine` takes as its `Output`.
 *
 * @see https://doi.org/10.1017/CBO9781316823187 Section 2.2.3
 */
export type Output<T> =
  T extends MooreMachine<infer _Input, infer _Output, infer _State, infer _Monad> ? _Output : never;

/**
 * The type that `MooreMachine` takes as its `State`.
 *
 * @see https://doi.org/10.1017/CBO9781316823187 Section 2.2.3
 */
export type State<T> =
  T extends MooreMachine<infer _Input, infer _Output, infer _State, infer _Monad> ? _State : never;

/**
 * The type that `MooreMachine` takes as its `Monad`.
 *
 * @see https://doi.org/10.1017/CBO9781316823187 Section 2.2.3
 */
export type Monad<T> =
  T extends MooreMachine<infer _Input, infer _Output, infer _State, infer _Monad> ? _Monad : never;

/**
 * Creates an effectful `MooreMachine` through its smart constructor.
 *
 * @see https://doi.org/10.1017/CBO9781316823187 Section 2.2.3
 */
export const makeEffect = <Input, Output, State, E, R>(fields: {
  /** structure morphism of the coalgebra */
  readonly structure: (state: State) => {
    readonly output: Output;
    readonly next: (
      input: Input,
    ) => HKT.Kind<EffectFunctor.EffectFunctor<E, R>, never, never, never, State>;
  };
}): MooreMachine<Input, Output, State, EffectFunctor.EffectFunctor<E, R>> => of(fields);

/**
 * The behavior of a Moore machine, which gives from every state upon a stream of inputs the stream of the outputs of the state and of every state that the inputs lead to one after another.
 *
 * @see https://doi.org/10.1017/CBO9781316823187 Definition 2.3.1 on streams rather than lists
 */
export function behavior<Input, Output, State, E = never, R = never>(
  machine: MooreMachine<Input, Output, State>,
  state: State,
  inputs: Stream.Stream<Input, E, R>,
): Stream.Stream<Output, E, R>;
export function behavior<Input, Output, State>(
  machine: MooreMachine<Input, Output, State>,
  state: State,
): <E = never, R = never>(inputs: Stream.Stream<Input, E, R>) => Stream.Stream<Output, E, R>;
export function behavior<Input, Output, State, E, R>(
  machine: MooreMachine<Input, Output, State>,
  state: State,
  inputs?: Stream.Stream<Input, E, R>,
):
  | Stream.Stream<Output, E, R>
  | ((inputs: Stream.Stream<Input, E, R>) => Stream.Stream<Output, E, R>) {
  if (inputs === undefined) return (piped) => behavior(machine, state, piped);
  return Stream.map(
    Stream.scan(inputs, Function.constant(state), (current: State, input: Input) => {
      const step = machine.structure(current);
      return step.next(input);
    }),
    (current: State) => {
      const step = machine.structure(current);
      return step.output;
    },
  );
}

/**
 * The machine that maps every output of a Moore machine by a function, upon the state space of the machine.
 *
 * @see https://leanprover-community.github.io/mathlib4_docs/find/#doc/CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans
 */
export const mapOutput: {
  <Input, Output, MappedOutput, State, Monad extends HKT.TypeLambda>(
    machine: MooreMachine<Input, Output, State, Monad>,
    f: (output: Output) => MappedOutput,
  ): MooreMachine<Input, MappedOutput, State, Monad>;
  <Output, MappedOutput>(
    f: (output: Output) => MappedOutput,
  ): <Input, State, Monad extends HKT.TypeLambda>(
    machine: MooreMachine<Input, Output, State, Monad>,
  ) => MooreMachine<Input, MappedOutput, State, Monad>;
} = Function.dual(
  2,
  <Input, Output, MappedOutput, State, Monad extends HKT.TypeLambda>(
    machine: MooreMachine<Input, Output, State, Monad>,
    f: (output: Output) => MappedOutput,
  ): MooreMachine<Input, MappedOutput, State, Monad> =>
    of({
      structure: (state: State) => {
        const step = machine.structure(state);
        return { output: f(step.output), next: step.next };
      },
    }),
);

/**
 * The machine that maps every input by a function before a Moore machine takes it, upon the state space of the machine.
 *
 * @see https://leanprover-community.github.io/mathlib4_docs/find/#doc/CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans
 */
export const mapInput: {
  <Input, MappedInput, Output, State, Monad extends HKT.TypeLambda>(
    machine: MooreMachine<Input, Output, State, Monad>,
    f: (input: MappedInput) => Input,
  ): MooreMachine<MappedInput, Output, State, Monad>;
  <Input, MappedInput>(
    f: (input: MappedInput) => Input,
  ): <Output, State, Monad extends HKT.TypeLambda>(
    machine: MooreMachine<Input, Output, State, Monad>,
  ) => MooreMachine<MappedInput, Output, State, Monad>;
} = Function.dual(
  2,
  <Input, MappedInput, Output, State, Monad extends HKT.TypeLambda>(
    machine: MooreMachine<Input, Output, State, Monad>,
    f: (input: MappedInput) => Input,
  ): MooreMachine<MappedInput, Output, State, Monad> =>
    of({
      structure: (state: State) => {
        const step = machine.structure(state);
        return { output: step.output, next: (input) => step.next(f(input)) };
      },
    }),
);

/**
 * The Mealy machine that a Moore machine runs as, which gives upon every input the output of the state and the state that the input leads to, upon the state space of the Moore machine.
 *
 * @see https://leanprover-community.github.io/mathlib4_docs/find/#doc/CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans
 */
export const toMealyMachine = <Input, Output, State>(
  machine: MooreMachine<Input, Output, State>,
): MealyMachine.MealyMachine<Input, Output, State> =>
  MealyMachine.of({
    structure: (state: State) => {
      const step = machine.structure(state);
      return (input: Input) => {
        const next = step.next(input);
        return { output: step.output, next: next };
      };
    },
  });

/**
 * The Mealy machine that a Moore machine whose every transition is an effect runs as, which gives upon every input the output of the state and the state that the input leads to, upon the state space of the machine.
 *
 * @see https://leanprover-community.github.io/mathlib4_docs/find/#doc/CategoryTheory.Endofunctor.Coalgebra.functorOfNatTrans
 */
export const toMealyMachineEffect = <Input, Output, State, E, R>(
  machine: MooreMachine<Input, Output, State, EffectFunctor.EffectFunctor<E, R>>,
): MealyMachine.MealyMachine<Input, Output, State, EffectFunctor.EffectFunctor<E, R>> =>
  MealyMachine.of({
    structure: (state: State) => {
      const step = machine.structure(state);
      return (input: Input) =>
        Effect.map(step.next(input), (next) => ({ output: step.output, next: next }));
    },
  });

/**
 * The behavior of a Moore machine whose every transition is an effect, which gives from every state upon a stream of inputs the stream of the outputs of the state and of every state that the inputs lead to one after another, and fails where a transition or the inputs fail.
 *
 * @see https://doi.org/10.1017/CBO9781316823187 generalizes Definition 2.3.1
 */
export function behaviorEffect<Input, Output, State, E, R, E2 = never, R2 = never>(
  machine: MooreMachine<Input, Output, State, EffectFunctor.EffectFunctor<E, R>>,
  state: State,
  inputs: Stream.Stream<Input, E2, R2>,
): Stream.Stream<Output, E | E2, R | R2>;
export function behaviorEffect<Input, Output, State, E, R>(
  machine: MooreMachine<Input, Output, State, EffectFunctor.EffectFunctor<E, R>>,
  state: State,
): <E2 = never, R2 = never>(
  inputs: Stream.Stream<Input, E2, R2>,
) => Stream.Stream<Output, E | E2, R | R2>;
export function behaviorEffect<Input, Output, State, E, R, E2, R2>(
  machine: MooreMachine<Input, Output, State, EffectFunctor.EffectFunctor<E, R>>,
  state: State,
  inputs?: Stream.Stream<Input, E2, R2>,
):
  | Stream.Stream<Output, E | E2, R | R2>
  | ((inputs: Stream.Stream<Input, E2, R2>) => Stream.Stream<Output, E | E2, R | R2>) {
  if (inputs === undefined) return (piped) => behaviorEffect(machine, state, piped);
  return Stream.map(
    Stream.scanEffect(inputs, Function.constant(state), (current: State, input: Input) => {
      const step = machine.structure(current);
      return step.next(input);
    }),
    (current) => {
      const step = machine.structure(current);
      return step.output;
    },
  );
}
