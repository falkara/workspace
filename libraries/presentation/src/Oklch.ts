import { Rational } from 'effect';

import * as Colorimetry from '#src/Colorimetry';
import * as Decimal from '#src/Decimal';
import * as Real from '#src/Real';
import { curveBase, srgbTransfer } from '#src/Transfer';
import * as Triple from '#src/Triple';

const one = Rational.fromBigInt(1n);

/**
 * The matrix from Oklab to the cube roots of the cone responses LMS, as CSS Color 4 prints it.
 *
 * @see https://www.w3.org/TR/2026/CRD-css-color-4-20261103/#color-conversion-code
 */
export const oklabToLms: Colorimetry.Matrix<'Oklab', 'cube roots of LMS'> = [
  [one, Decimal.read('0.3963377773761749'), Decimal.read('0.2158037573099136')],
  [one, Decimal.read('-0.1055613458156586'), Decimal.read('-0.0638541728258133')],
  [one, Decimal.read('-0.0894841775298119'), Decimal.read('-1.2914855480194092')],
];

/**
 * The matrix from the cone responses LMS to CIE XYZ, as CSS Color 4 prints it.
 *
 * @see https://www.w3.org/TR/2026/CRD-css-color-4-20261103/#color-conversion-code
 */
export const lmsToXyz: Colorimetry.Matrix<'LMS', 'XYZ'> = [
  [
    Decimal.read('1.2268798758459243'),
    Decimal.read('-0.5578149944602171'),
    Decimal.read('0.2813910456659647'),
  ],
  [
    Decimal.read('-0.0405757452148008'),
    Decimal.read('1.112286803280317'),
    Decimal.read('-0.0717110580655164'),
  ],
  [
    Decimal.read('-0.0763729366746601'),
    Decimal.read('-0.4214933324022432'),
    Decimal.read('1.5869240198367816'),
  ],
];

/**
 * The half turn in every unit of angle of CSS Values 4 but the radian, whose half turn is π.
 *
 * @see https://www.w3.org/TR/2024/WD-css-values-4-20240312/#angles
 */
export const halfTurns: {
  readonly deg: Rational.Rational;
  readonly grad: Rational.Rational;
  readonly turn: Rational.Rational;
} = {
  deg: Rational.fromBigInt(180n),
  grad: Rational.fromBigInt(200n),
  turn: Rational.makeUnsafe(1n, 2n),
};

/**
 * The number of steps of an 8-bit sRGB channel.
 *
 * @see https://www.w3.org/TR/2026/CRD-css-color-4-20261103/#hex-notation
 */
export const channelSteps = 255;

/** The distance by which an encoded sRGB channel may leave its range and still count as inside, half a step of an 8-bit channel. A color read from hex is off by as much, and the matrices of CSS Color 4 put white slightly outside sRGB. */
export const gamutTolerance = Rational.makeUnsafe(1n, BigInt(2 * channelSteps));

/** A step of the deepest channel, as an encoded value. */
export const deepestChannelStep = Rational.makeUnsafe(
  1n,
  2n ** BigInt(Colorimetry.deepestChannelBits) - 1n,
);

/**
 * The smallest change of a linear sRGB channel that a step of the deepest channel makes.
 *
 * Whether a channel lies exactly on an edge may stay open, as the cosine of its hue has no exact value to compare. A number closer to an edge than this change therefore counts as on it, and no display can tell the two apart.
 */
export const indistinguishableChannel = Rational.divideUnsafe(
  deepestChannelStep,
  srgbTransfer.slope,
);

/** A vector of three real numbers in a space. */
type Vector<Space extends string> = Triple.Triple<Real.Real> & { readonly '~space'?: Space };

/** The linear channels of a color in sRGB, on the white of its standard. */
export type LinearSrgb = Vector<Colorimetry.LinearSpace<'srgb', 'standard'>>;

/** The lightness, the chroma, and the hue of a color, the hue in its unit of angle. */
export interface Oklch {
  readonly lightness: Rational.Rational;
  readonly chroma: Rational.Rational;
  readonly hue: Rational.Rational;
  readonly hueUnit: keyof typeof halfTurns | 'rad';
}

const { transform } = Triple.over(Real.multiply, Real.add);

const conversion = <From extends string, To extends string>(
  matrix: Colorimetry.Matrix<From, To>,
): ((vector: Vector<From>) => Vector<To>) => {
  const entries = Triple.map(matrix, (row) => Triple.map(row, Real.fromRational));
  return (vector) => transform(entries, vector);
};

const toConeRoots = conversion(oklabToLms);
const toXyz = conversion(lmsToXyz);
const toLinearSrgb = conversion(Colorimetry.srgb.xyzToLinear);

const three = Rational.fromBigInt(3n);

/** Gives the cosine and the sine of the hue of a color. */
export const directionOf = ({
  hue,
  hueUnit,
}: Oklch): readonly [cosine: Real.Real, sine: Real.Real] =>
  Real.cosineSine(
    hueUnit === 'rad'
      ? Real.fromRational(hue)
      : Real.multiply(Real.pi, Real.fromRational(Rational.divideUnsafe(hue, halfTurns[hueUnit]))),
  );

/** Converts a lightness, a chroma, and the direction of a hue into linear sRGB channels, as CSS Color 4 does. */
export const linearSrgbOf = (
  lightness: Rational.Rational,
  chroma: Rational.Rational,
  [cosine, sine]: readonly [cosine: Real.Real, sine: Real.Real],
): LinearSrgb => {
  const radius = Real.fromRational(chroma);
  const roots = toConeRoots([
    Real.fromRational(lightness),
    Real.multiply(radius, cosine),
    Real.multiply(radius, sine),
  ]);
  return toLinearSrgb(toXyz(Triple.map(roots, (root) => Real.power(root, three))));
};

const gamutTest = (tolerance: Rational.Rational): ((channels: LinearSrgb) => boolean) => {
  const lowest = Real.fromRational(
    Rational.negate(Rational.divideUnsafe(tolerance, srgbTransfer.slope)),
  );
  const highest = Real.power(
    Real.fromRational(curveBase(Rational.sum(one, tolerance))),
    srgbTransfer.exponent,
  );
  return (channels) =>
    channels.every(
      (channel) =>
        Real.sign(Real.subtract(channel, lowest), indistinguishableChannel) >= 0 &&
        Real.sign(Real.subtract(highest, channel), indistinguishableChannel) >= 0,
    );
};

/** Tells whether linear channels lie in sRGB. */
export const isInSrgb = gamutTest(Rational.fromBigInt(0n));

/** Tells whether linear channels lie in sRGB or no further outside than `gamutTolerance`. */
export const isNearSrgb = gamutTest(gamutTolerance);
