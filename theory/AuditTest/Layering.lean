module

import Audit
import Fixture

meta import Audit.Layering
meta import Lean.CoreM

/-!
# Layering

The module defines the checks of the layers at the audit: the environment of the root modules of
{module}`Audit` and of {module}`Fixture` holds no violation of the table of {lit}`Audit/Layering`,
and the violations of a table that sets the module of the bell of the sample theory in a layer of
its own name the two imports between that layer and the rest of the sample theory, the clock that
the bell imports and the bell that the organ imports, and no other.

## Implementation Notes

The checks compare the result with its expected value by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of Mathlib
refuses.
-/

/-- info: [] -/
#guard_msgs in
#eval show Lean.CoreM (List String) from return Audit.violationsOf (← Lean.getEnv)

/--
info: ["`Fixture.Bell` (Bell) imports `Fixture.Clock` (Fixture), which the layer Bell may not import",
  "`Fixture.Organ` (Fixture) imports `Fixture.Bell` (Bell), which the layer Fixture may not import"]
-/
#guard_msgs in
#eval show Lean.CoreM (List String) from do
  let table := Audit.layers ++ [⟨"Bell", [`Fixture.Bell], ["ExportCommand"]⟩]
  return Audit.violationsOf (← Lean.getEnv) table
