module

meta import CorrectnessTest.Target.Python.Lowering
meta import CorrectnessTest.Target.Python.Proportion
public meta import Translator.Driver.Python
public meta import Translator.Target.Python.Module
import Design.Emit.Exports.Command
import all Falkara.Proportion.Scaling
import all Falkara.Proportion.Tolerance
import Fixture.Dial
import Translation.Rules

/-!
# Python

The module defines the check that the core that the checks of the correctness of the lowering to
Python state is the core that the driver reads from the definitions of the theory and lowers, with
its names in snake case, for the sample module {module}`Fixture.Dial` and for the modules of the
library of the proportions, so the theorems hold of the functions that the translator writes.

## Implementation Notes

The check leaves out the documentation, which no theorem of the lowering reads.

The check compares the result with its expected value by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of Mathlib
refuses.
-/

public meta section

open Translator

/-- Gives a module of the core without the documentation of its functions. -/
def withoutDocumentation (module : Core.Module Core.TypeTerm Core.Argument) :
    Core.Module Core.TypeTerm Core.Argument :=
  { module with declarations := module.declarations.map fun
    | .function name _ typeParameters bundled monad signature body =>
      .function name ⟨"", []⟩ typeParameters bundled monad signature body
    | declaration => declaration }

/-- Tells whether the driver reads from the theory the core that a check states. -/
def isRead (stated : Core.Module Core.TypeTerm Core.Argument) : Lean.MetaM Bool := do
  let nameOf := Driver.Python.nameOf (← Lean.getEnv)
  match Target.Python.inSnakeCase nameOf (← Driver.Python.coreOf stated.module) with
  | .ok read => return withoutDocumentation read == withoutDocumentation stated
  | .error refusal => Lean.throwError refusal.render

/-- info: true -/
#guard_msgs in
#eval isRead dialModule

export_library "../../../libraries/proportion/Proportion.library.json"

/-- info: [true, true] -/
#guard_msgs in
#eval [scalingModule, toleranceModule].mapM isRead
