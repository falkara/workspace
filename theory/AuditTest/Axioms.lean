module

import Correctness
import Examples
import Falkara
import Translator

meta import Audit.Axioms

/-!
# Axioms

The module defines the audit of the axioms of the package: no declaration of a module of the
theory {module}`Falkara`, of the examples {module}`Examples`, of the semantics of the core, of
JavaScript, and of Python, or of the correctness of the lowering {module}`Correctness`, which rests
on all three, rests on an axiom beyond those that {lit}`Audit/Axioms` allows.

## Implementation Notes

The audit selects the declarations by the prefixes of their modules, as the semantics declare
them under the namespaces of the translator, beside the rest of the translator, which the audit
leaves out.

The audit compares the result with its expected value by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of Mathlib
refuses.
-/

/-- info: [] -/
#guard_msgs in
#eval Audit.axiomViolationsOf [`Falkara, `Examples, `Correctness,
  `Translator.Target.JavaScript.Semantics, `Translator.Target.Python.Semantics,
  `Translator.Core.Semantics]
