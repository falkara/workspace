/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

import Falkara.Simulation.Coalgebra.MealyMachine
import Mathlib.Data.Finset.Attr
import Mathlib.Data.Rat.Floor
import Translator.Lean.Rule.Command

/-!
# Combinator

The module lists the rules by which a translator reads the constants of Lean that are the
combinators of the wiring of machines, each at the number of arguments that an application of its
constant takes.

## Implementation Notes

The combinators of the wiring of machines are the machines of the module of the Mealy machines,
which the module imports for them alone, and each takes all its arguments, the type parameters, the
monad and its two instances, and the machines or the function.
-/

translation_rule Falkara.Simulation.MealyMachine.identity 4 combinator identity
translation_rule Falkara.Simulation.MealyMachine.ofFunction 6 combinator ofFunction
translation_rule Falkara.Simulation.MealyMachine.series 8 combinator series
translation_rule Falkara.Simulation.MealyMachine.parallel 9 combinator parallel
translation_rule Falkara.Simulation.MealyMachine.feedback 7 combinator feedback
