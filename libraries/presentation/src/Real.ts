import { BigInt as Integer, Rational } from 'effect';

import { once } from '#src/Once';

/** Two whole numbers that a real number times 2 to the power of a precision lies between. */
export interface Bounds {
  readonly lower: bigint;
  readonly upper: bigint;
}

/** A real number as the function that gives its bounds at a precision, a number of bits after the point. Bounds are rounded outward, so they always hold, and close in on the number as the precision grows. */
export type Real = (precision: number) => Bounds;

/** The bits that an operation asks of its operands beyond its own, so that their rounding stays below its own. */
const guard = 4;

/** Rounds bounds outward to a number of bits fewer. */
const outward = (lower: bigint, upper: bigint, bits: number): Bounds => ({
  lower: lower >> BigInt(bits),
  upper: -(-upper >> BigInt(bits)),
});

/** Divides a whole number by a positive one and rounds the quotient down. */
const floorDivide = (dividend: bigint, divisor: bigint): bigint => {
  const quotient = dividend / divisor;
  return quotient * divisor > dividend ? quotient - 1n : quotient;
};

/** Counts the bits of the size of a whole number by its hexadecimal digits. */
const bitLength = (value: bigint): number => {
  const digits = Integer.abs(value).toString(16);
  return 4 * digits.length + 28 - Math.clz32(Number.parseInt(digits.charAt(0), 16));
};

/** Gives a rational number as a real number. */
export const fromRational = ({ numerator, denominator }: Rational.Rational): Real =>
  once((precision) => {
    const scaled = numerator << BigInt(precision);
    return { lower: floorDivide(scaled, denominator), upper: -floorDivide(-scaled, denominator) };
  });

/** Gives the sum of two real numbers. */
export const add = (augend: Real, addend: Real): Real =>
  once((precision) => {
    const first = augend(precision + guard);
    const second = addend(precision + guard);
    return outward(first.lower + second.lower, first.upper + second.upper, guard);
  });

/** Gives the difference of two real numbers. */
export const subtract = (minuend: Real, subtrahend: Real): Real =>
  add(minuend, (precision) => {
    const { lower, upper } = subtrahend(precision);
    return { lower: -upper, upper: -lower };
  });

/** Gives the product of two real numbers, which lies between the least and the greatest product of their bounds. */
export const multiply = (multiplicand: Real, multiplier: Real): Real =>
  once((precision) => {
    const first = multiplicand(precision + guard);
    const second = multiplier(precision + guard);
    const products = [
      first.lower * second.lower,
      first.lower * second.upper,
      first.upper * second.lower,
      first.upper * second.upper,
    ];
    return outward(
      products.reduce((least, product) => (product < least ? product : least)),
      products.reduce((greatest, product) => (product > greatest ? product : greatest)),
      precision + 2 * guard,
    );
  });

/** Gives the square of a real number, which lies between the squares of the least and the greatest distance from 0 within its bounds. */
const square = (value: Real): Real =>
  once((precision) => {
    const { lower, upper } = value(precision + guard);
    const least = lower > 0n ? lower : upper < 0n ? upper : 0n;
    const greatest = Integer.max(-lower, upper);
    return outward(least * least, greatest * greatest, precision + 2 * guard);
  });

/** Gives the quotient of two real numbers, the divisor so far above 0 that its bounds are positive at every precision asked. */
export const divide = (dividend: Real, divisor: Real): Real =>
  once((precision) => {
    const { lower, upper } = dividend(precision + guard);
    const { lower: least, upper: greatest } = divisor(precision + guard);
    return {
      lower: floorDivide(lower << BigInt(precision), lower < 0n ? least : greatest),
      upper: -floorDivide(-upper << BigInt(precision), upper < 0n ? greatest : least),
    };
  });

