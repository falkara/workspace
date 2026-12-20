/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Target.JavaScript.Runtime.Monad
public import Translator.Target.JavaScript.Runtime.Type

/-!
# Effect

The module defines the rule by which the runtime Effect of the target JavaScript implements every
primitive of the translator: the arithmetic of the rational numbers by the module
{lit}`Rational`, the options by the module {lit}`Option`, the streams and the sequences by the
module {lit}`Stream`, and the sums by the module {lit}`Result`, each a template of the call of its
function on the explicit arguments of the primitive and the trust that the rule earns.

## Implementation Notes

The rules lie in the target of Effect rather than in the reading, as every statement that they
assume is an assumption of the target about Effect, which an auditor reads beside the vectors that
check it, without the translator that applies them.

The rule is a function of the primitive by cases, so a primitive without a rule fails to compile.

The constructors of an option are structural, as {lit}`Option.some` and {lit}`Option.none` of
Effect hold the values that those of Lean hold, and so is the right summand of a sum, which
{lit}`Result.succeed` holds, as the right summand of a sum is the success of a result, and so is
the left summand, which {lit}`Result.fail` holds, as the left summand is the failure, while every
other function of {lit}`Option` and every function of {lit}`Rational`, {lit}`Stream`, and
{lit}`Result` is an assumption, which a vector checks against the value that the kernel of Lean
computes.

A stream and a sequence unfold by {lit}`Stream.unfold`, whose step gives an effect, so the step of
the theory composes with {lit}`Effect.succeed` by {lit}`Function.flow`, after
{lit}`Option.getOrUndefined` for a sequence, whose step gives an option where {lit}`Stream.unfold`
takes a value or {lit}`undefined`. The composition names no parameter, so no argument of the
template binds a name of the term.

The accumulating map and the scan of a stream take the stream first, their state lazily by
{lit}`Function.constant`, and a step of both parameters at once, which the template merges from the
step of the theory, a function that gives a function. The accumulating map of Effect gives the next
state before the list of the outputs, so the step of the theory composes with a closed adapter,
{lit}`([output, next]) => [next, [output]] as const`. Upon a stream that ends, both are assumed to
give the prefix that the theory states upon every stream that opens with the elements of the
stream, {lit}`Stream'.take_mapAccum_append` and {lit}`Stream'.take_scanl_append`, and to end after
it, which no vector checks.

The first element and the rest of a sequence have no rule, as a stream of Effect gives them only by
an effect, and the equation of a sequence takes the default of the option of its step instead.

The checked quotient of two rational numbers is {lit}`Rational.divide`, which gives an option, and
the quotient of Mathlib, which is 0 where the divisor is 0, is the value of that option or else 0,
by {lit}`Option.getOrElse` with {lit}`Function.constant`, as Effect has no constant of 0. The binary
map of two options is {lit}`Option.zipWith`, which takes the two options first and a function of
both values at once, which the template merges from the function of the theory.

The operations of a monad are those of {lit}`Effect`, {lit}`Effect.succeed`, {lit}`Effect.map`, and
{lit}`Effect.flatMap`, the binary map of two computations is {lit}`Effect.zipWith`, which takes the
two computations first and a function of both values at once, as {lit}`Option.zipWith` does, and
the failure of a computation is {lit}`Effect.fail`, each an assumption that its vectors check where
the computation gives its value and where it fails.

A stream in a monad is a stream of Effect whose elements come one effect after another, so its
unfolds, its accumulating map, and its scan are those of Effect whose steps are effects,
{lit}`Stream.unfold`, {lit}`Stream.mapAccumEffect`, and {lit}`Stream.scanEffect`, and its map is
{lit}`Stream.map`. The step of the accumulating map composes with the effect of the closed adapter
of the accumulating map of a stream,
{lit}`Effect.map(([output, next]) => [next, [output]] as const)`.

A resumption is a channel of Effect that emits the outputs and ends with the result, as a stream
of Effect ends with no value, and Effect unfolds no channel, so a resumption unfolds by the stream
whose pages are effects, {lit}`Stream.paginate`, whose every page is one {lit}`Take` of Effect, the
output or the exit of the result, with the next state where the step goes on, and
{lit}`Channel.flattenTake` ends the channel with the value of the exit. The step composes with a
closed adapter of a sum to a page, before {lit}`Effect.succeed` for a resumption and under
{lit}`Effect.map` for a resumption in a monad. The outputs of a resumption, in a monad or not, are
the stream of the outputs of the channel, {lit}`Stream.fromChannel`, which forgets the value that
the channel ends with.

A boolean is {lit}`true` or {lit}`false`, structurally, a natural number a number, a character a
string of one code point, a string a string, and a list an array, as Effect takes an array for a
list. The functions of the lists are those of the module {lit}`Array`, which take the array first,
and of the strings the characters of the string by {lit}`Array.fromIterable`, which iterates the
code points, and the string of the characters by {lit}`Array.join`. The order of the natural
numbers, the conjunction and the negation of the booleans, and the equality of the characters are
the operators of TypeScript, as an Effect user writes them, and so is the capital of a character,
which {lit}`toUpperCase` gives a letter from {lit}`a` to {lit}`z` alone, as Lean gives every other
character as it is, where {lit}`toUpperCase` would give the capital of {lit}`ß`, {lit}`SS`, and of
many other letters.

