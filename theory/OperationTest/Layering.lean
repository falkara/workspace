module

import Operation

meta import Audit.Layering
meta import Lean.CoreM

/-!
# Layering

The module defines the check of the layers at the notions and the boxes of the editor: the
environment of the root module of {module}`Operation` holds no violation of the table of
{lit}`Audit/Layering`.

## Implementation Notes

The check compares the result with its expected value by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of Mathlib
refuses.
-/

/-- info: [] -/
#guard_msgs in
#eval show Lean.CoreM (List String) from return Audit.violationsOf (← Lean.getEnv)
