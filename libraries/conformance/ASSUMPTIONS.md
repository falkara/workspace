<!-- Written by the translator from the rules of Effect, their vectors, the model, and the harness, so every change by hand is lost when the translator runs. -->

# Assumptions

The register lists everything that Falkara assumes of Effect: the model of an effect, the rule by which Effect writes every primitive of the core that the translator reads the theory into, and the functions of Effect that a test measures with. The translator writes it from the rules of `Translator/Target/JavaScript/Runtime/Effect`, the vectors of `Translation/Vectors`, the model of `Falkara/Simulation/Functor/EffectFunctor`, and the harness of `Translator/Target/JavaScript/Effect/Harness`, beside the tests of the vectors in `Translation.test.ts`, so it lists every rule, the model, and the harness as the binding states them. The lowering of the core into TypeScript is the translator's own, which its checks test, and lies outside the register.

A vector is a closed declaration of the theory that applies a primitive, whose value the kernel of Lean computes, and its test compares that value with the value of the expression that the rule writes. It checks the rule at its own values alone, and a stream and a resumption at their first elements, so the vectors test the assumptions and prove none. A template writes the argument at an index as a hole, such as `$0`, and an argument that it takes for a function that gives a function as the function of both parameters, `(x, y) => $0(x)(y)`.

## Versions

- Lean `4.37.0`, whose kernel computes the value of every vector
- Mathlib `v4.37.0`, at the commit `b19a33db3379b26e9dd8e640ee93c4f0548fca0a`
- `effect` as the workspace resolves it, which `vp test` runs the tests of the vectors against, and the floor and the latest of the peer range of every package, which the workflow Conformance runs them against every night and before every release

## Model

The binding assumes that an effect of Effect behaves as its model on every expression that the translator writes.

- Declaration: `Falkara.Simulation.EffectFunctor E R`
- Value: `ReaderT R (Except E)`
- Comment: An effect functor, which maps every type to the effects that need the requirements and either fail with the failure or succeed with a value of the type. The effect functor is the monad of the computations that read requirements of type `R` and either fail with a failure of type `E` or give a value, which leaves out what an effect of Effect does beyond that: fibers, interruption, concurrency, asynchrony, defects, scopes, schedules, laziness, chunking, and the safety of the stack.

## Assumptions

An assumption states what an expression of Effect gives, and the audit of the rules refuses one that no vector checks.

### `rationalLiteral`

- Read from: `OfNat.ofNat` at `Rat`
- Written as: `Rational.fromBigInt($0)`
- Assumes: `Rational.fromBigInt(n)` is the rational number `n`
- Vectors: `Translation.Vectors.rationalLiteral`

### `rationalFraction`

- Read from:
- Written as: `Rational.makeUnsafe($0, $1)`
- Assumes: `Rational.makeUnsafe(n, d)` is the rational number `n / d` for a positive `d`
- Vectors: `Translation.Vectors.rationalFraction`

### `rationalNegate`

- Read from: `Neg.neg` at `Rat`
- Written as: `Rational.negate($0)`
- Assumes: `Rational.negate(x)` is `-x`
- Vectors: `Translation.Vectors.rationalNegate`

### `rationalAdd`

- Read from: `HAdd.hAdd` at `Rat`
- Written as: `Rational.sum($0, $1)`
- Assumes: `Rational.sum(x, y)` is `x + y`
- Vectors: `Translation.Vectors.rationalAdd`

### `rationalSubtract`

- Read from: `HSub.hSub` at `Rat`
- Written as: `Rational.subtract($0, $1)`
- Assumes: `Rational.subtract(x, y)` is `x - y`
- Vectors: `Translation.Vectors.rationalSubtract`

### `rationalMultiply`

- Read from: `HMul.hMul` at `Rat`
- Written as: `Rational.multiply($0, $1)`
- Assumes: `Rational.multiply(x, y)` is `x * y`
- Vectors: `Translation.Vectors.rationalMultiply`

### `streamMap`

- Read from: `Stream'.map`
- Written as: `Stream.map($1, $0)`
- Assumes: `Stream.map(s, f)` gives `f` of every element of `s`, in order
- Vectors: `Translation.Vectors.streamMap`

### `sequenceMap`

- Read from: `Stream'.Seq.map`
- Written as: `Stream.map($1, $0)`
- Assumes: `Stream.map(s, f)` gives `f` of every element of the sequence `s`, in order
- Vectors: `Translation.Vectors.sequenceMap`

### `streamZip`

- Read from: `Stream'.zip`
- Written as: `Stream.zip($0, $1)`
- Assumes: `Stream.zip(s, t)` pairs the elements of `s` and `t`, in order
- Vectors: `Translation.Vectors.streamZip`

### `streamCons`

- Read from: `Stream'.cons`
- Written as: `Stream.prepend($1, [$0])`
- Assumes: `Stream.prepend(s, [x])` is `x` followed by `s`
- Vectors: `Translation.Vectors.streamCons`

### `streamTail`

- Read from: `Stream'.tail`
- Written as: `Stream.drop($0, 1)`
- Assumes: `Stream.drop(s, 1)` is `s` after its first element
- Vectors: `Translation.Vectors.streamTail`

