module

import Examples

meta import Audit.Axioms

/-!
# Axioms

The module defines the audit of the axioms of the examples: no declaration of a module of
{module}`Examples` rests on an axiom beyond those that {lit}`Audit/Axioms` allows.

## Implementation Notes

The audit compares the result with its expected value by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of Mathlib
refuses.
-/

/-- info: [] -/
#guard_msgs in
#eval Audit.axiomViolationsOf [`Examples]
