module

meta import Translator.Target.JavaScript.Runtime.Plain
meta import Translator.Source.Lean.Rule
meta import Translator.Target.JavaScript.Runtime.Audit
meta import Translator.Target.JavaScript.Print
import Translation.Vectors

/-!
# Plain

The module defines the checks of the rules of the runtime of plain objects: the expression that
every implemented rule gives at the arguments {lit}`a`, {lit}`b`, {lit}`c`, and {lit}`d`, and the
audit of
the rules over the vectors that the theory records, which refuses none and finds no adapter open.

## Implementation Notes

The checks compare the rules with their expected values by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of Mathlib
refuses.
-/

open Translator Translator.Target

/--
info: monadPure: ((value) => (environment) => ({ _tag: 'Success', value: value }))(a) (assumption)
monadMap: ((f, computation) => (environment) => ((result) => result._tag === 'Success' ? ({ _tag: 'Success', value: f(result.value) }) : result)(computation(environment)))(a, b) (assumption)
monadBind: ((computation, f) => (environment) => ((result) => result._tag === 'Success' ? f(result.value)(environment) : result)(computation(environment)))(a, b) (assumption)
computationFail: ((error) => (environment) => ({ _tag: 'Failure', error: error }))(a) (assumption)
booleanOr: a || b (assumption)
booleanCond: a ? b : c (assumption)
monadMap₂: ((f, first, second) => (environment) => ((left) => left._tag === 'Success' ? ((right) => right._tag === 'Success' ? ({ _tag: 'Success', value: f(left.value)(right.value) }) : right)(second(environment)) : left)(first(environment)))(a, b, c) (assumption)
booleanTrue: true (structural)
booleanFalse: false (structural)
naturalLessEqual: a <= b (assumption)
booleanAnd: a && b (assumption)
booleanNot: !a (assumption)
booleanImplies: !a || b (assumption)
booleanExclusiveOr: a !== b (assumption)
booleanEquivalent: a === b (assumption)
booleanDifference: a && !b (assumption)
characterEquals: a === b (assumption)
characterNotEquals: a !== b (assumption)
orderingLess: -1 (structural)
orderingEqual: 0 (structural)
orderingGreater: 1 (structural)
orderingCases: a === -1 ? b : (a === 0 ? c : d) (assumption)
monadMapConst: ((value, computation) => (environment) => ((result) => result._tag === 'Success' ? ({ _tag: 'Success', value: value }) : result)(computation(environment)))(a, b) (assumption)
monadSeq: ((computation, thunk) => (environment) => ((mapping) => mapping._tag === 'Success' ? ((second) => ((argument) => argument._tag === 'Success' ? ({ _tag: 'Success', value: mapping.value(argument.value) }) : argument)(second(environment)))(thunk()) : mapping)(computation(environment)))(a, b) (assumption)
monadSeqLeft: ((first, thunk) => (environment) => ((left) => left._tag === 'Success' ? ((second) => ((right) => right._tag === 'Success' ? left : right)(second(environment)))(thunk()) : left)(first(environment)))(a, b) (assumption)
monadSeqRight: ((first, thunk) => (environment) => ((left) => left._tag === 'Success' ? thunk()(environment) : left)(first(environment)))(a, b) (assumption)
computationTryCatch: ((computation, handler) => (environment) => ((outcome) => outcome._tag === 'Failure' ? handler(outcome.error)(environment) : outcome)(computation(environment)))(a, b) (assumption)
-/
#guard_msgs in
#eval IO.print (String.join (Translator.Core.Primitive.all.filterMap fun primitive ↦
  match JavaScript.Runtime.plain.rule primitive with
  | .implemented template trust =>
    let expression := (template.instantiate
      [.identifier "a", .identifier "b", .identifier "c", .identifier "d"]).toOption.map
        JavaScript.Expression.print
    let kind := match trust with
      | .erasure => "erasure"
      | .structural => "structural"
      | .assumption _ => "assumption"
    some s!"{primitive.word}: {expression.getD "none"} ({kind})\n"
  | .unavailable _ => none))

/-- info: 0 -/
#guard_msgs in
#eval show Lean.CoreM Nat from do
  let environment ← Lean.getEnv
  return (JavaScript.audit JavaScript.Runtime.plain.rule
    (fun primitive ↦ !(Translator.Source.Lean.Rule.vectorsOf environment primitive).isEmpty)
    [] fun _ ↦ true).length
