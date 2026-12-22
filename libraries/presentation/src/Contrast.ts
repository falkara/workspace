import { Function, Option, Rational } from 'effect';

import type { LinearSrgb } from '#src/Coordinates';
import { deepestChannelStep, indistinguishableChannel } from '#src/Oklch';
import * as Real from '#src/Real';
import { curveBase, encodeCurve, srgbTransfer } from '#src/Transfer';
import * as Triple from '#src/Triple';

const zero = Rational.fromBigInt(0n);
const one = Rational.fromBigInt(1n);

/**
 * The weights of the linear sRGB channels in relative luminance.
 *
 * @see https://www.w3.org/TR/WCAG22/#dfn-relative-luminance
 */
export const luminanceWeights: Triple.Triple<Rational.Rational> = [
  Rational.makeUnsafe(2126n, 10000n),
  Rational.makeUnsafe(7152n, 10000n),
  Rational.makeUnsafe(722n, 10000n),
];

/**
 * The flare that WCAG 2.2 adds to both relative luminances of a contrast ratio.
 *
 * @see https://www.w3.org/TR/WCAG22/#dfn-contrast-ratio
 */
export const contrastFlare = Rational.makeUnsafe(1n, 20n);

/**
 * The encoded sRGB value up to which a channel is read back as linear.
 *
 * @see https://www.w3.org/TR/2026/CRD-css-color-4-20261103/#color-conversion-code
 */
export const encodedTransferThreshold = Rational.makeUnsafe(4045n, 100000n);

/** The smallest change of relative luminance that a step of the deepest channel makes, in blue, the channel of the least weight. */
export const indistinguishableLuminance = Rational.multiply(
  luminanceWeights[2],
  indistinguishableChannel,
);

/** The smallest change of contrast that a step of the deepest channel makes, against white. */
const indistinguishableContrast = Rational.divideUnsafe(
  indistinguishableLuminance,
  Rational.sum(one, contrastFlare),
);

const lowest = Real.fromRational(zero);
const highest = Real.fromRational(one);

/** Keeps a linear channel within its range. */
const hold = (channel: Real.Real): Real.Real =>
  Real.minimum(Real.maximum(channel, lowest), highest);

const weights = Triple.map(luminanceWeights, Real.fromRational);
const { dot } = Triple.over(Real.multiply, Real.add);

/** Gives the relative luminance of linear sRGB channels. */
export const luminanceOf = (channels: LinearSrgb): Real.Real =>
  dot(weights, Triple.map(channels, hold));

/** A contrast ratio, and whether it is at least another. */
export interface Contrast {
  readonly ratio: Real.Real;
  readonly isAtLeast: (limit: Rational.Rational) => boolean;
}

const flare = Real.fromRational(contrastFlare);

const ratioOf = (first: Real.Real, second: Real.Real): Real.Real =>
  Real.divide(
    Real.add(Real.maximum(first, second), flare),
    Real.add(Real.minimum(first, second), flare),
  );

/** Compares two relative luminances. A contrast that no display can tell from a limit counts as on it. */
export const exactContrast = (first: Real.Real, second: Real.Real): Contrast => {
  const ratio = ratioOf(first, second);
  return {
    ratio,
    isAtLeast: (limit) =>
      Real.sign(Real.subtract(ratio, Real.fromRational(limit)), indistinguishableContrast) >= 0,
  };
};

/** A term c · b^(12/5) of a sum, where 12/5 is the exponent of sRGB and the base b is 1 for a rational term. */
type Term = readonly [coefficient: Rational.Rational, base: Rational.Rational];

/** A relative luminance of channels of whole steps, as the sum of its terms. */
export type RoundedLuminance = ReadonlyArray<Term>;

const linearThreshold = Real.fromRational(srgbTransfer.linearThreshold);
const slope = Real.fromRational(srgbTransfer.slope);

const encoded = Function.memoize((channels: LinearSrgb) =>
  Triple.map(channels, (channel) => {
    const held = hold(channel);
    return Real.sign(Real.subtract(linearThreshold, held), indistinguishableChannel) >= 0
      ? Real.multiply(slope, held)
      : encodeCurve(held);
  }),
);

/** Gives the relative luminance of linear sRGB channels once each is encoded, moved by a shift, and rounded to a whole number of steps, as a display or a tool holds it. */
export const roundedLuminanceOf = (
  channels: LinearSrgb,
  steps: bigint,
  shift: Rational.Rational = zero,
): RoundedLuminance =>
  Triple.zipWith(luminanceWeights, encoded(channels), (weight, channel): Term => {
    const step = Rational.makeUnsafe(
      Real.round(Real.add(channel, Real.fromRational(shift)), steps, deepestChannelStep),
      steps,
    );
    return Rational.isLessThanOrEqualTo(step, encodedTransferThreshold)
      ? [Rational.multiply(weight, Rational.divideUnsafe(step, srgbTransfer.slope)), one]
      : [weight, curveBase(step)];
  });

const valueOf = (terms: ReadonlyArray<Term>): Real.Real =>
  terms
    .map(([coefficient, base]) =>
      Real.multiply(
        Real.fromRational(coefficient),
        Real.power(Real.fromRational(base), srgbTransfer.exponent),
      ),
    )
    .reduce(Real.add);

/**
 * Tells whether a sum of terms is 0, which bounds never prove.
 *
 * Fifth roots of positive rational numbers are linearly independent over the rational numbers when no two of them have a rational ratio. The sum is therefore 0 exactly when the terms whose bases differ by a fifth power q⁵, and which so differ by q¹², cancel among themselves.
 *
 * @see https://doi.org/10.1112/jlms/s1-15.1.3
 */
const isZero = (terms: ReadonlyArray<Term>): boolean =>
  terms.every(([, representative]) =>
    Rational.isZero(
      Rational.sumAll(
        terms.map(([coefficient, base]) =>
          Option.match(Rational.nthRoot(Rational.divideUnsafe(base, representative), 5), {
            onNone: () => zero,
            onSome: (factor) => Rational.multiply(coefficient, Rational.powUnsafe(factor, 12)),
          }),
        ),
      ),
    ),
  );

/** The distance from 0 below which a sum of terms is tested for 0. */
const nearZero = Rational.makeUnsafe(1n, 2n ** 60n);

const isAtLeastZero = (terms: ReadonlyArray<Term>): boolean => {
  const value = valueOf(terms);
  return (Real.sign(value, nearZero) || (isZero(terms) ? 0 : Real.sign(value))) >= 0;
};

/** Compares two relative luminances of channels of whole steps, exactly. */
export const roundedContrast = (first: RoundedLuminance, second: RoundedLuminance): Contrast => ({
  ratio: ratioOf(valueOf(first), valueOf(second)),
  isAtLeast: (limit) => {
    const isReached = (lighter: RoundedLuminance, darker: RoundedLuminance): boolean =>
      isAtLeastZero([
        ...lighter,
        ...darker.map(([coefficient, base]): Term => [
          Rational.negate(Rational.multiply(limit, coefficient)),
          base,
        ]),
        [Rational.multiply(contrastFlare, Rational.subtract(one, limit)), one],
      ]);
    // A limit is at least 1, so only the order of the lighter over the darker reaches it.
    return isReached(first, second) || isReached(second, first);
  },
});