An integer is a bigint, and its arithmetic and its order are the operators of TypeScript on
bigints, which need no module, and the root of an integer is {lit}`BigInt.nthRootUnsafe` of
Effect. The module {lit}`BigInt` of Effect, which a file imports by that name, hides the global
{lit}`BigInt` that gives the integer of a natural number, a number, so a file names the global by
{lit}`globalThis`. The quotient rounded toward negative infinity corrects the quotient of
TypeScript, which truncates toward 0, by 1 where a remainder is left and the operands differ in
sign, and is 0 where the divisor is 0, as Lean divides. The floor and the ceiling of a rational
number correct its quotient alike, as its denominator is positive.
-/

public section

namespace Translator.Target.JavaScript.Effect

open Translator.Target.JavaScript

/-- The realization of the monad of the computations by Effect, whose computations are the effects
of the module {lit}`Effect`. -/
def monad : MonadRealization where
  pure := {
    template := .call (.symbol (.effect "Effect" "succeed")) [.argument 0]
    trust := .assumption "`Effect.succeed(x)` gives `x` and never fails" }
  map := {
    template := .call (.symbol (.effect "Effect" "map")) [.argument 1, .argument 0]
    trust := .assumption "`Effect.map(e, f)` gives `f` of the value that `e` gives, and fails where \
      `e` fails" }
  bind := {
    template := .call (.symbol (.effect "Effect" "flatMap")) [.argument 0, .argument 1]
    trust := .assumption "`Effect.flatMap(e, f)` runs `e` and then `f` of the value that `e` \
      gives, and fails with the first failure" }
  map₂ := {
    template :=
      .call (.symbol (.effect "Effect" "zipWith")) [.argument 1, .argument 2, .uncurried 0]
    trust := .assumption "`Effect.zipWith(a, b, f)` runs `a` and then `b`, gives `f` of their \
      values, and fails with the first failure" }
  fail := {
    template := .call (.symbol (.effect "Effect" "fail")) [.argument 0]
    trust := .assumption "`Effect.fail(x)` fails with `x`" }

/-- The realization of the types by Effect, the types of its modules: a sum is a result, which
succeeds with a value of the right summand, the one that a computation goes on with, and fails with
a value of the left, and a type constructor a type lambda, which {lit}`HKT.Kind` applies. -/
def types : TypeRealization where
  rational := .reference (.symbol (.effect "Rational" "Rational")) []
  ordering := .reference (.symbol (.effect "Ordering" "Ordering")) []
  option element := .reference (.symbol (.effect "Option" "Option")) [element]
  stream element channels := .reference (.symbol (.effect "Stream" "Stream"))
    (element :: match channels with
      | some (failure, requirements) => [failure, requirements]
      | none => [])
  sum left right := .reference (.symbol (.effect "Result" "Result")) [right, left]
  computation success failure requirements :=
    .reference (.symbol (.effect "Effect" "Effect")) [success, failure, requirements]
  computationStream element failure requirements :=
    .reference (.symbol (.effect "Stream" "Stream")) [element, failure, requirements]
  resumption element result := .reference (.symbol (.effect "Channel" "Channel"))
    [.reference (.symbol (.effect "Array" "NonEmptyReadonlyArray")) [element], .keyword .never,
      result]
  computationResumption element result failure requirements :=
    .reference (.symbol (.effect "Channel" "Channel"))
      [.reference (.symbol (.effect "Array" "NonEmptyReadonlyArray")) [element], failure, result,
        .keyword .unknown, .keyword .unknown, .keyword .unknown, requirements]
  typeConstructor := .reference (.symbol (.effect "HKT" "TypeLambda")) []
  optionConstructor := .reference (.symbol (.effect "Option" "OptionTypeLambda")) []
  object constructor argument := .reference (.symbol (.effect "HKT" "Kind"))
    [constructor, .keyword .never, .keyword .never, .keyword .never, argument]
  lambdaParameter := .indexed .this (.literal (.string "Target"))

