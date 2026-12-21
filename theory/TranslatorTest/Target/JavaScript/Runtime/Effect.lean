module

meta import Translator.Target.JavaScript.Runtime.Effect
meta import Translator.Source.Lean.Rule
meta import Translator.Target.JavaScript.Runtime.Audit
meta import Translator.Target.JavaScript.Print
import Translation.Vectors

/-!
# Rules

The module defines the checks of the rules of Effect: every primitive takes a rule, the
constructors of an option and the empty sequence are structural, the arithmetic, the streams, and
the operations of a monad assume the statements that vectors check, and the first element of a
sequence has none, with the
expression that every implemented rule gives at the arguments {lit}`a` and {lit}`b`, and at a step
of two parameters, {lit}`b`, and the stream {lit}`c` for the accumulating map and the scan, and at
a function of two parameters and the options or the computations {lit}`b` and {lit}`c` for the
binary maps. The audit of the rules of Effect over the vectors that the theory records refuses
none, and finds no adapter open.

## Implementation Notes

The checks compare the rules with their expected values by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of Mathlib
refuses.
-/

open Translator Translator.Target

/--
info: rationalLiteral: Rational.fromBigInt(a) (assumption)
rationalFraction: Rational.makeUnsafe(a, b) (assumption)
rationalNegate: Rational.negate(a) (assumption)
rationalAdd: Rational.sum(a, b) (assumption)
rationalSubtract: Rational.subtract(a, b) (assumption)
rationalMultiply: Rational.multiply(a, b) (assumption)
optionSome: Option.some(a) (structural)
optionNone: Option.none() (structural)
streamMap: Stream.map(b, a) (assumption)
sequenceMap: Stream.map(b, a) (assumption)
streamZip: Stream.zip(a, b) (assumption)
streamCons: Stream.prepend(b, [a]) (assumption)
streamTail: Stream.drop(a, 1) (assumption)
sequenceDestruct: unavailable
streamConst: Stream.forever(Stream.succeed(a)) (assumption)
sequenceNil: Stream.empty (structural)
sequenceCons: Stream.prepend(b, [a]) (assumption)
optionMap: Option.map(b, a) (assumption)
streamUnfold: Stream.unfold(b, Function.flow(a, Effect.succeed)) (assumption)
sequenceUnfold: Stream.unfold(b, Function.flow(a, Option.getOrUndefined, Effect.succeed)) (assumption)
sumGetRight: Result.getSuccess(a) (assumption)
sumRight: Result.succeed(a) (structural)
streamMapAccum: Stream.mapAccum(c, Function.constant(b), Function.flow((current, input) => step, ([output, next]) => [next, [output]] as const)) (assumption)
streamScan: Stream.scan(c, Function.constant(b), (current, input) => step) (assumption)
monadPure: Effect.succeed(a) (assumption)
monadMap: Effect.map(b, a) (assumption)
monadBind: Effect.flatMap(a, b) (assumption)
computationFail: Effect.fail(a) (assumption)
monadicStreamUnfold: Stream.unfold(b, a) (assumption)
monadicStreamUnfoldOption: Stream.unfold(b, Function.flow(a, Effect.map(Option.getOrUndefined))) (assumption)
monadicStreamMapAccum: Stream.mapAccumEffect(c, Function.constant(b), Function.flow((current, input) => step, Effect.map(([output, next]) => [next, [output]] as const))) (assumption)
monadicStreamScan: Stream.scanEffect(c, Function.constant(b), (current, input) => step) (assumption)
monadicStreamMap: Stream.map(b, a) (assumption)
optionGetD: Option.getOrElse(a, Function.constant(b)) (assumption)
sumMap: Result.map(b, a) (assumption)
sumLeft: Result.fail(a) (structural)
resumptionUnfold: Channel.flattenTake(Channel.flattenArray(Stream.toChannel(Stream.paginate(b, Function.flow(a, (step) => [[Result.match(step, { onFailure: Exit.succeed, onSuccess: (pair) => Array.of(pair[0]) })], Option.map(Result.getSuccess(step), (pair) => pair[1])] as const, Effect.succeed))))) (assumption)
monadicResumptionUnfold: Channel.flattenTake(Channel.flattenArray(Stream.toChannel(Stream.paginate(b, Function.flow(a, Effect.map((step) => [[Result.match(step, { onFailure: Exit.succeed, onSuccess: (pair) => Array.of(pair[0]) })], Option.map(Result.getSuccess(step), (pair) => pair[1])] as const)))))) (assumption)
rationalDivide: Rational.divide(a, b) (assumption)
rationalQuotient: Option.getOrElse(Rational.divide(a, b), Function.constant(Rational.fromBigInt(0n))) (assumption)
rationalPower: Option.getOrElse(Rational.pow(a, globalThis.Number(b)), Function.constant(Rational.fromBigInt(0n))) (assumption)
rationalMinimum: Rational.min(a, b) (assumption)
rationalMaximum: Rational.max(a, b) (assumption)
rationalLessThan: Rational.isLessThan(a, b) (assumption)
rationalLessEqual: Rational.isLessThanOrEqualTo(a, b) (assumption)
rationalEquals: Rational.equals(a, b) (assumption)
booleanOr: a || b (assumption)
booleanCond: a ? b : c (assumption)
optionMap₂: Option.zipWith(b, c, (current, input) => step) (assumption)
monadMap₂: Effect.zipWith(b, c, (current, input) => step) (assumption)
resumptionOutputs: Stream.fromChannel(a) (assumption)
monadicResumptionOutputs: Stream.fromChannel(a) (assumption)
booleanTrue: true (structural)
booleanFalse: false (structural)
stringCharacters: Array.fromIterable(a) (assumption)
stringOfCharacters: Array.join(a, '') (assumption)
arrayLength: Array.length(a) (assumption)
naturalLessEqual: a <= b (assumption)
booleanAnd: a && b (assumption)
booleanNot: !a (assumption)
booleanImplies: !a || b (assumption)
booleanExclusiveOr: a !== b (assumption)
booleanEquivalent: a === b (assumption)
booleanDifference: a && !b (assumption)
arrayEvery: Array.every(a, b) (assumption)
arrayContains: Array.contains(a, b) (assumption)
arrayHead: Array.head(a) (assumption)
arrayLast: Array.last(a) (assumption)
optionAny: Option.exists(b, a) (assumption)
arrayTakeWhile: Array.takeWhile(b, a) (assumption)
arrayMap: Array.map(b, a) (assumption)
characterToUpper: 'a' <= a && a <= 'z' ? a.toUpperCase() : a (assumption)
characterEquals: a === b (assumption)
characterNotEquals: a !== b (assumption)
integerLiteral: a (assumption)
integerOfNatural: globalThis.BigInt(a) (assumption)
integerNegate: 0n - a (assumption)
integerAdd: a + b (assumption)
integerSubtract: a - b (assumption)
integerMultiply: a * b (assumption)
integerFloorDivide: b === 0n ? 0n : a / b - (a % b !== 0n && a < 0n !== b < 0n ? 1n : 0n) (assumption)
integerModulo: b === 0n ? a : (a % b < 0n ? a % b + (b < 0n ? 0n - b : b) : a % b) (assumption)
integerShiftLeft: a << globalThis.BigInt(b) (assumption)
integerLessThan: a < b (assumption)
integerLessEqual: a <= b (assumption)
integerEquals: a === b (assumption)
naturalAdd: a + b (assumption)
naturalSubtract: a <= b ? 0 : a - b (assumption)
naturalMultiply: a * b (assumption)
rationalOfInteger: Rational.fromBigInt(a) (assumption)
rationalFloor: a.numerator / a.denominator - (a.numerator % a.denominator < 0n ? 1n : 0n) (assumption)
rationalCeil: a.numerator / a.denominator + (0n < a.numerator % a.denominator ? 1n : 0n) (assumption)
integerSize: a === 0n ? 0 : (a < 0n ? 0n - a : a).toString(2).length (assumption)
integerNthRoot: a === 0 ? 1n : (b < 0n ? 0n : BigInt.nthRootUnsafe(b, a)) (assumption)
integerToNatural: globalThis.Number(a < 0n ? 0n : a) (assumption)
rationalNthRoot: ((degree: bigint, places: bigint, value: Rational.Rational) => degree <= 0n || Rational.isNegative(value) ? Rational.fromBigInt(0n) : Rational.multiply(Rational.fromBigInt(BigInt.nthRootUnsafe(((scaled: Rational.Rational) => scaled.numerator / scaled.denominator)(Rational.multiply(value, Rational.powUnsafe(Rational.fromBigInt(10n), globalThis.Number(degree * places)))), globalThis.Number(degree))), Rational.powUnsafe(Rational.fromBigInt(10n), globalThis.Number(0n - places))))(a, b, c) (assumption)
rationalLogarithm: ((base: number, value: Rational.Rational) => base <= 1 ? 0n : globalThis.BigInt(Option.getOrElse(Array.findLast(Array.range(0 - value.denominator.toString(2).length, value.numerator.toString(2).length), (exponent) => Rational.isLessThanOrEqualTo(Rational.powUnsafe(Rational.fromBigInt(globalThis.BigInt(base)), exponent), value)), Function.constant(0))))(a, b) (assumption)
optionBind: Option.flatMap(a, b) (assumption)
naturalIterate: b === 0 ? c : Iterable.reduce(Iterable.replicate(a, b), c, (value, step) => step(value)) (assumption)
orderingLess: -1 (structural)
orderingEqual: 0 (structural)
orderingGreater: 1 (structural)
rationalCompare: Rational.Order(a, b) (assumption)
orderingCases: a === -1 ? b : (a === 0 ? c : d) (assumption)
monadMapConst: Effect.as(b, a) (assumption)
monadSeq: Effect.zipWith(a, Effect.suspend(b), (f, a) => f(a)) (assumption)
monadSeqLeft: Effect.zipWith(a, Effect.suspend(b), (first, _second) => first) (assumption)
monadSeqRight: Effect.zipWith(a, Effect.suspend(b), (_first, second) => second) (assumption)
computationTryCatch: Effect.catch(a, b) (assumption)
-/
#guard_msgs in
#eval IO.print (String.join (Translator.Core.Primitive.all.map fun primitive ↦
  -- A step of an accumulating map and of a scan and the function of a binary map are functions
  -- that give a function, and the stream, the second option or the second computation is the
  -- third argument.
  let arguments := match primitive with
    | .streamMapAccum | .streamScan | .monadicStreamMapAccum | .monadicStreamScan
    | .optionMap₂ | .monadMap₂ =>
      [.arrow [] [.mk (.identifier "current") none] .inline none
          (.expression (.arrow [] [.mk (.identifier "input") none] .inline none
            (.expression (.identifier "step")))),
        .identifier "b", .identifier "c"]
    | .booleanCond | .naturalIterate | .rationalNthRoot =>
      [.identifier "a", .identifier "b", .identifier "c"]
    | .orderingCases => [.identifier "a", .identifier "b", .identifier "c", .identifier "d"]
    | _ => [.identifier "a", .identifier "b"]
  let written := match JavaScript.Effect.rule primitive with
    | .implemented template trust =>
      let expression := (template.instantiate arguments).toOption.map
        JavaScript.Expression.print
      let kind := match trust with
        | .erasure => "erasure"
        | .structural => "structural"
        | .assumption _ => "assumption"
      s!"{expression.getD "none"} ({kind})"
    | .unavailable _ => "unavailable"
  s!"{primitive.word}: {written}\n"))

/-- info: 0 -/
#guard_msgs in
#eval show Lean.CoreM Nat from do
  let environment ← Lean.getEnv
  -- The check imports no theory of a package, so it audits no function, which the mode `rules` of
  -- the program `translator` audits over the theories of the packages.
  return (JavaScript.audit JavaScript.Effect.rule
    (fun primitive ↦ !(Translator.Source.Lean.Rule.vectorsOf environment primitive).isEmpty)
    [] fun _ ↦ true).length