### `streamConst`

- Read from: `Stream'.const`
- Written as: `Stream.forever(Stream.succeed($0))`
- Assumes: `Stream.forever(Stream.succeed(x))` repeats `x`
- Vectors: `Translation.Vectors.streamConst`

### `sequenceCons`

- Read from: `Stream'.Seq.cons`
- Written as: `Stream.prepend($1, [$0])`
- Assumes: `Stream.prepend(s, [x])` is the sequence `x` followed by `s`
- Vectors: `Translation.Vectors.sequenceCons`

### `optionMap`

- Read from: `Option.map`
- Written as: `Option.map($1, $0)`
- Assumes: `Option.map(o, f)` holds `f` of the value of `o`, and none where `o` holds none
- Vectors: `Translation.Vectors.sequenceUnfold`

### `streamUnfold`

- Read from: `Stream'.corec'`
- Written as: `Stream.unfold($1, Function.flow($0, Effect.succeed))`
- Assumes: `Stream.unfold(s, Function.flow(f, Effect.succeed))` gives the first components of the pairs that `f` gives from `s` on, each from the second component of the pair before
- Vectors: `Translation.Vectors.streamUnfold`, `Translation.Vectors.streamUnfoldPattern`

### `sequenceUnfold`

- Read from: `Stream'.Seq.corec`
- Written as: `Stream.unfold($1, Function.flow($0, Option.getOrUndefined, Effect.succeed))`
- Assumes: `Stream.unfold(s, Function.flow(f, Option.getOrUndefined, Effect.succeed))` gives the first components of the pairs that `f` gives from `s` on, each from the second component of the pair before, and ends where `f` gives none
- Vectors: `Translation.Vectors.sequenceUnfold`

### `sumGetRight`

- Read from: `Sum.getRight?`
- Written as: `Result.getSuccess($0)`
- Assumes: `Result.getSuccess(r)` holds the success of `r`, and none where `r` is a failure
- Vectors: `Translation.Vectors.sumGetRight`

### `streamMapAccum`

- Read from: `Stream'.mapAccum`
- Written as: `Stream.mapAccum($2, Function.constant($1), Function.flow((x, y) => $0(x)(y), ([output, next]) => [next, [output]] as const))`
- Assumes: `Stream.mapAccum(s, Function.constant(state), Function.flow(f, ([output, next]) => [next, [output]] as const))` gives the first component of the pair that `f` gives from the state upon every element of `s`, in order, each from the second component of the pair before, from `state` on
- Vectors: `Translation.Vectors.streamMapAccum`

### `streamScan`

- Read from: `Stream'.scanl`
- Written as: `Stream.scan($2, Function.constant($1), (x, y) => $0(x)(y))`
- Assumes: `Stream.scan(s, Function.constant(state), f)` gives `state` and then the state that `f` gives from the state before upon every element of `s`, in order
- Vectors: `Translation.Vectors.streamScan`

### `monadPure`

- Read from: `Pure.pure` at a type parameter, `Pure.pure` at `ReaderT`
- Written as: `Effect.succeed($0)`
- Assumes: `Effect.succeed(x)` gives `x` and never fails
- Vectors: `Translation.Vectors.monadPure`

### `monadMap`

- Read from: `Functor.map` at a type parameter, `Functor.map` at `ReaderT`
- Written as: `Effect.map($1, $0)`
- Assumes: `Effect.map(e, f)` gives `f` of the value that `e` gives, and fails where `e` fails
- Vectors: `Translation.Vectors.monadMap`, `Translation.Vectors.monadMapFails`

### `monadBind`

- Read from: `Bind.bind` at a type parameter, `Bind.bind` at `ReaderT`
- Written as: `Effect.flatMap($0, $1)`
- Assumes: `Effect.flatMap(e, f)` runs `e` and then `f` of the value that `e` gives, and fails with the first failure
- Vectors: `Translation.Vectors.monadBind`, `Translation.Vectors.monadBindFirstFails`, `Translation.Vectors.monadBindSecondFails`

### `computationFail`

- Read from: `MonadExcept.throw`
- Written as: `Effect.fail($0)`
- Assumes: `Effect.fail(x)` fails with `x`
- Vectors: `Translation.Vectors.monadBindSecondFails`

### `monadicStreamUnfold`

- Read from: `Falkara.Simulation.MonadicStream.unfold`
- Written as: `Stream.unfold($1, $0)`
- Assumes: `Stream.unfold(s, f)` gives the first components of the pairs that the effects of `f` give from `s` on, each from the second component of the pair before, running an effect of `f` for every element in order, and fails where an effect fails
- Vectors: `Translation.Vectors.monadicStreamUnfold`

### `monadicStreamUnfoldOption`

- Read from: `Falkara.Simulation.MonadicStream.unfoldOption`
- Written as: `Stream.unfold($1, Function.flow($0, Effect.map(Option.getOrUndefined)))`
- Assumes: `Stream.unfold(s, Function.flow(f, Effect.map(Option.getOrUndefined)))` gives the first components of the pairs that the effects of `f` give from `s` on, each from the second component of the pair before, running an effect of `f` for every element in order, ends where an effect gives none, and fails where an effect fails
- Vectors: `Translation.Vectors.monadicStreamUnfoldOption`, `Translation.Vectors.monadicStreamUnfoldOptionFails`

