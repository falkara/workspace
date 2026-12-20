module

meta import Translator.Target.JavaScript.Lowering.Polarity

/-!
# Polarity

The module defines the checks of the variance of a type parameter that a function takes, that a
function gives, that it both takes and gives, that a declaration takes at the variances it declares,
and that occurs nowhere, and of whether a type names a type parameter.

## Implementation Notes

The checks compare the values with the expected ones by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of Mathlib
refuses.
-/

open Translator Translator.Target.JavaScript

/-- A function of an input that gives an output. -/
private meta def function : Core.TypeTerm :=
  .function [] [.mk "input" (.parameter "Input")] (.parameter "Output")

/-- info: ["in", "out", "in out", "in out", ""] -/
#guard_msgs in
#eval
  let printed := fun (variance : Variance) ↦ match variance with
    | .contravariant => "in"
    | .covariant => "out"
    | .invariant => "in out"
    | .inferred => ""
  let pair : Core.TypeTerm :=
    .declared `Pair [.type (.parameter "First")]
  let parametersOf : Lean.Name → List DeclaredParameter := fun
    | `Pair => [{ default := none, polarities := [true, false] }]
    | _ => []
  (["Input", "Output", "State"].map fun parameter ↦
    printed (varianceOf parametersOf parameter
      [function, .function [] [.mk "state" (.parameter "State")] (.parameter "State")])) ++
    [printed (varianceOf parametersOf "First" [pair]),
      printed (varianceOf parametersOf "Other" [function])]

/-- info: [true, true, false] -/
#guard_msgs in
#eval ["Input", "Output", "State"].map (TypeTerm.mentions · function)
