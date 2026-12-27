/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Lean.Meta.Basic
public import Translator.Target.Python.Lowering
public import Translator.Target.Python.Test

import Translator.Source.Lean.Evaluate
import Translator.Source.Lean.Reify.Basic
import Translator.Target.Python.Vector

/-!
# Sample

The module defines the test of a function of the theory at samples of its arguments: a call of the
function in Python at every combination of the samples of its parameters, each checked at the value
that the kernel of Lean computes for the function at the same arguments.

## Implementation Notes

The samples hold the values at which Python and Lean differ, zero and the negative numbers among
them, so a test of a function that divides holds a divisor of zero and of either sign.

The number of the calls is the product of the numbers of the samples, so the samples of a type are
few.
-/

public section

namespace Translator.Driver.Python

open Translator.Source.Lean Translator.Target.Python

/-- Gives the type of Lean of a type of the core with the samples of its values, each as an
expression of Lean and as a value of the core, and no type for a type that the target Python does
not write. -/
def samplesOf? : Core.TypeTerm → Option (Lean.Expr × List (Lean.Expr × Core.Value))
  | .boolean => some (Lean.mkConst ``Bool,
      [true, false].map fun value ↦ (Lean.toExpr value, .boolean value))
  | .natural => some (Lean.mkConst ``Nat,
      [0, 1, 3, 12].map fun value : Nat ↦ (Lean.toExpr value, .natural value))
  | .integer => some (Lean.mkConst ``Int,
      [-13, -12, -7, -1, 0, 1, 5, 12].map fun value : Int ↦ (Lean.toExpr value, .integer value))
  | .rational => some (Lean.mkConst ``Rat,
      [(-7, 3), (-1, 1), (0, 1), (1, 2), (1, 1), (5, 2)].map
        fun ((numerator, denominator) : Int × Nat) ↦
          (Lean.mkApp2 (Lean.mkConst ``mkRat) (Lean.toExpr numerator) (Lean.toExpr denominator),
            .rational numerator denominator))
  | _ => none

/-- Gives every list that takes an element of each of several lists in order. -/
def combinationsOf {α : Type} : List (List α) → List (List α)
  | [] => [[]]
  | first :: rest => first.flatMap fun element ↦ (combinationsOf rest).map (element :: ·)

/-- Gives the test of a function at every combination of the samples of its parameters, given the
functions that a file of tests calls and the types of the parameters and of the result, or fails
with the reason where a value has no expression. -/
def sampledTestOf (definitions : Definitions) (function : Lean.Name)
    (parameters : List Core.TypeTerm) (result : Core.TypeTerm) : Lean.MetaM Test := do
  let environment ← Lean.getEnv
  let some written := definitions.lookup function
    | Lean.throwError (Refusal.render (.undefinedFunction function))
  let some samples := parameters.mapM samplesOf?
    | Lean.throwError (Refusal.render (.unwrittenType function))
  let some (type, _) := samplesOf? result
    | Lean.throwError (Refusal.render (.unwrittenType function))
  let checks ← (combinationsOf (samples.map (·.2))).mapM fun combination ↦ do
    let value ← match Evaluate.valueOf environment function unfoldingDepth type
        (Lean.mkAppN (Lean.mkConst function) (combination.map (·.1)).toArray) with
      | .ok value => pure value
      | .error refusal => Lean.throwError refusal.render
    match combination.mapM (lowerValue? ·.2), lowerValue? value with
    | some arguments, some expected =>
      return ({ actual := .call written.name arguments, expected } : Check)
    | _, _ => Lean.throwError (Refusal.render (.unwrittenValue function "samples"))
  return {
    name := ((written.name.splitOn ".").getLast?).getD written.name
    documentation := s!"Checks `{function}` at every combination of the samples of its parameters."
    checks }

end Translator.Driver.Python