### `monadicStreamMapAccum`

- Read from: `Falkara.Simulation.MonadicStream.mapAccum`
- Written as: `Stream.mapAccumEffect($2, Function.constant($1), Function.flow((x, y) => $0(x)(y), Effect.map(([output, next]) => [next, [output]] as const)))`
- Assumes: `Stream.mapAccumEffect(s, Function.constant(state), Function.flow(f, Effect.map(([output, next]) => [next, [output]] as const)))` gives the first component of the pair that the effect of `f` gives from the state upon every element of `s`, in order, each from the second component of the pair before, from `state` on, running an effect of `f` for every element, and fails where an effect or `s` fails
- Vectors: `Translation.Vectors.monadicStreamMapAccum`

### `monadicStreamScan`

- Read from: `Falkara.Simulation.MonadicStream.scan`
- Written as: `Stream.scanEffect($2, Function.constant($1), (x, y) => $0(x)(y))`
- Assumes: `Stream.scanEffect(s, Function.constant(state), f)` gives `state` and then the state that the effect of `f` gives from the state before upon every element of `s`, in order, running an effect of `f` for every element after the first, and fails where an effect or `s` fails
- Vectors: `Translation.Vectors.monadicStreamScan`

### `monadicStreamMap`

- Read from: `Falkara.Simulation.MonadicStream.map`
- Written as: `Stream.map($1, $0)`
- Assumes: `Stream.map(s, f)` gives `f` of every element of the stream of effects `s`, in order, and fails where `s` fails
- Vectors: `Translation.Vectors.monadicStreamMap`

### `optionGetD`

- Read from: `Option.getD`
- Written as: `Option.getOrElse($0, Function.constant($1))`
- Assumes: `Option.getOrElse(o, Function.constant(x))` is the value of `o`, and `x` where `o` holds none
- Vectors: `Translation.Vectors.optionGetD`, `Translation.Vectors.optionGetDNone`

### `sumMap`

- Read from: `Functor.map` at `Sum`
- Written as: `Result.map($1, $0)`
- Assumes: `Result.map(r, f)` holds `f` of the success of `r`, and the failure of `r` where `r` fails
- Vectors: `Translation.Vectors.sumMap`, `Translation.Vectors.sumMapLeft`

### `resumptionUnfold`

- Read from: `Falkara.Simulation.Resumption.corec`
- Written as: `Channel.flattenTake(Channel.flattenArray(Stream.toChannel(Stream.paginate($1, Function.flow($0, (step) => [[Result.match(step, { onFailure: Exit.succeed, onSuccess: (pair) => Array.of(pair[0]) })], Option.map(Result.getSuccess(step), (pair) => pair[1])] as const, Effect.succeed)))))`
- Assumes: `Channel.flattenTake(Channel.flattenArray(Stream.toChannel(Stream.paginate(s, Function.flow(f, (step) => [[Result.match(step, { onFailure: Exit.succeed, onSuccess: (pair) => Array.of(pair[0]) })], Option.map(Result.getSuccess(step), (pair) => pair[1])] as const, Effect.succeed)))))` emits the first components of the pairs that `f` gives from `s` on, each from the second component of the pair before, one for every pull, and ends with the failure of the result that `f` gives where it gives one
- Vectors: `Translation.Vectors.resumptionUnfold`

### `monadicResumptionUnfold`

- Read from: `Falkara.Simulation.MonadicResumption.unfold`
- Written as: `Channel.flattenTake(Channel.flattenArray(Stream.toChannel(Stream.paginate($1, Function.flow($0, Effect.map((step) => [[Result.match(step, { onFailure: Exit.succeed, onSuccess: (pair) => Array.of(pair[0]) })], Option.map(Result.getSuccess(step), (pair) => pair[1])] as const))))))`
- Assumes: `Channel.flattenTake(Channel.flattenArray(Stream.toChannel(Stream.paginate(s, Function.flow(f, Effect.map((step) => [[Result.match(step, { onFailure: Exit.succeed, onSuccess: (pair) => Array.of(pair[0]) })], Option.map(Result.getSuccess(step), (pair) => pair[1])] as const))))))` emits the first components of the pairs that the effects of `f` give from `s` on, each from the second component of the pair before, running an effect of `f` for every pull in order, ends with the failure of the result that an effect gives where it gives one, without a further effect, and fails where an effect fails
- Vectors: `Translation.Vectors.monadicResumptionUnfold`, `Translation.Vectors.monadicResumptionUnfoldFails`

### `rationalDivide`

- Read from: `Rat.div?`
- Written as: `Rational.divide($0, $1)`
- Assumes: `Rational.divide(x, y)` holds `x / y`, and none where `y` is 0
- Vectors: `Translation.Vectors.rationalDivide`, `Translation.Vectors.rationalDivideZero`

### `rationalQuotient`

