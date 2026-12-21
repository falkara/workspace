module

meta import Lean.Meta.Basic
meta import Translator.Target.JavaScript.Lowering.Term
meta import Translator.Target.JavaScript.Print
meta import Translator.Target.JavaScript.Runtime.Effect

/-!
# Term

The module defines the checks of the expressions of Effect that the terms of the core take: a
variable that the test draws reads its value from its data, and a parameter of a function of the
same name shadows it, the data by its name, a record and a tuple of a pair, the component of each,
the call of a function and the construction of a structure of the package after the namespace of its
module, the call of a function without parameters with none, the one value of the type of one value
as {lit}`undefined`, a morphism applied to an argument, and the rules of the primitives, the prefix
of a stream after its first element among them, and the functions and bindings of a body: the
structure of a stream coalgebra whose function binds its step, a parameter that takes a pair apart
as an array with its type and as an object with a field renamed, a function of the one value of the
type of one value, a block of constants, a parameter and a constant that shadow a variable that the
test draws, and a binding outside a function, while a pattern that takes the one value of the type
of one value as a component refuses with the reason.

## Implementation Notes

The checks compare the printed expressions with the text that the translator writes by
{lit}`#guard_msgs` on {lit}`#eval`, as {lit}`#guard` emits no message on success, which the linter
{option}`linter.hashCommand` of Mathlib refuses.
-/

open Translator Translator.Target.JavaScript

/-- Gives the naming that the checks give a declaration: a function by its word in the module of
its namespace, and a structure by the name of its module. -/
meta def fixtureNamingOf : Lean.Name → Naming
  | `Organ.play => { module := `Fixture.Organ, words := ["play"] }
  | `Organ.silent => { module := `Fixture.Organ, words := ["silent"] }
  | `Point => { module := `Fixture.Point, words := ["Point"], takesModuleName := true }
  | `StreamCoalgebra =>
    { module := `Fixture.StreamCoalgebra, words := ["StreamCoalgebra"], takesModuleName := true }
  | declaration => { module := .anonymous, words := [declaration.toString] }

/-- The context that the checks lower in, with a reader of the variable {lit}`value` that the test
draws. -/
meta def termContext : TermContext := {
  theory := `Fixture
  namingOf := fixtureNamingOf
  parametersOf := fun _ ↦ []
  readers := [("value", .call (.symbol (.effect "Stream" "fromIterable")) [.identifier "value"])]
  runtime := .effect }

/--
info: Stream.map(Stream.fromIterable(value), (value) => value.tone)
Organ.play(organ, keys[0], { tone: x, next: y })
Point.make({ first: ([x, y] as const)[1] })
Stream.prepend(Stream.drop(Stream.fromIterable(value), 1), [step(key)])
Rational.fromBigInt(3n)
[undefined, Organ.silent()] as const
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  let terms : List Core.Term :=
    [.primitive .streamMap
        [.lambda ⟨.name "value", none⟩ (.field (.bound "value") "tone"), .bound "value"],
      .global `Organ.play []
        [.bound "organ", .element (.sample "keys") 0, .pair (some ("tone", "next")) (.bound "x")
          (.bound "y")],
      .construct `Point none [("first", .element (.pair none (.bound "x") (.bound "y")) 1)],
      .primitive .streamCons
        [.apply (.bound "step") (.bound "key"), .primitive .streamTail [.bound "value"]],
      .primitive .rationalLiteral [.natural 3],
      .pair none .unit (.call (.global `Organ.silent [] []) [])]
  match terms.mapM (lowerTerm termContext) with
  | .ok lowered => IO.print ("\n".intercalate (lowered.map (·.print)))
  | .error refusal => Lean.throwError refusal.render

/--
info: StreamCoalgebra.make({ structure: (state) => {
const step = coalgebra.structure(state);
return { output: f(step.output), next: step.next };
} })
([value, rest]: readonly [Rational.Rational, Rational.Rational]) => ({ output: value, next: rest })
({ output, next: state }) => state
() => Stream.fromIterable(value)
(value) => {
const first = value;
const second = first;
return second;
}
(() => {
const value = 1;
return value;
})()
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  let terms : List Core.Term :=
    [.construct `StreamCoalgebra none [("structure",
        .lambda ⟨.name "state", none⟩
          (.bind "step" (.apply (.field (.bound "coalgebra") "structure") (.bound "state"))
            (.pair (some ("output", "next"))
              (.apply (.bound "f") (.field (.bound "step") "output"))
              (.field (.bound "step") "next"))))],
      .lambda
        ⟨.pair none (.name "value") (.name "rest"),
          some (.product .rational .rational)⟩
        (.pair (some ("output", "next")) (.bound "value") (.bound "rest")),
      .lambda ⟨.pair (some ("output", "next")) (.name "output") (.name "state"), none⟩
        (.bound "state"),
      .lambda ⟨.unit, none⟩ (.bound "value"),
      .lambda ⟨.name "value", none⟩
        (.bind "first" (.bound "value") (.bind "second" (.bound "first") (.bound "second"))),
      .bind "value" (.number 1) (.bound "value")]
  match terms.mapM (lowerTerm termContext) with
  | .ok lowered => IO.print ("\n".intercalate (lowered.map (·.print)))
  | .error refusal => Lean.throwError refusal.render

/--
error: The runtime does not implement the primitive `sequenceDestruct`, as a stream of Effect gives its first element and the rest only by an effect, which the translator does not write yet.
---
error: A pattern has no parameter in TypeScript, as it takes the one value of the type of one value as a component of a pair, which a parameter binds to no name.
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  [Core.Term.primitive .sequenceDestruct [],
      .lambda ⟨.pair none .unit (.name "next"), none⟩ (.bound "next")].forM fun term ↦
    match lowerTerm { termContext with readers := [] } term with
    | .ok _ => pure ()
    | .error refusal => Lean.logError refusal.render
