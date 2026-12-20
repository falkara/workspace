module

public import Correctness.Target.JavaScript.Status
public import CorrectnessTest.Target.JavaScript.Runtime.Effect

import all Translator.Target.JavaScript.Runtime.Effect
import all Translator.Target.JavaScript.Template

/-!
# Monad

The module defines the checks of the correctness of the realization of the monad of the
computations, at the host that satisfies the hypothesis of the runtime Effect: the realization of
the runtime Effect is correct, and the realization that writes the value of a computation by the
template of the failure is not, so the correctness tells the operations apart.
-/

public section

namespace Translator.CorrectnessTest.Target.JavaScript.Runtime.Monad

open Translator.Correctness.Target.JavaScript Translator.Target.JavaScript
open Translator.CorrectnessTest.Target.JavaScript.Runtime.Effect (host representation hypothesis)

/-- The realization of the runtime Effect is correct at the host. -/
theorem correct : Runtime.effect.monad.Correct host representation :=
  monad_correct host representation .effect hypothesis

/-- The realization that writes the value of a computation by the template of the failure is not
correct at the host. -/
theorem not_correct :
    ¬MonadRealization.Correct host representation
      { Runtime.effect.monad with pure := Runtime.effect.monad.fail } := by
  intro correct
  obtain ⟨effect, evaluates, node, found, runs⟩ := correct.pure .string []
    (.literal (.string "value")) "value" _ ⟨.string "value", .literal, rfl⟩ rfl
  cases evaluates with
  | call _ _ calleeOf argumentsOf calls =>
    cases calleeOf
    cases calls with
    | host _ calls =>
      have failed : ∃ held, effect = .array [.boolean false, held] := by
        obtain ⟨⟨⟩, _⟩ | ⟨_, held, _, gives⟩ | ⟨⟨⟩, _⟩ | ⟨⟨⟩, _⟩ | ⟨⟨⟩, _⟩ := calls
        exact ⟨held, gives⟩
      obtain ⟨held, rfl⟩ := failed
      cases found
      obtain ⟨outcome, runs, isOutcome⟩ := runs ()
      cases runs
      exact isOutcome

end Translator.CorrectnessTest.Target.JavaScript.Runtime.Monad
