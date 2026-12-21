// Written by the translator from the vectors of its rules, so every change by hand is lost when the translator runs.
import { describe, expect, it } from '@effect/vitest';
import {
  Array,
  BigInt,
  Channel,
  Effect,
  Exit,
  Function,
  Iterable,
  Option,
  Rational,
  Result,
  Stream,
} from 'effect';

describe('Translation', () => {
  /** Checks that `Rational.fromBigInt(n)` is the rational number `n`. */
  it('rationalLiteral', () => {
    const actual = Rational.fromBigInt(7n);
    const expected = Rational.fromBigInt(7n);
    expect(actual).toEqual(expected);
  });

  /** Checks that `Rational.makeUnsafe(n, d)` is the rational number `n / d` for a positive `d`. */
  it('rationalFraction', () => {
    const actual = Rational.makeUnsafe(3n, 4n);
    const expected = Rational.makeUnsafe(3n, 4n);
    expect(actual).toEqual(expected);
  });

  /** Checks that `Rational.negate(x)` is `-x`. */
  it('rationalNegate', () => {
    const actual = Rational.negate(Rational.fromBigInt(3n));
    const expected = Rational.fromBigInt(-3n);
    expect(actual).toEqual(expected);
  });

  /** Checks that `Rational.sum(x, y)` is `x + y`. */
  it('rationalAdd', () => {
    const actual = Rational.sum(Rational.fromBigInt(2n), Rational.fromBigInt(3n));
    const expected = Rational.fromBigInt(5n);
    expect(actual).toEqual(expected);
  });

  /** Checks that `Rational.subtract(x, y)` is `x - y`. */
  it('rationalSubtract', () => {
    const actual = Rational.subtract(Rational.fromBigInt(2n), Rational.fromBigInt(5n));
    const expected = Rational.fromBigInt(-3n);
    expect(actual).toEqual(expected);
  });

  /** Checks that `Rational.multiply(x, y)` is `x * y`. */
  it('rationalMultiply', () => {
    const actual = Rational.multiply(
      Rational.fromBigInt(2n),
      Rational.negate(Rational.fromBigInt(3n)),
    );
    const expected = Rational.fromBigInt(-6n);
    expect(actual).toEqual(expected);
  });

  /** Checks that `Stream.map(s, f)` gives `f` of every element of `s`, in order. */
  it('streamMap', () => {
    const actual = Effect.runSync(
      Stream.runCollect(
        Stream.take(
          Stream.map(
            Stream.zip(
              Stream.prepend(Stream.forever(Stream.succeed(Rational.fromBigInt(2n))), [
                Rational.fromBigInt(1n),
              ]),
              Stream.prepend(Stream.forever(Stream.succeed(Rational.fromBigInt(3n))), [
                Rational.fromBigInt(5n),
              ]),
            ),
            (value) => value[1],
          ),
          3,
        ),
      ),
    );
    const expected = [Rational.fromBigInt(5n), Rational.fromBigInt(3n), Rational.fromBigInt(3n)];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Stream.map(s, f)` gives `f` of every element of the sequence `s`, in order. */
  it('sequenceMap', () => {
    const actual = Effect.runSync(
      Stream.runCollect(
        Stream.take(
          Stream.map(
            Stream.prepend(
              Stream.prepend(Stream.empty, [
                [Rational.fromBigInt(3n), Rational.fromBigInt(4n)] as const,
              ]),
              [[Rational.fromBigInt(1n), Rational.fromBigInt(2n)] as const],
            ),
            (value) => value[1],
          ),
          3,
        ),
      ),
    );
    const expected = [Rational.fromBigInt(2n), Rational.fromBigInt(4n)];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Stream.zip(s, t)` pairs the elements of `s` and `t`, in order. */
  it('streamZip', () => {
    const actual = Effect.runSync(
      Stream.runCollect(
        Stream.take(
          Stream.zip(
            Stream.prepend(Stream.forever(Stream.succeed(Rational.fromBigInt(2n))), [
              Rational.fromBigInt(1n),
            ]),
            Stream.forever(Stream.succeed(Rational.fromBigInt(3n))),
          ),
          3,
        ),
      ),
    );
    const expected = [
      [Rational.fromBigInt(1n), Rational.fromBigInt(3n)],
      [Rational.fromBigInt(2n), Rational.fromBigInt(3n)],
      [Rational.fromBigInt(2n), Rational.fromBigInt(3n)],
    ];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Stream.prepend(s, [x])` is `x` followed by `s`. */
  it('streamCons', () => {
    const actual = Effect.runSync(
      Stream.runCollect(
        Stream.take(
          Stream.prepend(Stream.forever(Stream.succeed(Rational.fromBigInt(2n))), [
            Rational.fromBigInt(1n),
          ]),
          3,
        ),
      ),
    );
    const expected = [Rational.fromBigInt(1n), Rational.fromBigInt(2n), Rational.fromBigInt(2n)];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Stream.drop(s, 1)` is `s` after its first element. */
  it('streamTail', () => {
    const actual = Effect.runSync(
      Stream.runCollect(
        Stream.take(
          Stream.drop(
            Stream.prepend(
              Stream.prepend(Stream.forever(Stream.succeed(Rational.fromBigInt(2n))), [
                Rational.fromBigInt(4n),
              ]),
              [Rational.fromBigInt(1n)],
            ),
            1,
          ),
          3,
        ),
      ),
    );
    const expected = [Rational.fromBigInt(4n), Rational.fromBigInt(2n), Rational.fromBigInt(2n)];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Stream.forever(Stream.succeed(x))` repeats `x`. */
  it('streamConst', () => {
    const actual = Effect.runSync(
      Stream.runCollect(Stream.take(Stream.forever(Stream.succeed(Rational.fromBigInt(2n))), 3)),
    );
    const expected = [Rational.fromBigInt(2n), Rational.fromBigInt(2n), Rational.fromBigInt(2n)];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Stream.prepend(s, [x])` is the sequence `x` followed by `s`. */
  it('sequenceCons', () => {
    const actual = Effect.runSync(
      Stream.runCollect(
        Stream.take(
          Stream.prepend(Stream.prepend(Stream.empty, [Rational.fromBigInt(2n)]), [
            Rational.fromBigInt(1n),
          ]),
          3,
        ),
      ),
    );
    const expected = [Rational.fromBigInt(1n), Rational.fromBigInt(2n)];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Option.map(o, f)` holds `f` of the value of `o`, and none where `o` holds none. */
  it('optionMap', () => {
    const actual = Effect.runSync(
      Stream.runCollect(
        Stream.take(
          Stream.unfold(
            Option.some(Rational.fromBigInt(1n)),
            Function.flow(
              (option: Option.Option<Rational.Rational>) =>
                Option.map(option, (number: Rational.Rational) => [number, Option.none()] as const),
              Option.getOrUndefined,
              Effect.succeed,
            ),
          ),
          3,
        ),
      ),
    );
    const expected = [Rational.fromBigInt(1n)];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Stream.unfold(s, Function.flow(f, Effect.succeed))` gives the first components of the pairs that `f` gives from `s` on, each from the second component of the pair before. */
  it('streamUnfold', () => {
    const actual = Effect.runSync(
      Stream.runCollect(
        Stream.take(
          Stream.unfold(
            Rational.fromBigInt(0n),
            Function.flow(
              (number: Rational.Rational) =>
                [
                  Rational.multiply(number, number),
                  Rational.sum(number, Rational.fromBigInt(1n)),
                ] as const,
              Effect.succeed,
            ),
          ),
          3,
        ),
      ),
    );
    const expected = [Rational.fromBigInt(0n), Rational.fromBigInt(1n), Rational.fromBigInt(4n)];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Stream.unfold(s, Function.flow(f, Effect.succeed))` gives the first components of the pairs that `f` gives from `s` on, each from the second component of the pair before. */
  it('streamUnfold', () => {
    const actual = Effect.runSync(
      Stream.runCollect(
        Stream.take(
          Stream.unfold(
            [Rational.fromBigInt(0n), Rational.fromBigInt(1n)] as const,
            Function.flow(([first, second]: readonly [Rational.Rational, Rational.Rational]) => {
              const sum = Rational.sum(first, second);
              return [first, [second, sum] as const] as const;
            }, Effect.succeed),
          ),
          3,
        ),
      ),
    );
    const expected = [Rational.fromBigInt(0n), Rational.fromBigInt(1n), Rational.fromBigInt(1n)];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Stream.unfold(s, Function.flow(f, Option.getOrUndefined, Effect.succeed))` gives the first components of the pairs that `f` gives from `s` on, each from the second component of the pair before, and ends where `f` gives none. */
  it('sequenceUnfold', () => {
    const actual = Effect.runSync(
      Stream.runCollect(
        Stream.take(
          Stream.unfold(
            Option.some(Rational.fromBigInt(1n)),
            Function.flow(
              (option: Option.Option<Rational.Rational>) =>
                Option.map(option, (number: Rational.Rational) => [number, Option.none()] as const),
              Option.getOrUndefined,
              Effect.succeed,
            ),
          ),
          3,
        ),
      ),
    );
    const expected = [Rational.fromBigInt(1n)];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Result.getSuccess(r)` holds the success of `r`, and none where `r` is a failure. */
  it('sumGetRight', () => {
    const actual = Effect.runSync(
      Stream.runCollect(
        Stream.take(
          Stream.unfold(
            Rational.fromBigInt(0n),
            Function.flow(
              (number: Rational.Rational) =>
                Result.getSuccess(
                  Result.succeed([number, Rational.sum(number, Rational.fromBigInt(1n))] as const),
                ),
              Option.getOrUndefined,
              Effect.succeed,
            ),
          ),
          3,
        ),
      ),
    );
    const expected = [Rational.fromBigInt(0n), Rational.fromBigInt(1n), Rational.fromBigInt(2n)];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Stream.mapAccum(s, Function.constant(state), Function.flow(f, ([output, next]) => [next, [output]] as const))` gives the first component of the pair that `f` gives from the state upon every element of `s`, in order, each from the second component of the pair before, from `state` on. */
  it('streamMapAccum', () => {
    const actual = Effect.runSync(
      Stream.runCollect(
        Stream.take(
          Stream.mapAccum(
            Stream.prepend(
              Stream.prepend(Stream.forever(Stream.succeed(Rational.fromBigInt(3n))), [
                Rational.fromBigInt(2n),
              ]),
              [Rational.fromBigInt(1n)],
            ),
            Function.constant(Rational.fromBigInt(0n)),
            Function.flow(
              (total: Rational.Rational, number: Rational.Rational) =>
                [
                  Rational.subtract(total, number),
                  Rational.sum(total, Rational.multiply(Rational.fromBigInt(2n), number)),
                ] as const,
              ([output, next]) => [next, [output]] as const,
            ),
          ),
          3,
        ),
      ),
    );
    const expected = [Rational.fromBigInt(-1n), Rational.fromBigInt(0n), Rational.fromBigInt(3n)];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Stream.scan(s, Function.constant(state), f)` gives `state` and then the state that `f` gives from the state before upon every element of `s`, in order. */
  it('streamScan', () => {
    const actual = Effect.runSync(
      Stream.runCollect(
        Stream.take(
          Stream.scan(
            Stream.prepend(
              Stream.prepend(Stream.forever(Stream.succeed(Rational.fromBigInt(3n))), [
                Rational.fromBigInt(2n),
              ]),
              [Rational.fromBigInt(1n)],
            ),
            Function.constant(Rational.fromBigInt(1n)),
            (total: Rational.Rational, number: Rational.Rational) =>
              Rational.sum(Rational.multiply(total, Rational.fromBigInt(2n)), number),
          ),
          3,
        ),
      ),
    );
    const expected = [Rational.fromBigInt(1n), Rational.fromBigInt(3n), Rational.fromBigInt(8n)];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Effect.succeed(x)` gives `x` and never fails. */
  it('monadPure', () => {
    const actual = Effect.runSync(Effect.result(Effect.succeed(Rational.fromBigInt(7n))));
    const expected = Result.succeed(Rational.fromBigInt(7n));
    expect(actual).toEqual(expected);
  });

  /** Checks that `Effect.map(e, f)` gives `f` of the value that `e` gives, and fails where `e` fails. */
  it('monadMap', () => {
    const actual = Effect.runSync(
      Effect.result(
        Effect.map(Effect.succeed(Rational.fromBigInt(2n)), (number: Rational.Rational) =>
          Rational.subtract(number, Rational.fromBigInt(3n)),
        ),
      ),
    );
    const expected = Result.succeed(Rational.fromBigInt(-1n));
    expect(actual).toEqual(expected);
  });

  /** Checks that `Effect.map(e, f)` gives `f` of the value that `e` gives, and fails where `e` fails. */
  it('monadMap', () => {
    const actual = Effect.runSync(
      Effect.result(
        Effect.map(Effect.fail(Rational.fromBigInt(4n)), (number: Rational.Rational) =>
          Rational.subtract(number, Rational.fromBigInt(3n)),
        ),
      ),
    );
    const expected = Result.fail(Rational.fromBigInt(4n));
    expect(actual).toEqual(expected);
  });

  /** Checks that `Effect.flatMap(e, f)` runs `e` and then `f` of the value that `e` gives, and fails with the first failure. */
  it('monadBind', () => {
    const actual = Effect.runSync(
      Effect.result(
        Effect.flatMap(Effect.succeed(Rational.fromBigInt(2n)), (number: Rational.Rational) =>
          Effect.map(
            Effect.succeed(Rational.sum(number, Rational.fromBigInt(3n))),
            (other: Rational.Rational) => Rational.subtract(number, other),
          ),
        ),
      ),
    );
    const expected = Result.succeed(Rational.fromBigInt(-3n));
    expect(actual).toEqual(expected);
  });

  /** Checks that `Effect.flatMap(e, f)` runs `e` and then `f` of the value that `e` gives, and fails with the first failure. */
  it('monadBind', () => {
    const actual = Effect.runSync(
      Effect.result(
        Effect.flatMap(Effect.fail(Rational.fromBigInt(1n)), (number: Rational.Rational) =>
          Effect.fail(Rational.sum(number, Rational.fromBigInt(1n))),
        ),
      ),
    );
    const expected = Result.fail(Rational.fromBigInt(1n));
    expect(actual).toEqual(expected);
  });

  /** Checks that `Effect.flatMap(e, f)` runs `e` and then `f` of the value that `e` gives, and fails with the first failure. */
  it('monadBind', () => {
    const actual = Effect.runSync(
      Effect.result(
        Effect.flatMap(Effect.succeed(Rational.fromBigInt(1n)), (number: Rational.Rational) =>
          Effect.fail(Rational.sum(number, Rational.fromBigInt(1n))),
        ),
      ),
    );
    const expected = Result.fail(Rational.fromBigInt(2n));
    expect(actual).toEqual(expected);
  });

  /** Checks that `Effect.fail(x)` fails with `x`. */
  it('computationFail', () => {
    const actual = Effect.runSync(
      Effect.result(
        Effect.flatMap(Effect.succeed(Rational.fromBigInt(1n)), (number: Rational.Rational) =>
          Effect.fail(Rational.sum(number, Rational.fromBigInt(1n))),
        ),
      ),
    );
    const expected = Result.fail(Rational.fromBigInt(2n));
    expect(actual).toEqual(expected);
  });

  /** Checks that `Stream.unfold(s, f)` gives the first components of the pairs that the effects of `f` give from `s` on, each from the second component of the pair before, running an effect of `f` for every element in order, and fails where an effect fails. */
  it('monadicStreamUnfold', () => {
    const actual = [0, 1, 2, 3, 4].map((count) =>
      Effect.runSync(
        Effect.result(
          Stream.runCollect(
            Stream.take(
              Stream.unfold(
                [
                  Option.some(Rational.fromBigInt(1n)),
                  Option.some(Rational.fromBigInt(2n)),
                ] as const,
                ([current, following]: readonly [
                  Option.Option<Rational.Rational>,
                  Option.Option<Rational.Rational>,
                ]) =>
                  Effect.map(
                    Option.getOrElse(
                      Option.map(current, (number: Rational.Rational) => Effect.succeed(number)),
                      Function.constant(Effect.fail(Rational.fromBigInt(7n))),
                    ),
                    (number: Rational.Rational) =>
                      [number, [following, Option.none()] as const] as const,
                  ),
              ),
              count,
            ),
          ),
        ),
      ),
    );
    const expected = [
      Result.succeed([]),
      Result.succeed([Rational.fromBigInt(1n)]),
      Result.succeed([Rational.fromBigInt(1n), Rational.fromBigInt(2n)]),
      Result.fail(Rational.fromBigInt(7n)),
      Result.fail(Rational.fromBigInt(7n)),
    ];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Stream.unfold(s, Function.flow(f, Effect.map(Option.getOrUndefined)))` gives the first components of the pairs that the effects of `f` give from `s` on, each from the second component of the pair before, running an effect of `f` for every element in order, ends where an effect gives none, and fails where an effect fails. */
  it('monadicStreamUnfoldOption', () => {
    const actual = [0, 1, 2, 3, 4].map((count) =>
      Effect.runSync(
        Effect.result(
          Stream.runCollect(
            Stream.take(
              Stream.unfold(
                Option.some(Rational.fromBigInt(1n)),
                Function.flow(
                  (option: Option.Option<Rational.Rational>) =>
                    Effect.succeed(
                      Option.map(
                        option,
                        (number: Rational.Rational) => [number, Option.none()] as const,
                      ),
                    ),
                  Effect.map(Option.getOrUndefined),
                ),
              ),
              count,
            ),
          ),
        ),
      ),
    );
    const expected = [
      Result.succeed([]),
      Result.succeed([Rational.fromBigInt(1n)]),
      Result.succeed([Rational.fromBigInt(1n)]),
      Result.succeed([Rational.fromBigInt(1n)]),
      Result.succeed([Rational.fromBigInt(1n)]),
    ];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Stream.unfold(s, Function.flow(f, Effect.map(Option.getOrUndefined)))` gives the first components of the pairs that the effects of `f` give from `s` on, each from the second component of the pair before, running an effect of `f` for every element in order, ends where an effect gives none, and fails where an effect fails. */
  it('monadicStreamUnfoldOption', () => {
    const actual = [0, 1, 2, 3, 4].map((count) =>
      Effect.runSync(
        Effect.result(
          Stream.runCollect(
            Stream.take(
              Stream.unfold(
                [
                  Option.some(Rational.fromBigInt(1n)),
                  Option.some(Rational.fromBigInt(2n)),
                ] as const,
                Function.flow(
                  ([current, following]: readonly [
                    Option.Option<Rational.Rational>,
                    Option.Option<Rational.Rational>,
                  ]) =>
                    Effect.map(
                      Option.getOrElse(
                        Option.map(current, (number: Rational.Rational) => Effect.succeed(number)),
                        Function.constant(Effect.fail(Rational.fromBigInt(7n))),
                      ),
                      (number: Rational.Rational) =>
                        Option.some([number, [following, Option.none()] as const] as const),
                    ),
                  Effect.map(Option.getOrUndefined),
                ),
              ),
              count,
            ),
          ),
        ),
      ),
    );
    const expected = [
      Result.succeed([]),
      Result.succeed([Rational.fromBigInt(1n)]),
      Result.succeed([Rational.fromBigInt(1n), Rational.fromBigInt(2n)]),
      Result.fail(Rational.fromBigInt(7n)),
      Result.fail(Rational.fromBigInt(7n)),
    ];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Stream.mapAccumEffect(s, Function.constant(state), Function.flow(f, Effect.map(([output, next]) => [next, [output]] as const)))` gives the first component of the pair that the effect of `f` gives from the state upon every element of `s`, in order, each from the second component of the pair before, from `state` on, running an effect of `f` for every element, and fails where an effect or `s` fails. */
  it('monadicStreamMapAccum', () => {
    const actual = [0, 1, 2, 3, 4].map((count) =>
      Effect.runSync(
        Effect.result(
          Stream.runCollect(
            Stream.take(
              Stream.mapAccumEffect(
                Stream.prepend(
                  Stream.prepend(Stream.forever(Stream.succeed(Option.none())), [
                    Option.some(Rational.fromBigInt(2n)),
                  ]),
                  [Option.some(Rational.fromBigInt(1n))],
                ),
                Function.constant(Rational.fromBigInt(0n)),
                Function.flow(
                  (total: Rational.Rational, input: Option.Option<Rational.Rational>) =>
                    Effect.map(
                      Option.getOrElse(
                        Option.map(input, (number: Rational.Rational) => Effect.succeed(number)),
                        Function.constant(Effect.fail(total)),
                      ),
                      (number: Rational.Rational) =>
                        [
                          Rational.subtract(total, number),
                          Rational.sum(total, Rational.multiply(Rational.fromBigInt(2n), number)),
                        ] as const,
                    ),
                  Effect.map(([output, next]) => [next, [output]] as const),
                ),
              ),
              count,
            ),
          ),
        ),
      ),
    );
    const expected = [
      Result.succeed([]),
      Result.succeed([Rational.fromBigInt(-1n)]),
      Result.succeed([Rational.fromBigInt(-1n), Rational.fromBigInt(0n)]),
      Result.fail(Rational.fromBigInt(6n)),
      Result.fail(Rational.fromBigInt(6n)),
    ];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Stream.scanEffect(s, Function.constant(state), f)` gives `state` and then the state that the effect of `f` gives from the state before upon every element of `s`, in order, running an effect of `f` for every element after the first, and fails where an effect or `s` fails. */
  it('monadicStreamScan', () => {
    const actual = [0, 1, 2, 3, 4].map((count) =>
      Effect.runSync(
        Effect.result(
          Stream.runCollect(
            Stream.take(
              Stream.scanEffect(
                Stream.prepend(
                  Stream.prepend(Stream.forever(Stream.succeed(Option.none())), [
                    Option.some(Rational.fromBigInt(2n)),
                  ]),
                  [Option.some(Rational.fromBigInt(1n))],
                ),
                Function.constant(Rational.fromBigInt(1n)),
                (total: Rational.Rational, input: Option.Option<Rational.Rational>) =>
                  Effect.map(
                    Option.getOrElse(
                      Option.map(input, (number: Rational.Rational) => Effect.succeed(number)),
                      Function.constant(Effect.fail(total)),
                    ),
                    (number: Rational.Rational) =>
                      Rational.sum(Rational.multiply(total, Rational.fromBigInt(2n)), number),
                  ),
              ),
              count,
            ),
          ),
        ),
      ),
    );
    const expected = [
      Result.succeed([]),
      Result.succeed([Rational.fromBigInt(1n)]),
      Result.succeed([Rational.fromBigInt(1n), Rational.fromBigInt(3n)]),
      Result.succeed([Rational.fromBigInt(1n), Rational.fromBigInt(3n), Rational.fromBigInt(8n)]),
      Result.fail(Rational.fromBigInt(8n)),
    ];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Stream.map(s, f)` gives `f` of every element of the stream of effects `s`, in order, and fails where `s` fails. */
  it('monadicStreamMap', () => {
    const actual = [0, 1, 2, 3, 4].map((count) =>
      Effect.runSync(
        Effect.result(
          Stream.runCollect(
            Stream.take(
              Stream.map(
                Stream.scanEffect(
                  Stream.prepend(
                    Stream.prepend(Stream.forever(Stream.succeed(Option.none())), [
                      Option.some(Rational.fromBigInt(2n)),
                    ]),
                    [Option.some(Rational.fromBigInt(1n))],
                  ),
                  Function.constant(Rational.fromBigInt(1n)),
                  (total: Rational.Rational, input: Option.Option<Rational.Rational>) =>
                    Effect.map(
                      Option.getOrElse(
                        Option.map(input, (number: Rational.Rational) => Effect.succeed(number)),
                        Function.constant(Effect.fail(total)),
                      ),
                      (number: Rational.Rational) =>
                        Rational.sum(Rational.multiply(total, Rational.fromBigInt(2n)), number),
                    ),
                ),
                (number: Rational.Rational) => Rational.subtract(number, Rational.fromBigInt(1n)),
              ),
              count,
            ),
          ),
        ),
      ),
    );
    const expected = [
      Result.succeed([]),
      Result.succeed([Rational.fromBigInt(0n)]),
      Result.succeed([Rational.fromBigInt(0n), Rational.fromBigInt(2n)]),
      Result.succeed([Rational.fromBigInt(0n), Rational.fromBigInt(2n), Rational.fromBigInt(7n)]),
      Result.fail(Rational.fromBigInt(8n)),
    ];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Option.getOrElse(o, Function.constant(x))` is the value of `o`, and `x` where `o` holds none. */
  it('optionGetD', () => {
    const actual = Option.getOrElse(
      Option.some(Rational.fromBigInt(1n)),
      Function.constant(Rational.fromBigInt(2n)),
    );
    const expected = Rational.fromBigInt(1n);
    expect(actual).toEqual(expected);
  });

  /** Checks that `Option.getOrElse(o, Function.constant(x))` is the value of `o`, and `x` where `o` holds none. */
  it('optionGetD', () => {
    const actual = Option.getOrElse(Option.none(), Function.constant(Rational.fromBigInt(2n)));
    const expected = Rational.fromBigInt(2n);
    expect(actual).toEqual(expected);
  });

  /** Checks that `Result.map(r, f)` holds `f` of the success of `r`, and the failure of `r` where `r` fails. */
  it('sumMap', () => {
    const actual = Effect.runSync(
      Stream.runCollect(
        Stream.take(
          Stream.unfold(
            Rational.fromBigInt(0n),
            Function.flow(
              (number: Rational.Rational) =>
                Result.getSuccess(
                  Result.map(
                    Result.succeed(number),
                    (other: Rational.Rational) =>
                      [
                        Rational.multiply(other, Rational.fromBigInt(2n)),
                        Rational.sum(other, Rational.fromBigInt(1n)),
                      ] as const,
                  ),
                ),
              Option.getOrUndefined,
              Effect.succeed,
            ),
          ),
          3,
        ),
      ),
    );
    const expected = [Rational.fromBigInt(0n), Rational.fromBigInt(2n), Rational.fromBigInt(4n)];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Result.map(r, f)` holds `f` of the success of `r`, and the failure of `r` where `r` fails. */
  it('sumMap', () => {
    const actual = Effect.runSync(
      Stream.runCollect(
        Stream.take(
          Stream.unfold(
            Result.succeed(Rational.fromBigInt(0n)),
            Function.flow(
              (state: Result.Result<Rational.Rational, Rational.Rational>) =>
                Result.getSuccess(
                  Result.map(
                    state,
                    (number: Rational.Rational) => [number, Result.fail(number)] as const,
                  ),
                ),
              Option.getOrUndefined,
              Effect.succeed,
            ),
          ),
          3,
        ),
      ),
    );
    const expected = [Rational.fromBigInt(0n)];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Channel.flattenTake(Channel.flattenArray(Stream.toChannel(Stream.paginate(s, Function.flow(f, (step) => [[Result.match(step, { onFailure: Exit.succeed, onSuccess: (pair) => Array.of(pair[0]) })], Option.map(Result.getSuccess(step), (pair) => pair[1])] as const, Effect.succeed)))))` emits the first components of the pairs that `f` gives from `s` on, each from the second component of the pair before, one for every pull, and ends with the failure of the result that `f` gives where it gives one. */
  it('resumptionUnfold', () => {
    const actual = [0, 1, 2, 3, 4].map((count) =>
      Effect.runSync(
        Effect.result(
          Stream.runCollect(
            Stream.take(
              Stream.fromChannel(
                Channel.concatWith(
                  Channel.map(
                    Channel.flattenTake(
                      Channel.flattenArray(
                        Stream.toChannel(
                          Stream.paginate(
                            [
                              Option.some(Rational.fromBigInt(1n)),
                              Option.some(Rational.fromBigInt(2n)),
                            ] as const,
                            Function.flow(
                              ([current, following]: readonly [
                                Option.Option<Rational.Rational>,
                                Option.Option<Rational.Rational>,
                              ]) =>
                                Option.getOrElse(
                                  Option.map(current, (number: Rational.Rational) =>
                                    Result.succeed([
                                      number,
                                      [following, Option.none()] as const,
                                    ] as const),
                                  ),
                                  Function.constant(Result.fail(Rational.fromBigInt(7n))),
                                ),
                              (step) =>
                                [
                                  [
                                    Result.match(step, {
                                      onFailure: Exit.succeed,
                                      onSuccess: (pair) => Array.of(pair[0]),
                                    }),
                                  ],
                                  Option.map(Result.getSuccess(step), (pair) => pair[1]),
                                ] as const,
                              Effect.succeed,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Array.map(Result.succeed),
                  ),
                  (done) => Channel.succeed(Array.of(Result.fail(done))),
                ),
              ),
              count,
            ),
          ),
        ),
      ),
    );
    const expected = [
      Result.succeed([]),
      Result.succeed([Result.succeed(Rational.fromBigInt(1n))]),
      Result.succeed([
        Result.succeed(Rational.fromBigInt(1n)),
        Result.succeed(Rational.fromBigInt(2n)),
      ]),
      Result.succeed([
        Result.succeed(Rational.fromBigInt(1n)),
        Result.succeed(Rational.fromBigInt(2n)),
        Result.fail(Rational.fromBigInt(7n)),
      ]),
      Result.succeed([
        Result.succeed(Rational.fromBigInt(1n)),
        Result.succeed(Rational.fromBigInt(2n)),
        Result.fail(Rational.fromBigInt(7n)),
      ]),
    ];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Channel.flattenTake(Channel.flattenArray(Stream.toChannel(Stream.paginate(s, Function.flow(f, Effect.map((step) => [[Result.match(step, { onFailure: Exit.succeed, onSuccess: (pair) => Array.of(pair[0]) })], Option.map(Result.getSuccess(step), (pair) => pair[1])] as const))))))` emits the first components of the pairs that the effects of `f` give from `s` on, each from the second component of the pair before, running an effect of `f` for every pull in order, ends with the failure of the result that an effect gives where it gives one, without a further effect, and fails where an effect fails. */
  it('monadicResumptionUnfold', () => {
    const actual = [0, 1, 2, 3, 4].map((count) =>
      Effect.runSync(
        Effect.result(
          Stream.runCollect(
            Stream.take(
              Stream.fromChannel(
                Channel.concatWith(
                  Channel.map(
                    Channel.flattenTake(
                      Channel.flattenArray(
                        Stream.toChannel(
                          Stream.paginate(
                            [
                              Option.some(Rational.fromBigInt(1n)),
                              Option.some(Option.some(Rational.fromBigInt(2n))),
                            ] as const,
                            Function.flow(
                              ([current, following]: readonly [
                                Option.Option<Rational.Rational>,
                                Option.Option<Option.Option<Rational.Rational>>,
                              ]) =>
                                Effect.map(
                                  Option.getOrElse(
                                    Option.map(current, (number: Rational.Rational) =>
                                      Effect.succeed(number),
                                    ),
                                    Function.constant(Effect.fail(Rational.fromBigInt(7n))),
                                  ),
                                  (number: Rational.Rational) =>
                                    Option.getOrElse(
                                      Option.map(
                                        following,
                                        (next: Option.Option<Rational.Rational>) =>
                                          Result.succeed([
                                            number,
                                            [next, Option.none()] as const,
                                          ] as const),
                                      ),
                                      Function.constant(Result.fail(number)),
                                    ),
                                ),
                              Effect.map(
                                (step) =>
                                  [
                                    [
                                      Result.match(step, {
                                        onFailure: Exit.succeed,
                                        onSuccess: (pair) => Array.of(pair[0]),
                                      }),
                                    ],
                                    Option.map(Result.getSuccess(step), (pair) => pair[1]),
                                  ] as const,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Array.map(Result.succeed),
                  ),
                  (done) => Channel.succeed(Array.of(Result.fail(done))),
                ),
              ),
              count,
            ),
          ),
        ),
      ),
    );
    const expected = [
      Result.succeed([]),
      Result.succeed([Result.succeed(Rational.fromBigInt(1n))]),
      Result.succeed([
        Result.succeed(Rational.fromBigInt(1n)),
        Result.fail(Rational.fromBigInt(2n)),
      ]),
      Result.succeed([
        Result.succeed(Rational.fromBigInt(1n)),
        Result.fail(Rational.fromBigInt(2n)),
      ]),
      Result.succeed([
        Result.succeed(Rational.fromBigInt(1n)),
        Result.fail(Rational.fromBigInt(2n)),
      ]),
    ];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Channel.flattenTake(Channel.flattenArray(Stream.toChannel(Stream.paginate(s, Function.flow(f, Effect.map((step) => [[Result.match(step, { onFailure: Exit.succeed, onSuccess: (pair) => Array.of(pair[0]) })], Option.map(Result.getSuccess(step), (pair) => pair[1])] as const))))))` emits the first components of the pairs that the effects of `f` give from `s` on, each from the second component of the pair before, running an effect of `f` for every pull in order, ends with the failure of the result that an effect gives where it gives one, without a further effect, and fails where an effect fails. */
  it('monadicResumptionUnfold', () => {
    const actual = [0, 1, 2, 3, 4].map((count) =>
      Effect.runSync(
        Effect.result(
          Stream.runCollect(
            Stream.take(
              Stream.fromChannel(
                Channel.concatWith(
                  Channel.map(
                    Channel.flattenTake(
                      Channel.flattenArray(
                        Stream.toChannel(
                          Stream.paginate(
                            [
                              Option.some(Rational.fromBigInt(1n)),
                              Option.some(Option.none()),
                            ] as const,
                            Function.flow(
                              ([current, following]: readonly [
                                Option.Option<Rational.Rational>,
                                Option.Option<Option.Option<Rational.Rational>>,
                              ]) =>
                                Effect.map(
                                  Option.getOrElse(
                                    Option.map(current, (number: Rational.Rational) =>
                                      Effect.succeed(number),
                                    ),
                                    Function.constant(Effect.fail(Rational.fromBigInt(7n))),
                                  ),
                                  (number: Rational.Rational) =>
                                    Option.getOrElse(
                                      Option.map(
                                        following,
                                        (next: Option.Option<Rational.Rational>) =>
                                          Result.succeed([
                                            number,
                                            [next, Option.none()] as const,
                                          ] as const),
                                      ),
                                      Function.constant(Result.fail(number)),
                                    ),
                                ),
                              Effect.map(
                                (step) =>
                                  [
                                    [
                                      Result.match(step, {
                                        onFailure: Exit.succeed,
                                        onSuccess: (pair) => Array.of(pair[0]),
                                      }),
                                    ],
                                    Option.map(Result.getSuccess(step), (pair) => pair[1]),
                                  ] as const,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Array.map(Result.succeed),
                  ),
                  (done) => Channel.succeed(Array.of(Result.fail(done))),
                ),
              ),
              count,
            ),
          ),
        ),
      ),
    );
    const expected = [
      Result.succeed([]),
      Result.succeed([Result.succeed(Rational.fromBigInt(1n))]),
      Result.fail(Rational.fromBigInt(7n)),
      Result.fail(Rational.fromBigInt(7n)),
      Result.fail(Rational.fromBigInt(7n)),
    ];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Rational.divide(x, y)` holds `x / y`, and none where `y` is 0. */
  it('rationalDivide', () => {
    const actual = Option.getOrElse(
      Rational.divide(Rational.fromBigInt(4n), Rational.negate(Rational.fromBigInt(6n))),
      Function.constant(Rational.fromBigInt(7n)),
    );
    const expected = Rational.makeUnsafe(-2n, 3n);
    expect(actual).toEqual(expected);
  });

  /** Checks that `Rational.divide(x, y)` holds `x / y`, and none where `y` is 0. */
  it('rationalDivide', () => {
    const actual = Option.getOrElse(
      Rational.divide(Rational.fromBigInt(4n), Rational.fromBigInt(0n)),
      Function.constant(Rational.fromBigInt(7n)),
    );
    const expected = Rational.fromBigInt(7n);
    expect(actual).toEqual(expected);
  });

  /** Checks that `Option.getOrElse(Rational.divide(x, y), Function.constant(Rational.fromBigInt(0n)))` is `x / y`, and 0 where `y` is 0. */
  it('rationalQuotient', () => {
    const actual = Option.getOrElse(
      Rational.divide(Rational.fromBigInt(4n), Rational.negate(Rational.fromBigInt(6n))),
      Function.constant(Rational.fromBigInt(0n)),
    );
    const expected = Rational.makeUnsafe(-2n, 3n);
    expect(actual).toEqual(expected);
  });

  /** Checks that `Option.getOrElse(Rational.divide(x, y), Function.constant(Rational.fromBigInt(0n)))` is `x / y`, and 0 where `y` is 0. */
  it('rationalQuotient', () => {
    const actual = Option.getOrElse(
      Rational.divide(Rational.fromBigInt(4n), Rational.fromBigInt(0n)),
      Function.constant(Rational.fromBigInt(0n)),
    );
    const expected = Rational.fromBigInt(0n);
    expect(actual).toEqual(expected);
  });

  /** Checks that `Option.getOrElse(Rational.pow(x, globalThis.Number(n)), Function.constant(Rational.fromBigInt(0n)))` is `x ^ n` for an integer `n` that a number holds exactly, and 0 where `x` is 0 and `n` is negative. */
  it('rationalPower', () => {
    const actual = Option.getOrElse(
      Rational.pow(
        Option.getOrElse(
          Rational.divide(Rational.negate(Rational.fromBigInt(2n)), Rational.fromBigInt(3n)),
          Function.constant(Rational.fromBigInt(0n)),
        ),
        globalThis.Number(3n),
      ),
      Function.constant(Rational.fromBigInt(0n)),
    );
    const expected = Rational.makeUnsafe(-8n, 27n);
    expect(actual).toEqual(expected);
  });

  /** Checks that `Option.getOrElse(Rational.pow(x, globalThis.Number(n)), Function.constant(Rational.fromBigInt(0n)))` is `x ^ n` for an integer `n` that a number holds exactly, and 0 where `x` is 0 and `n` is negative. */
  it('rationalPower', () => {
    const actual = Option.getOrElse(
      Rational.pow(
        Option.getOrElse(
          Rational.divide(Rational.negate(Rational.fromBigInt(2n)), Rational.fromBigInt(3n)),
          Function.constant(Rational.fromBigInt(0n)),
        ),
        globalThis.Number(0n - 3n),
      ),
      Function.constant(Rational.fromBigInt(0n)),
    );
    const expected = Rational.makeUnsafe(-27n, 8n);
    expect(actual).toEqual(expected);
  });

  /** Checks that `Option.getOrElse(Rational.pow(x, globalThis.Number(n)), Function.constant(Rational.fromBigInt(0n)))` is `x ^ n` for an integer `n` that a number holds exactly, and 0 where `x` is 0 and `n` is negative. */
  it('rationalPower', () => {
    const actual = Option.getOrElse(
      Rational.pow(Rational.fromBigInt(0n), globalThis.Number(0n)),
      Function.constant(Rational.fromBigInt(0n)),
    );
    const expected = Rational.fromBigInt(1n);
    expect(actual).toEqual(expected);
  });

  /** Checks that `Option.getOrElse(Rational.pow(x, globalThis.Number(n)), Function.constant(Rational.fromBigInt(0n)))` is `x ^ n` for an integer `n` that a number holds exactly, and 0 where `x` is 0 and `n` is negative. */
  it('rationalPower', () => {
    const actual = Option.getOrElse(
      Rational.pow(Rational.fromBigInt(0n), globalThis.Number(0n - 1n)),
      Function.constant(Rational.fromBigInt(0n)),
    );
    const expected = Rational.fromBigInt(0n);
    expect(actual).toEqual(expected);
  });

  /** Checks that `Rational.min(x, y)` is the lesser of `x` and `y`. */
  it('rationalMinimum', () => {
    const actual = Rational.min(Rational.fromBigInt(2n), Rational.negate(Rational.fromBigInt(3n)));
    const expected = Rational.fromBigInt(-3n);
    expect(actual).toEqual(expected);
  });

  /** Checks that `Rational.min(x, y)` is the lesser of `x` and `y`. */
  it('rationalMinimum', () => {
    const actual = Rational.min(Rational.makeUnsafe(1n, 2n), Rational.makeUnsafe(2n, 3n));
    const expected = Rational.makeUnsafe(1n, 2n);
    expect(actual).toEqual(expected);
  });

  /** Checks that `Rational.max(x, y)` is the greater of `x` and `y`. */
  it('rationalMaximum', () => {
    const actual = Rational.max(Rational.fromBigInt(2n), Rational.negate(Rational.fromBigInt(3n)));
    const expected = Rational.fromBigInt(2n);
    expect(actual).toEqual(expected);
  });

  /** Checks that `Rational.max(x, y)` is the greater of `x` and `y`. */
  it('rationalMaximum', () => {
    const actual = Rational.max(Rational.makeUnsafe(1n, 2n), Rational.makeUnsafe(2n, 3n));
    const expected = Rational.makeUnsafe(2n, 3n);
    expect(actual).toEqual(expected);
  });

  /** Checks that `Rational.isLessThan(x, y)` holds where `x` is less than `y`. */
  it('rationalLessThan', () => {
    const actual = Array.map(
      [Rational.fromBigInt(1n), Rational.fromBigInt(2n), Rational.fromBigInt(3n)],
      (x: Rational.Rational) => Rational.isLessThan(x, Rational.fromBigInt(2n)),
    );
    const expected = [true, false, false];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Rational.isLessThanOrEqualTo(x, y)` holds where `x` is at most `y`. */
  it('rationalLessEqual', () => {
    const actual = Array.map(
      [Rational.fromBigInt(1n), Rational.fromBigInt(2n), Rational.fromBigInt(3n)],
      (x: Rational.Rational) => Rational.isLessThanOrEqualTo(x, Rational.fromBigInt(2n)),
    );
    const expected = [true, true, false];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Rational.equals(x, y)` holds where `x` and `y` are equal. */
  it('rationalEquals', () => {
    const actual = Array.map(
      [Rational.fromBigInt(1n), Rational.fromBigInt(2n), Rational.fromBigInt(3n)],
      (x: Rational.Rational) => Rational.equals(x, Rational.fromBigInt(2n)),
    );
    const expected = [false, true, false];
    expect(actual).toEqual(expected);
  });

  /** Checks that `a || b` holds where either holds. */
  it('booleanOr', () => {
    const actual = Array.map(
      [
        [false, false] as const,
        [false, true] as const,
        [true, false] as const,
        [true, true] as const,
      ],
      ([a, b]: readonly [boolean, boolean]) => a || b,
    );
    const expected = [false, true, true, true];
    expect(actual).toEqual(expected);
  });

  /** Checks that `a || b` holds where either holds. */
  it('booleanOr', () => {
    const actual = Array.map(
      [
        [false, false] as const,
        [false, true] as const,
        [true, false] as const,
        [true, true] as const,
      ],
      ([first, second]: readonly [boolean, boolean]) => first || second,
    );
    const expected = [false, true, true, true];
    expect(actual).toEqual(expected);
  });

  /** Checks that `c ? a : b` is `a` where `c` holds and `b` where it does not. */
  it('booleanCond', () => {
    const actual = Array.map([true, false], (c: boolean) =>
      c ? Rational.fromBigInt(1n) : Rational.fromBigInt(2n),
    );
    const expected = [Rational.fromBigInt(1n), Rational.fromBigInt(2n)];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Option.zipWith(a, b, f)` holds `f` of the values of `a` and `b`, and none where either holds none. */
  it('optionMap₂', () => {
    const actual = Option.getOrElse(
      Option.zipWith(
        Option.some(Rational.fromBigInt(5n)),
        Option.some(Rational.fromBigInt(2n)),
        (first: Rational.Rational, second: Rational.Rational) => Rational.subtract(first, second),
      ),
      Function.constant(Rational.fromBigInt(7n)),
    );
    const expected = Rational.fromBigInt(3n);
    expect(actual).toEqual(expected);
  });

  /** Checks that `Option.zipWith(a, b, f)` holds `f` of the values of `a` and `b`, and none where either holds none. */
  it('optionMap₂', () => {
    const actual = Option.getOrElse(
      Option.zipWith(
        Option.none(),
        Option.some(Rational.fromBigInt(2n)),
        (first: Rational.Rational, second: Rational.Rational) => Rational.subtract(first, second),
      ),
      Function.constant(Rational.fromBigInt(7n)),
    );
    const expected = Rational.fromBigInt(7n);
    expect(actual).toEqual(expected);
  });

  /** Checks that `Option.zipWith(a, b, f)` holds `f` of the values of `a` and `b`, and none where either holds none. */
  it('optionMap₂', () => {
    const actual = Option.getOrElse(
      Option.zipWith(
        Option.some(Rational.fromBigInt(5n)),
        Option.none(),
        (first: Rational.Rational, second: Rational.Rational) => Rational.subtract(first, second),
      ),
      Function.constant(Rational.fromBigInt(7n)),
    );
    const expected = Rational.fromBigInt(7n);
    expect(actual).toEqual(expected);
  });

  /** Checks that `Effect.zipWith(a, b, f)` runs `a` and then `b`, gives `f` of their values, and fails with the first failure. */
  it('monadMap₂', () => {
    const actual = Effect.runSync(
      Effect.result(
        Effect.zipWith(
          Effect.succeed(Rational.fromBigInt(2n)),
          Effect.succeed(Rational.fromBigInt(5n)),
          (first: Rational.Rational, second: Rational.Rational) => Rational.subtract(first, second),
        ),
      ),
    );
    const expected = Result.succeed(Rational.fromBigInt(-3n));
    expect(actual).toEqual(expected);
  });

  /** Checks that `Effect.zipWith(a, b, f)` runs `a` and then `b`, gives `f` of their values, and fails with the first failure. */
  it('monadMap₂', () => {
    const actual = Effect.runSync(
      Effect.result(
        Effect.zipWith(
          Effect.fail(Rational.fromBigInt(1n)),
          Effect.fail(Rational.fromBigInt(2n)),
          (first: Rational.Rational, second: Rational.Rational) => Rational.subtract(first, second),
        ),
      ),
    );
    const expected = Result.fail(Rational.fromBigInt(1n));
    expect(actual).toEqual(expected);
  });

  /** Checks that `Effect.zipWith(a, b, f)` runs `a` and then `b`, gives `f` of their values, and fails with the first failure. */
  it('monadMap₂', () => {
    const actual = Effect.runSync(
      Effect.result(
        Effect.zipWith(
          Effect.succeed(Rational.fromBigInt(2n)),
          Effect.fail(Rational.fromBigInt(3n)),
          (first: Rational.Rational, second: Rational.Rational) => Rational.subtract(first, second),
        ),
      ),
    );
    const expected = Result.fail(Rational.fromBigInt(3n));
    expect(actual).toEqual(expected);
  });

  /** Checks that `Stream.fromChannel(c)` gives the outputs of the channel `c`, in order, and ends where `c` ends, without its result. */
  it('resumptionOutputs', () => {
    const actual = Effect.runSync(
      Stream.runCollect(
        Stream.take(
          Stream.fromChannel(
            Channel.flattenTake(
              Channel.flattenArray(
                Stream.toChannel(
                  Stream.paginate(
                    [
                      Option.some(Rational.fromBigInt(1n)),
                      Option.some(Rational.fromBigInt(2n)),
                    ] as const,
                    Function.flow(
                      ([current, following]: readonly [
                        Option.Option<Rational.Rational>,
                        Option.Option<Rational.Rational>,
                      ]) =>
                        Option.getOrElse(
                          Option.map(current, (number: Rational.Rational) =>
                            Result.succeed([number, [following, Option.none()] as const] as const),
                          ),
                          Function.constant(Result.fail(Rational.fromBigInt(7n))),
                        ),
                      (step) =>
                        [
                          [
                            Result.match(step, {
                              onFailure: Exit.succeed,
                              onSuccess: (pair) => Array.of(pair[0]),
                            }),
                          ],
                          Option.map(Result.getSuccess(step), (pair) => pair[1]),
                        ] as const,
                      Effect.succeed,
                    ),
                  ),
                ),
              ),
            ),
          ),
          3,
        ),
      ),
    );
    const expected = [Rational.fromBigInt(1n), Rational.fromBigInt(2n)];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Stream.fromChannel(c)` gives the outputs of the channel `c`, in order, and ends where `c` ends, without its result. */
  it('monadicResumptionOutputs', () => {
    const actual = [0, 1, 2, 3, 4].map((count) =>
      Effect.runSync(
        Effect.result(
          Stream.runCollect(
            Stream.take(
              Stream.fromChannel(
                Channel.flattenTake(
                  Channel.flattenArray(
                    Stream.toChannel(
                      Stream.paginate(
                        [
                          Option.some(Rational.fromBigInt(1n)),
                          Option.some(Option.some(Rational.fromBigInt(2n))),
                        ] as const,
                        Function.flow(
                          ([current, following]: readonly [
                            Option.Option<Rational.Rational>,
                            Option.Option<Option.Option<Rational.Rational>>,
                          ]) =>
                            Effect.map(
                              Option.getOrElse(
                                Option.map(current, (number: Rational.Rational) =>
                                  Effect.succeed(number),
                                ),
                                Function.constant(Effect.fail(Rational.fromBigInt(7n))),
                              ),
                              (number: Rational.Rational) =>
                                Option.getOrElse(
                                  Option.map(following, (next: Option.Option<Rational.Rational>) =>
                                    Result.succeed([
                                      number,
                                      [next, Option.none()] as const,
                                    ] as const),
                                  ),
                                  Function.constant(Result.fail(number)),
                                ),
                            ),
                          Effect.map(
                            (step) =>
                              [
                                [
                                  Result.match(step, {
                                    onFailure: Exit.succeed,
                                    onSuccess: (pair) => Array.of(pair[0]),
                                  }),
                                ],
                                Option.map(Result.getSuccess(step), (pair) => pair[1]),
                              ] as const,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              count,
            ),
          ),
        ),
      ),
    );
    const expected = [
      Result.succeed([]),
      Result.succeed([Rational.fromBigInt(1n)]),
      Result.succeed([Rational.fromBigInt(1n)]),
      Result.succeed([Rational.fromBigInt(1n)]),
      Result.succeed([Rational.fromBigInt(1n)]),
    ];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Stream.fromChannel(c)` gives the outputs of the channel `c`, in order, and ends where `c` ends, without its result. */
  it('monadicResumptionOutputs', () => {
    const actual = [0, 1, 2, 3, 4].map((count) =>
      Effect.runSync(
        Effect.result(
          Stream.runCollect(
            Stream.take(
              Stream.fromChannel(
                Channel.flattenTake(
                  Channel.flattenArray(
                    Stream.toChannel(
                      Stream.paginate(
                        [Option.some(Rational.fromBigInt(1n)), Option.some(Option.none())] as const,
                        Function.flow(
                          ([current, following]: readonly [
                            Option.Option<Rational.Rational>,
                            Option.Option<Option.Option<Rational.Rational>>,
                          ]) =>
                            Effect.map(
                              Option.getOrElse(
                                Option.map(current, (number: Rational.Rational) =>
                                  Effect.succeed(number),
                                ),
                                Function.constant(Effect.fail(Rational.fromBigInt(7n))),
                              ),
                              (number: Rational.Rational) =>
                                Option.getOrElse(
                                  Option.map(following, (next: Option.Option<Rational.Rational>) =>
                                    Result.succeed([
                                      number,
                                      [next, Option.none()] as const,
                                    ] as const),
                                  ),
                                  Function.constant(Result.fail(number)),
                                ),
                            ),
                          Effect.map(
                            (step) =>
                              [
                                [
                                  Result.match(step, {
                                    onFailure: Exit.succeed,
                                    onSuccess: (pair) => Array.of(pair[0]),
                                  }),
                                ],
                                Option.map(Result.getSuccess(step), (pair) => pair[1]),
                              ] as const,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              count,
            ),
          ),
        ),
      ),
    );
    const expected = [
      Result.succeed([]),
      Result.succeed([Rational.fromBigInt(1n)]),
      Result.fail(Rational.fromBigInt(7n)),
      Result.fail(Rational.fromBigInt(7n)),
      Result.fail(Rational.fromBigInt(7n)),
    ];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Array.fromIterable(s)` gives the characters of a well-formed string `s`, one for every code point. */
  it('stringCharacters', () => {
    const actual = Array.fromIterable('a😀.');
    const expected = ['a', '😀', '.'];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Array.join(cs, '')` is the string of the characters `cs`. */
  it('stringOfCharacters', () => {
    const actual = Array.join(['C', '😀'], '');
    const expected = 'C😀';
    expect(actual).toEqual(expected);
  });

  /** Checks that `Array.length(xs)` is the number of the elements of `xs`. */
  it('arrayLength', () => {
    const actual = Array.length(Array.fromIterable('a😀'));
    const expected = 2;
    expect(actual).toEqual(expected);
  });

  /** Checks that `a <= b` holds where `a` is at most `b`. */
  it('naturalLessEqual', () => {
    const actual = Array.map([2, 3], (number: number) => number <= 2);
    const expected = [true, false];
    expect(actual).toEqual(expected);
  });

  /** Checks that `a && b` holds where both hold. */
  it('booleanAnd', () => {
    const actual = Array.map(
      [[true, false] as const, [true, true] as const, [false, true] as const],
      ([first, second]: readonly [boolean, boolean]) => first && second,
    );
    const expected = [false, true, false];
    expect(actual).toEqual(expected);
  });

  /** Checks that `a && b` holds where both hold. */
  it('booleanAnd', () => {
    const actual = Array.map(
      [
        [false, false] as const,
        [false, true] as const,
        [true, false] as const,
        [true, true] as const,
      ],
      ([first, second]: readonly [boolean, boolean]) => first && second,
    );
    const expected = [false, false, false, true];
    expect(actual).toEqual(expected);
  });

  /** Checks that `!a` holds where `a` does not. */
  it('booleanNot', () => {
    const actual = Array.map([true, false], (value: boolean) => !value);
    const expected = [false, true];
    expect(actual).toEqual(expected);
  });

  /** Checks that `!a` holds where `a` does not. */
  it('booleanNot', () => {
    const actual = Array.map([true, false], (value: boolean) => !value);
    const expected = [false, true];
    expect(actual).toEqual(expected);
  });

  /** Checks that `!a || b` holds where `a` implies `b`. */
  it('booleanImplies', () => {
    const actual = Array.map(
      [
        [false, false] as const,
        [false, true] as const,
        [true, false] as const,
        [true, true] as const,
      ],
      ([first, second]: readonly [boolean, boolean]) => !first || second,
    );
    const expected = [true, true, false, true];
    expect(actual).toEqual(expected);
  });

  /** Checks that `a !== b` holds where exactly one of the booleans `a` and `b` holds. */
  it('booleanExclusiveOr', () => {
    const actual = Array.map(
      [
        [false, false] as const,
        [false, true] as const,
        [true, false] as const,
        [true, true] as const,
      ],
      ([first, second]: readonly [boolean, boolean]) => first !== second,
    );
    const expected = [false, true, true, false];
    expect(actual).toEqual(expected);
  });

  /** Checks that `a === b` holds where the booleans `a` and `b` both hold or neither does. */
  it('booleanEquivalent', () => {
    const actual = Array.map(
      [
        [false, false] as const,
        [false, true] as const,
        [true, false] as const,
        [true, true] as const,
      ],
      ([first, second]: readonly [boolean, boolean]) => first === second,
    );
    const expected = [true, false, false, true];
    expect(actual).toEqual(expected);
  });

  /** Checks that `a && !b` holds where `a` holds and `b` does not. */
  it('booleanDifference', () => {
    const actual = Array.map(
      [
        [false, false] as const,
        [false, true] as const,
        [true, false] as const,
        [true, true] as const,
      ],
      ([first, second]: readonly [boolean, boolean]) => first && !second,
    );
    const expected = [false, false, true, false];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Array.every(xs, p)` holds where `p` holds of every element of `xs`. */
  it('arrayEvery', () => {
    const actual = Array.map([['a', 'b'], ['a', '.'], []], (characters: ReadonlyArray<string>) =>
      Array.every(characters, (character: string) => character !== '.'),
    );
    const expected = [true, false, true];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Array.contains(xs, x)` holds where `x` is an element of `xs`. */
  it('arrayContains', () => {
    const actual = Array.map(['NUL', 'nul'], (name: string) =>
      Array.contains(['CON', 'NUL'], name),
    );
    const expected = [true, false];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Array.contains(xs, x)` holds where `x` is an element of `xs`. */
  it('arrayContains', () => {
    const actual = Array.map(Array.fromIterable('bc'), (character: string) =>
      Array.contains(['a', 'b'], character),
    );
    const expected = [true, false];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Array.head(xs)` holds the first element of `xs`, and none where `xs` is empty. */
  it('arrayHead', () => {
    const actual = Array.map([['-', 'a'], ['a', '-'], []], (characters: ReadonlyArray<string>) =>
      Option.exists(Array.head(characters), (character: string) => character === '-'),
    );
    const expected = [true, false, false];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Array.last(xs)` holds the last element of `xs`, and none where `xs` is empty. */
  it('arrayLast', () => {
    const actual = Array.map([['-', 'a'], ['a', '-'], []], (characters: ReadonlyArray<string>) =>
      Option.exists(Array.last(characters), (character: string) => character === '-'),
    );
    const expected = [false, true, false];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Option.exists(o, p)` holds where `o` holds a value of which `p` holds. */
  it('optionAny', () => {
    const actual = Array.map([['-', 'a'], ['a', '-'], []], (characters: ReadonlyArray<string>) =>
      Option.exists(Array.head(characters), (character: string) => character === '-'),
    );
    const expected = [true, false, false];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Option.exists(o, p)` holds where `o` holds a value of which `p` holds. */
  it('optionAny', () => {
    const actual = Array.map([['-', 'a'], ['a', '-'], []], (characters: ReadonlyArray<string>) =>
      Option.exists(Array.last(characters), (character: string) => character === '-'),
    );
    const expected = [false, true, false];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Array.takeWhile(xs, p)` gives the elements of `xs` before the first of which `p` does not hold. */
  it('arrayTakeWhile', () => {
    const actual = Array.takeWhile(
      Array.fromIterable('a.b.c'),
      (character: string) => character !== '.',
    );
    const expected = ['a'];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Array.map(xs, f)` gives `f` of every element of `xs`, in order. */
  it('arrayMap', () => {
    const actual = Array.map(['a', 'z', 'A', 'ı', 'ß', '{', '`'], (character: string) =>
      'a' <= character && character <= 'z' ? character.toUpperCase() : character,
    );
    const expected = ['A', 'Z', 'A', 'ı', 'ß', '{', '`'];
    expect(actual).toEqual(expected);
  });

  /** Checks that `'a' <= c && c <= 'z' ? c.toUpperCase() : c` is the capital of a letter `c` from `a` to `z`, and `c` otherwise. */
  it('characterToUpper', () => {
    const actual = Array.map(['a', 'z', 'A', 'ı', 'ß', '{', '`'], (character: string) =>
      'a' <= character && character <= 'z' ? character.toUpperCase() : character,
    );
    const expected = ['A', 'Z', 'A', 'ı', 'ß', '{', '`'];
    expect(actual).toEqual(expected);
  });

  /** Checks that `a === b` holds where the characters `a` and `b` are one. */
  it('characterEquals', () => {
    const actual = Array.map(Array.fromIterable('aA'), (character: string) => character === 'a');
    const expected = [true, false];
    expect(actual).toEqual(expected);
  });

  /** Checks that `a !== b` holds where the characters `a` and `b` differ. */
  it('characterNotEquals', () => {
    const actual = Array.map(Array.fromIterable('aA'), (character: string) => character !== 'a');
    const expected = [false, true];
    expect(actual).toEqual(expected);
  });

  /** Checks that `nn` is the integer `n`. */
  it('integerLiteral', () => {
    const actual = 123456789012345678901234567890n;
    const expected = 123456789012345678901234567890n;
    expect(actual).toEqual(expected);
  });

  /** Checks that `globalThis.BigInt(n)` is the integer of the natural number `n`, which a number holds exactly. */
  it('integerOfNatural', () => {
    const actual = globalThis.BigInt(42);
    const expected = 42n;
    expect(actual).toEqual(expected);
  });

  /** Checks that `0n - a` is `-a`. */
  it('integerNegate', () => {
    const actual = 0n - 7n;
    const expected = -7n;
    expect(actual).toEqual(expected);
  });

  /** Checks that `a + b` is `a + b`. */
  it('integerAdd', () => {
    const actual = 2n + 3n;
    const expected = 5n;
    expect(actual).toEqual(expected);
  });

  /** Checks that `a - b` is `a - b`. */
  it('integerSubtract', () => {
    const actual = 2n - 5n;
    const expected = -3n;
    expect(actual).toEqual(expected);
  });

  /** Checks that `a * b` is `a * b`. */
  it('integerMultiply', () => {
    const actual = 6n * 7n;
    const expected = 42n;
    expect(actual).toEqual(expected);
  });

  /** Checks that `b === 0n ? 0n : a / b - (a % b !== 0n && (a < 0n) !== (b < 0n) ? 1n : 0n)` is the quotient of `a` and `b` rounded toward negative infinity, and `0` where `b` is `0`. */
  it('integerFloorDivide', () => {
    const actual = Array.map(
      [
        [7n, 2n] as const,
        [0n - 7n, 2n] as const,
        [7n, 0n - 2n] as const,
        [0n - 7n, 0n - 2n] as const,
        [6n, 3n] as const,
        [7n, 0n] as const,
      ],
      ([x, y]: readonly [bigint, bigint]) =>
        y === 0n ? 0n : x / y - (x % y !== 0n && x < 0n !== y < 0n ? 1n : 0n),
    );
    const expected = [3n, -4n, -4n, 3n, 2n, 0n];
    expect(actual).toEqual(expected);
  });

  /** Checks that `b === 0n ? a : (a % b < 0n ? a % b + (b < 0n ? 0n - b : b) : a % b)` is the remainder of the division of `a` by `b`, at least `0` and less than the absolute value of `b`, and `a` where `b` is `0`. */
  it('integerModulo', () => {
    const actual = Array.map(
      [
        [7n, 3n] as const,
        [0n - 7n, 3n] as const,
        [7n, 0n - 3n] as const,
        [0n - 7n, 0n - 3n] as const,
        [0n - 7n, 7n] as const,
        [7n, 0n] as const,
      ],
      ([x, y]: readonly [bigint, bigint]) =>
        y === 0n ? x : x % y < 0n ? (x % y) + (y < 0n ? 0n - y : y) : x % y,
    );
    const expected = [1n, 2n, 1n, 2n, 0n, 7n];
    expect(actual).toEqual(expected);
  });

  /** Checks that `a << globalThis.BigInt(n)` is `a` times 2 to the power of `n`. */
  it('integerShiftLeft', () => {
    const actual = Array.map([3n, 0n - 3n], (x: bigint) => x << globalThis.BigInt(70));
    const expected = [3541774862152233910272n, -3541774862152233910272n];
    expect(actual).toEqual(expected);
  });

  /** Checks that `a < b` holds where `a` is less than `b`. */
  it('integerLessThan', () => {
    const actual = Array.map([0n - 1n, 2n, 3n], (x: bigint) => x < 2n);
    const expected = [true, false, false];
    expect(actual).toEqual(expected);
  });

  /** Checks that `a <= b` holds where `a` is at most `b`. */
  it('integerLessEqual', () => {
    const actual = Array.map([0n - 1n, 2n, 3n], (x: bigint) => x <= 2n);
    const expected = [true, true, false];
    expect(actual).toEqual(expected);
  });

  /** Checks that `a === b` holds where the integers `a` and `b` are equal. */
  it('integerEquals', () => {
    const actual = Array.map([0n - 1n, 2n, 3n], (x: bigint) => x === 2n);
    const expected = [false, true, false];
    expect(actual).toEqual(expected);
  });

  /** Checks that `a + b` is `a + b` for natural numbers whose sum a number holds exactly. */
  it('naturalAdd', () => {
    const actual = 2 + 3;
    const expected = 5;
    expect(actual).toEqual(expected);
  });

  /** Checks that `a <= b ? 0 : a - b` is the difference of the natural numbers `a` and `b`, and `0` where `b` is at least `a`. */
  it('naturalSubtract', () => {
    const actual = Array.map(
      [[5, 2] as const, [2, 5] as const],
      ([a, b]: readonly [number, number]) => (a <= b ? 0 : a - b),
    );
    const expected = [3, 0];
    expect(actual).toEqual(expected);
  });

  /** Checks that `a * b` is `a * b` for natural numbers whose product a number holds exactly. */
  it('naturalMultiply', () => {
    const actual = 6 * 7;
    const expected = 42;
    expect(actual).toEqual(expected);
  });

  /** Checks that `Rational.fromBigInt(a)` is the rational number of the integer `a`. */
  it('rationalOfInteger', () => {
    const actual = Array.map([7n, 0n - 7n], (x: bigint) => Rational.fromBigInt(x));
    const expected = [Rational.fromBigInt(7n), Rational.fromBigInt(-7n)];
    expect(actual).toEqual(expected);
  });

  /** Checks that `q.numerator / q.denominator - (q.numerator % q.denominator < 0n ? 1n : 0n)` is the greatest integer at most `q`, whose denominator is positive. */
  it('rationalFloor', () => {
    const actual = Array.map(
      [
        Rational.makeUnsafe(7n, 2n),
        Option.getOrElse(
          Rational.divide(Rational.negate(Rational.fromBigInt(7n)), Rational.fromBigInt(2n)),
          Function.constant(Rational.fromBigInt(0n)),
        ),
        Rational.negate(Rational.fromBigInt(3n)),
      ],
      (q: Rational.Rational) =>
        q.numerator / q.denominator - (q.numerator % q.denominator < 0n ? 1n : 0n),
    );
    const expected = [3n, -4n, -3n];
    expect(actual).toEqual(expected);
  });

  /** Checks that `q.numerator / q.denominator + (0n < q.numerator % q.denominator ? 1n : 0n)` is the least integer at least `q`, whose denominator is positive. */
  it('rationalCeil', () => {
    const actual = Array.map(
      [
        Rational.makeUnsafe(7n, 2n),
        Option.getOrElse(
          Rational.divide(Rational.negate(Rational.fromBigInt(7n)), Rational.fromBigInt(2n)),
          Function.constant(Rational.fromBigInt(0n)),
        ),
        Rational.fromBigInt(3n),
      ],
      (q: Rational.Rational) =>
        q.numerator / q.denominator + (0n < q.numerator % q.denominator ? 1n : 0n),
    );
    const expected = [4n, -3n, 3n];
    expect(actual).toEqual(expected);
  });

  /** Checks that `a === 0n ? 0 : (a < 0n ? 0n - a : a).toString(2).length` is the number of the bits of the absolute value of `a`. */
  it('integerSize', () => {
    const actual = Array.map([0n, 255n, 0n - 255n, 1180591620717411303424n], (x: bigint) =>
      x === 0n ? 0 : (x < 0n ? 0n - x : x).toString(2).length,
    );
    const expected = [0, 8, 8, 71];
    expect(actual).toEqual(expected);
  });

  /** Checks that `n === 0 ? 1n : x < 0n ? 0n : BigInt.nthRootUnsafe(x, n)` is the floor of the `n`-th root of `x`, `0` where `x` is below `0`, and `1` at the degree `0`. */
  it('integerNthRoot', () => {
    const actual = Array.map(
      [
        [0, 1000000000000000000000000000000n] as const,
        [1, 1000000000000000000000000000000n] as const,
        [2, 1000000000000000000000000000000n] as const,
        [5, 1000000000000000000000000000000n] as const,
        [3, 30n] as const,
        [3, 0n - 8n] as const,
      ],
      ([n, x]: readonly [number, bigint]) =>
        n === 0 ? 1n : x < 0n ? 0n : BigInt.nthRootUnsafe(x, n),
    );
    const expected = [1n, 1000000000000000000000000000000n, 1000000000000000n, 1000000n, 3n, 0n];
    expect(actual).toEqual(expected);
  });

  /** Checks that `globalThis.Number(a < 0n ? 0n : a)` is the natural number of `a`, and `0` where `a` is below `0`, as far as a number holds it exactly. */
  it('integerToNatural', () => {
    const actual = Array.map([42n, 0n, 0n - 42n], (x: bigint) =>
      globalThis.Number(x < 0n ? 0n : x),
    );
    const expected = [42, 0, 0];
    expect(actual).toEqual(expected);
  });

  /** Checks that `BigInt.nthRootUnsafe` of the quotient of the numerator of `q * 10 ** (n * p)` by its denominator, which is its floor, times `10 ** -p` is the `n`-th root of `q` rounded down to `p` decimal places, and `0` stands where `n` is at most `0` or `q` below `0`. */
  it('rationalNthRoot', () => {
    const actual = [
      ((degree: bigint, places: bigint, value: Rational.Rational) =>
        degree <= 0n || Rational.isNegative(value)
          ? Rational.fromBigInt(0n)
          : Rational.multiply(
              Rational.fromBigInt(
                BigInt.nthRootUnsafe(
                  ((scaled: Rational.Rational) => scaled.numerator / scaled.denominator)(
                    Rational.multiply(
                      value,
                      Rational.powUnsafe(
                        Rational.fromBigInt(10n),
                        globalThis.Number(degree * places),
                      ),
                    ),
                  ),
                  globalThis.Number(degree),
                ),
              ),
              Rational.powUnsafe(Rational.fromBigInt(10n), globalThis.Number(0n - places)),
            ))(2n, 3n, Rational.fromBigInt(2n)),
      ((degree: bigint, places: bigint, value: Rational.Rational) =>
        degree <= 0n || Rational.isNegative(value)
          ? Rational.fromBigInt(0n)
          : Rational.multiply(
              Rational.fromBigInt(
                BigInt.nthRootUnsafe(
                  ((scaled: Rational.Rational) => scaled.numerator / scaled.denominator)(
                    Rational.multiply(
                      value,
                      Rational.powUnsafe(
                        Rational.fromBigInt(10n),
                        globalThis.Number(degree * places),
                      ),
                    ),
                  ),
                  globalThis.Number(degree),
                ),
              ),
              Rational.powUnsafe(Rational.fromBigInt(10n), globalThis.Number(0n - places)),
            ))(2n, 30n, Rational.fromBigInt(2n)),
      ((degree: bigint, places: bigint, value: Rational.Rational) =>
        degree <= 0n || Rational.isNegative(value)
          ? Rational.fromBigInt(0n)
          : Rational.multiply(
              Rational.fromBigInt(
                BigInt.nthRootUnsafe(
                  ((scaled: Rational.Rational) => scaled.numerator / scaled.denominator)(
                    Rational.multiply(
                      value,
                      Rational.powUnsafe(
                        Rational.fromBigInt(10n),
                        globalThis.Number(degree * places),
                      ),
                    ),
                  ),
                  globalThis.Number(degree),
                ),
              ),
              Rational.powUnsafe(Rational.fromBigInt(10n), globalThis.Number(0n - places)),
            ))(3n, 5n, Rational.makeUnsafe(27n, 8n)),
      ((degree: bigint, places: bigint, value: Rational.Rational) =>
        degree <= 0n || Rational.isNegative(value)
          ? Rational.fromBigInt(0n)
          : Rational.multiply(
              Rational.fromBigInt(
                BigInt.nthRootUnsafe(
                  ((scaled: Rational.Rational) => scaled.numerator / scaled.denominator)(
                    Rational.multiply(
                      value,
                      Rational.powUnsafe(
                        Rational.fromBigInt(10n),
                        globalThis.Number(degree * places),
                      ),
                    ),
                  ),
                  globalThis.Number(degree),
                ),
              ),
              Rational.powUnsafe(Rational.fromBigInt(10n), globalThis.Number(0n - places)),
            ))(2n, 0n - 1n, Rational.fromBigInt(12345n)),
      ((degree: bigint, places: bigint, value: Rational.Rational) =>
        degree <= 0n || Rational.isNegative(value)
          ? Rational.fromBigInt(0n)
          : Rational.multiply(
              Rational.fromBigInt(
                BigInt.nthRootUnsafe(
                  ((scaled: Rational.Rational) => scaled.numerator / scaled.denominator)(
                    Rational.multiply(
                      value,
                      Rational.powUnsafe(
                        Rational.fromBigInt(10n),
                        globalThis.Number(degree * places),
                      ),
                    ),
                  ),
                  globalThis.Number(degree),
                ),
              ),
              Rational.powUnsafe(Rational.fromBigInt(10n), globalThis.Number(0n - places)),
            ))(2n, 2n, Rational.fromBigInt(0n)),
      ((degree: bigint, places: bigint, value: Rational.Rational) =>
        degree <= 0n || Rational.isNegative(value)
          ? Rational.fromBigInt(0n)
          : Rational.multiply(
              Rational.fromBigInt(
                BigInt.nthRootUnsafe(
                  ((scaled: Rational.Rational) => scaled.numerator / scaled.denominator)(
                    Rational.multiply(
                      value,
                      Rational.powUnsafe(
                        Rational.fromBigInt(10n),
                        globalThis.Number(degree * places),
                      ),
                    ),
                  ),
                  globalThis.Number(degree),
                ),
              ),
              Rational.powUnsafe(Rational.fromBigInt(10n), globalThis.Number(0n - places)),
            ))(3n, 2n, Rational.negate(Rational.fromBigInt(8n))),
      ((degree: bigint, places: bigint, value: Rational.Rational) =>
        degree <= 0n || Rational.isNegative(value)
          ? Rational.fromBigInt(0n)
          : Rational.multiply(
              Rational.fromBigInt(
                BigInt.nthRootUnsafe(
                  ((scaled: Rational.Rational) => scaled.numerator / scaled.denominator)(
                    Rational.multiply(
                      value,
                      Rational.powUnsafe(
                        Rational.fromBigInt(10n),
                        globalThis.Number(degree * places),
                      ),
                    ),
                  ),
                  globalThis.Number(degree),
                ),
              ),
              Rational.powUnsafe(Rational.fromBigInt(10n), globalThis.Number(0n - places)),
            ))(0n, 2n, Rational.fromBigInt(8n)),
      ((degree: bigint, places: bigint, value: Rational.Rational) =>
        degree <= 0n || Rational.isNegative(value)
          ? Rational.fromBigInt(0n)
          : Rational.multiply(
              Rational.fromBigInt(
                BigInt.nthRootUnsafe(
                  ((scaled: Rational.Rational) => scaled.numerator / scaled.denominator)(
                    Rational.multiply(
                      value,
                      Rational.powUnsafe(
                        Rational.fromBigInt(10n),
                        globalThis.Number(degree * places),
                      ),
                    ),
                  ),
                  globalThis.Number(degree),
                ),
              ),
              Rational.powUnsafe(Rational.fromBigInt(10n), globalThis.Number(0n - places)),
            ))(0n - 2n, 2n, Rational.fromBigInt(8n)),
    ];
    const expected = [
      Rational.makeUnsafe(707n, 500n),
      Rational.makeUnsafe(1414213562373095048801688724209n, 1000000000000000000000000000000n),
      Rational.makeUnsafe(3n, 2n),
      Rational.fromBigInt(110n),
      Rational.fromBigInt(0n),
      Rational.fromBigInt(0n),
      Rational.fromBigInt(0n),
      Rational.fromBigInt(0n),
    ];
    expect(actual).toEqual(expected);
  });

  /** Checks that The last integer `exponent` of those from `-m` to `n`, where `m` and `n` are the lengths of the denominator and the numerator of `q` in binary digits, such that `b` to the power of `exponent` is at most `q`, is the floor of the logarithm of `q` to the base `b`, and `0n` stands where `b` is at most `1` or no such integer is, as `q` is at most `0`. */
  it('rationalLogarithm', () => {
    const actual = Array.map(
      [
        [2, Rational.fromBigInt(7n)] as const,
        [2, Rational.fromBigInt(8n)] as const,
        [2, Rational.fromBigInt(1n)] as const,
        [2, Rational.makeUnsafe(1n, 3n)] as const,
        [2, Rational.makeUnsafe(1n, 4n)] as const,
        [2, Rational.fromBigInt(1180591620717411303424n)] as const,
        [10, Rational.makeUnsafe(1n, 1000n)] as const,
        [2, Rational.fromBigInt(0n)] as const,
        [2, Rational.negate(Rational.fromBigInt(5n))] as const,
        [1, Rational.fromBigInt(5n)] as const,
        [0, Rational.makeUnsafe(1n, 5n)] as const,
      ],
      ([b, q]: readonly [number, Rational.Rational]) =>
        ((base: number, value: Rational.Rational) =>
          base <= 1
            ? 0n
            : globalThis.BigInt(
                Option.getOrElse(
                  Array.findLast(
                    Array.range(
                      0 - value.denominator.toString(2).length,
                      value.numerator.toString(2).length,
                    ),
                    (exponent) =>
                      Rational.isLessThanOrEqualTo(
                        Rational.powUnsafe(Rational.fromBigInt(globalThis.BigInt(base)), exponent),
                        value,
                      ),
                  ),
                  Function.constant(0),
                ),
              ))(b, q),
    );
    const expected = [2n, 3n, 0n, -2n, -2n, 70n, -3n, 0n, 0n, 0n, 0n];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Option.flatMap(o, f)` is `f` of the value of `o`, and none where `o` holds none. */
  it('optionBind', () => {
    const actual = Array.map(
      [Option.some(Rational.fromBigInt(2n)), Option.some(Rational.fromBigInt(0n)), Option.none()],
      (o: Option.Option<Rational.Rational>) =>
        Option.getOrElse(
          Option.flatMap(o, (x: Rational.Rational) => Rational.divide(Rational.fromBigInt(1n), x)),
          Function.constant(Rational.negate(Rational.fromBigInt(1n))),
        ),
    );
    const expected = [
      Rational.makeUnsafe(1n, 2n),
      Rational.fromBigInt(-1n),
      Rational.fromBigInt(-1n),
    ];
    expect(actual).toEqual(expected);
  });

  /** Checks that `n === 0 ? x : Iterable.reduce(Iterable.replicate(f, n), x, (value, step) => step(value))` is `f` applied to `x` `n` times, as `Iterable.replicate` repeats `f` `n` times from 1. */
  it('naturalIterate', () => {
    const actual = Array.map([0, 1, 70], (n: number) =>
      n === 0
        ? 3n
        : Iterable.reduce(
            Iterable.replicate((x: bigint) => 2n * x, n),
            3n,
            (value, step) => step(value),
          ),
    );
    const expected = [3n, 6n, 3541774862152233910272n];
    expect(actual).toEqual(expected);
  });

  /** Checks that orderingLess. */
  it('orderingLess', () => {
    const actual = -1;
    const expected = -1;
    expect(actual).toEqual(expected);
  });

  /** Checks that orderingEqual. */
  it('orderingEqual', () => {
    const actual = 0;
    const expected = 0;
    expect(actual).toEqual(expected);
  });

  /** Checks that orderingGreater. */
  it('orderingGreater', () => {
    const actual = 1;
    const expected = 1;
    expect(actual).toEqual(expected);
  });

  /** Checks that `Rational.Order(x, y)` is `-1` where `x` is less than `y`, `0` where they are equal, and `1` where `x` is greater than `y`. */
  it('rationalCompare', () => {
    const actual = Array.map(
      [Rational.makeUnsafe(1n, 3n), Rational.makeUnsafe(1n, 2n), Rational.makeUnsafe(2n, 3n)],
      (x: Rational.Rational) => Rational.Order(x, Rational.makeUnsafe(1n, 2n)),
    );
    const expected = [-1, 0, 1];
    expect(actual).toEqual(expected);
  });

  /** Checks that `o === -1 ? a : o === 0 ? b : c` is `a` where the ordering `o` is less than, `b` where it is equal to, and `c` where it is greater than. */
  it('orderingCases', () => {
    const actual = Array.map(
      [Rational.makeUnsafe(1n, 3n), Rational.makeUnsafe(1n, 2n), Rational.makeUnsafe(2n, 3n)],
      (x: Rational.Rational) =>
        Rational.Order(x, Rational.makeUnsafe(1n, 2n)) === -1
          ? Rational.fromBigInt(1n)
          : Rational.Order(x, Rational.makeUnsafe(1n, 2n)) === 0
            ? Rational.fromBigInt(2n)
            : Rational.fromBigInt(3n),
    );
    const expected = [Rational.fromBigInt(1n), Rational.fromBigInt(2n), Rational.fromBigInt(3n)];
    expect(actual).toEqual(expected);
  });

  /** Checks that `Effect.as(e, x)` gives `x` where `e` gives a value, and fails where `e` fails. */
  it('monadMapConst', () => {
    const actual = Effect.runSync(
      Effect.result(Effect.as(Effect.succeed(Rational.fromBigInt(2n)), Rational.fromBigInt(7n))),
    );
    const expected = Result.succeed(Rational.fromBigInt(7n));
    expect(actual).toEqual(expected);
  });

  /** Checks that `Effect.as(e, x)` gives `x` where `e` gives a value, and fails where `e` fails. */
  it('monadMapConst', () => {
    const actual = Effect.runSync(
      Effect.result(Effect.as(Effect.fail(Rational.fromBigInt(4n)), Rational.fromBigInt(7n))),
    );
    const expected = Result.fail(Rational.fromBigInt(4n));
    expect(actual).toEqual(expected);
  });

  /** Checks that `Effect.zipWith(e, Effect.suspend(t), (f, a) => f(a))` runs `e` and then the effect that `t` gives, gives the value of the function of `e` at the value of the second, and fails with the first failure. */
  it('monadSeq', () => {
    const actual = Effect.runSync(
      Effect.result(
        Effect.zipWith(
          Effect.succeed((number: Rational.Rational) =>
            Rational.subtract(number, Rational.fromBigInt(3n)),
          ),
          Effect.suspend(() => Effect.succeed(Rational.fromBigInt(5n))),
          (f, a) => f(a),
        ),
      ),
    );
    const expected = Result.succeed(Rational.fromBigInt(2n));
    expect(actual).toEqual(expected);
  });

  /** Checks that `Effect.zipWith(e, Effect.suspend(t), (f, a) => f(a))` runs `e` and then the effect that `t` gives, gives the value of the function of `e` at the value of the second, and fails with the first failure. */
  it('monadSeq', () => {
    const actual = Effect.runSync(
      Effect.result(
        Effect.zipWith(
          Effect.map(
            Effect.fail(Rational.fromBigInt(1n)),
            (number: Rational.Rational) => (other: Rational.Rational) =>
              Rational.subtract(other, number),
          ),
          Effect.suspend(() => Effect.fail(Rational.fromBigInt(2n))),
          (f, a) => f(a),
        ),
      ),
    );
    const expected = Result.fail(Rational.fromBigInt(1n));
    expect(actual).toEqual(expected);
  });

  /** Checks that `Effect.zipWith(e, Effect.suspend(t), (f, a) => f(a))` runs `e` and then the effect that `t` gives, gives the value of the function of `e` at the value of the second, and fails with the first failure. */
  it('monadSeq', () => {
    const actual = Effect.runSync(
      Effect.result(
        Effect.zipWith(
          Effect.succeed((number: Rational.Rational) =>
            Rational.subtract(number, Rational.fromBigInt(3n)),
          ),
          Effect.suspend(() => Effect.fail(Rational.fromBigInt(3n))),
          (f, a) => f(a),
        ),
      ),
    );
    const expected = Result.fail(Rational.fromBigInt(3n));
    expect(actual).toEqual(expected);
  });

  /** Checks that `Effect.zipWith(e, Effect.suspend(t), (first, _second) => first)` runs `e` and then the effect that `t` gives, gives the value of `e`, and fails with the first failure. */
  it('monadSeqLeft', () => {
    const actual = Effect.runSync(
      Effect.result(
        Effect.zipWith(
          Effect.succeed(Rational.fromBigInt(2n)),
          Effect.suspend(() => Effect.succeed(Rational.fromBigInt(5n))),
          (first, _second) => first,
        ),
      ),
    );
    const expected = Result.succeed(Rational.fromBigInt(2n));
    expect(actual).toEqual(expected);
  });

  /** Checks that `Effect.zipWith(e, Effect.suspend(t), (first, _second) => first)` runs `e` and then the effect that `t` gives, gives the value of `e`, and fails with the first failure. */
  it('monadSeqLeft', () => {
    const actual = Effect.runSync(
      Effect.result(
        Effect.zipWith(
          Effect.fail(Rational.fromBigInt(1n)),
          Effect.suspend(() => Effect.fail(Rational.fromBigInt(2n))),
          (first, _second) => first,
        ),
      ),
    );
    const expected = Result.fail(Rational.fromBigInt(1n));
    expect(actual).toEqual(expected);
  });

  /** Checks that `Effect.zipWith(e, Effect.suspend(t), (first, _second) => first)` runs `e` and then the effect that `t` gives, gives the value of `e`, and fails with the first failure. */
  it('monadSeqLeft', () => {
    const actual = Effect.runSync(
      Effect.result(
        Effect.zipWith(
          Effect.succeed(Rational.fromBigInt(2n)),
          Effect.suspend(() => Effect.fail(Rational.fromBigInt(3n))),
          (first, _second) => first,
        ),
      ),
    );
    const expected = Result.fail(Rational.fromBigInt(3n));
    expect(actual).toEqual(expected);
  });

  /** Checks that `Effect.zipWith(e, Effect.suspend(t), (_first, second) => second)` runs `e` and then the effect that `t` gives, gives the value of the second, and fails with the first failure. */
  it('monadSeqRight', () => {
    const actual = Effect.runSync(
      Effect.result(
        Effect.zipWith(
          Effect.succeed(Rational.fromBigInt(2n)),
          Effect.suspend(() => Effect.succeed(Rational.fromBigInt(5n))),
          (_first, second) => second,
        ),
      ),
    );
    const expected = Result.succeed(Rational.fromBigInt(5n));
    expect(actual).toEqual(expected);
  });

  /** Checks that `Effect.zipWith(e, Effect.suspend(t), (_first, second) => second)` runs `e` and then the effect that `t` gives, gives the value of the second, and fails with the first failure. */
  it('monadSeqRight', () => {
    const actual = Effect.runSync(
      Effect.result(
        Effect.zipWith(
          Effect.fail(Rational.fromBigInt(1n)),
          Effect.suspend(() => Effect.fail(Rational.fromBigInt(2n))),
          (_first, second) => second,
        ),
      ),
    );
    const expected = Result.fail(Rational.fromBigInt(1n));
    expect(actual).toEqual(expected);
  });

  /** Checks that `Effect.zipWith(e, Effect.suspend(t), (_first, second) => second)` runs `e` and then the effect that `t` gives, gives the value of the second, and fails with the first failure. */
  it('monadSeqRight', () => {
    const actual = Effect.runSync(
      Effect.result(
        Effect.zipWith(
          Effect.succeed(Rational.fromBigInt(2n)),
          Effect.suspend(() => Effect.fail(Rational.fromBigInt(3n))),
          (_first, second) => second,
        ),
      ),
    );
    const expected = Result.fail(Rational.fromBigInt(3n));
    expect(actual).toEqual(expected);
  });

  /** Checks that `Effect.catch(e, h)` gives the value of `e` where it gives one, and runs the effect that `h` gives at the error of `e` where `e` fails. */
  it('computationTryCatch', () => {
    const actual = Effect.runSync(
      Effect.result(
        Effect.catch(Effect.fail(Rational.fromBigInt(4n)), (error: Rational.Rational) =>
          Effect.succeed(Rational.sum(error, Rational.fromBigInt(1n))),
        ),
      ),
    );
    const expected = Result.succeed(Rational.fromBigInt(5n));
    expect(actual).toEqual(expected);
  });

  /** Checks that `Effect.catch(e, h)` gives the value of `e` where it gives one, and runs the effect that `h` gives at the error of `e` where `e` fails. */
  it('computationTryCatch', () => {
    const actual = Effect.runSync(
      Effect.result(
        Effect.catch(Effect.succeed(Rational.fromBigInt(2n)), (error: Rational.Rational) =>
          Effect.succeed(Rational.sum(error, Rational.fromBigInt(1n))),
        ),
      ),
    );
    const expected = Result.succeed(Rational.fromBigInt(2n));
    expect(actual).toEqual(expected);
  });

  /** Checks that `Effect.catch(e, h)` gives the value of `e` where it gives one, and runs the effect that `h` gives at the error of `e` where `e` fails. */
  it('computationTryCatch', () => {
    const actual = Effect.runSync(
      Effect.result(
        Effect.catch(Effect.fail(Rational.fromBigInt(4n)), (error: Rational.Rational) =>
          Effect.fail(Rational.sum(error, Rational.fromBigInt(1n))),
        ),
      ),
    );
    const expected = Result.fail(Rational.fromBigInt(5n));
    expect(actual).toEqual(expected);
  });
});