/** Gives the root of a real number of at least 0. An even degree is taken by square roots in turn, which keeps the numbers small. */
export const root = (value: Real, degree: number): Real =>
  degree > 2 && degree % 2 === 0
    ? root(root(value, 2), degree / 2)
    : once((precision) => {
        const bounds = value(precision + guard);
        const { lower, upper } = outward(
          bounds.lower << BigInt(precision * degree),
          bounds.upper << BigInt(precision * degree),
          precision + guard,
        );
        const floor = Integer.nthRootUnsafe(upper, degree);
        return {
          lower: Integer.nthRootUnsafe(lower, degree),
          upper: floor ** BigInt(degree) < upper ? floor + 1n : floor,
        };
      });

/** Raises a real number to a positive rational power by squaring its root in turn. The number is at least 0 unless the power is whole. */
export const power = (value: Real, { numerator, denominator }: Rational.Rational): Real => {
  const base = denominator === 1n ? value : root(value, Number(denominator));
  const raise = (exponent: bigint): Real => {
    if (exponent === 1n) {
      return base;
    }
    const even = square(raise(exponent / 2n));
    return exponent % 2n === 0n ? even : multiply(base, even);
  };
  return raise(numerator);
};

/** Joins two real numbers bound by bound, which holds for a function that never falls. */
const boundwise =
  (pick: (first: bigint, second: bigint) => bigint) =>
  (first: Real, second: Real): Real =>
  (precision) => ({
    lower: pick(first(precision).lower, second(precision).lower),
    upper: pick(first(precision).upper, second(precision).upper),
  });

/** Gives the larger of two real numbers. */
export const maximum = boundwise(Integer.max);

/** Gives the smaller of two real numbers. */
export const minimum = boundwise(Integer.min);

/** Gives a real number that is worked out only at whole digits of a big integer, 64 bits each, with at least 32 bits to spare. Close precisions then share a run, and the error of a run hardly ever widens the bounds. */
export const inDigits = (value: Real): Real => {
  const run = once(value);
  return (precision) => {
    const working = 64 * Math.ceil((precision + 32) / 64);
    const { lower, upper } = run(working);
    return outward(lower, upper, working - precision);
  };
};

const around = (value: bigint, error: bigint): Bounds => ({
  lower: value - error,
  upper: value + error,
});

/** Sums x + sx³/3 + x⁵/5 + sx⁷/7 + … for x = a/b of at most 1/3 in size in units of 2^−w, the arctangent of x for a sign s of −1 and its hyperbolic arctangent for 1. Each of the at most w/3 + 1 terms is less than 2 units off, as is all that follows them, so the sum is less than w units off. */
const arcTangent = (sign: 1n | -1n, a: bigint, b: bigint, working: number): bigint => {
  let sum = 0n;
  let term = (a << BigInt(working)) / b;
  for (let odd = 1n; term !== 0n; odd += 2n) {
    sum += term / odd;
    term = (sign * term * a * a) / (b * b);
  }
  return sum;
};

/** The number π, by the formula of Machin, π/4 = 4 arctan(1/5) − arctan(1/239). */
export const pi: Real = inDigits((working) =>
  around(
    16n * arcTangent(-1n, 1n, 5n, working) - 4n * arcTangent(-1n, 1n, 239n, working),
    BigInt(20 * working),
  ),
);

/** Gives the natural logarithm of a positive rational number m · 2^k with m between 1/2 and 2, which is k ln 2 + ln m, where ln m = 2 artanh((m − 1) / (m + 1)). */
export const ln = ({ numerator, denominator }: Rational.Rational): Real => {
  const k = bitLength(numerator) - bitLength(denominator);
  const over = numerator << BigInt(Math.max(-k, 0));
  const under = denominator << BigInt(Math.max(k, 0));
  return inDigits((working) =>
    around(
      2n * BigInt(k) * arcTangent(1n, 1n, 3n, working) +
        2n * arcTangent(1n, over - under, over + under, working),
      BigInt(2 * (Math.abs(k) + 1) * working),
    ),
  );
};

/**
 * Gives the cosine and the sine of an angle in radians: its whole turns are taken off, the rest is halved about √w times, the two are summed by their series, and doubled as many times.
 *
 * A term is less than 2 units of its last bit off, and a doubling doubles the error and adds less than 2 units. A bit more for every doubling therefore keeps the two less than w units of 2^−w off, beside what the bounds of the angle and of π leave open.
 */
