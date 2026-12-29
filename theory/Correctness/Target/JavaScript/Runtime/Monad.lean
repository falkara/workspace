/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Correctness.Target.JavaScript.Assumption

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
  /-- The template of the map to a constant value computes {name}`Functor.mapConst`. -/
  mapConst : ∀ item discarded environment value computation x c expression,
    Computes host representation environment value item x →
    Computes host representation environment computation (.monadic discarded) c →
    monad.mapConst.template.instantiate [value, computation] = .ok expression →
    Computes host representation environment expression (.monadic item)
      (letI := interpretation.monadInstance;
        (Functor.mapConst (β := discarded.Denotation interpretation.types) x c :
          interpretation.types.monad (item.Denotation interpretation.types)))
  /-- The template of the sequential application computes {name}`Seq.seq`. -/
  seq : ∀ domain codomain environment function thunk f t expression,
    Computes host representation environment function (.monadic (.function domain codomain)) f →
    Computes host representation environment thunk (.function .unit (.monadic domain)) t →
    monad.seq.template.instantiate [function, thunk] = .ok expression →
    Computes host representation environment expression (.monadic codomain)
      (letI := interpretation.monadInstance;
        (Seq.seq (α := domain.Denotation interpretation.types) f t :
          interpretation.types.monad (codomain.Denotation interpretation.types)))
  /-- The template of the two computations that give the value of the first computes
  {name}`SeqLeft.seqLeft`. -/
  seqLeft : ∀ item discarded environment first thunk x t expression,
    Computes host representation environment first (.monadic item) x →
    Computes host representation environment thunk (.function .unit (.monadic discarded)) t →
    monad.seqLeft.template.instantiate [first, thunk] = .ok expression →
    Computes host representation environment expression (.monadic item)
      (letI := interpretation.monadInstance;
        (SeqLeft.seqLeft (β := discarded.Denotation interpretation.types) x t :
          interpretation.types.monad (item.Denotation interpretation.types)))
  /-- The template of the two computations that give the value of the second computes
  {name}`SeqRight.seqRight`. -/
  seqRight : ∀ item discarded environment first thunk x t expression,
    Computes host representation environment first (.monadic discarded) x →
    Computes host representation environment thunk (.function .unit (.monadic item)) t →
    monad.seqRight.template.instantiate [first, thunk] = .ok expression →
    Computes host representation environment expression (.monadic item)
      (letI := interpretation.monadInstance;
        (SeqRight.seqRight (α := discarded.Denotation interpretation.types) x t :
          interpretation.types.monad (item.Denotation interpretation.types)))
  /-- The template of the handling of a failure computes {name}`MonadExcept.tryCatch`, where the
  computations of the interpretation fail. -/
  tryCatch : ∀ errorType failing, interpretation.failure = some ⟨errorType, failing⟩ →
    ∀ item environment computation handler c h expression,
    Computes host representation environment computation (.monadic item) c →
    Computes host representation environment handler (.function errorType (.monadic item)) h →
    monad.tryCatch.template.instantiate [computation, handler] = .ok expression →
    Computes host representation environment expression (.monadic item)
      (letI := failing;
        (MonadExcept.tryCatch c h :
          interpretation.types.monad (item.Denotation interpretation.types)))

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
      Assumption runtime host representation .computationFail ∧
      Assumption runtime host representation .monadMapConst ∧
      Assumption runtime host representation .monadSeq ∧
      Assumption runtime host representation .monadSeqLeft ∧
      Assumption runtime host representation .monadSeqRight ∧
      Assumption runtime host representation .computationTryCatch := by
  have pureRuled : runtime.rule .monadPure = runtime.monad.pure.realization := rfl
  have mapRuled : runtime.rule .monadMap = runtime.monad.map.realization := rfl
  have bindRuled : runtime.rule .monadBind = runtime.monad.bind.realization := rfl
  have map₂Ruled : runtime.rule .monadMap₂ = runtime.monad.map₂.realization := rfl
  have failRuled : runtime.rule .computationFail = runtime.monad.fail.realization := rfl
  have mapConstRuled : runtime.rule .monadMapConst = runtime.monad.mapConst.realization := rfl
  have seqRuled : runtime.rule .monadSeq = runtime.monad.seq.realization := rfl
  have seqLeftRuled : runtime.rule .monadSeqLeft = runtime.monad.seqLeft.realization := rfl
  have seqRightRuled : runtime.rule .monadSeqRight = runtime.monad.seqRight.realization := rfl
  have tryCatchRuled : runtime.rule .computationTryCatch = runtime.monad.tryCatch.realization :=
    rfl
  simp only [Assumption, writes_iff pureRuled, writes_iff mapRuled, writes_iff bindRuled,
    writes_iff map₂Ruled, writes_iff failRuled, writes_iff mapConstRuled, writes_iff seqRuled,
    writes_iff seqLeftRuled, writes_iff seqRightRuled, writes_iff tryCatchRuled]
  exact ⟨fun correct ↦ ⟨correct.pure, correct.map, correct.bind, correct.map₂, correct.fail,
      correct.mapConst, correct.seq, correct.seqLeft, correct.seqRight, correct.tryCatch⟩,
    fun ⟨pure, map, bind, map₂, fail, mapConst, seq, seqLeft, seqRight, tryCatch⟩ ↦
      ⟨pure, map, bind, map₂, fail, mapConst, seq, seqLeft, seqRight, tryCatch⟩⟩

end Translator.Correctness.Target.JavaScript
