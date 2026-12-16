module

import Correctness

meta import Audit.Axioms

/-!
# Axioms

The module defines the audit of the axioms of the correctness of the lowering: no declaration of a
module of {module}`Correctness` or of the semantics of JavaScript, which its proofs rest on, rests
on an axiom beyond those that {lit}`Audit/Axioms` allows.

## Implementation Notes

The audit selects the declarations by the modules of the library and by the module of the
semantics of JavaScript, as the library declares them under the namespaces of the translator,
beside the translator itself, which the audit leaves out.

The audit compares the result with its expected value by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of Mathlib
refuses.
-/

/-- info: [] -/
#guard_msgs in
#eval Audit.axiomViolationsOf [`Correctness, `Translator.Target.JavaScript.Semantics]
