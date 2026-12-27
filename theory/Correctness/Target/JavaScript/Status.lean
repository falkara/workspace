/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Correctness.Target.JavaScript.Runtime.Effect
public import Correctness.Target.JavaScript.Runtime.Monad
public import Correctness.Target.JavaScript.Runtime.Plain
public import Translator.Target.JavaScript.Runtime.Plain

import Correctness.Target.JavaScript.Runtime.Effect.Bind
import Correctness.Target.JavaScript.Runtime.Effect.Data
import Correctness.Target.JavaScript.Runtime.Effect.Fail
import Correctness.Target.JavaScript.Runtime.Effect.Map
import Correctness.Target.JavaScript.Runtime.Effect.Map2
import Correctness.Target.JavaScript.Runtime.Effect.MapConst
import Correctness.Target.JavaScript.Runtime.Effect.Pure
import Correctness.Target.JavaScript.Runtime.Effect.Seq
import Correctness.Target.JavaScript.Runtime.Effect.SeqLeft
import Correctness.Target.JavaScript.Runtime.Effect.SeqRight
import Correctness.Target.JavaScript.Runtime.Effect.Stream
import Correctness.Target.JavaScript.Runtime.Effect.TryCatch
import Correctness.Target.JavaScript.Runtime.Plain.Bind
import Correctness.Target.JavaScript.Runtime.Plain.Fail
import Correctness.Target.JavaScript.Runtime.Plain.Map
import Correctness.Target.JavaScript.Runtime.Plain.Map2
import Correctness.Target.JavaScript.Runtime.Plain.MapConst
import Correctness.Target.JavaScript.Runtime.Plain.Pure
import Correctness.Target.JavaScript.Runtime.Plain.Seq
import Correctness.Target.JavaScript.Runtime.Plain.SeqLeft
import Correctness.Target.JavaScript.Runtime.Plain.SeqRight
import Correctness.Target.JavaScript.Runtime.Plain.TryCatch
import all Translator.Target.JavaScript.Runtime.Effect

/-!
# Status

The module defines what the certificate holds of the assumption of every primitive in a runtime:
that it proves the assumption in the model of JavaScript, that it proves it given the hypothesis of
the runtime, that it assumes it, or that it does not state it yet, and the certificate of a runtime,
which gives that status of every primitive, the hypothesis of the runtime, and the theorems that
tie the status to the assumptions: the assumption of every primitive whose assumption the
certificate proves, the assumption of every primitive whose assumption the certificate proves given
the hypothesis under the hypothesis, and that the assumption of every primitive whose assumption it
does not state is the proposition that is false. The module gives the certificates of the runtime
Effect and of the runtime of plain objects, and proves that the realization of the monad of the
computations by a runtime is correct under the hypothesis of its certificate.

## Implementation Notes

A certificate is a record rather than a function of one of a list of runtimes, so every runtime
takes a certificate of its own, and every theorem of the lowering holds of every runtime.

The status of each runtime takes every primitive by a case of its own, with no case for the rest,
so a primitive that the vocabulary adds is no case of it until its status is given, which the
elaboration of the function refuses. The theorems tie the status to the assumptions: a primitive
whose assumption the certificate proves takes its theorem, a primitive whose assumption the
certificate proves given the hypothesis of the runtime takes its theorem under the hypothesis, and
a primitive whose assumption the certificate does not state takes the proposition that is false, so
no status names a primitive that it does not hold of. A primitive whose assumption the certificate
assumes takes a proposition that the module states and the theorem that applies the certificate
rests on.

The certificate proves the assumption of a primitive that a runtime does not implement, as its rule
writes no expression, so such a primitive is proved, and the rule tells it apart.
-/

@[expose] public section

namespace Translator.Correctness.Target.JavaScript

open Core Translator.Target

/-- What the certificate holds of the assumption of the rule of a primitive in a runtime. -/
inductive Status where
  /-- The certificate proves the assumption in the model of JavaScript. -/
  | proved
  /-- The certificate proves the assumption in the model of JavaScript given the hypothesis of the
  runtime. -/
  | conditional
  /-- The certificate states the assumption, which a theorem that applies it rests on. -/
  | assumed
  /-- The certificate does not state the assumption yet, which is the proposition that is false. -/
  | unstated
  deriving Repr, DecidableEq