- Read from: `HDiv.hDiv` at `Rat`
- Written as: `Option.getOrElse(Rational.divide($0, $1), Function.constant(Rational.fromBigInt(0n)))`
- Assumes: `Option.getOrElse(Rational.divide(x, y), Function.constant(Rational.fromBigInt(0n)))` is `x / y`, and 0 where `y` is 0
- Vectors: `Translation.Vectors.rationalQuotient`, `Translation.Vectors.rationalQuotientZero`

### `rationalPower`

- Read from: `HPow.hPow` at `Rat`
- Written as: `Option.getOrElse(Rational.pow($0, globalThis.Number($1)), Function.constant(Rational.fromBigInt(0n)))`
- Assumes: `Option.getOrElse(Rational.pow(x, globalThis.Number(n)), Function.constant(Rational.fromBigInt(0n)))` is `x ^ n` for an integer `n` that a number holds exactly, and 0 where `x` is 0 and `n` is negative
- Vectors: `Translation.Vectors.rationalPower`, `Translation.Vectors.rationalPowerNegative`, `Translation.Vectors.rationalPowerZero`, `Translation.Vectors.rationalPowerZeroNegative`

### `rationalMinimum`

- Read from: `Min.min` at `Rat`
- Written as: `Rational.min($0, $1)`
- Assumes: `Rational.min(x, y)` is the lesser of `x` and `y`
- Vectors: `Translation.Vectors.rationalMinimum`, `Translation.Vectors.rationalMinimumFirst`

### `rationalMaximum`

- Read from: `Max.max` at `Rat`
- Written as: `Rational.max($0, $1)`
- Assumes: `Rational.max(x, y)` is the greater of `x` and `y`
- Vectors: `Translation.Vectors.rationalMaximum`, `Translation.Vectors.rationalMaximumSecond`

### `rationalLessThan`

- Read from: `LT.lt` at `Rat`
- Written as: `Rational.isLessThan($0, $1)`
- Assumes: `Rational.isLessThan(x, y)` holds where `x` is less than `y`
- Vectors: `Translation.Vectors.rationalLessThan`

### `rationalLessEqual`

- Read from: `LE.le` at `Rat`
- Written as: `Rational.isLessThanOrEqualTo($0, $1)`
- Assumes: `Rational.isLessThanOrEqualTo(x, y)` holds where `x` is at most `y`
- Vectors: `Translation.Vectors.rationalLessEqual`

### `rationalEquals`

- Read from: `Eq` at `Rat`
- Written as: `Rational.equals($0, $1)`
- Assumes: `Rational.equals(x, y)` holds where `x` and `y` are equal
- Vectors: `Translation.Vectors.rationalEquals`

### `booleanOr`

- Read from: `Bool.or`, `Max.max` at `Bool`
- Written as: `$0 || $1`
- Assumes: `a || b` holds where either holds
- Vectors: `Translation.Vectors.booleanOr`, `Translation.Vectors.booleanSup`

### `booleanCond`

- Read from: `cond`
- Written as: `$0 ? $1 : $2`
- Assumes: `c ? a : b` is `a` where `c` holds and `b` where it does not
- Vectors: `Translation.Vectors.booleanCond`

### `optionMap₂`

- Read from: `Option.map₂`
- Written as: `Option.zipWith($1, $2, (x, y) => $0(x)(y))`
- Assumes: `Option.zipWith(a, b, f)` holds `f` of the values of `a` and `b`, and none where either holds none
- Vectors: `Translation.Vectors.optionMap₂`, `Translation.Vectors.optionMap₂First`, `Translation.Vectors.optionMap₂Second`

### `monadMap₂`

- Read from: `Applicative.map₂` at a type parameter, `Applicative.map₂` at `ReaderT`
- Written as: `Effect.zipWith($1, $2, (x, y) => $0(x)(y))`
- Assumes: `Effect.zipWith(a, b, f)` runs `a` and then `b`, gives `f` of their values, and fails with the first failure
- Vectors: `Translation.Vectors.monadMap₂`, `Translation.Vectors.monadMap₂FirstFails`, `Translation.Vectors.monadMap₂SecondFails`

### `resumptionOutputs`

- Read from: `Falkara.Simulation.Resumption.outputs`
- Written as: `Stream.fromChannel($0)`
- Assumes: `Stream.fromChannel(c)` gives the outputs of the channel `c`, in order, and ends where `c` ends, without its result
- Vectors: `Translation.Vectors.resumptionOutputs`

### `monadicResumptionOutputs`

- Read from: `Falkara.Simulation.MonadicResumption.outputs`
- Written as: `Stream.fromChannel($0)`
- Assumes: `Stream.fromChannel(c)` gives the outputs of the channel `c`, in order, and ends where `c` ends, without its result
- Vectors: `Translation.Vectors.monadicResumptionOutputs`, `Translation.Vectors.monadicResumptionOutputsFails`

### `stringCharacters`

- Read from: `String.toList`
- Written as: `Array.fromIterable($0)`
- Assumes: `Array.fromIterable(s)` gives the characters of a well-formed string `s`, one for every code point
- Vectors: `Translation.Vectors.stringCharacters`

### `stringOfCharacters`

- Read from: `String.ofList`
- Written as: `Array.join($0, '')`
- Assumes: `Array.join(cs, '')` is the string of the characters `cs`
- Vectors: `Translation.Vectors.stringOfCharacters`

