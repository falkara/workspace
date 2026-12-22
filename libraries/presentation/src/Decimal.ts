import { BigDecimal, Rational } from 'effect';

/** Gives the exact rational number of a decimal, such as one that a standard prints. */
export const read = (written: string): Rational.Rational =>
  Rational.fromBigDecimal(BigDecimal.fromStringUnsafe(written));

/** Counts the fewest decimal places that hold a rational number exactly, which are the larger of the powers of 2 and of 5 in its denominator. */
export const placesOf = ({ denominator }: Rational.Rational): number => {
  const powerOf = (prime: bigint): number => {
    let power = 0;
    for (let rest = denominator; rest % prime === 0n; rest /= prime) {
      power++;
    }
    return power;
  };
  return Math.max(powerOf(2n), powerOf(5n));
};

/** Tells whether the decimal expansion of a rational number ends. */
export const isFinite = (value: Rational.Rational): boolean =>
  10n ** BigInt(placesOf(value)) % value.denominator === 0n;

/**
 * Gives a rational number in the syntax of CSS at a number of decimal places, rounded to the nearest and from halfway toward +∞, less the zeros that end its fraction.
 *
 * @see https://www.w3.org/TR/2026/CRD-css-color-4-20261103/#serializing-color-function-values
 */
export const write = (value: Rational.Rational, places: number): string =>
  BigDecimal.format(Rational.toBigDecimal(value, { scale: places, mode: 'half-ceil' }));

/** Gives a rational number in the syntax of CSS at as many decimal places as its decimal expansion has. */
export const writeExactly = (value: Rational.Rational): string => write(value, placesOf(value));