export const cosineSine = (angle: Real): readonly [cosine: Real, sine: Real] => {
  const both = once((working: number): readonly [cosine: Bounds, sine: Bounds] => {
    const halvings = Math.ceil(Math.sqrt(working));
    const inner = working + halvings;
    const fine = inner + bitLength(angle(0).upper);
    const { lower, upper } = angle(fine);
    const halfTurn = pi(fine);
    const turns = floorDivide(lower, 2n * halfTurn.lower);
    const reduced = lower - 2n * turns * halfTurn.lower;
    const open = upper - lower + 2n * Integer.abs(turns) * (halfTurn.upper - halfTurn.lower);
    let cosine = 0n;
    let sine = 0n;
    let term = 1n << BigInt(inner);
    const next = (k: bigint): bigint => ((term * reduced) >> BigInt(fine + halvings)) / k;
    for (let k = 1n, sign = 1n; term !== 0n; k += 2n, sign = -sign) {
      cosine += sign * term;
      term = next(k);
      sine += sign * term;
      term = next(k + 1n);
    }
    for (let doubling = 0; doubling < halvings; doubling++) {
      [cosine, sine] = [
        ((cosine - sine) * (cosine + sine)) >> BigInt(inner),
        (cosine * sine) >> BigInt(inner - 1),
      ];
    }
    const error = BigInt(working) + (open >> BigInt(fine - working));
    return [around(cosine >> BigInt(halvings), error), around(sine >> BigInt(halvings), error)];
  });
  return [inDigits((working) => both(working)[0]), inDigits((working) => both(working)[1])];
};

/** Takes a decision on the bounds of a real number at the first precision that allows it, doubled in turn. A width is a rule of the caller rather than a proof, by which the first bounds narrower than it are the last. */
const decide = <Decision>(
  value: Real,
  width: Rational.Rational | undefined,
  decision: (bounds: Bounds, precision: number, isLast: boolean) => Decision | undefined,
): Decision => {
  for (
    let precision = width === undefined ? 64 : bitLength(width.denominator / width.numerator) + 2;
    ;
    precision *= 2
  ) {
    const bounds = value(precision);
    const isLast =
      width !== undefined &&
      (bounds.upper - bounds.lower) * width.denominator < width.numerator << BigInt(precision);
    const decided = decision(bounds, precision, isLast);
    if (decided !== undefined) {
      return decided;
    }
  }
};

/** Gives the sign of a real number, or 0 for one that bounds as narrow as the width leave on either side of 0. Without a width, the number is known to be other than 0. */
export const sign = (value: Real, width?: Rational.Rational): -1 | 0 | 1 =>
  decide(value, width, ({ lower, upper }, _, isLast) =>
    lower > 0n ? 1 : upper < 0n ? -1 : isLast ? 0 : undefined,
  );

/** Gives the whole number of steps nearest to a real number for a number of steps in 1, and from halfway the one toward +∞, as CSS Color 4 does. A number that bounds as narrow as the width leave on either side of halfway counts as there. Without a width, the number is known to lie elsewhere. */
export const round = (value: Real, steps: bigint, width?: Rational.Rational): bigint =>
  decide(value, width, ({ lower, upper }, precision, isLast) => {
    const nearest = (bound: bigint): bigint =>
      (2n * steps * bound + (1n << BigInt(precision))) >> BigInt(precision + 1);
    return nearest(lower) === nearest(upper) || isLast ? nearest(upper) : undefined;
  });

/** Gives the number of JavaScript nearest to a real number from 1 to 2^500, where one within 2^−500 of halfway between two counts as the middle of its bounds. */
export const nearestNumber = (value: Real): number =>
  decide(value, undefined, ({ lower, upper }, precision) =>
    Number(lower) === Number(upper) || precision === 512
      ? Number(lower + upper) / 2 ** (precision + 1)
      : undefined,
  );
