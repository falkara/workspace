module

meta import Elaborator.Elaborate
meta import Mathlib.Data.Rat.Init

/-!
# Printed

The module defines the check of the text of an expression in a design: the program {lit}`elaborator`
prints the rational numbers by their name, {lit}`Rat`, in an environment that declares the notation
{lit}`ℚ` of Mathlib, where Lean prints them by the notation, so that the text of a design is the
same whatever the modules of its environment import.

## Implementation Notes

The check compares the result with its expected value by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {lit}`linter.hashCommand` of Mathlib
refuses.
-/

/-- info: ("Rat", "ℚ") -/
#guard_msgs in
#eval show Lean.MetaM (String × String) from do
  let type := Lean.mkConst ``Rat
  return (← Elaborator.Elaborate.printedOf type, toString (← Lean.Meta.ppExpr type))
