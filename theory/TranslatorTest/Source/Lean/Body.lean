module

meta import Translator.Target.JavaScript.Runtime.Effect
meta import Translator.Source.Lean.Body
meta import Translator.Driver.Package
meta import Translator.Driver.Translate
meta import Translator.Target.JavaScript.Effect.Module
meta import Translator.Target.JavaScript.Print
import Translation.Rules

import all Fixture.Coordinate
import all Fixture.Organ
import Fixture.Instances

/-!
# Body

The module defines the checks of the bodies of the functions of the theory. The organ that
transposes the tones of an organ takes its body from its definition: the structure of the organ
that the module declares by the primitive constructor of the organ, its step as a constant, and the
pair of the tone and the next state as the record that the functor of the tones names, inside
{lit}`Function.dual`, as its first parameter is an organ, of the type of its two signatures. The
coordinate shifted by an offset builds a structure of data, which takes the constructor that its
module declares, as the constructor of a structure of data brands the value.

## Implementation Notes

The checks compare the printed file with the text that the translator writes by
{lit}`#guard_msgs` on {lit}`#eval`, as {lit}`#guard` emits no message on success, which the linter
{option}`linter.hashCommand` of Mathlib refuses.
-/

/--
info: /** An organ that sounds a tone upon every key and moves to its next state. */
export interface Organ<in Key, out Tone, in out V> extends Clock.Clockwork<Clock.GearTrain<TonesFunctor<Tone>, Clock.DialsFunctor<Key>>, V> {
/** structure morphism of the coalgebra */
readonly str: (v: V) => (key: Key) => { readonly tone: Tone; readonly next: V };
}

/** Creates an `Organ` through its smart constructor. */
export const make = <Key, Tone, V>(fields: {
/** structure morphism of the coalgebra */
readonly str: (v: V) => (key: Key) => { readonly tone: Tone; readonly next: V };
}): Organ<Key, Tone, V> => of(fields);

/** Creates an `Organ` through its data constructor. */
export const of = <Key, Tone, V>(fields: {
/** structure morphism of the coalgebra */
readonly str: (v: V) => (key: Key) => { readonly tone: Tone; readonly next: V };
}): Organ<Key, Tone, V> => Clock.clockworkOf(fields);

/** The type that `Organ` takes as its `Key`. */
export type Key<T> = T extends Organ<infer _Key, infer _Tone, infer _V> ? _Key : never;

/** The type that `Organ` takes as its `Tone`. */
export type Tone<T> = T extends Organ<infer _Key, infer _Tone, infer _V> ? _Tone : never;

/** The type that `Organ` takes as its `V`. */
export type V<T> = T extends Organ<infer _Key, infer _Tone, infer _V> ? _V : never;

/** The organ that transposes every tone of an organ by an interval, upon the state space of the organ. */
export const transpose: { <Key, Tone, Transposed, V>(organ: Organ<Key, Tone, V>, interval: (tone: Tone) => Transposed): Organ<Key, Transposed, V>; <Tone, Transposed>(interval: (tone: Tone) => Transposed): <Key, V>(organ: Organ<Key, Tone, V>) => Organ<Key, Transposed, V> } = Function.dual(2, <Key, Tone, Transposed, V>(
organ: Organ<Key, Tone, V>,
interval: (tone: Tone) => Transposed,
): Organ<Key, Transposed, V> => of({ str: (state: V) => {
const step = organ.str(state);
return (key: Key) => ({ tone: interval(step(key).tone), next: step(key).next });
} }));

/** A music box that sounds a tone from every state and moves to its next state upon a key. */
export interface MusicBox<in Key, out Tone, in out V> extends Clock.Clockwork<Clock.GearTrain<Clock.DialsFunctor<Key>, TonesFunctor<Tone>>, V> {
/** structure morphism of the coalgebra */
readonly str: (v: V) => { readonly tone: Tone; readonly next: (key: Key) => V };
}