### `arrayLength`

- Read from: `List.length`
- Written as: `Array.length($0)`
- Assumes: `Array.length(xs)` is the number of the elements of `xs`
- Vectors: `Translation.Vectors.arrayLength`

### `naturalLessEqual`

- Read from: `LE.le` at `Nat`
- Written as: `$0 <= $1`
- Assumes: `a <= b` holds where `a` is at most `b`
- Vectors: `Translation.Vectors.naturalLessEqual`

### `booleanAnd`

- Read from: `Bool.and`, `Min.min` at `Bool`
- Written as: `$0 && $1`
- Assumes: `a && b` holds where both hold
- Vectors: `Translation.Vectors.booleanAnd`, `Translation.Vectors.booleanInf`

### `booleanNot`

- Read from: `Bool.not`, `Compl.compl` at `Bool`
- Written as: `!$0`
- Assumes: `!a` holds where `a` does not
- Vectors: `Translation.Vectors.booleanNot`, `Translation.Vectors.booleanCompl`

### `booleanImplies`

- Read from: `HImp.himp` at `Bool`
- Written as: `!$0 || $1`
- Assumes: `!a || b` holds where `a` implies `b`
- Vectors: `Translation.Vectors.booleanImplies`

### `booleanExclusiveOr`

- Read from: `symmDiff` at `Bool`
- Written as: `$0 !== $1`
- Assumes: `a !== b` holds where exactly one of the booleans `a` and `b` holds
- Vectors: `Translation.Vectors.booleanExclusiveOr`

### `booleanEquivalent`

- Read from: `bihimp` at `Bool`
- Written as: `$0 === $1`
- Assumes: `a === b` holds where the booleans `a` and `b` both hold or neither does
- Vectors: `Translation.Vectors.booleanEquivalent`

### `booleanDifference`

- Read from: `SDiff.sdiff` at `Bool`
- Written as: `$0 && !$1`
- Assumes: `a && !b` holds where `a` holds and `b` does not
- Vectors: `Translation.Vectors.booleanDifference`

### `arrayEvery`

- Read from: `List.all`
- Written as: `Array.every($0, $1)`
- Assumes: `Array.every(xs, p)` holds where `p` holds of every element of `xs`
- Vectors: `Translation.Vectors.arrayEvery`

### `arrayContains`

- Read from: `List.contains` at `String`, `List.contains` at `Char`
- Written as: `Array.contains($0, $1)`
- Assumes: `Array.contains(xs, x)` holds where `x` is an element of `xs`
- Vectors: `Translation.Vectors.arrayContainsString`, `Translation.Vectors.arrayContainsCharacter`

### `arrayHead`

- Read from: `List.head?`
- Written as: `Array.head($0)`
- Assumes: `Array.head(xs)` holds the first element of `xs`, and none where `xs` is empty
- Vectors: `Translation.Vectors.arrayHead`

### `arrayLast`

- Read from: `List.getLast?`
- Written as: `Array.last($0)`
- Assumes: `Array.last(xs)` holds the last element of `xs`, and none where `xs` is empty
- Vectors: `Translation.Vectors.arrayLast`

### `optionAny`

- Read from: `Option.any`
- Written as: `Option.exists($1, $0)`
- Assumes: `Option.exists(o, p)` holds where `o` holds a value of which `p` holds
- Vectors: `Translation.Vectors.arrayHead`, `Translation.Vectors.arrayLast`

### `arrayTakeWhile`

- Read from: `List.takeWhile`
- Written as: `Array.takeWhile($1, $0)`
- Assumes: `Array.takeWhile(xs, p)` gives the elements of `xs` before the first of which `p` does not hold
- Vectors: `Translation.Vectors.arrayTakeWhile`

### `arrayMap`

- Read from: `List.map`
- Written as: `Array.map($1, $0)`
- Assumes: `Array.map(xs, f)` gives `f` of every element of `xs`, in order
- Vectors: `Translation.Vectors.arrayMap`

### `characterToUpper`

- Read from: `Char.toUpper`
- Written as: `'a' <= $0 && $0 <= 'z' ? $0.toUpperCase() : $0`
- Assumes: `'a' <= c && c <= 'z' ? c.toUpperCase() : c` is the capital of a letter `c` from `a` to `z`, and `c` otherwise
- Vectors: `Translation.Vectors.arrayMap`

### `characterEquals`

- Read from: `BEq.beq` at `Char`
- Written as: `$0 === $1`
- Assumes: `a === b` holds where the characters `a` and `b` are one
- Vectors: `Translation.Vectors.characterEquals`

### `characterNotEquals`

- Read from: `bne` at `Char`
- Written as: `$0 !== $1`
- Assumes: `a !== b` holds where the characters `a` and `b` differ
- Vectors: `Translation.Vectors.characterNotEquals`

### `integerLiteral`

- Read from: `OfNat.ofNat` at `Int`
- Written as: `$0`
- Assumes: `nn` is the integer `n`
- Vectors: `Translation.Vectors.integerLiteral`

### `integerOfNatural`

