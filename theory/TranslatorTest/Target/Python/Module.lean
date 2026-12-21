module

meta import Lean.Meta.Basic
meta import Translator.Target.Python.Lowering
meta import Translator.Target.Python.Module
meta import Translator.Target.Python.Print

/-!
# Module

The module defines the checks of the names that Python gives a module of the core: the parameters
and the bindings of a function take snake case, and a function with two names that snake case writes
alike is refused.

## Implementation Notes

The checks compare the result with its expected value by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of Mathlib
refuses.
-/

open Translator Translator.Target.Python

/-- Prints the module of Python of a function of two integers that gives the first through a
binding, or fails with the refusal, given the names of its parameters and of its binding. -/
meta def printOf (first second binding : String) : Lean.MetaM Unit := do
  let module : Core.Module Core.TypeTerm Core.Argument := {
    module := `Check
    declarations := [.function `firstOf ⟨"Gives the first.", []⟩ [] [] none
      (.function [] [.mk first .integer, .mk second .integer] .integer)
      (some ⟨[first, second], .bind binding (.bound first) (.bound binding)⟩)]
    functorClass := none }
  let nameOf := fun name : Lean.Name ↦ snakeCaseOf name.toString
  match inSnakeCase nameOf module >>= lowerModule nameOf "Written by a check." with
  | .ok written => IO.print written.print
  | .error refusal => Lean.throwError refusal.render

/--
info: # Written by a check.


def first_of(study_reference: int, study_target: int) -> int:
    """Gives the first."""
    given_value = study_reference
    return given_value
-/
#guard_msgs in
#eval printOf "studyReference" "studyTarget" "givenValue"

/-- error: `firstOf` has no definition in Python, as it takes or binds two names that snake case writes alike. -/
#guard_msgs in
#eval printOf "studyTarget" "study_target" "givenValue"

/-- error: `firstOf` has no definition in Python, as it takes or binds two names that snake case writes alike. -/
#guard_msgs in
#eval printOf "studyReference" "studyTarget" "study_reference"