/** Creates a `MusicBox` through its smart constructor. */
export const musicBox = <Key, Tone, V>(fields: {
/** structure morphism of the coalgebra */
readonly str: (v: V) => { readonly tone: Tone; readonly next: (key: Key) => V };
}): MusicBox<Key, Tone, V> => musicBoxOf(fields);

/** Creates a `MusicBox` through its data constructor. */
export const musicBoxOf = <Key, Tone, V>(fields: {
/** structure morphism of the coalgebra */
readonly str: (v: V) => { readonly tone: Tone; readonly next: (key: Key) => V };
}): MusicBox<Key, Tone, V> => Clock.clockworkOf(fields);

/** The type that `MusicBox` takes as its `Key`. */
export type MusicBoxKey<T> = T extends MusicBox<infer _Key, infer _Tone, infer _V> ? _Key : never;

/** The type that `MusicBox` takes as its `Tone`. */
export type MusicBoxTone<T> = T extends MusicBox<infer _Key, infer _Tone, infer _V> ? _Tone : never;

/** The type that `MusicBox` takes as its `V`. */
export type MusicBoxV<T> = T extends MusicBox<infer _Key, infer _Tone, infer _V> ? _V : never;
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  -- The organ is no module that a file writes, as it plays its tones by the first element of a
  -- stream, so the check lowers the function that transposes it alone.
  let core ← Translator.Driver.coreModuleOf `Fixture.Organ
  let context : Translator.Source.Lean.ToCore.TermContext := {
    rules := ← Translator.Source.Lean.rulesOf, streams := []
    unavailable :=
      Translator.Target.JavaScript.unavailableOf Translator.Target.JavaScript.Effect.rule }
  let .ok body ← Translator.Source.Lean.bodyOf context ``Geometry.Organ.transpose
    | Lean.throwError "The organ that transposes an organ has no body."
  let declarations := core.declarations.filter fun
    | .function name .. => name == ``Geometry.Organ.transpose
    | .bundled .. => true
    | _ => false
  match Translator.Target.JavaScript.lowerModule .effect
      {
        theory := `Fixture, mainModule := core.module
        namingOf := ← Translator.Driver.namingOf `Geometry
        parametersOf := ← Translator.Driver.effectParametersOf, channels := false
        runtime := .effect }
      (← Translator.Driver.derivedCommentsOf)
      { core with declarations := declarations.map fun
          | .function name documentation typeParameters bundled monad signature _ =>
            .function name documentation typeParameters bundled monad signature (some body)
          | declaration => declaration } with
  | .ok statements => IO.print (Translator.Target.JavaScript.Statement.printBlock statements)
  | .error refusal => Lean.throwError refusal.render

/--
info: // Written by the translator from `Fixture.Coordinate`, so every change by hand is lost when the translator runs.
import { Brand, Function, type Option, Rational, Schema } from 'effect';

/** A schema of a coordinate of a point, which decodes its value. */
export const Coordinate = Schema.Struct({
/** The value of the coordinate. */
value: Schema.Rational,
}).pipe(Schema.brand('Coordinate'));

/** A coordinate of a point. */
export type Coordinate = typeof Coordinate.Type;

/** Creates a `Coordinate` through its smart constructor. */
export const make = (fields: Brand.Brand.Unbranded<Coordinate>): Option.Option<Coordinate> => Coordinate.makeOption(fields);

/** Creates a `Coordinate` through its unsafe constructor. */
export const makeUnsafe = Brand.nominal<Coordinate>();

/** Tells whether a value is a `Coordinate`. */
export const isCoordinate = Schema.is(Coordinate);

/** The coordinate whose value is 1. */
export const unit: Coordinate = makeUnsafe({ value: Rational.fromBigInt(1n) });

/** The coordinate shifted by an offset. */
export const shift: { (coordinate: Coordinate, offset: Rational.Rational): Coordinate; (offset: Rational.Rational): (coordinate: Coordinate) => Coordinate } = Function.dual(2, (
coordinate: Coordinate,
offset: Rational.Rational,
): Coordinate => makeUnsafe({ value: Rational.sum(coordinate.value, offset) }));
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  IO.print (← Translator.Driver.fileOf `Fixture `Geometry `Fixture.Coordinate)