/-- Gives the rule by which Effect implements a primitive. -/
def rule : Core.Primitive → Realization
  | .rationalLiteral =>
    .implemented (.call (.symbol (.effect "Rational" "fromBigInt")) [.argument 0])
      (.assumption "`Rational.fromBigInt(n)` is the rational number `n`")
  | .rationalFraction =>
    .implemented (.call (.symbol (.effect "Rational" "makeUnsafe")) [.argument 0, .argument 1])
      (.assumption "`Rational.makeUnsafe(n, d)` is the rational number `n / d` for a positive `d`")
  | .rationalNegate =>
    .implemented (.call (.symbol (.effect "Rational" "negate")) [.argument 0])
      (.assumption "`Rational.negate(x)` is `-x`")
  | .rationalAdd =>
    .implemented (.call (.symbol (.effect "Rational" "sum")) [.argument 0, .argument 1])
      (.assumption "`Rational.sum(x, y)` is `x + y`")
  | .rationalSubtract =>
    .implemented (.call (.symbol (.effect "Rational" "subtract")) [.argument 0, .argument 1])
      (.assumption "`Rational.subtract(x, y)` is `x - y`")
  | .rationalMultiply =>
    .implemented (.call (.symbol (.effect "Rational" "multiply")) [.argument 0, .argument 1])
      (.assumption "`Rational.multiply(x, y)` is `x * y`")
  | .optionSome =>
    .implemented (.call (.symbol (.effect "Option" "some")) [.argument 0]) .structural
  | .optionNone => .implemented (.call (.symbol (.effect "Option" "none")) []) .structural
  | .streamMap =>
    .implemented (.call (.symbol (.effect "Stream" "map")) [.argument 1, .argument 0])
      (.assumption "`Stream.map(s, f)` gives `f` of every element of `s`, in order")
  | .sequenceMap =>
    .implemented (.call (.symbol (.effect "Stream" "map")) [.argument 1, .argument 0])
      (.assumption "`Stream.map(s, f)` gives `f` of every element of the sequence `s`, in order")
  | .streamZip =>
    .implemented (.call (.symbol (.effect "Stream" "zip")) [.argument 0, .argument 1])
      (.assumption "`Stream.zip(s, t)` pairs the elements of `s` and `t`, in order")
  | .streamCons =>
    .implemented
      (.call (.symbol (.effect "Stream" "prepend")) [.argument 1, .array [.argument 0]])
      (.assumption "`Stream.prepend(s, [x])` is `x` followed by `s`")
  | .streamTail =>
    .implemented (.call (.symbol (.effect "Stream" "drop")) [.argument 0, .literal (.number 1)])
      (.assumption "`Stream.drop(s, 1)` is `s` after its first element")
  | .sequenceDestruct =>
    .unavailable "a stream of Effect gives its first element and the rest only by an effect, \
      which the translator does not write yet"
  | .streamConst =>
    .implemented
      (.call (.symbol (.effect "Stream" "forever"))
        [.call (.symbol (.effect "Stream" "succeed")) [.argument 0]])
      (.assumption "`Stream.forever(Stream.succeed(x))` repeats `x`")
  | .sequenceNil => .implemented (.symbol (.effect "Stream" "empty")) .structural
  | .sequenceCons =>
    .implemented
      (.call (.symbol (.effect "Stream" "prepend")) [.argument 1, .array [.argument 0]])
      (.assumption "`Stream.prepend(s, [x])` is the sequence `x` followed by `s`")
  | .optionMap =>
    .implemented (.call (.symbol (.effect "Option" "map")) [.argument 1, .argument 0])
      (.assumption "`Option.map(o, f)` holds `f` of the value of `o`, and none where `o` holds \
        none")
  | .streamUnfold =>
    .implemented
      (.call (.symbol (.effect "Stream" "unfold"))
        [.argument 1,
          .call (.symbol (.effect "Function" "flow"))
            [.argument 0, .symbol (.effect "Effect" "succeed")]])
      (.assumption "`Stream.unfold(s, Function.flow(f, Effect.succeed))` gives the first \
        components of the pairs that `f` gives from `s` on, each from the second component of the \
        pair before")
  | .sequenceUnfold =>
    .implemented
      (.call (.symbol (.effect "Stream" "unfold"))
        [.argument 1,
          .call (.symbol (.effect "Function" "flow"))
            [.argument 0, .symbol (.effect "Option" "getOrUndefined"),
              .symbol (.effect "Effect" "succeed")]])
      (.assumption "`Stream.unfold(s, Function.flow(f, Option.getOrUndefined, Effect.succeed))` \
        gives the first components of the pairs that `f` gives from `s` on, each from the second \
        component of the pair before, and ends where `f` gives none")
  | .sumGetRight =>
    .implemented (.call (.symbol (.effect "Result" "getSuccess")) [.argument 0])
      (.assumption "`Result.getSuccess(r)` holds the success of `r`, and none where `r` is a \
        failure")
  | .sumRight =>
    .implemented (.call (.symbol (.effect "Result" "succeed")) [.argument 0]) .structural
  | .sumLeft =>
    .implemented (.call (.symbol (.effect "Result" "fail")) [.argument 0]) .structural
  | .sumMap =>
    .implemented (.call (.symbol (.effect "Result" "map")) [.argument 1, .argument 0])
      (.assumption "`Result.map(r, f)` holds `f` of the success of `r`, and the failure of `r` \
        where `r` fails")
  | .streamMapAccum =>
    -- The step gives the output and the next state, where `Stream.mapAccum` takes the next state
    -- and the list of the outputs.
    .implemented
      (.call (.symbol (.effect "Stream" "mapAccum"))
        [.argument 2, .call (.symbol (.effect "Function" "constant")) [.argument 1],
          .call (.symbol (.effect "Function" "flow"))
            [.uncurried 0,
              .closed (.arrow []
                [.mk (.array [.identifier "output", .identifier "next"]) none] .inline none
                (.expression (.asConst (.array [.identifier "next",
                  .array [.identifier "output"]]))))]])
      (.assumption "`Stream.mapAccum(s, Function.constant(state), Function.flow(f, ([output, \
        next]) => [next, [output]] as const))` gives the first component of the pair that `f` \
        gives from the state upon every element of `s`, in order, each from the second component \
        of the pair before, from `state` on")
  | .streamScan =>
    .implemented
      (.call (.symbol (.effect "Stream" "scan"))
        [.argument 2, .call (.symbol (.effect "Function" "constant")) [.argument 1],
          .uncurried 0])
      (.assumption "`Stream.scan(s, Function.constant(state), f)` gives `state` and then the \
        state that `f` gives from the state before upon every element of `s`, in order")
  | .monadPure => monad.pure.realization
  | .monadMap => monad.map.realization
  | .monadBind => monad.bind.realization
  | .monadMap₂ => monad.map₂.realization
  | .computationFail => monad.fail.realization
  | .monadicStreamUnfold =>
    .implemented (.call (.symbol (.effect "Stream" "unfold")) [.argument 1, .argument 0])
      (.assumption "`Stream.unfold(s, f)` gives the first components of the pairs that the \
        effects of `f` give from `s` on, each from the second component of the pair before, \
        running an effect of `f` for every element in order, and fails where an effect fails")
  | .monadicStreamUnfoldOption =>
    .implemented
      (.call (.symbol (.effect "Stream" "unfold"))
        [.argument 1,
          .call (.symbol (.effect "Function" "flow"))
            [.argument 0,
              .call (.symbol (.effect "Effect" "map"))
                [.symbol (.effect "Option" "getOrUndefined")]]])
      (.assumption "`Stream.unfold(s, Function.flow(f, Effect.map(Option.getOrUndefined)))` gives \
        the first components of the pairs that the effects of `f` give from `s` on, each from the \
        second component of the pair before, running an effect of `f` for every element in \
        order, ends where an effect gives none, and fails where an effect fails")
  | .monadicStreamMapAccum =>
    -- The step gives the effect of the output and the next state, where `Stream.mapAccumEffect`
    -- takes the effect of the next state and the list of the outputs.
    .implemented
      (.call (.symbol (.effect "Stream" "mapAccumEffect"))
        [.argument 2, .call (.symbol (.effect "Function" "constant")) [.argument 1],
          .call (.symbol (.effect "Function" "flow"))
            [.uncurried 0,
              .call (.symbol (.effect "Effect" "map"))
                [.closed (.arrow []
                  [.mk (.array [.identifier "output", .identifier "next"]) none] .inline none
                  (.expression (.asConst (.array [.identifier "next",
                    .array [.identifier "output"]]))))]]])
      (.assumption "`Stream.mapAccumEffect(s, Function.constant(state), Function.flow(f, \
        Effect.map(([output, next]) => [next, [output]] as const)))` gives the first component \
        of the pair that the effect of `f` gives from the state upon every element of `s`, in \
        order, each from the second component of the pair before, from `state` on, running an \
        effect of `f` for every element, and fails where an effect or `s` fails")
  | .monadicStreamScan =>
    .implemented
      (.call (.symbol (.effect "Stream" "scanEffect"))
        [.argument 2, .call (.symbol (.effect "Function" "constant")) [.argument 1],
          .uncurried 0])
      (.assumption "`Stream.scanEffect(s, Function.constant(state), f)` gives `state` and then \
        the state that the effect of `f` gives from the state before upon every element of `s`, \
        in order, running an effect of `f` for every element after the first, and fails where an \
        effect or `s` fails")
  | .optionGetD =>
    .implemented
      (.call (.symbol (.effect "Option" "getOrElse"))
        [.argument 0, .call (.symbol (.effect "Function" "constant")) [.argument 1]])
      (.assumption "`Option.getOrElse(o, Function.constant(x))` is the value of `o`, and `x` \
        where `o` holds none")
  | .monadicStreamMap =>
    .implemented (.call (.symbol (.effect "Stream" "map")) [.argument 1, .argument 0])
      (.assumption "`Stream.map(s, f)` gives `f` of every element of the stream of effects `s`, \
        in order, and fails where `s` fails")
  | .resumptionUnfold =>
    .implemented
      (.call (.symbol (.effect "Channel" "flattenTake"))
        [.call (.symbol (.effect "Channel" "flattenArray"))
          [.call (.symbol (.effect "Stream" "toChannel"))
            [.call (.symbol (.effect "Stream" "paginate"))
              [.argument 1,
                .call (.symbol (.effect "Function" "flow"))
                  [.argument 0, .closed pageOf, .symbol (.effect "Effect" "succeed")]]]]])
      (.assumption "`Channel.flattenTake(Channel.flattenArray(Stream.toChannel(Stream.paginate(s, \
        Function.flow(f, (step) => [[Result.match(step, { onFailure: Exit.succeed, onSuccess: \
        (pair) => Array.of(pair[0]) })], Option.map(Result.getSuccess(step), (pair) => pair[1])] \
        as const, Effect.succeed)))))` emits the first components of the pairs that `f` gives \
        from `s` on, each from the second component of the pair before, one for every pull, and \
        ends with the failure of the result that `f` gives where it gives one")
  | .monadicResumptionUnfold =>
    .implemented
      (.call (.symbol (.effect "Channel" "flattenTake"))
        [.call (.symbol (.effect "Channel" "flattenArray"))
          [.call (.symbol (.effect "Stream" "toChannel"))
            [.call (.symbol (.effect "Stream" "paginate"))
              [.argument 1,
                .call (.symbol (.effect "Function" "flow"))
                  [.argument 0, .call (.symbol (.effect "Effect" "map")) [.closed pageOf]]]]]])
      (.assumption "`Channel.flattenTake(Channel.flattenArray(Stream.toChannel(Stream.paginate(s, \
        Function.flow(f, Effect.map((step) => [[Result.match(step, { onFailure: Exit.succeed, \
        onSuccess: (pair) => Array.of(pair[0]) })], Option.map(Result.getSuccess(step), (pair) => \
        pair[1])] as const))))))` emits the first components of the pairs that the effects of `f` \
        give from `s` on, each from the second component of the pair before, running an effect \
        of `f` for every pull in order, ends with the failure of the result that an effect gives \
        where it gives one, without a further effect, and fails where an effect fails")
  | .rationalDivide =>
    .implemented (.call (.symbol (.effect "Rational" "divide")) [.argument 0, .argument 1])
      (.assumption "`Rational.divide(x, y)` holds `x / y`, and none where `y` is 0")
  | .rationalQuotient =>
    .implemented
      (.call (.symbol (.effect "Option" "getOrElse"))
        [.call (.symbol (.effect "Rational" "divide")) [.argument 0, .argument 1],
          .call (.symbol (.effect "Function" "constant"))
            [.call (.symbol (.effect "Rational" "fromBigInt")) [.literal (.bigInt 0)]]])
      (.assumption "`Option.getOrElse(Rational.divide(x, y), Function.constant(\
        Rational.fromBigInt(0n)))` is `x / y`, and 0 where `y` is 0")
  | .rationalPower =>
    .implemented
      (.call (.symbol (.effect "Option" "getOrElse"))
        [.call (.symbol (.effect "Rational" "pow"))
            [.argument 0, .call (.symbol (.global "Number")) [.argument 1]],
          .call (.symbol (.effect "Function" "constant"))
            [.call (.symbol (.effect "Rational" "fromBigInt")) [.literal (.bigInt 0)]]])
      (.assumption "`Option.getOrElse(Rational.pow(x, globalThis.Number(n)), \
        Function.constant(Rational.fromBigInt(0n)))` is `x ^ n` for an integer `n` that a number \
        holds exactly, and 0 where `x` is 0 and `n` is negative")
  | .rationalMinimum =>
    .implemented (.call (.symbol (.effect "Rational" "min")) [.argument 0, .argument 1])
      (.assumption "`Rational.min(x, y)` is the lesser of `x` and `y`")
  | .rationalMaximum =>
    .implemented (.call (.symbol (.effect "Rational" "max")) [.argument 0, .argument 1])
      (.assumption "`Rational.max(x, y)` is the greater of `x` and `y`")
  | .optionMap₂ =>
    .implemented
      (.call (.symbol (.effect "Option" "zipWith")) [.argument 1, .argument 2, .uncurried 0])
      (.assumption "`Option.zipWith(a, b, f)` holds `f` of the values of `a` and `b`, and none \
        where either holds none")
  | .resumptionOutputs | .monadicResumptionOutputs =>
    .implemented (.call (.symbol (.effect "Stream" "fromChannel")) [.argument 0])
      (.assumption "`Stream.fromChannel(c)` gives the outputs of the channel `c`, in order, and \
        ends where `c` ends, without its result")
  | .booleanTrue => .implemented (.literal (.boolean true)) .structural
  | .booleanFalse => .implemented (.literal (.boolean false)) .structural
  | .stringCharacters =>
    .implemented (.call (.symbol (.effect "Array" "fromIterable")) [.argument 0])
      (.assumption "`Array.fromIterable(s)` gives the characters of a well-formed string `s`, one \
        for every code point")
  | .stringOfCharacters =>
    .implemented (.call (.symbol (.effect "Array" "join")) [.argument 0, .literal (.string "")])
      (.assumption "`Array.join(cs, '')` is the string of the characters `cs`")
  | .arrayLength =>
    .implemented (.call (.symbol (.effect "Array" "length")) [.argument 0])
      (.assumption "`Array.length(xs)` is the number of the elements of `xs`")
  | .naturalLessEqual =>
    .implemented (.binary .lessEqual (.argument 0) (.argument 1))
      (.assumption "`a <= b` holds where `a` is at most `b`")
  | .booleanAnd =>
    .implemented (.binary .and (.argument 0) (.argument 1))
      (.assumption "`a && b` holds where both hold")
  | .booleanNot =>
    .implemented (.not (.argument 0)) (.assumption "`!a` holds where `a` does not")
  | .booleanImplies =>
    .implemented (.binary .or (.not (.argument 0)) (.argument 1))
      (.assumption "`!a || b` holds where `a` implies `b`")
  | .booleanExclusiveOr =>
    .implemented (.binary .strictNotEquals (.argument 0) (.argument 1))
      (.assumption "`a !== b` holds where exactly one of the booleans `a` and `b` holds")
  | .booleanEquivalent =>
    .implemented (.binary .strictEquals (.argument 0) (.argument 1))
      (.assumption "`a === b` holds where the booleans `a` and `b` both hold or neither does")
  | .booleanDifference =>
    .implemented (.binary .and (.argument 0) (.not (.argument 1)))
      (.assumption "`a && !b` holds where `a` holds and `b` does not")
  | .booleanOr =>
    .implemented (.binary .or (.argument 0) (.argument 1))
      (.assumption "`a || b` holds where either holds")
  | .booleanCond =>
    .implemented (.conditional (.argument 0) (.argument 1) (.argument 2))
      (.assumption "`c ? a : b` is `a` where `c` holds and `b` where it does not")
  | .rationalLessThan =>
    .implemented (.call (.symbol (.effect "Rational" "isLessThan")) [.argument 0, .argument 1])
      (.assumption "`Rational.isLessThan(x, y)` holds where `x` is less than `y`")
  | .rationalLessEqual =>
    .implemented
      (.call (.symbol (.effect "Rational" "isLessThanOrEqualTo")) [.argument 0, .argument 1])
      (.assumption "`Rational.isLessThanOrEqualTo(x, y)` holds where `x` is at most `y`")
  | .rationalEquals =>
    .implemented (.call (.symbol (.effect "Rational" "equals")) [.argument 0, .argument 1])
      (.assumption "`Rational.equals(x, y)` holds where `x` and `y` are equal")
  | .arrayEvery =>
    .implemented (.call (.symbol (.effect "Array" "every")) [.argument 0, .argument 1])
      (.assumption "`Array.every(xs, p)` holds where `p` holds of every element of `xs`")
  | .arrayContains =>
    .implemented (.call (.symbol (.effect "Array" "contains")) [.argument 0, .argument 1])
      (.assumption "`Array.contains(xs, x)` holds where `x` is an element of `xs`")
  | .arrayHead =>
    .implemented (.call (.symbol (.effect "Array" "head")) [.argument 0])
      (.assumption "`Array.head(xs)` holds the first element of `xs`, and none where `xs` is \
        empty")
  | .arrayLast =>
    .implemented (.call (.symbol (.effect "Array" "last")) [.argument 0])
      (.assumption "`Array.last(xs)` holds the last element of `xs`, and none where `xs` is empty")
  | .optionAny =>
    .implemented (.call (.symbol (.effect "Option" "exists")) [.argument 1, .argument 0])
      (.assumption "`Option.exists(o, p)` holds where `o` holds a value of which `p` holds")
  | .arrayTakeWhile =>
    .implemented (.call (.symbol (.effect "Array" "takeWhile")) [.argument 1, .argument 0])
      (.assumption "`Array.takeWhile(xs, p)` gives the elements of `xs` before the first of which \
        `p` does not hold")
  | .arrayMap =>
    .implemented (.call (.symbol (.effect "Array" "map")) [.argument 1, .argument 0])
      (.assumption "`Array.map(xs, f)` gives `f` of every element of `xs`, in order")
  | .characterToUpper =>
    .implemented
      (.conditional
        (.binary .and (.binary .lessEqual (.literal (.string "a")) (.argument 0))
          (.binary .lessEqual (.argument 0) (.literal (.string "z"))))
        (.method (.argument 0) "toUpperCase" []) (.argument 0))
      (.assumption "`'a' <= c && c <= 'z' ? c.toUpperCase() : c` is the capital of a letter `c` \
        from `a` to `z`, and `c` otherwise")
  | .characterEquals =>
    .implemented (.binary .strictEquals (.argument 0) (.argument 1))
      (.assumption "`a === b` holds where the characters `a` and `b` are one")
  | .characterNotEquals =>
    .implemented (.binary .strictNotEquals (.argument 0) (.argument 1))
      (.assumption "`a !== b` holds where the characters `a` and `b` differ")
  | .integerLiteral =>
    .implemented (.argument 0) (.assumption "`nn` is the integer `n`")
  | .integerOfNatural =>
    .implemented (.call (.symbol (.global "BigInt")) [.argument 0])
      (.assumption "`globalThis.BigInt(n)` is the integer of the natural number `n`, which a number holds \
        exactly")
  | .integerNegate =>
    .implemented (.binary .subtract (.literal (.bigInt 0)) (.argument 0))
      (.assumption "`0n - a` is `-a`")
  | .integerAdd =>
    .implemented (.binary .add (.argument 0) (.argument 1)) (.assumption "`a + b` is `a + b`")
  | .integerSubtract =>
    .implemented (.binary .subtract (.argument 0) (.argument 1))
      (.assumption "`a - b` is `a - b`")
  | .integerMultiply =>
    .implemented (.binary .multiply (.argument 0) (.argument 1))
      (.assumption "`a * b` is `a * b`")
  | .integerFloorDivide =>
    .implemented
      (.conditional (.binary .strictEquals (.argument 1) (.literal (.bigInt 0)))
        (.literal (.bigInt 0))
        (.binary .subtract (.binary .divide (.argument 0) (.argument 1))
          (.conditional
            (.binary .and
              (.binary .strictNotEquals (.binary .remainder (.argument 0) (.argument 1))
                (.literal (.bigInt 0)))
              (.binary .strictNotEquals (.binary .lessThan (.argument 0) (.literal (.bigInt 0)))
                (.binary .lessThan (.argument 1) (.literal (.bigInt 0)))))
            (.literal (.bigInt 1)) (.literal (.bigInt 0)))))
      (.assumption "`b === 0n ? 0n : a / b - (a % b !== 0n && (a < 0n) !== (b < 0n) ? 1n : 0n)` \
        is the quotient of `a` and `b` rounded toward negative infinity, and `0` where `b` is `0`")
  | .integerModulo =>
    .implemented
      (.conditional (.binary .strictEquals (.argument 1) (.literal (.bigInt 0))) (.argument 0)
        (.conditional
          (.binary .lessThan (.binary .remainder (.argument 0) (.argument 1)) (.literal (.bigInt 0)))
          (.binary .add (.binary .remainder (.argument 0) (.argument 1))
            (.conditional (.binary .lessThan (.argument 1) (.literal (.bigInt 0)))
              (.binary .subtract (.literal (.bigInt 0)) (.argument 1)) (.argument 1)))
          (.binary .remainder (.argument 0) (.argument 1))))
      (.assumption "`b === 0n ? a : (a % b < 0n ? a % b + (b < 0n ? 0n - b : b) : a % b)` is the \
        remainder of the division of `a` by `b`, at least `0` and less than the absolute value of \
        `b`, and `a` where `b` is `0`")
  | .integerShiftLeft =>
    .implemented
      (.binary .shiftLeft (.argument 0) (.call (.symbol (.global "BigInt")) [.argument 1]))
      (.assumption "`a << globalThis.BigInt(n)` is `a` times 2 to the power of `n`")
  | .integerLessThan =>
    .implemented (.binary .lessThan (.argument 0) (.argument 1))
      (.assumption "`a < b` holds where `a` is less than `b`")
  | .integerLessEqual =>
    .implemented (.binary .lessEqual (.argument 0) (.argument 1))
      (.assumption "`a <= b` holds where `a` is at most `b`")
  | .integerEquals =>
    .implemented (.binary .strictEquals (.argument 0) (.argument 1))
      (.assumption "`a === b` holds where the integers `a` and `b` are equal")
  | .naturalAdd =>
    .implemented (.binary .add (.argument 0) (.argument 1))
      (.assumption "`a + b` is `a + b` for natural numbers whose sum a number holds exactly")
  | .naturalSubtract =>
    .implemented
      (.conditional (.binary .lessEqual (.argument 0) (.argument 1)) (.literal (.number 0))
        (.binary .subtract (.argument 0) (.argument 1)))
      (.assumption "`a <= b ? 0 : a - b` is the difference of the natural numbers `a` and `b`, and \
        `0` where `b` is at least `a`")
  | .naturalMultiply =>
    .implemented (.binary .multiply (.argument 0) (.argument 1))
      (.assumption "`a * b` is `a * b` for natural numbers whose product a number holds exactly")
  | .rationalOfInteger =>
    .implemented (.call (.symbol (.effect "Rational" "fromBigInt")) [.argument 0])
      (.assumption "`Rational.fromBigInt(a)` is the rational number of the integer `a`")
  | .rationalFloor =>
    .implemented
      (.binary .subtract
        (.binary .divide (.property (.argument 0) "numerator")
          (.property (.argument 0) "denominator"))
        (.conditional
          (.binary .lessThan
            (.binary .remainder (.property (.argument 0) "numerator")
              (.property (.argument 0) "denominator"))
            (.literal (.bigInt 0)))
          (.literal (.bigInt 1)) (.literal (.bigInt 0))))
      (.assumption "`q.numerator / q.denominator - (q.numerator % q.denominator < 0n ? 1n : 0n)` \
        is the greatest integer at most `q`, whose denominator is positive")
  | .rationalCeil =>
    .implemented
      (.binary .add
        (.binary .divide (.property (.argument 0) "numerator")
          (.property (.argument 0) "denominator"))
        (.conditional
          (.binary .lessThan (.literal (.bigInt 0))
            (.binary .remainder (.property (.argument 0) "numerator")
              (.property (.argument 0) "denominator")))
          (.literal (.bigInt 1)) (.literal (.bigInt 0))))
      (.assumption "`q.numerator / q.denominator + (0n < q.numerator % q.denominator ? 1n : 0n)` \
        is the least integer at least `q`, whose denominator is positive")
  | .integerSize =>
    .implemented
      (.conditional (.binary .strictEquals (.argument 0) (.literal (.bigInt 0)))
        (.literal (.number 0))
        (.property
          (.method
            (.conditional (.binary .lessThan (.argument 0) (.literal (.bigInt 0)))
              (.binary .subtract (.literal (.bigInt 0)) (.argument 0)) (.argument 0))
            "toString" [.literal (.number 2)])
          "length"))
      (.assumption "`a === 0n ? 0 : (a < 0n ? 0n - a : a).toString(2).length` is the number of \
        the bits of the absolute value of `a`")
  | .integerNthRoot =>
    .implemented
      (.conditional (.binary .strictEquals (.argument 0) (.literal (.number 0)))
        (.literal (.bigInt 1))
        (.conditional (.binary .lessThan (.argument 1) (.literal (.bigInt 0)))
          (.literal (.bigInt 0))
          (.call (.symbol (.effect "BigInt" "nthRootUnsafe")) [.argument 1, .argument 0])))
      (.assumption "`n === 0 ? 1n : x < 0n ? 0n : BigInt.nthRootUnsafe(x, n)` is the floor of the \
        `n`-th root of `x`, `0` where `x` is below `0`, and `1` at the degree `0`")
  | .integerToNatural =>
    .implemented
      (.call (.symbol (.global "Number")) [.conditional
        (.binary .lessThan (.argument 0) (.literal (.bigInt 0))) (.literal (.bigInt 0))
        (.argument 0)])
      (.assumption "`globalThis.Number(a < 0n ? 0n : a)` is the natural number of `a`, and `0` \
        where `a` is below `0`, as far as a number holds it exactly")
  | .rationalNthRoot =>
    .implemented
      (.call (.closed (.parenthesized rootOf)) [.argument 0, .argument 1, .argument 2])
      (.assumption "`BigInt.nthRootUnsafe` of the quotient of the numerator of `q * 10 ** (n * p)` \
        by its denominator, which is its floor, times `10 ** -p` is the `n`-th root of `q` rounded \
        down to `p` decimal places, and `0` stands where `n` is at most `0` or `q` below `0`")
  | .rationalLogarithm =>
    .implemented (.call (.closed (.parenthesized logarithmOf)) [.argument 0, .argument 1])
      (.assumption "The last integer `exponent` of those from `-m` to `n`, where `m` and `n` are \
        the lengths of the denominator and the numerator of `q` in binary digits, such that `b` to \
        the power of `exponent` is at most `q`, is the floor of the logarithm of `q` to the base \
        `b`, and `0n` stands where `b` is at most `1` or no such integer is, as `q` is at most `0`")
  | .optionBind =>
    .implemented (.call (.symbol (.effect "Option" "flatMap")) [.argument 0, .argument 1])
      (.assumption "`Option.flatMap(o, f)` is `f` of the value of `o`, and none where `o` holds \
        none")
  | .naturalIterate =>
    .implemented
      (.conditional (.binary .strictEquals (.argument 1) (.literal (.number 0))) (.argument 2)
        (.call (.symbol (.effect "Iterable" "reduce"))
          [.call (.symbol (.effect "Iterable" "replicate")) [.argument 0, .argument 1],
            .argument 2,
            .closed (.arrow [] [.mk (.identifier "value") none, .mk (.identifier "step") none]
              .inline none (.expression (.call (.identifier "step") [.identifier "value"])))]))
      (.assumption "`n === 0 ? x : Iterable.reduce(Iterable.replicate(f, n), x, (value, step) => \
        step(value))` is `f` applied to `x` `n` times, as `Iterable.replicate` repeats `f` \
        `n` times from 1")
  | .orderingLess => .implemented (.literal (.ofOrdering .lt)) .structural
  | .orderingEqual => .implemented (.literal (.ofOrdering .eq)) .structural
  | .orderingGreater => .implemented (.literal (.ofOrdering .gt)) .structural
  | .rationalCompare =>
    .implemented (.call (.symbol (.effect "Rational" "Order")) [.argument 0, .argument 1])
      (.assumption "`Rational.Order(x, y)` is `-1` where `x` is less than `y`, `0` where they are \
        equal, and `1` where `x` is greater than `y`")
  | .orderingCases =>
    .implemented
      (.conditional (.binary .strictEquals (.argument 0) (.literal (.ofOrdering .lt))) (.argument 1)
        (.conditional (.binary .strictEquals (.argument 0) (.literal (.ofOrdering .eq)))
          (.argument 2) (.argument 3)))
      (.assumption "`o === -1 ? a : o === 0 ? b : c` is `a` where the ordering `o` is less than, \
        `b` where it is equal to, and `c` where it is greater than")
