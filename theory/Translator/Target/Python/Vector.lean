/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Core.Specification
public import Translator.Target.Python.Lowering
public import Translator.Target.Python.Test

/-!
# Vector

The module defines the Python that a value of the core takes and the test that a vector of a
function takes, which checks the function that the target writes at the value that the kernel of
Lean computes.
-/

public section

namespace Translator.Target.Python

/-- Gives the expression of an integer, whose sign is an operator. -/
def expressionOfInteger (value : Int) : Expression :=
  if value < 0 then .negative (.integer value.natAbs) else .integer value.natAbs

/-- Gives the expression of a value of the core, or none where the target writes no value of its
type. -/
def lowerValue? : Core.Value → Option Expression
  | .boolean value => some (.boolean value)
  | .natural value => some (.integer value)
  | .integer value => some (expressionOfInteger value)
  | .rational numerator 1 => some (.library .fraction [expressionOfInteger numerator])
  | .rational numerator denominator =>
    some (.library .fraction [expressionOfInteger numerator, .integer denominator])
  | _ => none

/-- Gives the functions that a module has defined by the names that a file importing the module
calls them by, each after the name of the module. -/
def importedFrom (module : String) (definitions : Definitions) : Definitions :=
  definitions.map fun (declaration, function) ↦
    (declaration, { function with name := s!"{module}.{function.name}" })

/-- Gives the test that a vector of a function takes, given the functions that the test may call, or
refuses with the reason where the term or the value of the vector has no expression. -/
def lowerVector (definitions : Definitions) (function : Lean.Name) (vector : Core.FunctionVector) :
    Except Refusal Test := do
  let actual ← lowerTerm definitions vector.term
  let .value value := vector.expected | throw (.unwrittenValue function vector.name)
  let some expected := lowerValue? value | throw (.unwrittenValue function vector.name)
  return {
    name := snakeCaseOf vector.name
    documentation := vector.documentation.text
    checks := [{ actual, expected }] }

end Translator.Target.Python
