module

meta import Translator.Target.JavaScript.Effect.Module
meta import Translator.Target.JavaScript.Print

/-!
# Module

The module defines the checks of the declarations of a module of the core: a function and an
instance without a body take no declaration, a function with a body takes its implementation alone,
of the type that its arrow function gives, and of its two signatures where a pipe applies it, and a
body that names fewer parameters than the signature refuses.

## Implementation Notes

The checks compare the printed declarations with the text that the translator writes by
{lit}`#guard_msgs` on {lit}`#eval`, as {lit}`#guard` emits no message on success, which the linter
{option}`linter.hashCommand` of Mathlib refuses.
-/

open Translator Translator.Target Translator.Target.JavaScript.Effect

/-- Gives the naming of a declaration that the checks name, given whether the structure
{lit}`Chime` takes the name of its module, and for every other declaration its name as its one word
in no module. -/
private meta def fixtureNamingOf (takesModuleName : Bool) : Lean.Name → Naming
  | `Chime => { module := `Fixture.Chime, words := ["Chime"], takesModuleName }
  | `Chime.next => { module := `Fixture.Chime, words := ["Next"] }
  | `Chime.ring => { module := `Fixture.Chime, words := ["Ring"] }
  | `Functor => { module := `Fixture.Functor, words := ["Functor"] }
  | declaration => { module := .anonymous, words := [declaration.toString] }

/-- Gives the context of the checks, which write the module {lit}`Fixture.Chime`, given whether the
structure {lit}`Chime` takes the name of its module. -/
private meta def fixtureContextOf (takesModuleName : Bool) : Context :=
  { theory := `Fixture, mainModule := `Fixture.Chime, namingOf := fixtureNamingOf takesModuleName
    parametersOf := fun _ ↦ [], channels := false }

/-- info: 0 -/
#guard_msgs in
#eval
  let context := fixtureContextOf true
  let documentation := fun (text : String) ↦ ({ text, addresses := [] } : Core.Documentation)
  let chime : Lean.Name := `Chime
  let module : Core.Module Core.TypeTerm Core.Argument := {
    module := `Fixture.Chime
    declarations :=
      [.instance chime (documentation "The instance of the functor of the chimes.")
          [{ name := "B", kind := .type, default := none },
            { name := "F", kind := .functor, default := none }] none,
        .function `Chime.next (documentation "Gives the next state of a chime.") [] [] none
          (.function [] [.mk "state" .rational] .rational) none]
    functorClass := some `Functor }
  match lowerModule context module with
  | .ok statements => IO.print statements.length
  | .error _ => IO.print "refused"

/-- info: refused -/
#guard_msgs in
#eval
  let context := fixtureContextOf false
  let documentation := { text := "Gives the next state of a chime.", addresses := [] }
  let module : Core.Module Core.TypeTerm Core.Argument := {
    module := `Fixture.Chime
    declarations :=
      [.function `Chime.next documentation [] [] none
          (.function [] [.mk "state" .rational] .rational)
          (some { parameters := [], term := .bound "state" })]
    functorClass := none }
  match lowerModule context module with
  | .ok statements => IO.print (JavaScript.Statement.printBlock statements)
  | .error _ => IO.print "refused"

/--
info: /** Gives the next state of a chime. */
export const next = (
state: Rational.Rational,
): Rational.Rational => state;

/** Rings a chime a count of times. */
export const ring: { (chime: Chime, count: Rational.Rational): Chime; (count: Rational.Rational): (chime: Chime) => Chime } = Function.dual(2, (
chime: Chime,
count: Rational.Rational,
): Chime => chime);
-/
#guard_msgs in
#eval
  let context := fixtureContextOf false
  let chime : Core.TypeTerm :=
    .declared `Chime []
  let module : Core.Module Core.TypeTerm Core.Argument := {
    module := `Fixture.Chime
    declarations :=
      [.function `Chime.next
          { text := "Gives the next state of a chime.", addresses := [] } [] [] none
          (.function [] [.mk "state" .rational] .rational)
          (some { parameters := ["state"], term := .bound "state" }),
        .function `Chime.ring
          { text := "Rings a chime a count of times.", addresses := [] } [] [] none
          (.function [] [.mk "chime" chime, .mk "count" .rational] chime)
          (some { parameters := ["chime", "count"], term := .bound "chime" })]
    functorClass := none }
  match lowerModule context module with
  | .ok statements => IO.print (JavaScript.Statement.printBlock statements)
  | .error _ => IO.print "refused"
