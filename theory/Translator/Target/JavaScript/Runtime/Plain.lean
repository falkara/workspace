/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Runtime
public import Translator.Target.JavaScript.Runtime.Operator
public import Translator.Target.JavaScript.Runtime.Plain.Bind
public import Translator.Target.JavaScript.Runtime.Plain.Fail
public import Translator.Target.JavaScript.Runtime.Plain.Map
public import Translator.Target.JavaScript.Runtime.Plain.Map2
public import Translator.Target.JavaScript.Runtime.Plain.MapConst
public import Translator.Target.JavaScript.Runtime.Plain.Pure
public import Translator.Target.JavaScript.Runtime.Plain.Seq
public import Translator.Target.JavaScript.Runtime.Plain.SeqLeft
public import Translator.Target.JavaScript.Runtime.Plain.SeqRight
public import Translator.Target.JavaScript.Runtime.Plain.TryCatch

/-!
# Plain

The module defines the rule by which the runtime of plain objects of the target JavaScript
implements every primitive of the translator: a computation as a function of the environment that
gives the object of its success or of its failure, its operations as functions of the operators
and the literal objects of JavaScript, and the rule of the operators and the literals of
JavaScript, which every runtime takes, while every other primitive is unavailable with the reason
why.

## Implementation Notes

A computation and the operations of its monad lie in modules of their own beside this one, the
computation in {lit}`Translator/Target/JavaScript/Runtime/Plain/Computation` and every operation in
a module of its name, such as {lit}`Translator/Target/JavaScript/Runtime/Plain/Map`, which the
realization of the monad gathers.

The identity morphism is the arrow function that gives its argument, and the composite of two
morphisms a closed arrow function that the composite calls at both, so neither morphism lies under a
name that the composite binds.

The runtime implements the primitives that the operators and the literals of JavaScript implement,
the literals and the connectives of the booleans, the orderings, the order of the natural numbers,
and the equality of characters, by {name}`Translator.Target.JavaScript.Operator.rule`, whose
assumptions the certificate proves from the model of JavaScript alone. The rational numbers, the
options, the results, the streams, the sequences, the resumptions, and the channels are modules of
Effect, so the runtime does not implement them, and the rest of the primitives wait for a rule
whose assumption the certificate proves.
-/

@[expose] public section

namespace Translator.Target.JavaScript.Plain

open Translator.Target.JavaScript

/-- The realization of the monad of the computations by the runtime of plain objects, whose
computations are functions of the environment. -/
def monad : MonadRealization where
  pure := Monad.pure
  map := Monad.map
  bind := Monad.bind
  map₂ := Monad.map₂
  fail := Monad.fail
  mapConst := Monad.mapConst
  seq := Monad.seq
  seqLeft := Monad.seqLeft
  seqRight := Monad.seqRight
  tryCatch := Monad.tryCatch

/-- The realization of the types by the runtime of plain objects: a computation is a function of the
environment that gives the object of its success or of its failure, an ordering the literal of its
number, and every type that the runtime gives no value of is {lit}`unknown`, which holds every
value, as the lowering refuses a term of such a type by its primitives. -/
def types : TypeRealization where
  rational := .keyword .unknown
  ordering := .union ([.lt, .eq, .gt].map fun ordering ↦ .literal (.ofOrdering ordering))
  option _ := .keyword .unknown
  stream _ _ := .keyword .unknown
  sum _ _ := .keyword .unknown
  computation success failure requirements :=
    .function [] [.mk (.identifier "environment") (some requirements)] (.union
      [.object [.property none "_tag" (.literal (.string "Success")),
        .property none "value" success],
        .object [.property none "_tag" (.literal (.string "Failure")),
          .property none "error" failure]])
  computationStream _ _ _ := .keyword .unknown
  resumption _ _ := .keyword .unknown
  computationResumption _ _ _ _ := .keyword .unknown
  typeConstructor := .keyword .unknown
  typeClass _ := .keyword .unknown
  optionConstructor := .keyword .unknown
  object _ _ := .keyword .unknown
  lambdaParameter := .keyword .unknown