/-- Gives what the certificate holds of the assumption of the rule of a primitive in the runtime
Effect. -/
def Status.ofEffect : Primitive → Status
  | .booleanTrue | .booleanFalse | .booleanAnd | .booleanNot | .naturalLessEqual
  | .characterEquals | .characterNotEquals | .booleanOr | .booleanCond | .booleanImplies
  | .booleanExclusiveOr | .booleanEquivalent | .booleanDifference
  | .sequenceDestruct | .orderingLess | .orderingEqual | .orderingGreater
  | .orderingCases => .proved
  | .streamMap | .sequenceMap | .optionMap | .streamUnfold | .sequenceUnfold | .sumGetRight
  | .streamMapAccum | .streamScan | .monadPure | .monadMap | .monadBind | .monadMap₂
  | .computationFail | .monadicStreamUnfold | .monadicStreamUnfoldOption
  | .monadicStreamMapAccum | .monadicStreamScan | .monadicStreamMap | .sumMap
  | .resumptionUnfold | .monadicResumptionUnfold | .monadMapConst | .monadSeq | .monadSeqLeft
  | .monadSeqRight | .computationTryCatch => .conditional
  | .streamZip | .streamCons | .streamTail | .streamConst | .sequenceNil
  | .sequenceCons | .resumptionOutputs | .monadicResumptionOutputs | .rationalLiteral
  | .rationalFraction | .rationalNegate | .rationalAdd | .rationalSubtract
  | .rationalMultiply | .optionSome | .optionNone | .sumRight | .optionGetD
  | .sumLeft | .rationalDivide | .rationalQuotient
  | .rationalMinimum | .rationalMaximum | .rationalLessThan | .rationalLessEqual | .rationalEquals
  | .optionMap₂ | .stringCharacters | .stringOfCharacters | .arrayLength
  | .arrayEvery | .arrayContains | .arrayHead | .arrayLast | .optionAny | .arrayTakeWhile
  | .arrayMap | .characterToUpper | .integerLiteral | .integerOfNatural | .integerNegate
  | .integerAdd | .integerSubtract | .integerMultiply | .integerFloorDivide | .integerModulo
  | .integerShiftLeft
  | .integerLessThan | .integerLessEqual | .integerEquals | .naturalAdd | .naturalSubtract
  | .naturalMultiply | .rationalOfInteger | .rationalFloor | .rationalCeil | .integerSize
  | .integerNthRoot | .integerToNatural | .rationalLogarithm | .optionBind | .naturalIterate
  | .rationalPower | .rationalNthRoot | .rationalCompare => .assumed

/-- Gives what the certificate holds of the assumption of the rule of a primitive in the runtime of
plain objects. -/
def Status.ofPlain : Primitive → Status
  | .booleanTrue | .booleanFalse | .booleanAnd | .booleanNot | .naturalLessEqual
  | .characterEquals | .characterNotEquals | .booleanOr | .booleanCond | .booleanImplies
  | .booleanExclusiveOr | .booleanEquivalent | .booleanDifference | .orderingLess
  | .orderingEqual | .orderingGreater | .orderingCases => .proved
  | .monadPure | .monadMap | .monadBind | .monadMap₂ | .computationFail | .monadMapConst
  | .monadSeq | .monadSeqLeft | .monadSeqRight | .computationTryCatch => .conditional
  | .rationalLiteral | .rationalFraction | .rationalNegate | .rationalAdd | .rationalSubtract
  | .rationalMultiply | .rationalDivide | .rationalQuotient | .rationalMinimum | .rationalMaximum
  | .rationalLessThan | .rationalLessEqual | .rationalEquals | .rationalOfInteger | .rationalFloor
  | .rationalCeil | .rationalLogarithm | .rationalPower | .rationalNthRoot | .rationalCompare
  | .optionSome | .optionNone | .optionMap | .optionMap₂ | .optionGetD | .optionAny
  | .optionBind | .sumLeft | .sumRight | .sumGetRight | .sumMap | .sequenceDestruct | .streamMap
  | .sequenceMap | .streamZip | .streamCons | .streamTail | .streamConst | .sequenceNil
  | .sequenceCons | .streamUnfold | .sequenceUnfold | .streamMapAccum | .streamScan
  | .monadicStreamUnfold | .monadicStreamUnfoldOption | .monadicStreamMapAccum
  | .monadicStreamScan | .monadicStreamMap | .resumptionOutputs | .monadicResumptionOutputs
  | .resumptionUnfold | .monadicResumptionUnfold | .stringCharacters | .stringOfCharacters
  | .arrayLength | .arrayEvery | .arrayContains | .arrayHead | .arrayLast | .arrayTakeWhile
  | .arrayMap | .characterToUpper | .integerLiteral | .integerOfNatural | .integerNegate
  | .integerAdd | .integerSubtract | .integerMultiply | .integerFloorDivide | .integerModulo
  | .integerShiftLeft | .integerLessThan | .integerLessEqual | .integerEquals | .naturalAdd
  | .naturalSubtract | .naturalMultiply | .integerSize | .integerNthRoot | .integerToNatural
  | .naturalIterate => .proved

