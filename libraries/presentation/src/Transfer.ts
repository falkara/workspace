import { Brand, Option, Rational } from 'effect';

import * as Decimal from '#src/Decimal';
import * as Real from '#src/Real';

/** An identifier by which CSS writes a medium in `color()`, which also names the transfer function of the medium. */
export type ColorSpace = 'srgb' | 'display-p3' | 'rec2020' | 'rec2100-pq' | 'rec2100-hlg';

/** A luminance in candelas per square meter, branded apart from a value relative to the white. */
export type Luminance = Brand.Branded<Rational.Rational, 'cd/m²'>;

const luminance = Brand.nominal<Luminance>();

/**
 * The transfer function of sRGB and Display P3: the linear value up to which it is linear, the slope of that segment, and the offset and the exponent of the curve above it.
 *
 * @see https://www.w3.org/TR/2026/CRD-css-color-4-20261103/#predefined-sRGB
 */
export const srgbTransfer: {
  readonly linearThreshold: Rational.Rational;
  readonly slope: Rational.Rational;
  readonly offset: Rational.Rational;
  readonly exponent: Rational.Rational;
} = {
  linearThreshold: Decimal.read('0.0031308'),
  slope: Decimal.read('12.92'),
  offset: Decimal.read('0.055'),
  exponent: Decimal.read('2.4'),
};

/**
 * The exponent of the reference display curve, which CSS Color 4 takes for Rec. 2020 in place of the camera curve of ITU-R BT.2020-2.
 *
 * @see https://www.itu.int/rec/R-REC-BT.1886-0-201103-I/en
 * @see https://www.w3.org/TR/2026/CRD-css-color-4-20261103/#predefined-rec2020
 */
export const rec2020TransferExponent = Decimal.read('2.4');

/**
 * The constants of the perceptual quantizer (PQ).
 *
 * @see https://www.itu.int/rec/R-REC-BT.2100-3-202502-I/en
 */
export const pqTransfer: {
  readonly m1: Rational.Rational;
  readonly m2: Rational.Rational;
  readonly c1: Rational.Rational;
  readonly c2: Rational.Rational;
  readonly c3: Rational.Rational;
} = {
  m1: Rational.makeUnsafe(2610n, 16384n),
  m2: Rational.makeUnsafe(2523n * 128n, 4096n),
  c1: Rational.makeUnsafe(3424n, 4096n),
  c2: Rational.makeUnsafe(2413n * 32n, 4096n),
  c3: Rational.makeUnsafe(2392n * 32n, 4096n),
};

/**
 * The luminance that PQ encodes as 1.
 *
 * @see https://www.itu.int/rec/R-REC-BT.2100-3-202502-I/en
 */
export const pqPeakLuminance: Luminance = luminance(Rational.fromBigInt(10000n));

/**
 * The luminance of HDR Reference White, at which the library shows its white in PQ.
 *
 * @see https://www.itu.int/pub/R-REP-BT.2408-9-2026
 */
export const referenceWhiteLuminance: Luminance = luminance(Rational.fromBigInt(203n));

/**
 * The constants of the hybrid log-gamma (HLG) transfer function.
 *
 * @see https://www.itu.int/rec/R-REC-BT.2100-3-202502-I/en
 */
export const hlgTransfer: {
  readonly a: Rational.Rational;
  readonly b: Rational.Rational;
  readonly c: Rational.Rational;
} = {
  a: Decimal.read('0.17883277'),
  b: Decimal.read('0.28466892'),
  c: Decimal.read('0.55991073'),
};

/**
 * The divisor of a linear channel before HLG encodes it, which puts the white of the library at an HLG value of 0.75, the level of HDR Reference White.
 *
 * @see https://www.w3.org/TR/2026/WD-css-color-hdr-1-20261026/#rec2100-hlg
 * @see https://www.itu.int/pub/R-REP-BT.2408-9-2026
 */
export const hlgScale = Decimal.read('3.7743');

const one = Rational.fromBigInt(1n);
const curveScale = Rational.sum(one, srgbTransfer.offset);
const curvePower = Rational.divideUnsafe(one, srgbTransfer.exponent);
const scale = Real.fromRational(curveScale);
const offset = Real.fromRational(srgbTransfer.offset);

/** Applies the curve of sRGB above its linear segment to a linear channel. */
export const encodeCurve = (channel: Real.Real): Real.Real =>
  Real.subtract(Real.multiply(scale, Real.power(channel, curvePower)), offset);

/** Gives the number whose power by the exponent of sRGB is the linear value of a channel that the curve encodes. */
export const curveBase = (encoded: Rational.Rational): Rational.Rational =>
  Rational.divideUnsafe(Rational.sum(encoded, srgbTransfer.offset), curveScale);

const encodeSrgb = (channel: Rational.Rational): Rational.Rational | Real.Real =>
  Rational.isLessThanOrEqualTo(channel, srgbTransfer.linearThreshold)
    ? Rational.multiply(srgbTransfer.slope, channel)
    : encodeCurve(Real.fromRational(channel));

/** Gives a power of a long numerator, whose steps ask for the root at many close precisions. */
const raise = (value: Real.Real, { numerator, denominator }: Rational.Rational): Real.Real =>
  Real.power(Real.inDigits(Real.root(value, Number(denominator))), Rational.fromBigInt(numerator));

/**
 * The transfer function of each medium, which encodes a linear channel of at least 0.
 *
 * A value given as a real number never lies halfway between two decimals of 5 places, so `Real.round` ends on it. The exponent of 2 in such a middle rules out a power of 5/12, its degree over the rational numbers rules out PQ, and a root or a logarithm other than 0 in HLG is irrational.
 */
export const encode: {
  readonly [Space in ColorSpace]: (channel: Rational.Rational) => Rational.Rational | Real.Real;
} = {
  srgb: encodeSrgb,
  'display-p3': encodeSrgb,
  rec2020: (channel) =>
    Real.power(Real.fromRational(channel), Rational.divideUnsafe(one, rec2020TransferExponent)),
  'rec2100-pq': (channel) => {
    const relative = Rational.divideUnsafe(
      Rational.multiply(channel, referenceWhiteLuminance),
      pqPeakLuminance,
    );
    const raised = raise(Real.fromRational(relative), pqTransfer.m1);
    const term = (addend: Rational.Rational, factor: Rational.Rational): Real.Real =>
      Real.add(Real.fromRational(addend), Real.multiply(Real.fromRational(factor), raised));
    return raise(
      Real.divide(term(pqTransfer.c1, pqTransfer.c2), term(one, pqTransfer.c3)),
      pqTransfer.m2,
    );
  },
  'rec2100-hlg': (channel) => {
    const scaled = Rational.divideUnsafe(
      Rational.multiply(Rational.fromBigInt(12n), channel),
      hlgScale,
    );
    if (Rational.isLessThanOrEqualTo(scaled, one)) {
      const square = Rational.divideUnsafe(scaled, Rational.fromBigInt(4n));
      return Option.getOrElse(Rational.nthRoot(square, 2), () =>
        Real.root(Real.fromRational(square), 2),
      );
    }
    return Real.add(
      Real.multiply(
        Real.fromRational(hlgTransfer.a),
        Real.ln(Rational.subtract(scaled, hlgTransfer.b)),
      ),
      Real.fromRational(hlgTransfer.c),
    );
  },
};
