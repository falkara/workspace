/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Correctness.Target.JavaScript.Runtime.Effect
public import Correctness.Target.JavaScript.Runtime.Monad
public import Correctness.Target.JavaScript.Runtime.Plain

import Correctness.Target.JavaScript.Runtime.Effect.Data
import Correctness.Target.JavaScript.Runtime.Effect.Stream

/-!
# Status

The module defines what the certificate holds of the assumption of every primitive in every
runtime: that it proves the assumption in the model of JavaScript, that it proves it given the
hypothesis of the runtime, that it assumes it, or that it does not state it yet, by one function for
every runtime that names every primitive, and the hypothesis of every runtime. The module
proves the assumption of every primitive whose assumption the certificate proves, the assumption of
every primitive whose assumption the certificate proves given the hypothesis of its runtime under
the hypothesis, that the realization of the monad of the computations by every runtime is correct
under the hypothesis, and that the assumption of every primitive whose assumption it does not state
is the proposition that is false.

## Implementation Notes

Each function takes every primitive by a case of its own, with no case for the rest, so a primitive
that the vocabulary adds is no case of it until its status is given, which the elaboration of the
function refuses. The theorems tie the status to the assumptions: a primitive whose assumption the
certificate proves takes its theorem, a primitive whose assumption the certificate proves given
the hypothesis of the runtime takes its theorem under the hypothesis, and a primitive whose
assumption the certificate does not state takes the proposition that is false, so no status names
a primitive that it does not hold of. A primitive whose assumption the certificate assumes takes a
proposition that the module states and the theorem that applies the certificate rests on.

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
  | .resumptionUnfold | .monadicResumptionUnfold => .conditional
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
  | .monadPure | .monadMap | .monadBind | .monadMap₂ | .computationFail => .conditional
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

/-- Gives what the certificate holds of the assumption of the rule of a primitive in a runtime. -/
def _root_.Translator.Core.Primitive.status (primitive : Primitive) :
    JavaScript.Runtime → Status
  | .effect => Status.ofEffect primitive
  | .plain => Status.ofPlain primitive

variable {interpretation : Interpretation} (host : JavaScript.Host)
  (representation : Representation interpretation)

/-- The hypothesis of a runtime under which the certificate proves the assumptions of the
primitives whose status is conditional: that the host runs the model of the fiber of Effect, and
the hypothesis on the representation for plain objects. -/
def Hypothesis : JavaScript.Runtime → Type 1
  | .effect => Runtime.Effect.Hypothesis host representation
  | .plain => Runtime.Plain.Hypothesis host representation

/-- The certificate proves the assumption of every primitive whose status in the runtime Effect
says so. -/
theorem assumption_of_statusOfEffect_proved {primitive : Primitive}
    (proved : Status.ofEffect primitive = .proved) :
    Assumption .effect host representation primitive := by
  cases primitive <;> simp only [Status.ofEffect, reduceCtorEq] at proved
  exacts [assumption_sequenceDestruct .effect host representation,
    assumption_booleanOr host representation, assumption_booleanCond host representation,
    assumption_booleanTrue host representation, assumption_booleanFalse host representation,
    assumption_naturalLessEqual host representation, assumption_booleanAnd host representation,
    assumption_booleanNot host representation, assumption_booleanImplies host representation,
    assumption_booleanExclusiveOr host representation,
    assumption_booleanEquivalent host representation,
    assumption_booleanDifference host representation,
    assumption_characterEquals host representation,
    assumption_characterNotEquals host representation,
    assumption_orderingLess host representation, assumption_orderingEqual host representation,
    assumption_orderingGreater host representation,
    assumption_orderingCases host representation]

/-- The certificate proves the assumption of every primitive whose status in a runtime says so. -/
theorem assumption_of_status_proved (runtime : JavaScript.Runtime) {primitive : Primitive}
    (proved : primitive.status runtime = .proved) :
    Assumption runtime host representation primitive := by
  cases runtime
  · exact assumption_of_statusOfEffect_proved host representation proved
  · cases primitive <;> simp only [Primitive.status, Status.ofPlain, reduceCtorEq] at proved
    all_goals first
      | exact assumption_of_unavailable .plain host representation rfl
      | exact (assumption_iff_of_rule_eq .plain host representation (other := .effect) rfl).mpr
          (assumption_of_statusOfEffect_proved host representation rfl)

/-- The certificate proves the assumption of every primitive whose status in a runtime is
conditional under the hypothesis of the runtime. -/
theorem assumption_of_status_conditional (runtime : JavaScript.Runtime)
    (hypothesis : Hypothesis host representation runtime) {primitive : Primitive}
    (conditional : primitive.status runtime = .conditional) :
    Assumption runtime host representation primitive := by
  cases runtime
  · cases primitive <;> simp only [Primitive.status, Status.ofEffect, reduceCtorEq] at conditional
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
      Runtime.Effect.assumption_monadMap₂ hypothesis]
  · cases primitive <;> simp only [Primitive.status, Status.ofPlain, reduceCtorEq] at conditional
    exacts [Runtime.Plain.assumption_monadPure hypothesis,
      Runtime.Plain.assumption_monadMap hypothesis,
      Runtime.Plain.assumption_monadBind hypothesis,
      Runtime.Plain.assumption_computationFail hypothesis,
      Runtime.Plain.assumption_monadMap₂ hypothesis]

/-- The realization of the monad of the computations by every runtime is correct under the
hypothesis of the runtime. -/
theorem monad_correct (runtime : JavaScript.Runtime)
    (hypothesis : Hypothesis host representation runtime) :
    runtime.monad.Correct host representation := by
  refine (monad_correct_iff runtime).mpr ⟨?_, ?_, ?_, ?_, ?_⟩ <;>
    exact assumption_of_status_conditional host representation runtime hypothesis
      (by cases runtime <;> rfl)

/-- The assumption of every primitive whose assumption the certificate does not state in a runtime
is the proposition that is false. -/
theorem not_assumption_of_status_unstated (runtime : JavaScript.Runtime)
    {primitive : Primitive} (unstated : primitive.status runtime = .unstated) :
    ¬Assumption runtime host representation primitive := by
  cases runtime <;> cases primitive <;>
    simp only [Primitive.status, Status.ofEffect, Status.ofPlain, reduceCtorEq] at unstated

end Translator.Correctness.Target.JavaScript
