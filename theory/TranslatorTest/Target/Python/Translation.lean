module

meta import Translator.Driver.Translate
meta import Translator.Source.Lean.Body
meta import Translator.Target.Python.Lowering
meta import Translator.Target.Python.Print
import Fixture.Dial
import Translation.Rules

/-!
# Translation

The module defines the check of the translation of definitions of Lean into Python as a whole: the
functions of the sample module {module}`Fixture.Dial`, read from their definitions into the core and
lowered, print as a module of Python, with an assignment for a binding, a call of a function that
the module defines before it, and the literals and the operators of the standard library.

## Implementation Notes

The check reads the signature and the body of a function apart, as the reading of a declaration
gives no body, which the reading of a module adds where the target takes one.

The check compares the printed text with the text that the translator writes by {lit}`#guard_msgs`
on {lit}`#eval`, as {lit}`#guard` emits no message on success, which the linter
{option}`linter.hashCommand` of Mathlib refuses.
-/

open Translator

/--
info: # Written by the translator from `Fixture.Dial`.

import fractions


def hour_of(minutes: int) -> int:
    """Gives the hour that a dial shows after a number of minutes."""
    hours = minutes // 60
    return hours % 12


def turn_of(minutes: int) -> fractions.Fraction:
    """Gives the part of a turn that the hand of a dial makes to an hour."""
    return fractions.Fraction(hour_of(minutes)) / fractions.Fraction(12)


def minutes_left(total: int, passed: int) -> int:
    """Gives the minutes that remain of a number of minutes after those that passed."""
    return max(total - passed, 0)


def reach_of(length: fractions.Fraction, power: int) -> fractions.Fraction:
    """Gives the length of a hand scaled by a power, and at least 1."""
    return max(fractions.Fraction(0) if length == fractions.Fraction(0) and power < 0 else length ** power, fractions.Fraction(1))
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  let context : Source.Lean.ToCore.TermContext :=
    { rules := ← Source.Lean.rulesOf, streams := [], unavailable := fun _ ↦ none }
  let functions := [``Geometry.hourOf, ``Geometry.turnOf, ``Geometry.minutesLeft,
    ``Geometry.reachOf]
  let declarations ← functions.flatMapM fun name ↦ do
    match ← Source.Lean.bodyOf context name with
    | .error refusal => Lean.throwError refusal.render
    | .ok body => return (← Driver.declarationsOf name).map fun
      | .function reference documentation typeParameters bundled monad signature _ =>
        .function reference documentation typeParameters bundled monad signature (some body)
      | declaration => declaration
  match Target.Python.lowerModule (fun name ↦ Target.Python.snakeCaseOf name.getString!)
      "Written by the translator from `Fixture.Dial`."
      { module := `Fixture.Dial, declarations, functorClass := none } with
  | .ok written => IO.print written.print
  | .error refusal => Lean.logError refusal.render
