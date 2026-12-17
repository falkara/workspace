module

import Translator.Core.Semantics.Term

meta import Audit.Axioms

/-!
# Axioms

The module defines the audit of the axioms of the semantics of the core: no declaration of a module
under {lit}`Translator.Core.Semantics` rests on an axiom beyond those that {lit}`Audit/Axioms`
allows.

## Implementation Notes

The audit selects the declarations by the modules of the semantics, as the semantics declares them
under the namespace of the core, beside the core itself, which the audit leaves out.

The audit compares the result with its expected value by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of Mathlib
refuses.
-/

/-- info: [] -/
#guard_msgs in
#eval Audit.axiomViolationsOf [`Translator.Core.Semantics]
