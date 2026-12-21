module

meta import Translator.Target.JavaScript.Lowering.Type
meta import Translator.Target.JavaScript.Print
meta import Translator.Target.JavaScript.Runtime.Effect
meta import Translator.Target.JavaScript.Runtime.Plain

/-!
# Type

The module defines the checks of the types of TypeScript that the types of the core take. A pair, a
rational number, and a computation are checked in the runtime of plain objects, where the rational
number is {lit}`unknown`, and these in the runtime Effect: the primitive types, an option of an
array, a sequence, a stream with the channels {lit}`E` and {lit}`R`, whose elements carry none, a
tuple and a record, a sum with the right summand first, an effect, the object of a type constructor
that is a parameter at the object of a type lambda, a declaration of the module being written and
one of another module with their arguments, the type lambdas of the options and of the identity
functor, and a generic function.

## Implementation Notes

The checks compare the printed types with the text that the translator writes by
{lit}`#guard_msgs` on {lit}`#eval`, as {lit}`#guard` emits no message on success, which the linter
{option}`linter.hashCommand` of Mathlib refuses.
-/

open Translator Translator.Target Translator.Target.JavaScript

/-- Gives the naming of a declaration that the checks name: its module and its words, and for every
other declaration its name as its one word in no module. -/
private meta def fixtureNamingOf : Lean.Name → Naming
  | `binaryProductFunctor => { module := `Functor, words := ["BinaryProductFunctor"] }
  | `Functor.comp => { module := `Functor, words := ["Comp"] }
  | `Coalgebra => { module := `Coalgebra, words := ["Coalgebra"] }
  | `Functor.id => { module := `Simulation.Functor, words := ["Id"] }
  | declaration => { module := .anonymous, words := [declaration.toString] }

/--
info: Rational.Rational
string
boolean
void
Option.Option<ReadonlyArray<Output>>
Stream.Stream<Rational.Rational>
Stream.Stream<Stream.Stream<Output>, E, R>
-/
#guard_msgs in
#eval
  let context : JavaScript.Context :=
    { theory := .anonymous, mainModule := `Functor, namingOf := fixtureNamingOf
      parametersOf := fun _ ↦ [], channels := false, runtime := .effect }
  IO.print ("\n".intercalate
    ([lowerType context .rational, lowerType context .string, lowerType context .boolean,
        lowerType context .unit,
        lowerType context (.option (.array (.parameter "Output"))),
        lowerType context (.sequence .rational),
        lowerType { context with channels := true } (.stream (.stream (.parameter "Output")))].map
      (·.print)))

/--
info: readonly [Rational.Rational, string]
{ readonly output: Output; readonly next: this['Target'] }
Result.Result<Rational.Rational, string>
Effect.Effect<Success, Failure, Requirements>
HKT.Kind<Monad, never, never, never, this['Target']>
-/
#guard_msgs in
#eval
  let context : JavaScript.Context :=
    { theory := .anonymous, mainModule := `Functor, namingOf := fixtureNamingOf
      parametersOf := fun _ ↦ [], channels := false, runtime := .effect }
  IO.print ("\n".intercalate
    ([lowerType context (.product .rational .string),
        lowerType context
          (.record
            `binaryProductFunctor
            [.mk "output" (.parameter "Output"), .mk "next" .lambdaParameter]),
        lowerType context (.sum .string .rational),
        lowerType context
          (.computation (.parameter "Success") (.parameter "Failure")
            (.parameter "Requirements")),
        lowerType context (.object (.parameter "Monad") .lambdaParameter)].map
      (·.print)))

/--
info: Comp<Endofunctor, Option.OptionTypeLambda>
Coalgebra.Coalgebra<Functor.Id, State>
<X, Y>(f: (x: X) => Y, value: X) => Y
<State>(state: State) => boolean
-/
#guard_msgs in
#eval
  let context : JavaScript.Context :=
    { theory := .anonymous, mainModule := `Functor, namingOf := fixtureNamingOf
      parametersOf := fun _ ↦ [], channels := false, runtime := .effect }
  IO.print ("\n".intercalate
    ([lowerType context
          (.declared `Functor.comp
            [.typeConstructor (.parameter "Endofunctor"), .typeConstructor .option]),
        lowerType context
          (.declared `Coalgebra
            [.typeConstructor (.identity `Functor.id), .type (.parameter "State")]),
        lowerType context
          (.function ["X", "Y"]
            [.mk "f" (.function [] [.mk "x" (.parameter "X")] (.parameter "Y")),
              .mk "value" (.parameter "X")]
            (.parameter "Y")),
        lowerType context (.function ["State"] [] (.morphism (.parameter "State") .boolean))].map
      (·.print)))

/--
info: readonly [string, boolean]
unknown
(environment: R) => { readonly _tag: 'Success'; readonly value: A } | { readonly _tag: 'Failure'; readonly error: E }
-/
#guard_msgs in
#eval
  let context : JavaScript.Context :=
    { theory := .anonymous, mainModule := `Functor, namingOf := fixtureNamingOf
      parametersOf := fun _ ↦ [], channels := false, runtime := .plain }
  IO.print ("\n".intercalate
    ([lowerType context (.product .string .boolean),
        lowerType context .rational,
        lowerType context (.computation (.parameter "A") (.parameter "E") (.parameter "R"))].map
      (·.print)))