/-- The certificate of a runtime: what it holds of the assumption of the rule of every primitive,
the hypothesis on a host and a representation under which it proves the assumptions whose status
is conditional, and the theorems that tie the status to the assumptions. -/
structure Certificate (runtime : JavaScript.Runtime) where
  /-- What the certificate holds of the assumption of the rule of a primitive. -/
  status : Primitive → Status
  /-- The hypothesis on a host and a representation under which the certificate proves the
  assumptions of the primitives whose status is conditional. -/
  Hypothesis : {interpretation : Interpretation} → JavaScript.Host →
    Representation interpretation → Type 1
  /-- The certificate proves the assumption of every primitive whose status says so. -/
  proved {interpretation : Interpretation} (host : JavaScript.Host)
    (representation : Representation interpretation) {primitive : Primitive} :
    status primitive = .proved → Assumption runtime host representation primitive
  /-- The certificate proves the assumption of every primitive whose status is conditional under
  the hypothesis. -/
  conditional {interpretation : Interpretation} (host : JavaScript.Host)
    (representation : Representation interpretation) :
    Hypothesis host representation → ∀ {primitive : Primitive},
      status primitive = .conditional → Assumption runtime host representation primitive
  /-- The assumption of every primitive whose assumption the certificate does not state is the
  proposition that is false. -/
  unstated {interpretation : Interpretation} (host : JavaScript.Host)
    (representation : Representation interpretation) {primitive : Primitive} :
    status primitive = .unstated → ¬Assumption runtime host representation primitive

variable {interpretation : Interpretation} (host : JavaScript.Host)
  (representation : Representation interpretation)

/-- The certificate proves the assumption of every primitive whose status in the runtime Effect
says so. -/
theorem assumption_of_statusOfEffect_proved {primitive : Primitive}
    (proved : Status.ofEffect primitive = .proved) :
    Assumption .effect host representation primitive := by
  cases primitive <;> simp only [Status.ofEffect, reduceCtorEq] at proved
  all_goals first
    | exact assumption_of_unavailable .effect host representation rfl
    | exact assumption_of_operator .effect host representation rfl

/-- The certificate proves the assumption of every primitive whose status in the runtime of plain
objects says so. -/
theorem assumption_of_statusOfPlain_proved {primitive : Primitive}
    (proved : Status.ofPlain primitive = .proved) :
    Assumption .plain host representation primitive := by
  cases primitive <;> simp only [Status.ofPlain, reduceCtorEq] at proved
  all_goals first
    | exact assumption_of_unavailable .plain host representation rfl
    | exact assumption_of_operator .plain host representation rfl

/-- The certificate proves the assumption of every primitive whose status in the runtime Effect is
conditional under the hypothesis that the host runs the model of the fiber of Effect. -/
theorem assumption_of_statusOfEffect_conditional
    (hypothesis : Runtime.Effect.Hypothesis host representation) {primitive : Primitive}
    (conditional : Status.ofEffect primitive = .conditional) :
    Assumption .effect host representation primitive := by
  cases primitive <;> simp only [Status.ofEffect, reduceCtorEq] at conditional
  exacts [Runtime.Effect.assumption_streamMap hypothesis,
    Runtime.Effect.assumption_sequenceMap hypothesis,
    Runtime.Effect.assumption_optionMap hypothesis,
    Runtime.Effect.assumption_streamUnfold hypothesis,
    Runtime.Effect.assumption_sequenceUnfold hypothesis,
    Runtime.Effect.assumption_sumGetRight hypothesis,
    Runtime.Effect.assumption_streamMapAccum hypothesis,
    Runtime.Effect.assumption_streamScan hypothesis,
    Runtime.Effect.assumption_monadPure hypothesis,
    Runtime.Effect.assumption_monadMap hypothesis,
    Runtime.Effect.assumption_monadBind hypothesis,
    Runtime.Effect.assumption_computationFail hypothesis,
    Runtime.Effect.assumption_monadicStreamUnfold hypothesis,
    Runtime.Effect.assumption_monadicStreamUnfoldOption hypothesis,
    Runtime.Effect.assumption_monadicStreamMapAccum hypothesis,
    Runtime.Effect.assumption_monadicStreamScan hypothesis,
    Runtime.Effect.assumption_monadicStreamMap hypothesis,
    Runtime.Effect.assumption_sumMap hypothesis,
    Runtime.Effect.assumption_resumptionUnfold hypothesis,
    Runtime.Effect.assumption_monadicResumptionUnfold hypothesis,
    Runtime.Effect.assumption_monadMap₂ hypothesis,
    Runtime.Effect.assumption_monadMapConst hypothesis,
    Runtime.Effect.assumption_monadSeq hypothesis,
    Runtime.Effect.assumption_monadSeqLeft hypothesis,
    Runtime.Effect.assumption_monadSeqRight hypothesis,
    Runtime.Effect.assumption_computationTryCatch hypothesis]