- Read from: `Nat.cast` at `Int`
- Written as: `globalThis.BigInt($0)`
- Assumes: `globalThis.BigInt(n)` is the integer of the natural number `n`, which a number holds exactly
- Vectors: `Translation.Vectors.integerOfNatural`

### `integerNegate`

- Read from: `Neg.neg` at `Int`
- Written as: `0n - $0`
- Assumes: `0n - a` is `-a`
- Vectors: `Translation.Vectors.integerNegate`

### `integerAdd`

- Read from: `HAdd.hAdd` at `Int`
- Written as: `$0 + $1`
- Assumes: `a + b` is `a + b`
- Vectors: `Translation.Vectors.integerAdd`

### `integerSubtract`

- Read from: `HSub.hSub` at `Int`
- Written as: `$0 - $1`
- Assumes: `a - b` is `a - b`
- Vectors: `Translation.Vectors.integerSubtract`

### `integerMultiply`

- Read from: `HMul.hMul` at `Int`
- Written as: `$0 * $1`
- Assumes: `a * b` is `a * b`
- Vectors: `Translation.Vectors.integerMultiply`

### `integerFloorDivide`

- Read from: `Int.fdiv`
- Written as: `$1 === 0n ? 0n : $0 / $1 - ($0 % $1 !== 0n && $0 < 0n !== $1 < 0n ? 1n : 0n)`
- Assumes: `b === 0n ? 0n : a / b - (a % b !== 0n && (a < 0n) !== (b < 0n) ? 1n : 0n)` is the quotient of `a` and `b` rounded toward negative infinity, and `0` where `b` is `0`
- Vectors: `Translation.Vectors.integerFloorDivide`

### `integerModulo`

- Read from: `HMod.hMod` at `Int`
- Written as: `$1 === 0n ? $0 : ($0 % $1 < 0n ? $0 % $1 + ($1 < 0n ? 0n - $1 : $1) : $0 % $1)`
- Assumes: `b === 0n ? a : (a % b < 0n ? a % b + (b < 0n ? 0n - b : b) : a % b)` is the remainder of the division of `a` by `b`, at least `0` and less than the absolute value of `b`, and `a` where `b` is `0`
- Vectors: `Translation.Vectors.integerModulo`

### `integerShiftLeft`

- Read from: `HShiftLeft.hShiftLeft` at `Int`
- Written as: `$0 << globalThis.BigInt($1)`
- Assumes: `a << globalThis.BigInt(n)` is `a` times 2 to the power of `n`
- Vectors: `Translation.Vectors.integerShiftLeft`

### `integerLessThan`

- Read from: `LT.lt` at `Int`
- Written as: `$0 < $1`
- Assumes: `a < b` holds where `a` is less than `b`
- Vectors: `Translation.Vectors.integerLessThan`

### `integerLessEqual`

- Read from: `LE.le` at `Int`
- Written as: `$0 <= $1`
- Assumes: `a <= b` holds where `a` is at most `b`
- Vectors: `Translation.Vectors.integerLessEqual`

### `integerEquals`

- Read from: `Eq` at `Int`
- Written as: `$0 === $1`
- Assumes: `a === b` holds where the integers `a` and `b` are equal
- Vectors: `Translation.Vectors.integerEquals`

### `naturalAdd`

- Read from: `HAdd.hAdd` at `Nat`
- Written as: `$0 + $1`
- Assumes: `a + b` is `a + b` for natural numbers whose sum a number holds exactly
- Vectors: `Translation.Vectors.naturalAdd`

### `naturalSubtract`

- Read from: `HSub.hSub` at `Nat`
- Written as: `$0 <= $1 ? 0 : $0 - $1`
- Assumes: `a <= b ? 0 : a - b` is the difference of the natural numbers `a` and `b`, and `0` where `b` is at least `a`
- Vectors: `Translation.Vectors.naturalSubtract`

### `naturalMultiply`

- Read from: `HMul.hMul` at `Nat`
- Written as: `$0 * $1`
- Assumes: `a * b` is `a * b` for natural numbers whose product a number holds exactly
- Vectors: `Translation.Vectors.naturalMultiply`

### `rationalOfInteger`

- Read from: `Int.cast` at `Rat`
- Written as: `Rational.fromBigInt($0)`
- Assumes: `Rational.fromBigInt(a)` is the rational number of the integer `a`
- Vectors: `Translation.Vectors.rationalOfInteger`

### `rationalFloor`

- Read from: `Int.floor` at `Rat`
- Written as: `$0.numerator / $0.denominator - ($0.numerator % $0.denominator < 0n ? 1n : 0n)`
- Assumes: `q.numerator / q.denominator - (q.numerator % q.denominator < 0n ? 1n : 0n)` is the greatest integer at most `q`, whose denominator is positive
- Vectors: `Translation.Vectors.rationalFloor`

### `rationalCeil`

- Read from: `Int.ceil` at `Rat`
- Written as: `$0.numerator / $0.denominator + (0n < $0.numerator % $0.denominator ? 1n : 0n)`
- Assumes: `q.numerator / q.denominator + (0n < q.numerator % q.denominator ? 1n : 0n)` is the least integer at least `q`, whose denominator is positive
- Vectors: `Translation.Vectors.rationalCeil`

