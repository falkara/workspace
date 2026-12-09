module

import Translator.Certificate.Assumption
import Translator.Certificate.Implementation
import Translator.Certificate.JavaScript
import Translator.Certificate.Lowering
import Translator.Semantics.Primitive
import Translator.Semantics.Term
import Translator.Semantics.Type

meta import Audit.Axioms

/-!
# Axioms

The module defines the audit of the axioms of the semantics and the certificate: no declaration of
a module under {lit}`Translator.Semantics` or {lit}`Translator.Certificate` rests on an axiom beyond
those that {lit}`Audit/Axioms` allows.

## Implementation Notes

The audit selects the modules of the semantics and the certificate alone, as they declare under
{lit}`Translator` beside the translator, which the audit leaves out.

The audit compares the result with its expected value by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of Mathlib
refuses.
-/

/-- info: [] -/
#guard_msgs in
#eval Audit.axiomViolationsOf [`Translator.Semantics, `Translator.Certificate]
