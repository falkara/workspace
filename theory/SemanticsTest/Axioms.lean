module

import Semantics

meta import Audit.Axioms

/-!
# Axioms

The module defines the audit of the axioms of the semantics: no declaration of a module of
{module}`Semantics` rests on an axiom beyond those that {lit}`Audit/Axioms` allows.

## Implementation Notes

The audit selects the declarations by the modules of the library, as the semantics declares them
under the namespace of the core, beside the core itself, which the audit leaves out.

The audit compares the result with its expected value by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of Mathlib
refuses.
-/

/-- info: [] -/
#guard_msgs in
#eval Audit.axiomViolationsOf [`Semantics]