### `integerSize`

- Read from: `Int.size`
- Written as: `$0 === 0n ? 0 : ($0 < 0n ? 0n - $0 : $0).toString(2).length`
- Assumes: `a === 0n ? 0 : (a < 0n ? 0n - a : a).toString(2).length` is the number of the bits of the absolute value of `a`
- Vectors: `Translation.Vectors.integerSize`

### `integerNthRoot`

- Read from: `Int.nthRoot`
- Written as: `$0 === 0 ? 1n : ($1 < 0n ? 0n : BigInt.nthRootUnsafe($1, $0))`
- Assumes: `n === 0 ? 1n : x < 0n ? 0n : BigInt.nthRootUnsafe(x, n)` is the floor of the `n`-th root of `x`, `0` where `x` is below `0`, and `1` at the degree `0`
- Vectors: `Translation.Vectors.integerNthRoot`

### `integerToNatural`

- Read from: `Int.toNat`
- Written as: `globalThis.Number($0 < 0n ? 0n : $0)`
- Assumes: `globalThis.Number(a < 0n ? 0n : a)` is the natural number of `a`, and `0` where `a` is below `0`, as far as a number holds it exactly
- Vectors: `Translation.Vectors.integerToNatural`

### `rationalNthRoot`

- Read from: `Rat.nthRoot`
- Written as: `((degree: bigint, places: bigint, value: Rational.Rational) => degree <= 0n || Rational.isNegative(value) ? Rational.fromBigInt(0n) : Rational.multiply(Rational.fromBigInt(BigInt.nthRootUnsafe(((scaled: Rational.Rational) => scaled.numerator / scaled.denominator)(Rational.multiply(value, Rational.powUnsafe(Rational.fromBigInt(10n), globalThis.Number(degree * places)))), globalThis.Number(degree))), Rational.powUnsafe(Rational.fromBigInt(10n), globalThis.Number(0n - places))))($0, $1, $2)`
- Assumes: `BigInt.nthRootUnsafe` of the quotient of the numerator of `q * 10 ** (n * p)` by its denominator, which is its floor, times `10 ** -p` is the `n`-th root of `q` rounded down to `p` decimal places, and `0` stands where `n` is at most `0` or `q` below `0`
- Vectors: `Translation.Vectors.rationalNthRoot`

### `rationalLogarithm`

- Read from: `Int.log` at `Rat`
- Written as: `((base: number, value: Rational.Rational) => base <= 1 ? 0n : globalThis.BigInt(Option.getOrElse(Array.findLast(Array.range(0 - value.denominator.toString(2).length, value.numerator.toString(2).length), (exponent) => Rational.isLessThanOrEqualTo(Rational.powUnsafe(Rational.fromBigInt(globalThis.BigInt(base)), exponent), value)), Function.constant(0))))($0, $1)`
- Assumes: The last integer `exponent` of those from `-m` to `n`, where `m` and `n` are the lengths of the denominator and the numerator of `q` in binary digits, such that `b` to the power of `exponent` is at most `q`, is the floor of the logarithm of `q` to the base `b`, and `0n` stands where `b` is at most `1` or no such integer is, as `q` is at most `0`
- Vectors: `Translation.Vectors.rationalLogarithm`

### `optionBind`

- Read from: `Option.bind`
- Written as: `Option.flatMap($0, $1)`
- Assumes: `Option.flatMap(o, f)` is `f` of the value of `o`, and none where `o` holds none
- Vectors: `Translation.Vectors.optionBind`

### `naturalIterate`

- Read from: `Nat.iterate`
- Written as: `$1 === 0 ? $2 : Iterable.reduce(Iterable.replicate($0, $1), $2, (value, step) => step(value))`
- Assumes: `n === 0 ? x : Iterable.reduce(Iterable.replicate(f, n), x, (value, step) => step(value))` is `f` applied to `x` `n` times, as `Iterable.replicate` repeats `f` `n` times from 1
- Vectors: `Translation.Vectors.naturalIterate`

### `rationalCompare`

- Read from: `Ord.compare` at `Rat`
- Written as: `Rational.Order($0, $1)`
- Assumes: `Rational.Order(x, y)` is `-1` where `x` is less than `y`, `0` where they are equal, and `1` where `x` is greater than `y`
- Vectors: `Translation.Vectors.rationalCompare`

### `orderingCases`

- Read from: `Ordering.casesOn`
- Written as: `$0 === -1 ? $1 : ($0 === 0 ? $2 : $3)`
- Assumes: `o === -1 ? a : o === 0 ? b : c` is `a` where the ordering `o` is less than, `b` where it is equal to, and `c` where it is greater than
- Vectors: `Translation.Vectors.orderingCases`

### `monadMapConst`

- Read from: `Functor.mapConst` at `ReaderT`
- Written as: `Effect.as($1, $0)`
- Assumes: `Effect.as(e, x)` gives `x` where `e` gives a value, and fails where `e` fails
- Vectors: `Translation.Vectors.monadMapConst`, `Translation.Vectors.monadMapConstFails`

### `monadSeq`

