module

meta import Translator.Driver.Python
meta import Translator.Target.Python.Rule
import Fixture.Arithmetic
import Fixture.Dial
import Fixture.Point
import Translation.Rules
import Translator.Source.Lean.Rule.Command

/-!
# Python

The module defines the checks of the files of Python that the driver writes for the modules of a
theory. The functions of the sample module {module}`Fixture.Dial`, read from their definitions into
the core and lowered, print as a module of Python, with an assignment for a binding, a call of a
function that the module defines before it, and the literals and the operators of the standard
library, and without the theorem that the module exports. A vector of a function prints as a test
of it. A module with a declaration that the target refuses gives its refusal and a run of several
modules every refusal and no file. The sample modules apply every primitive that the target writes,
so the tests at samples check every rule of the target.

## Implementation Notes

The checks compare the result with its expected value by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of Mathlib
refuses.
-/

open Translator

/-- The turn of the hand of a dial after 90 minutes. -/
public def turnOfNinety : Rat :=
  Geometry.turnOf 90

translation_vector Geometry.turnOf turnOfNinety

/-- Gives the files of modules of the sample theory, or fails with every refusal. -/
meta def filesOf (modules : List Lean.Name) :
    Lean.MetaM (List (System.FilePath × String)) := do
  match ← Driver.Python.filesOf `Fixture modules "python" with
  | .ok files => return files
  | .error refusals =>
    Lean.throwError (Lean.MessageData.joinSep (refusals.map (·.render)) "\n")

/--
info: python/dial.py
# Written by the translator from `Fixture.Dial`, so every change by hand is lost when the translator runs.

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

python/test_dial.py
# Written by the translator from `Fixture.Dial`, so every change by hand is lost when the translator runs.

import fractions
import unittest

import dial


class Tests(unittest.TestCase):
    """Checks every function at values that the kernel of Lean computes."""

    def check(self, actual: object, expected: object) -> None:
        """Checks that two values are equal and of one type."""
        self.assertIs(type(actual), type(expected))
        self.assertEqual(actual, expected)

    def test_turn_of_ninety(self) -> None:
        """Checks the value that the kernel of Lean computes for the turn of the hand of a dial after 90 minutes."""
        self.check(dial.turn_of(90), fractions.Fraction(1, 12))


if __name__ == "__main__":
    unittest.main()
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  for (path, text) in ← filesOf [`Fixture.Dial] do
    IO.println path
    IO.println text

/--
error: `Geometry.Coordinate` has no declaration in Python, as it is no function without type parameters that has a body.
`Geometry.Point` has no declaration in Python, as it is no function without type parameters that has a body.
-/
#guard_msgs in
#eval return (← filesOf [`Fixture.Dial, `Fixture.Coordinate, `Fixture.Point]).length

/-- Gives the primitives that a term of a body of the target applies. -/
meta partial def primitivesOf : Core.Term → List Core.Primitive
  | .primitive primitive arguments => primitive :: arguments.flatMap primitivesOf
  | .global _ _ arguments => arguments.flatMap primitivesOf
  | .bind _ value body => primitivesOf value ++ primitivesOf body
  | _ => []

/-- info: [] -/
#guard_msgs in
#eval show Lean.MetaM (List String) from do
  let applied ← [`Fixture.Arithmetic, `Fixture.Dial].flatMapM fun module ↦ do
    return (← Driver.Python.coreOf module).declarations.flatMap fun
      | .function _ _ _ _ _ _ (some body) => primitivesOf body.term
      | _ => []
  let isWritten := fun primitive ↦ (List.range 4).any fun count ↦
    ((Target.Language.python.rule primitive).write?
      (List.replicate count (.identifier "a"))).isSome
  return (Core.Primitive.all.filter fun primitive ↦
    isWritten primitive && !applied.contains primitive).map (·.word)
