/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Correctness.Target.JavaScript.Assumption

import all Translator.Target.JavaScript.Runtime.Effect
import all Translator.Target.JavaScript.Runtime.Plain
import all Translator.Target.JavaScript.Runtime

/-!
# Monad

The module defines when the realization of the monad of the computations by a runtime is correct:
the template of every operation writes an expression that computes what the operation of Lean gives,
at the values that the expressions of its arguments compute. The module proves that the realization
of a runtime is correct exactly where the assumptions of the primitives of the operations hold.

## Implementation Notes

The realization of the translator holds the templates alone, all of one type, so it tells no
operation from another, and the correctness states beside it which operation of Lean each of them
writes. The two lie apart, as the translator rests on no proof.

The correctness names the operations of Lean themselves rather than the meaning of a primitive, so
it reads as the meaning of the record without the core, and the theorem that ties it to the
assumptions holds the two statements to each other.
-/

@[expose] public section

namespace Translator.Correctness.Target.JavaScript

open Core hiding Value
open Translator.Target Translator.Target.JavaScript

variable {interpretation : Interpretation} (host : Host)
  (representation : Representation interpretation)

/-- Tells whether the realization of the monad of the computations is correct in a host and a
representation: every template writes an expression that computes the operation of Lean. -/
structure _root_.Translator.Target.JavaScript.MonadRealization.Correct
    (monad : MonadRealization) : Prop where
  /-- The template of the value computes {name}`Pure.pure`. -/
  pure : ∀ item environment value x expression,
    Computes host representation environment value item x →
    monad.pure.template.instantiate [value] = .ok expression →
    Computes host representation environment expression (.monadic item)
      (letI := interpretation.monadInstance;
        (Pure.pure x : interpretation.types.monad (item.Denotation interpretation.types)))
  /-- The template of the map computes {name}`Functor.map`. -/
  map : ∀ domain codomain environment function computation f c expression,
    Computes host representation environment function (.function domain codomain) f →
    Computes host representation environment computation (.monadic domain) c →
    monad.map.template.instantiate [function, computation] = .ok expression →
    Computes host representation environment expression (.monadic codomain)
      (letI := interpretation.monadInstance;
        (Functor.map (α := domain.Denotation interpretation.types) f c :
          interpretation.types.monad (codomain.Denotation interpretation.types)))
  /-- The template of the bind computes {name}`Bind.bind`. -/
  bind : ∀ domain codomain environment computation function c f expression,
    Computes host representation environment computation (.monadic domain) c →
    Computes host representation environment function (.function domain (.monadic codomain)) f →
    monad.bind.template.instantiate [computation, function] = .ok expression →
    Computes host representation environment expression (.monadic codomain)
      (letI := interpretation.monadInstance;
        (Bind.bind (α := domain.Denotation interpretation.types) c f :
          interpretation.types.monad (codomain.Denotation interpretation.types)))
  /-- The template of the binary map computes {name}`Applicative.map₂`. -/
  map₂ : ∀ first second codomain environment function left right f x y expression,
    Computes host representation environment function
      (.function first (.function second codomain)) f →
    Computes host representation environment left (.monadic first) x →
    Computes host representation environment right (.monadic second) y →
    monad.map₂.template.instantiate [function, left, right] = .ok expression →
    Computes host representation environment expression (.monadic codomain)
      (letI := interpretation.monadInstance;
        (Applicative.map₂ (α := first.Denotation interpretation.types)
          (β := second.Denotation interpretation.types) f x y :
          interpretation.types.monad (codomain.Denotation interpretation.types)))
  /-- The template of the failure computes {name}`MonadExcept.throw`, where the computations of the
  interpretation fail. -/
  fail : ∀ errorType failing, interpretation.failure = some ⟨errorType, failing⟩ →
    ∀ item environment error e expression,
    Computes host representation environment error errorType e →
    monad.fail.template.instantiate [error] = .ok expression →
    Computes host representation environment expression (.monadic item)
      (letI := failing;
        (MonadExcept.throw e : interpretation.types.monad (item.Denotation interpretation.types)))

variable {host representation}

/-- A rule that gives an implementation writes the expression that its template takes. -/
private theorem writes_iff {runtime : JavaScript.Runtime} {primitive : Primitive}
    {implementation : Implementation}
    (ruled : runtime.rule primitive = implementation.realization)
    {arguments : List JavaScript.Expression} {expression : JavaScript.Expression} :
    Writes runtime primitive arguments expression ↔
      implementation.template.instantiate arguments = .ok expression := by
  simp [Writes, ruled, Implementation.realization]

/-- The realization of the monad of the computations by a runtime is correct exactly where the
assumptions of the primitives of its operations hold. -/
theorem monad_correct_iff (runtime : JavaScript.Runtime) :
    runtime.monad.Correct host representation ↔
      Assumption runtime host representation .monadPure ∧
      Assumption runtime host representation .monadMap ∧
      Assumption runtime host representation .monadBind ∧
      Assumption runtime host representation .monadMap₂ ∧
      Assumption runtime host representation .computationFail := by
  have pureRuled : runtime.rule .monadPure = runtime.monad.pure.realization := by
    cases runtime <;> rfl
  have mapRuled : runtime.rule .monadMap = runtime.monad.map.realization := by
    cases runtime <;> rfl
  have bindRuled : runtime.rule .monadBind = runtime.monad.bind.realization := by
    cases runtime <;> rfl
  have map₂Ruled : runtime.rule .monadMap₂ = runtime.monad.map₂.realization := by
    cases runtime <;> rfl
  have failRuled : runtime.rule .computationFail = runtime.monad.fail.realization := by
    cases runtime <;> rfl
  simp only [Assumption, writes_iff pureRuled, writes_iff mapRuled, writes_iff bindRuled,
    writes_iff map₂Ruled, writes_iff failRuled]
  exact ⟨fun correct ↦ ⟨correct.pure, correct.map, correct.bind, correct.map₂, correct.fail⟩,
    fun ⟨pure, map, bind, map₂, fail⟩ ↦ ⟨pure, map, bind, map₂, fail⟩⟩

end Translator.Correctness.Target.JavaScript