where
  /-- The type of the rational numbers of Effect. -/
  rationalType : JavaScript.TypeExpression :=
    .reference (.symbol (.effect "Rational" "Rational")) []
  /-- The function that gives the root of a rational number of a degree, rounded down to a number of
  decimal places. -/
  rootOf : JavaScript.Expression :=
    let rational := fun (name : String) (arguments : List JavaScript.Expression) ↦
      JavaScript.Expression.call (.symbol (.effect "Rational" name)) arguments
    let number := fun (value : JavaScript.Expression) ↦
      JavaScript.Expression.call (.symbol (.global "Number")) [value]
    let scale := fun (exponent : JavaScript.Expression) ↦
      rational "powUnsafe" [rational "fromBigInt" [.literal (.bigInt 10)], number exponent]
    let floorOf := JavaScript.Expression.parenthesized
      (.arrow [] [.mk (.identifier "scaled") (some rationalType)] .inline none
        (.expression (.binary .divide (.member (.identifier "scaled") "numerator")
          (.member (.identifier "scaled") "denominator"))))
    .arrow [] [.mk (.identifier "degree") (some (.keyword .bigint)),
        .mk (.identifier "places") (some (.keyword .bigint)),
        .mk (.identifier "value") (some rationalType)]
      .inline none
      (.expression (.conditional
        (.binary .or (.binary .lessEqual (.identifier "degree") (.literal (.bigInt 0)))
          (rational "isNegative" [.identifier "value"]))
        (rational "fromBigInt" [.literal (.bigInt 0)])
        (rational "multiply"
          [rational "fromBigInt" [.call (.symbol (.effect "BigInt" "nthRootUnsafe"))
            [.call floorOf [rational "multiply" [.identifier "value",
                scale (.binary .multiply (.identifier "degree") (.identifier "places"))]],
              number (.identifier "degree")]],
            scale (.binary .subtract (.literal (.bigInt 0)) (.identifier "places"))])))
  /-- The function that gives the floor of the logarithm of a rational number to a base, which looks
  for the last exponent whose power is at most the rational number. -/
  logarithmOf : JavaScript.Expression :=
    let digitsOf := fun (part : String) ↦ JavaScript.Expression.member
      (.call (.member (.member (.identifier "value") part) "toString") [.literal (.number 2)])
      "length"
    .arrow [] [.mk (.identifier "base") (some (.keyword .number)),
        .mk (.identifier "value") (some rationalType)]
      .inline none
      (.expression (.conditional
        (.binary .lessEqual (.identifier "base") (.literal (.number 1))) (.literal (.bigInt 0))
        (.call (.symbol (.global "BigInt")) [.call (.symbol (.effect "Option" "getOrElse"))
          [.call (.symbol (.effect "Array" "findLast"))
            [.call (.symbol (.effect "Array" "range"))
              [.binary .subtract (.literal (.number 0)) (digitsOf "denominator"),
                digitsOf "numerator"],
              .arrow [] [.mk (.identifier "exponent") none] .inline none
                (.expression (.call (.symbol (.effect "Rational" "isLessThanOrEqualTo"))
                  [.call (.symbol (.effect "Rational" "powUnsafe"))
                    [.call (.symbol (.effect "Rational" "fromBigInt"))
                      [.call (.symbol (.global "BigInt")) [.identifier "base"]],
                      .identifier "exponent"],
                    .identifier "value"]))],
            .call (.symbol (.effect "Function" "constant")) [.literal (.number 0)]]])))
  /-- The page of {lit}`Stream.paginate` that a step of a resumption takes: the {lit}`Take` of its
  output, or of the exit of its result, and its next state where it goes on. -/
  pageOf : JavaScript.Expression :=
    .arrow [] [.mk (.identifier "step") none] .inline none
      (.expression (.asConst (.array
        [.array [.call (.symbol (.effect "Result" "match"))
            [.identifier "step",
              .object [.mk none "onFailure" (.symbol (.effect "Exit" "succeed")),
                .mk none "onSuccess" (.arrow [] [.mk (.identifier "pair") none] .inline none
                  (.expression (.call (.symbol (.effect "Array" "of"))
                    [.element (.identifier "pair") (.literal (.number 0))])))]]],
          .call (.symbol (.effect "Option" "map"))
            [.call (.symbol (.effect "Result" "getSuccess")) [.identifier "step"],
              .arrow [] [.mk (.identifier "pair") none] .inline none
                (.expression (.element (.identifier "pair") (.literal (.number 1))))]])))

end Translator.Target.JavaScript.Effect