- Read from: `Seq.seq` at `ReaderT`
- Written as: `Effect.zipWith($0, Effect.suspend($1), (f, a) => f(a))`
- Assumes: `Effect.zipWith(e, Effect.suspend(t), (f, a) => f(a))` runs `e` and then the effect that `t` gives, gives the value of the function of `e` at the value of the second, and fails with the first failure
- Vectors: `Translation.Vectors.monadSeq`, `Translation.Vectors.monadSeqFirstFails`, `Translation.Vectors.monadSeqSecondFails`

### `monadSeqLeft`

- Read from: `SeqLeft.seqLeft` at `ReaderT`
- Written as: `Effect.zipWith($0, Effect.suspend($1), (first, _second) => first)`
- Assumes: `Effect.zipWith(e, Effect.suspend(t), (first, _second) => first)` runs `e` and then the effect that `t` gives, gives the value of `e`, and fails with the first failure
- Vectors: `Translation.Vectors.monadSeqLeft`, `Translation.Vectors.monadSeqLeftFirstFails`, `Translation.Vectors.monadSeqLeftSecondFails`

### `monadSeqRight`

- Read from: `SeqRight.seqRight` at `ReaderT`
- Written as: `Effect.zipWith($0, Effect.suspend($1), (_first, second) => second)`
- Assumes: `Effect.zipWith(e, Effect.suspend(t), (_first, second) => second)` runs `e` and then the effect that `t` gives, gives the value of the second, and fails with the first failure
- Vectors: `Translation.Vectors.monadSeqRight`, `Translation.Vectors.monadSeqRightFirstFails`, `Translation.Vectors.monadSeqRightSecondFails`

### `computationTryCatch`

- Read from: `MonadExcept.tryCatch`
- Written as: `Effect.catch($0, $1)`
- Assumes: `Effect.catch(e, h)` gives the value of `e` where it gives one, and runs the effect that `h` gives at the error of `e` where `e` fails
- Vectors: `Translation.Vectors.computationTryCatch`, `Translation.Vectors.computationTryCatchSucceeds`, `Translation.Vectors.computationTryCatchFails`

## Structural rules

A structural rule maps a constructor of Lean to a constructor of Effect that holds the same values, so it holds by its form.

### `optionSome`

- Read from: `Option.some`
- Written as: `Option.some($0)`
- Vectors: none

### `optionNone`

- Read from: `Option.none`
- Written as: `Option.none()`
- Vectors: none

### `sequenceNil`

- Read from: `Stream'.Seq.nil`
- Written as: `Stream.empty`
- Vectors: none

### `sumRight`

- Read from: `Sum.inr`
- Written as: `Result.succeed($0)`
- Vectors: none

### `sumLeft`

- Read from: `Sum.inl`
- Written as: `Result.fail($0)`
- Vectors: none

### `booleanTrue`

- Read from: `Bool.true`
- Written as: `true`
- Vectors: none

### `booleanFalse`

- Read from: `Bool.false`
- Written as: `false`
- Vectors: none

### `orderingLess`

- Read from: `Ordering.lt`
- Written as: `-1`
- Vectors: `Translation.Vectors.orderingLess`

### `orderingEqual`

- Read from: `Ordering.eq`
- Written as: `0`
- Vectors: `Translation.Vectors.orderingEqual`

### `orderingGreater`

- Read from: `Ordering.gt`
- Written as: `1`
- Vectors: `Translation.Vectors.orderingGreater`

## Erasures

An erasure leaves out a part of Lean that Effect has no counterpart of, so it holds by its form.

None.

## Unavailable primitives

A primitive that Effect does not implement fails the translation of every definition that applies it.

### `sequenceDestruct`

- Read from: `Stream'.Seq.destruct`
- Reason: a stream of Effect gives its first element and the rest only by an effect, which the translator does not write yet

## Exported functions without a theorem

A function that a library exports and that no theorem that it exports states is checked by its vectors alone, at their own values, as no test of a theorem draws data for it.

- `Falkara.Presentation.Chromaticity.z`
- `Falkara.Simulation.MealyMachine.feedback`
- `Falkara.Simulation.ResumptionCoalgebra.toSequenceCoalgebra`
- `Falkara.Simulation.ResumptionCoalgebra.stepsM`
- `Falkara.Cli.isPortableFilenameCharacter`
- `Falkara.Cli.isPortableFilename`
- `Falkara.Cli.hasTrailingPeriod`

## Harness

A test trusts, beyond the rules, the functions of Effect below, which draw, read, run, and compare its values, as it measures with them and no rule states them.

- `Schema.Literals`
- `Schema.Void`
- `Schema.Rational`
- `Schema.Option`
- `Schema.Tuple`
- `Schema.Result`
- `Schema.Struct`
- `Schema.Array`
- `Schema.NonEmptyArray`
- `Schema.Constraint`
- `Stream.fromIterable`
- `Effect.fromResult`
- `Effect.runSync`
- `Effect.result`
- `Stream.take`
- `Stream.runCollect`
- `Stream.fromChannel`
- `Channel.concatWith`
- `Channel.map`
- `Channel.succeed`
- `Array.map`
- `Array.of`
- `Result.succeed`
- `Result.fail`
- `Equal.equals`
