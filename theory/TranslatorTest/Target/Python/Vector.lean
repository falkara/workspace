module

meta import Lean.Meta.Basic
meta import Translator.Target.Python.Print
meta import Translator.Target.Python.Vector

/-!
# Vector

The module defines the checks of the values that the target Python writes for the tests of a
function: a sign is an operator, a rational number is a fraction of the standard library, and a
vector whose value is of another type is refused.

## Implementation Notes

The checks compare the result with its expected value by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of Mathlib
refuses.
-/

open Translator Translator.Target.Python

/--
info: [some "True", some "3", some "-3", some "0", some "fractions.Fraction(-7, 3)", some "fractions.Fraction(2)", none]
-/
#guard_msgs in
#eval [Core.Value.boolean true, .natural 3, .integer (-3), .integer 0, .rational (-7) 3,
  .rational 2 1, .string "a"].map fun value ↦ (lowerValue? value).map (·.print)

/-- error: The vector `letter` of `letterOf` has no test in Python, as the target writes booleans, natural numbers, integers, and rational numbers alone. -/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  match lowerVector [] `letterOf {
      name := "letter", documentation := ⟨"Checks a letter.", []⟩
      term := .number 0, expected := .value (.string "a"), computation := false } with
  | .ok _ => return
  | .error refusal => Lean.throwError refusal.render
