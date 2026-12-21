/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Runtime
public import Translator.Target.JavaScript.Runtime.Operator

/-!
# Plain

The module defines the rule by which the runtime of plain objects of the target JavaScript
implements every primitive of the translator: a computation as a function of the environment that
gives the object of its success or of its failure, its operations as functions of the operators
and the literal objects of JavaScript, and the rule of the operators and the literals of
JavaScript, which every runtime takes, while every other primitive is unavailable with the reason
why.

## Implementation Notes

A computation is a function of its environment that gives either the object
{lit}`{ _tag: "Success", value }` or the object {lit}`{ _tag: "Failure", error }`, the monad that
reads an environment and may fail, so it needs no library.

Every operation of a computation is a closed arrow function that the template calls at the
arguments, so no argument lies under a name that the template binds, and the arrow functions take
an expression as their bodies, as the check of a closed expression reads no block. A value that a
body reads twice is the parameter of an arrow function that the body calls at once.

A function of the theory that takes two parameters is a function that gives a function, so the
binary map calls it at one value and then at the other, as a function of the plain runtime is
never the function of both parameters at once that {lit}`Effect.zipWith` takes.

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

/-- The parameter of an arrow function of one parameter, by its name, without a type. -/
def parameterOf (name : String) : Parameter :=
  .mk (.identifier name) none

/-- The object of the success of a computation with its value. -/
def successOf (value : Expression) : Expression :=
  .parenthesized (.object [.mk none "_tag" (.literal (.string "Success")), .mk none "value" value])

/-- The object of the failure of a computation with its error. -/
def failureOf (error : Expression) : Expression :=
  .parenthesized (.object [.mk none "_tag" (.literal (.string "Failure")), .mk none "error" error])

/-- Gives the expression that runs a computation in the environment and gives the value of a body
at the object of its outcome, bound to a name, where the computation succeeds, and the object of
its outcome where it fails. -/
def onSuccessOf (computation name : String) (body : Expression) : Expression :=
  .call
    (.parenthesized (.arrow [] [parameterOf name] .inline none (.expression
      (.conditional
        (.binary .strictEquals (.member (.identifier name) "_tag") (.literal (.string "Success")))
        body (.identifier name)))))
    [.call (.identifier computation) [.identifier "environment"]]

/-- Gives the closed arrow function of parameters that gives the computation of a body in the
environment. -/
def computationOf (parameters : List String) (body : Expression) : Expression :=
  .parenthesized (.arrow [] (parameters.map parameterOf) .inline none (.expression
    (.arrow [] [parameterOf "environment"] .inline none (.expression body))))

/-- The computation that gives a value and never fails. -/
def monadPure : Expression :=
  computationOf ["value"] (successOf (.identifier "value"))

/-- The computation that fails with an error. -/
def computationFail : Expression :=
  computationOf ["error"] (failureOf (.identifier "error"))

/-- The computation that gives the value of a function at the value of a computation, and fails
where the computation fails. -/
def monadMap : Expression :=
  computationOf ["f", "computation"] (onSuccessOf "computation" "result"
    (successOf (.call (.identifier "f") [.member (.identifier "result") "value"])))

/-- The computation that runs a computation and then the computation that a function gives at its
value, and fails with the first failure. -/
def monadBind : Expression :=
  computationOf ["computation", "f"] (onSuccessOf "computation" "result"
    (.call (.call (.identifier "f") [.member (.identifier "result") "value"])
      [.identifier "environment"]))

/-- The computation that runs two computations one after the other and gives the value of a
function at their values, and fails with the first failure. -/
def monadMap₂ : Expression :=
  computationOf ["f", "first", "second"] (onSuccessOf "first" "left" (onSuccessOf "second" "right"
    (successOf (.call (.call (.identifier "f") [.member (.identifier "left") "value"])
      [.member (.identifier "right") "value"]))))

/-- The realization of the monad of the computations by the runtime of plain objects, whose
computations are functions of the environment. -/
def monad : MonadRealization where
  pure := {
    template := .call (.closed monadPure) [.argument 0]
    trust := .assumption "`pure(x)` is the function of the environment that gives the object of \
      the success of `x`" }
  map := {
    template := .call (.closed monadMap) [.argument 0, .argument 1]
    trust := .assumption "`map(f, c)` gives the success of `f` of the value of `c`, and the \
      failure of `c` where `c` fails" }
  bind := {
    template := .call (.closed monadBind) [.argument 0, .argument 1]
    trust := .assumption "`bind(c, f)` runs `c` and then `f` of its value, and gives the first \
      failure" }
  map₂ := {
    template := .call (.closed monadMap₂) [.argument 0, .argument 1, .argument 2]
    trust := .assumption "`map₂(f, a, b)` runs `a` and then `b`, gives the success of `f` of \
      their values, and gives the first failure" }
  fail := {
    template := .call (.closed computationFail) [.argument 0]
    trust := .assumption "`fail(e)` is the function of the environment that gives the object of \
      the failure of `e`" }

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