/-- Gives the rule by which the runtime of plain objects implements a primitive. -/
def rule (primitive : Core.Primitive) : Realization :=
  match primitive with
  | .booleanTrue | .booleanFalse | .booleanAnd | .booleanNot | .naturalLessEqual
  | .characterEquals | .characterNotEquals | .booleanOr | .booleanCond | .booleanImplies
  | .booleanExclusiveOr | .booleanEquivalent | .booleanDifference | .orderingLess
  | .orderingEqual | .orderingGreater | .orderingCases => Operator.rule primitive
  | .monadPure => monad.pure.realization
  | .monadMap => monad.map.realization
  | .monadBind => monad.bind.realization
  | .monadMap₂ => monad.map₂.realization
  | .computationFail => monad.fail.realization
  | .monadMapConst => monad.mapConst.realization
  | .monadSeq => monad.seq.realization
  | .monadSeqLeft => monad.seqLeft.realization
  | .monadSeqRight => monad.seqRight.realization
  | .computationTryCatch => monad.tryCatch.realization
  | .rationalLiteral | .rationalFraction | .rationalNegate | .rationalAdd | .rationalSubtract
  | .rationalMultiply | .rationalDivide | .rationalQuotient | .rationalMinimum | .rationalMaximum
  | .rationalLessThan | .rationalLessEqual | .rationalEquals | .rationalOfInteger | .rationalFloor
  | .rationalCeil | .rationalLogarithm | .rationalPower | .rationalNthRoot | .rationalCompare =>
    .unavailable "a rational number is a value of the module `Rational` of Effect"
  | .optionSome | .optionNone | .optionMap | .optionMap₂ | .optionGetD | .optionAny
  | .optionBind => .unavailable "an option is a value of the module `Option` of Effect"
  | .sumLeft | .sumRight | .sumGetRight | .sumMap =>
    .unavailable "a sum is a value of the module `Result` of Effect"
  | .sequenceDestruct | .streamMap | .sequenceMap | .streamZip | .streamCons | .streamTail | .streamConst
  | .sequenceNil | .sequenceCons | .streamUnfold | .sequenceUnfold | .streamMapAccum
  | .streamScan | .monadicStreamUnfold | .monadicStreamUnfoldOption | .monadicStreamMapAccum
  | .monadicStreamScan | .monadicStreamMap =>
    .unavailable "a stream is a value of the module `Stream` of Effect"
  | .resumptionOutputs | .monadicResumptionOutputs | .resumptionUnfold
  | .monadicResumptionUnfold =>
    .unavailable "a resumption is a value of the module `Channel` of Effect"
  | .stringCharacters | .stringOfCharacters | .arrayLength | .arrayEvery | .arrayContains
  | .arrayHead | .arrayLast | .arrayTakeWhile | .arrayMap | .characterToUpper | .integerLiteral
  | .integerOfNatural | .integerNegate | .integerAdd | .integerSubtract | .integerMultiply
  | .integerFloorDivide | .integerModulo | .integerShiftLeft | .integerLessThan
  | .integerLessEqual | .integerEquals | .naturalAdd | .naturalSubtract | .naturalMultiply
  | .integerSize | .integerNthRoot | .integerToNatural | .naturalIterate =>
    .unavailable "the runtime of plain objects implements a primitive only by a rule whose \
      assumption the certificate proves"

end Translator.Target.JavaScript.Plain

namespace Translator.Target.JavaScript

/-- The runtime of plain objects, which needs no library, whose functions take every argument in one
call and whose modules are JavaScript alone, as it has no type for a rational number and the other
data that Effect holds. -/
def Runtime.plain : Runtime where
  monad := Plain.monad
  types := Plain.types
  computationWord := "Computation"
  pipes := false
  typed := false
  identity _ := .parenthesized
    (.arrow [] [Plain.parameterOf "value"] .inline none (.expression (.identifier "value")))
  compose first second := .call
    (.parenthesized (.arrow [] [Plain.parameterOf "first", Plain.parameterOf "second"] .inline
      none (.expression (.arrow [] [Plain.parameterOf "value"] .inline none (.expression
        (.call (.identifier "second") [.call (.identifier "first") [.identifier "value"]]))))))
    [first, second]
  primitives := Plain.rule

end Translator.Target.JavaScript