/-- The certificate proves the assumption of every primitive whose status in the runtime of plain
objects is conditional under the hypothesis on the representation. -/
theorem assumption_of_statusOfPlain_conditional
    (hypothesis : Runtime.Plain.Hypothesis host representation) {primitive : Primitive}
    (conditional : Status.ofPlain primitive = .conditional) :
    Assumption .plain host representation primitive := by
  cases primitive <;> simp only [Status.ofPlain, reduceCtorEq] at conditional
  exacts [Runtime.Plain.assumption_monadPure hypothesis,
    Runtime.Plain.assumption_monadMap hypothesis,
    Runtime.Plain.assumption_monadBind hypothesis,
    Runtime.Plain.assumption_computationFail hypothesis,
    Runtime.Plain.assumption_monadMap₂ hypothesis,
    Runtime.Plain.assumption_monadMapConst hypothesis,
    Runtime.Plain.assumption_monadSeq hypothesis,
    Runtime.Plain.assumption_monadSeqLeft hypothesis,
    Runtime.Plain.assumption_monadSeqRight hypothesis,
    Runtime.Plain.assumption_computationTryCatch hypothesis]

/-- The certificate of the runtime Effect, whose hypothesis is that the host runs the model of the
fiber of Effect. -/
def Certificate.effect : Certificate .effect where
  status := Status.ofEffect
  Hypothesis := Runtime.Effect.Hypothesis
  proved := assumption_of_statusOfEffect_proved
  conditional host representation hypothesis :=
    assumption_of_statusOfEffect_conditional host representation hypothesis
  unstated _ _ := @fun primitive unstated ↦ by cases primitive <;> cases unstated

/-- The certificate of the runtime of plain objects, whose hypothesis is on the representation
alone. -/
def Certificate.plain : Certificate .plain where
  status := Status.ofPlain
  Hypothesis := Runtime.Plain.Hypothesis
  proved := assumption_of_statusOfPlain_proved
  conditional host representation hypothesis :=
    assumption_of_statusOfPlain_conditional host representation hypothesis
  unstated _ _ := @fun primitive unstated ↦ by cases primitive <;> cases unstated

/-- The operations of the monad of the computations: the value, the map, the bind, the binary map,
the failure, the map to a constant value, the sequential application and its two halves, and the
handling of a failure. -/
def monadOperations : List Primitive :=
  [.monadPure, .monadMap, .monadBind, .monadMap₂, .computationFail, .monadMapConst, .monadSeq,
    .monadSeqLeft, .monadSeqRight, .computationTryCatch]

/-- The realization of the monad of the computations by a runtime is correct under the hypothesis
of its certificate, where the certificate proves the assumption of every operation of the monad,
given the hypothesis or not. -/
theorem monad_correct {runtime : JavaScript.Runtime} (certificate : Certificate runtime)
    (hypothesis : certificate.Hypothesis host representation)
    (operations : ∀ primitive ∈ monadOperations,
      certificate.status primitive = .proved ∨ certificate.status primitive = .conditional) :
    runtime.monad.Correct host representation := by
  have holds : ∀ primitive ∈ monadOperations, Assumption runtime host representation primitive :=
    fun primitive member ↦ (operations primitive member).elim
      (certificate.proved host representation)
      (certificate.conditional host representation hypothesis)
  exact (monad_correct_iff runtime).mpr ⟨holds _ (by simp [monadOperations]),
    holds _ (by simp [monadOperations]), holds _ (by simp [monadOperations]),
    holds _ (by simp [monadOperations]), holds _ (by simp [monadOperations]),
    holds _ (by simp [monadOperations]), holds _ (by simp [monadOperations]),
    holds _ (by simp [monadOperations]), holds _ (by simp [monadOperations]),
    holds _ (by simp [monadOperations])⟩

end Translator.Correctness.Target.JavaScript
