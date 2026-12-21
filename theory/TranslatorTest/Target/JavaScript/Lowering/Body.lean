module

meta import Lean.Meta.Basic
meta import Translator.Target.JavaScript.Lowering.Body
meta import Translator.Target.JavaScript.Print
meta import Translator.Target.JavaScript.Runtime.Effect

/-!
# Body

The module defines the checks of the implementation that a function with a body takes in Effect: a
function whose last parameter is a stream takes an overloaded declaration, the signature with the
stream and the signature that waits for it, each with the channels {lit}`E` and {lit}`R` that pass
from the stream it takes to the stream it gives, and an implementation that gives a function that
waits for the stream where the stream is missing; and a function refuses a parameter named
{lit}`undefined`, which would capture the one value of the type of one value, and such a function a
parameter that the implementation takes the name of for its own.

## Implementation Notes

The checks compare the printed implementation with the text that the translator writes by
{lit}`#guard_msgs` on {lit}`#eval`, as {lit}`#guard` emits no message on success, which the linter
{option}`linter.hashCommand` of Mathlib refuses.
-/

open Translator Translator.Target Translator.Target.JavaScript

/-- The context that the checks lower in, which names the function {lit}`Chime.echo` by the word
{lit}`Echo` in the module {lit}`Fixture.Chime`. -/
meta def bodyContext : JavaScript.Context := {
  theory := `Fixture
  mainModule := `Fixture.Chime
  channels := false
  runtime := .effect
  parametersOf := fun _ ↦ []
  namingOf := fun
    | `Chime.echo => { module := `Fixture.Chime, words := ["Echo"] }
    | declaration => { module := .anonymous, words := [declaration.toString] } }

/--
info: /** Gives the inputs that a count lets through. */
export function echo<E = never, R = never>(count: Rational.Rational, inputs: Stream.Stream<Rational.Rational, E, R>): Stream.Stream<Rational.Rational, E, R>;
export function echo(count: Rational.Rational): <E = never, R = never>(inputs: Stream.Stream<Rational.Rational, E, R>) => Stream.Stream<Rational.Rational, E, R>;
export function echo<E, R>(
count: Rational.Rational,
inputs?: Stream.Stream<Rational.Rational, E, R>,
): Stream.Stream<Rational.Rational, E, R> | ((inputs: Stream.Stream<Rational.Rational, E, R>) => Stream.Stream<Rational.Rational, E, R>) {
if (inputs === undefined) return (piped) => echo(count, piped);
return inputs;
}
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  let signature := Core.TypeTerm.function []
    [.mk "count" .rational, .mk "inputs" (.stream .rational)] (.stream .rational)
  match implementationOf bodyContext [] [] `Chime.echo
      { text := "Gives the inputs that a count lets through.", addresses := [] } [] none signature
      { parameters := ["count", "inputs"], term := .bound "inputs" } with
  | .ok statement => IO.print (JavaScript.Statement.printBlock [statement])
  | .error refusal => Lean.logError refusal.render

/-- error: A function or a binding binds the name `undefined`, which the one value of the type of one value takes in TypeScript, so the name would capture the value. -/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  let signature := Core.TypeTerm.function []
    [.mk "undefined" .unit, .mk "inputs" (.stream .rational)] (.stream .rational)
  match implementationOf bodyContext [] [] `Chime.echo
      { text := "Gives the inputs that a count lets through.", addresses := [] } [] none signature
      { parameters := ["undefined", "inputs"], term := .bound "inputs" } with
  | .ok statement => IO.print (JavaScript.Statement.printBlock [statement])
  | .error refusal => Lean.logError refusal.render

/-- error: `Chime.echo` has no body in TypeScript, as it takes a stream as its last parameter and names a parameter `piped`, which the body takes for its own. -/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  let signature := Core.TypeTerm.function []
    [.mk "piped" .rational, .mk "inputs" (.stream .rational)] (.stream .rational)
  match implementationOf bodyContext [] [] `Chime.echo
      { text := "Gives the inputs that a count lets through.", addresses := [] } [] none signature
      { parameters := ["piped", "inputs"], term := .bound "inputs" } with
  | .ok statement => IO.print (JavaScript.Statement.printBlock [statement])
  | .error refusal => Lean.logError refusal.render
