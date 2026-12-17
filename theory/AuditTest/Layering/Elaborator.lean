module

import Elaborator
import Program.Elaborator

meta import Audit.Layering
meta import Lean.CoreM

/-!
# Layering

The module defines the check of the layers at the program of the design: the environment of the
root module of {module}`Elaborator` and of the program {module}`Program.Elaborator` holds no
violation of the table of {lit}`Audit/Layering`.

## Implementation Notes

The check compares the result with its expected value by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {lit}`linter.hashCommand` of Mathlib
refuses.
-/

/-- info: [] -/
#guard_msgs in
#eval show Lean.CoreM (List String) from return Audit.violationsOf (← Lean.getEnv)
