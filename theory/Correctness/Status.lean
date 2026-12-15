/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Correctness.Assumption

/-!
# Status

The module defines what the certificate holds of the assumption of every primitive: that it proves
the assumption in the model of JavaScript, that it assumes it, or that it does not state it yet,
by one function that names every primitive, and the primitives of each status as the primitives of
{name}`Translator.Core.Primitive.all` of that status. The module proves the assumption of every
primitive whose assumption the certificate proves, and that the assumption of every primitive whose
assumption it does not state is the proposition that is false.

## Implementation Notes

The function takes every primitive by a case of its own, with no case for the rest, so a primitive
that the vocabulary adds is no case of it until its status is given, which the elaboration of the
function refuses. The theorems tie the status to the assumptions: a primitive whose assumption the
certificate proves takes its theorem, and a primitive whose assumption the certificate does not
state takes the proposition that is false, so neither status names a primitive that it does not
hold of. A primitive whose assumption the certificate assumes takes a proposition that the module
states and the theorem that applies the certificate rests on.
-/

@[expose] public section

namespace Translator.Correctness

open Core

/-- What the certificate holds of the assumption of the rule of Effect of a primitive. -/
inductive Status where
  /-- The certificate proves the assumption in the model of JavaScript. -/
  | proved
  /-- The certificate states the assumption, which a theorem that applies it rests on. -/
  | assumed
  /-- The certificate does not state the assumption yet, which is the proposition that is false. -/
  | unstated
  deriving Repr, DecidableEq

/-- Gives what the certificate holds of the assumption of a primitive. -/
def _root_.Translator.Core.Primitive.status : Primitive → Status
  | .booleanTrue | .booleanFalse | .booleanAnd | .booleanNot | .naturalLessEqual
  | .characterEquals | .characterNotEquals | .booleanOr | .booleanCond | .booleanImplies
  | .booleanExclusiveOr | .booleanEquivalent | .booleanDifference
  | .sequenceDestruct | .orderingLess | .orderingEqual | .orderingGreater
  | .orderingCases => .proved
  | .computationFail => .unstated
  | .sequenceMap | .streamZip | .streamCons | .streamTail | .streamConst | .sequenceNil
  | .sequenceCons | .resumptionOutputs | .monadicResumptionOutputs | .rationalLiteral
  | .rationalFraction | .rationalNegate | .rationalAdd | .rationalSubtract
  | .rationalMultiply | .optionSome | .optionNone | .streamMap | .optionMap | .streamUnfold
  | .sequenceUnfold | .sumGetRight | .sumRight | .streamMapAccum | .streamScan | .monadPure
  | .monadMap | .monadBind | .monadicStreamUnfold | .monadicStreamUnfoldOption
  | .monadicStreamMapAccum | .monadicStreamScan | .monadicStreamMap | .optionGetD | .sumMap
  | .sumLeft | .resumptionUnfold | .monadicResumptionUnfold | .rationalDivide | .rationalQuotient
  | .rationalMinimum | .rationalMaximum | .rationalLessThan | .rationalLessEqual | .rationalEquals
  | .optionMap₂ | .monadMap₂ | .stringCharacters | .stringOfCharacters | .arrayLength
  | .arrayEvery | .arrayContains | .arrayHead | .arrayLast | .optionAny | .arrayTakeWhile
  | .arrayMap | .characterToUpper | .integerLiteral | .integerOfNatural | .integerNegate
  | .integerAdd | .integerSubtract | .integerMultiply | .integerFloorDivide | .integerModulo
  | .integerShiftLeft
  | .integerLessThan | .integerLessEqual | .integerEquals | .naturalAdd | .naturalSubtract
  | .naturalMultiply | .rationalOfInteger | .rationalFloor | .rationalCeil | .integerSize
  | .integerNthRoot | .integerToNatural | .rationalLogarithm | .optionBind | .naturalIterate
  | .rationalPower | .rationalNthRoot | .rationalCompare => .assumed

/-- Gives the primitives of a status, in the order of their declaration. -/
def primitivesOf (status : Status) : List Primitive :=
  Primitive.all.filter (·.status == status)

variable {interpretation : Interpretation} (host : JavaScript.Host)
  (representation : Representation interpretation)

/-- The certificate proves the assumption of every primitive whose status says so. -/
theorem assumption_of_status_proved {primitive : Primitive} (proved : primitive.status = .proved) :
    Assumption host representation primitive := by
  cases primitive <;> simp only [Primitive.status, reduceCtorEq] at proved
  exacts [assumption_sequenceDestruct host representation,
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

/-- The assumption of every primitive whose assumption the certificate does not state is the
proposition that is false. -/
theorem not_assumption_of_status_unstated {primitive : Primitive}
    (unstated : primitive.status = .unstated) : ¬Assumption host representation primitive := by
  cases primitive <;> simp only [Primitive.status, reduceCtorEq] at unstated
  exact fun assumed ↦ assumed

end Translator.Correctness
