// Written by the translator from `Binding.Simulation.Coalgebra`, so every change by hand is lost when the translator runs.
import { type HKT, Inspectable, Pipeable, Predicate } from 'effect';

import type * as Functor from '#src/Functor';

const TypeId = '~@falkara/simulation/Coalgebra';
const Prototype: Pipeable.Pipeable &
  Inspectable.Inspectable & { readonly [TypeId]: typeof TypeId } = {
  ...Pipeable.Prototype,
  ...Inspectable.BaseProto,
  [TypeId]: TypeId,
  toJSON() {
    return { _id: 'Coalgebra', ...this };
  },
};

/**
 * A system that gives from every state its next step, in the shape that its endofunctor sets.
 *
 * @see https://leanprover-community.github.io/mathlib4_docs/find/#doc/CategoryTheory.Endofunctor.Coalgebra
 */
export interface Coalgebra<out Endofunctor extends HKT.TypeLambda, in out State>
  extends Pipeable.Pipeable {
  readonly [TypeId]: typeof TypeId;
  /** The function that gives the next step of the system from a state. */
  readonly structure: (state: State) => HKT.Kind<Endofunctor, never, never, never, State>;
}

/**
 * Creates a `Coalgebra` through its smart constructor.
 *
 * @see https://leanprover-community.github.io/mathlib4_docs/find/#doc/CategoryTheory.Endofunctor.Coalgebra
 */
export const make =
  <Endofunctor extends HKT.TypeLambda>(_endofunctor: Functor.Functor<Endofunctor>) =>
  <State>(fields: {
    /** The function that gives the next step of the system from a state. */
    readonly structure: (state: State) => HKT.Kind<Endofunctor, never, never, never, State>;
  }): Coalgebra<Endofunctor, State> =>
    of(fields);

/**
 * Creates a `Coalgebra` through its data constructor.
 *
 * @see https://leanprover-community.github.io/mathlib4_docs/find/#doc/CategoryTheory.Endofunctor.Coalgebra
 */
export const of = <Fields extends { readonly structure: (state: never) => unknown }>(
  fields: Fields,
): Fields & typeof Prototype => Object.assign(Object.create(Prototype), fields);

/**
 * Tells whether a value is a `Coalgebra`.
 *
 * @see https://leanprover-community.github.io/mathlib4_docs/find/#doc/CategoryTheory.Endofunctor.Coalgebra
 */
export const isCoalgebra = (u: unknown): u is Coalgebra<HKT.TypeLambda, unknown> =>
  Predicate.hasProperty(u, TypeId);

/**
 * The type that `Coalgebra` takes as its `Endofunctor`.
 *
 * @see https://leanprover-community.github.io/mathlib4_docs/find/#doc/CategoryTheory.Endofunctor.Coalgebra
 */
export type Endofunctor<T> =
  T extends Coalgebra<infer _Endofunctor, infer _State> ? _Endofunctor : never;

/**
 * The type that `Coalgebra` takes as its `State`.
 *
 * @see https://leanprover-community.github.io/mathlib4_docs/find/#doc/CategoryTheory.Endofunctor.Coalgebra
 */
export type State<T> = T extends Coalgebra<infer _Endofunctor, infer _State> ? _State : never;
