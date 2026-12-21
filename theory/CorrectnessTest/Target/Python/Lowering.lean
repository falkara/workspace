module

public import Correctness.Target.Python.Lowering
public import Fixture.Dial
-- The kernel computes the lowering, which compares names and reads their characters.
import all Init.Prelude

/-!
# Lowering

The module defines the checks of the correctness of the lowering to Python at the functions of the
sample module {module}`Fixture.Dial`: the core of the functions lowers to a module, the body of
every function means the function of the theory, and a call of the turn, which calls the hour, of
the minutes, and of the reach in the module gives the value that represents the value of the
function in Lean, at every argument.

## Implementation Notes

The core stands here as the reading gives it, which {lit}`TranslatorTest/Target/Python/Translation`
checks, as a theorem takes the core as a value of Lean and the reading computes it from an
environment.
-/

public section

open Translator Translator.Core Translator.Correctness.Target.Python
open Translator.Target.Python (lowerModule)

/-- The core of the functions of the dial. -/
def dialModule : Core.Module TypeTerm Argument where
  module := `Fixture.Dial
  functorClass := none
  declarations := [
    .function `Geometry.hourOf ⟨"Hour.", []⟩ [] [] none
      (.function [] [.mk "minutes" .integer] .integer)
      (some ⟨["minutes"], .bind "hours"
        (.primitive .integerFloorDivide
          [.bound "minutes", .primitive .integerLiteral [.natural 60]])
        (.primitive .integerModulo
          [.bound "hours", .primitive .integerLiteral [.natural 12]])⟩),
    .function `Geometry.turnOf ⟨"Turn.", []⟩ [] [] none
      (.function [] [.mk "minutes" .integer] .rational)
      (some ⟨["minutes"], .primitive .rationalQuotient
        [.primitive .rationalOfInteger [.global `Geometry.hourOf [] [.bound "minutes"]],
          .primitive .rationalLiteral [.natural 12]]⟩),
    .function `Geometry.minutesLeft ⟨"Minutes.", []⟩ [] [] none
      (.function [] [.mk "total" .natural, .mk "passed" .natural] .natural)
      (some ⟨["total", "passed"],
        .primitive .naturalSubtract [.bound "total", .bound "passed"]⟩),
    .function `Geometry.reachOf ⟨"Reach.", []⟩ [] [] none
      (.function [] [.mk "length" .rational, .mk "power" .integer] .rational)
      (some ⟨["length", "power"], .primitive .rationalMaximum
        [.primitive .rationalPower [.bound "length", .bound "power"],
          .primitive .rationalLiteral [.natural 1]]⟩)]

/-- The interpretation that gives every function of the dial its value in Lean. -/
def dialInterpretation : Interpretation where
  types := { parameters := fun _ ↦ Empty, declared := fun _ ↦ Empty, monad := Id }
  monadInstance := inferInstance
  structures := []
  bundles := []
  globals := [
    ((`Geometry.hourOf, []), ⟨.function .integer .integer, Geometry.hourOf⟩),
    ((`Geometry.turnOf, []), ⟨.function .integer .rational, Geometry.turnOf⟩),
    ((`Geometry.minutesLeft, []),
      ⟨.function .natural (.function .natural .natural), Geometry.minutesLeft⟩),
    ((`Geometry.reachOf, []),
      ⟨.function .rational (.function .integer .rational), Geometry.reachOf⟩)]

/-- Gives the name of a function of the dial in Python. -/
def dialNameOf : Lean.Name → String
  | `Geometry.hourOf => "hour_of"
  | `Geometry.turnOf => "turn_of"
  | `Geometry.minutesLeft => "minutes_left"
  | `Geometry.reachOf => "reach_of"
  | _ => ""

/-- The body of every function of the dial means the function of the theory. -/
theorem interprets_dial : Interprets dialInterpretation dialModule.declarations := by
  intro reference documentation signature body member type value interpreted
  simp only [dialModule, List.mem_cons, List.not_mem_nil, or_false] at member
  rcases member with equal | equal | equal | equal <;> cases equal <;> cases interpreted <;> rfl

/-- The core of the dial lowers to a module, whose functions represent the functions of the
theory. -/
theorem lowers_dial : ∃ written, lowerModule dialNameOf "" dialModule = .ok written :=
  ⟨_, rfl⟩

/-- A call of the turn in Python gives the value of the turn in Lean at every integer. -/
example {written : Translator.Target.Python.Module}
    (lowered : lowerModule dialNameOf "" dialModule = .ok written) (minutes : ℤ) :
    written.call? "turn_of" [.integer minutes] = some (.fraction (Geometry.turnOf minutes)) := by
  obtain ⟨_, ⟨⟩, called⟩ := representsCall_of_lowerModule interprets_dial lowered
    (reference := `Geometry.turnOf) (.tail _ (.head _)) rfl minutes _ rfl
  exact called

/-- A call of the minutes in Python gives the value of the minutes in Lean at every two natural
numbers. -/
example {written : Translator.Target.Python.Module}
    (lowered : lowerModule dialNameOf "" dialModule = .ok written) (total passed : ℕ) :
    written.call? "minutes_left" [.integer total, .integer passed] =
      some (.integer (Geometry.minutesLeft total passed)) := by
  obtain ⟨_, ⟨⟩, called⟩ := representsCall_of_lowerModule interprets_dial lowered
    (reference := `Geometry.minutesLeft) (.tail _ (.tail _ (.head _))) rfl total _ rfl passed _ rfl
  exact called

/-- A call of the reach in Python gives the value of the reach in Lean at every rational number and
every integer, a negative power of zero included. -/
example {written : Translator.Target.Python.Module}
    (lowered : lowerModule dialNameOf "" dialModule = .ok written) (length : ℚ) (power : ℤ) :
    written.call? "reach_of" [.fraction length, .integer power] =
      some (.fraction (Geometry.reachOf length power)) := by
  obtain ⟨_, ⟨⟩, called⟩ := representsCall_of_lowerModule interprets_dial lowered
    (reference := `Geometry.reachOf) (.tail _ (.tail _ (.tail _ (.head _)))) rfl length _ rfl
    power _ rfl
  exact called
