module

public import Mathlib.Algebra.Ring.Rat
public import Mathlib.LinearAlgebra.AffineSpace.AffineMap

meta import Translator.Source.Lean.Reify.Basic
meta import Translator.Source.Lean.Rule.Equation
import Translation.Rules
import all Fixture.Arithmetic

/-!
# Equation

The module defines the checks of the reading of an application by an equation: a function of Mathlib
that applies by itself, such as the midpoint, and one that applies through a coercion, such as the
line through two rational numbers, each read at its arguments as the right side of its theorem,
while an affine map that applies to no point, and the absolute value of an integer, at which no rule
holds, take no equation.

## Implementation Notes

The checks compare the readings with their expected values by {lit}`#guard_msgs` on {lit}`#eval`,
as {lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of
Mathlib refuses.
-/

public section

namespace Checks

/-- The line through two rational numbers, which applies to no ratio. -/
def line (first second : Rat) : Rat →ᵃ[Rat] Rat :=
  AffineMap.lineMap first second

/-- The absolute value of an integer. -/
def absoluteInteger (value : Int) : Int :=
  |value|

end Checks

/--
info: absoluteValue: max value (-value)
lineMap: ratio * (second - first) + first
midpoint: (first + second) / 2
pointReflection: center - point + center
homothety: ratio * (point - center) + center
line: none
absoluteInteger: none
-/
#guard_msgs in
#eval show Lean.MetaM Unit from do
  let rules ← Translator.Source.Lean.rulesOf
  for name in [`Arithmetic.absoluteValue, `Arithmetic.lineMap, `Arithmetic.midpoint,
      `Arithmetic.pointReflection, `Arithmetic.homothety, `Checks.line,
      `Checks.absoluteInteger] do
    let some value := (← Lean.getConstInfo name).value? | IO.println s!"{name}: no value"
    Lean.Meta.lambdaTelescope value fun _ body ↦ do
      let text ← (← Translator.Source.Lean.Rule.statedOf? rules body).mapM fun stated ↦
        return toString (← Lean.Meta.ppExpr stated)
      IO.println s!"{name.getString!}: {text.getD "none"}"
