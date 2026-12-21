module

public import Correctness.Target.Python.Lowering
public import Falkara.Proportion.Scaling
public import Falkara.Proportion.Tolerance
-- The kernel computes the lowering, which compares names and reads their characters.
import all Init.Prelude

/-!
# Proportion

The module defines the checks of the correctness of the lowering to Python at the functions that
the library of the proportions exports: the core of the functions of either module of the theory
lowers to a module, the body of every function means the function of the theory, and a call of every
function in the module gives the value that represents the value of the function in Lean, at every
argument.

## Implementation Notes

The core stands here with the names in snake case, as the lowering takes it, and
{lit}`CorrectnessTest/Driver/Python` checks that the driver reads the same core from the theory, as
a theorem takes the core as a value of Lean and the reading computes it from an environment.
-/

public section

open Translator Translator.Core Translator.Correctness.Target.Python
open Translator.Target.Python (lowerModule)

/-- Gives the core of a natural number literal of the rational numbers. -/
@[expose] def literal (value : ℕ) : Term :=
  .primitive .rationalLiteral [.natural value]

/-- Gives the core of the difference of a variable and the lower position. -/
@[expose] def fromLower (name : String) : Term :=
  .primitive .rationalSubtract [.bound name, .bound "lower_position"]

/-- The core of the functions of the scaling. -/
@[expose] def scalingModule : Core.Module TypeTerm Argument where
  module := `Falkara.Proportion.Scaling
  functorClass := none
  declarations := [
    .function `Falkara.Proportion.transfer ⟨"", []⟩ [] [] none
      (.function [] [.mk "accepted" .rational, .mk "study_reference" .rational,
        .mk "study_target" .rational] .rational)
      (some ⟨["accepted", "study_reference", "study_target"], .primitive .rationalMultiply
        [.bound "study_target",
          .primitive .rationalQuotient [.bound "accepted", .bound "study_reference"]]⟩),
    .function `Falkara.Proportion.interpolate ⟨"", []⟩ [] [] none
      (.function [] [.mk "lower_position" .rational, .mk "lower_value" .rational,
        .mk "upper_position" .rational, .mk "upper_value" .rational, .mk "position" .rational]
        .rational)
      (some ⟨["lower_position", "lower_value", "upper_position", "upper_value", "position"],
        .bind "weight"
          (.primitive .rationalMaximum [literal 0, .primitive .rationalMinimum [literal 1,
            .primitive .rationalQuotient [fromLower "position", fromLower "upper_position"]]])
          (.primitive .rationalAdd
            [.primitive .rationalMultiply
              [.primitive .rationalSubtract [literal 1, .bound "weight"], .bound "lower_value"],
              .primitive .rationalMultiply [.bound "weight", .bound "upper_value"]])⟩)]

/-- The core of the functions of the tolerance. -/
@[expose] def toleranceModule : Core.Module TypeTerm Argument where
  module := `Falkara.Proportion.Tolerance
  functorClass := none
  declarations := [
    .function `Falkara.Proportion.isWithin ⟨"", []⟩ [] [] none
      (.function [] [.mk "value" .rational, .mk "lower" .rational, .mk "upper" .rational] .boolean)
      (some ⟨["value", "lower", "upper"], .primitive .booleanAnd
        [.primitive .rationalLessEqual [.bound "lower", .bound "value"],
          .primitive .rationalLessEqual [.bound "value", .bound "upper"]]⟩),
    .function `Falkara.Proportion.isWithinTolerance ⟨"", []⟩ [] [] none
      (.function [] [.mk "value" .rational, .mk "target" .rational, .mk "tolerance" .rational]
        .boolean)
      (some ⟨["value", "target", "tolerance"], .global `Falkara.Proportion.isWithin []
        [.bound "value", .primitive .rationalSubtract [.bound "target", .bound "tolerance"],
          .primitive .rationalAdd [.bound "target", .bound "tolerance"]]⟩)]

/-- The interpretation that gives every function of the proportions its value in Lean. -/
def proportionInterpretation : Interpretation where
  types := { parameters := fun _ ↦ Empty, declared := fun _ ↦ Empty, monad := Id }
  monadInstance := inferInstance
  structures := []
  bundles := []
  globals := [
    ((`Falkara.Proportion.transfer, []),
      ⟨.function .rational (.function .rational (.function .rational .rational)),
        Falkara.Proportion.transfer⟩),
    ((`Falkara.Proportion.interpolate, []),
      ⟨.function .rational (.function .rational (.function .rational (.function .rational
        (.function .rational .rational)))), Falkara.Proportion.interpolate⟩),
    ((`Falkara.Proportion.isWithin, []),
      ⟨.function .rational (.function .rational (.function .rational .boolean)),
        Falkara.Proportion.isWithin⟩),
    ((`Falkara.Proportion.isWithinTolerance, []),
      ⟨.function .rational (.function .rational (.function .rational .boolean)),
        Falkara.Proportion.isWithinTolerance⟩)]

/-- Gives the name of a function of the proportions in Python. -/
def proportionNameOf : Lean.Name → String
  | `Falkara.Proportion.transfer => "transfer"
  | `Falkara.Proportion.interpolate => "interpolate"
  | `Falkara.Proportion.isWithin => "is_within"
  | `Falkara.Proportion.isWithinTolerance => "is_within_tolerance"
  | _ => ""

/-- The body of every function of the scaling means the function of the theory. -/
theorem interprets_scaling : Interprets proportionInterpretation scalingModule.declarations := by
  intro reference documentation signature body member type value interpreted
  simp only [scalingModule, List.mem_cons, List.not_mem_nil, or_false] at member
  rcases member with equal | equal <;> cases equal <;> cases interpreted <;> rfl

/-- The body of every function of the tolerance means the function of the theory. -/
theorem interprets_tolerance :
    Interprets proportionInterpretation toleranceModule.declarations := by
  intro reference documentation signature body member type value interpreted
  simp only [toleranceModule, List.mem_cons, List.not_mem_nil, or_false] at member
  rcases member with equal | equal <;> cases equal <;> cases interpreted <;> rfl

/-- The core of the scaling lowers to a module, whose functions represent the functions of the
theory. -/
theorem lowers_scaling : ∃ written, lowerModule proportionNameOf "" scalingModule = .ok written :=
  ⟨_, rfl⟩

/-- The core of the tolerance lowers to a module, whose functions represent the functions of the
theory. -/
theorem lowers_tolerance :
    ∃ written, lowerModule proportionNameOf "" toleranceModule = .ok written :=
  ⟨_, rfl⟩

/-- A call of the transfer in Python gives the transfer in Lean at every three rational numbers, a
reference of 0 included. -/
example {written : Translator.Target.Python.Module}
    (lowered : lowerModule proportionNameOf "" scalingModule = .ok written)
    (accepted studyReference studyTarget : ℚ) :
    written.call? "transfer"
        [.fraction accepted, .fraction studyReference, .fraction studyTarget] =
      some (.fraction (Falkara.Proportion.transfer accepted studyReference studyTarget)) := by
  obtain ⟨_, ⟨⟩, called⟩ := representsCall_of_lowerModule interprets_scaling lowered
    (reference := `Falkara.Proportion.transfer) (.head _) rfl accepted _ rfl studyReference _ rfl
    studyTarget _ rfl
  exact called

/-- A call of the interpolation in Python gives the interpolation in Lean at every five rational
numbers, two equal positions included. -/
example {written : Translator.Target.Python.Module}
    (lowered : lowerModule proportionNameOf "" scalingModule = .ok written)
    (lowerPosition lowerValue upperPosition upperValue position : ℚ) :
    written.call? "interpolate" [.fraction lowerPosition, .fraction lowerValue,
        .fraction upperPosition, .fraction upperValue, .fraction position] =
      some (.fraction (Falkara.Proportion.interpolate lowerPosition lowerValue upperPosition
        upperValue position)) := by
  obtain ⟨_, ⟨⟩, called⟩ := representsCall_of_lowerModule interprets_scaling lowered
    (reference := `Falkara.Proportion.interpolate) (.tail _ (.head _)) rfl lowerPosition _ rfl
    lowerValue _ rfl upperPosition _ rfl upperValue _ rfl position _ rfl
  exact called

/-- A call of the condition of two bounds in Python gives the condition in Lean at every three
rational numbers. -/
example {written : Translator.Target.Python.Module}
    (lowered : lowerModule proportionNameOf "" toleranceModule = .ok written)
    (value lower upper : ℚ) :
    written.call? "is_within" [.fraction value, .fraction lower, .fraction upper] =
      some (.boolean (Falkara.Proportion.isWithin value lower upper)) := by
  obtain ⟨_, ⟨⟩, called⟩ := representsCall_of_lowerModule interprets_tolerance lowered
    (reference := `Falkara.Proportion.isWithin) (.head _) rfl value _ rfl lower _ rfl upper _ rfl
  exact called

/-- A call of the condition of a tolerance in Python, which calls that of two bounds, gives the
condition in Lean at every three rational numbers. -/
example {written : Translator.Target.Python.Module}
    (lowered : lowerModule proportionNameOf "" toleranceModule = .ok written)
    (value target tolerance : ℚ) :
    written.call? "is_within_tolerance" [.fraction value, .fraction target, .fraction tolerance] =
      some (.boolean (Falkara.Proportion.isWithinTolerance value target tolerance)) := by
  obtain ⟨_, ⟨⟩, called⟩ := representsCall_of_lowerModule interprets_tolerance lowered
    (reference := `Falkara.Proportion.isWithinTolerance) (.tail _ (.head _)) rfl value _ rfl
    target _ rfl tolerance _ rfl
  exact called
