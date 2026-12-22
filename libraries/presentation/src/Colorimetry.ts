import {
  Array,
  Brand,
  Cause,
  Data,
  Effect,
  Exit,
  Predicate,
  Rational,
  Record,
  Schema,
} from 'effect';

import * as Chromaticity from '#src/Colorimetry/Chromaticity';
import * as Tristimulus from '#src/Colorimetry/Tristimulus';
import * as Decimal from '#src/Decimal';
import * as RationalCheck from '#src/RationalCheck';
import * as Real from '#src/Real';
import { type ColorSpace, encode, pqPeakLuminance, referenceWhiteLuminance } from '#src/Transfer';
import * as Triple from '#src/Triple';

export {
  type ColorSpace,
  hlgScale,
  hlgTransfer,
  type Luminance,
  pqPeakLuminance,
  pqTransfer,
  rec2020TransferExponent,
  referenceWhiteLuminance,
  srgbTransfer,
} from '#src/Transfer';

const zero = Rational.fromBigInt(0n);
const one = Rational.fromBigInt(1n);

/** A hue given by a wavelength, as the mixtures αW + βD of the white W, `Tristimulus.white`, and a direction D with α > 0 and β ≥ 0. */
export interface Hue {
  /** The spectral light of the wavelength, as the color-matching functions of the observer give it. */
  readonly spectralLight: Tristimulus.Tristimulus;
  /** The spectral light for a dominant wavelength, and its opposite with values below 0 for a complementary one. */
  readonly direction: Tristimulus.Tristimulus;
}

const matchingFunction = (name: string) =>
  Schema.Rational.pipe(
    Schema.check(
      RationalCheck.isGreaterThanOrEqualTo(zero, {
        message: `Expected ${name} of at least 0, as no color-matching function of the CIE 1931 2° observer is negative`,
      }),
    ),
  );

const wavelengthOptions = (wavelength: string) =>
  Schema.Struct({
    /** Measured in nanometers in standard air. */
    wavelength: Schema.Int.pipe(
      Schema.check(
        Schema.isBetween(
          { minimum: 360, maximum: 830 },
          {
            message: `Expected ${wavelength} from 360 nm to 830 nm, the range over which ISO/CIE 11664-1 tabulates the CIE 1931 2° observer, so that the observer's color-matching functions are known there`,
          },
        ),
      ),
    ),
    xBar: matchingFunction('an x̄'),
    yBar: matchingFunction('a ȳ'),
    zBar: matchingFunction('a z̄'),
  }).pipe(
    Schema.check(
      Schema.makeFilter(({ xBar, yBar, zBar }) => {
        const light = [xBar, yBar, zBar] as const;
        if (light.every(Rational.isZero)) {
          return 'Expected x̄, ȳ and z̄ not to be all 0, so that there is a spectral light to mix with the white';
        }
        return (
          !Triple.cross(light, xyzOf(Tristimulus.white)).every(Rational.isZero) ||
          'Expected a spectral light not parallel to the white, so that mixing it with the white changes the hue, as no spectral light of the observer has the chromaticity of the white'
        );
      }),
    ),
  );

/**
 * A schema of a dominant wavelength and the color-matching functions x̄, ȳ and z̄ of the CIE 1931 2° observer at it, as the CIE publishes them.
 *
 * The library does not hold the table of the observer, so it cannot tell whether the values are the ones of that wavelength.
 *
 * @see https://cie.co.at/eilvterm/17-23-062
 * @see https://cie.co.at/publications/colorimetry-part-1-cie-standard-colorimetric-observers-0
 */
export const DominantWavelengthOptions = wavelengthOptions('a dominant wavelength');

/** A dominant wavelength and the color-matching functions at it, as they are written. */
export type DominantWavelengthOptions = typeof DominantWavelengthOptions.Encoded;

/**
 * A schema of a complementary wavelength and the color-matching functions x̄, ȳ and z̄ of the CIE 1931 2° observer at it, as the CIE publishes them.
 *
 * The library does not hold the table of the observer, so it cannot tell whether the values are the ones of that wavelength.
 *
 * @see https://cie.co.at/eilvterm/17-23-063
 * @see https://cie.co.at/publications/colorimetry-part-1-cie-standard-colorimetric-observers-0
 */
export const ComplementaryWavelengthOptions = wavelengthOptions('a complementary wavelength');

/** A complementary wavelength and the color-matching functions at it, as they are written. */
export type ComplementaryWavelengthOptions = typeof ComplementaryWavelengthOptions.Encoded;

const hueOf = ({ xBar, yBar, zBar }: DominantWavelengthOptions, sense: 1n | -1n): Hue => {
  const spectralLight = Tristimulus.makeUnsafe({ X: xBar, Y: yBar, Z: zBar });
  return {
    spectralLight,
    direction: Tristimulus.scale(spectralLight, Rational.fromBigInt(sense)),
  };
};

/**
 * Gives the hue of a dominant wavelength, whose colors mix the white with the spectral light of the wavelength.
 *
 * @see https://cie.co.at/eilvterm/17-23-062
 */
export const dominantWavelength = (
  options: DominantWavelengthOptions,
): Exit.Exit<Hue, Schema.SchemaError> =>
  Exit.map(Schema.decodeExit(DominantWavelengthOptions)(options, { errors: 'all' }), (row) =>
    hueOf(row, 1n),
  );

/**
 * Gives the hue of a complementary wavelength, such as a purple, whose colors give white when they are mixed with the spectral light of the wavelength.
 *
 * @see https://cie.co.at/eilvterm/17-23-063
 */
export const complementaryWavelength = (
  options: ComplementaryWavelengthOptions,
): Exit.Exit<Hue, Schema.SchemaError> =>
  Exit.map(Schema.decodeExit(ComplementaryWavelengthOptions)(options, { errors: 'all' }), (row) =>
    hueOf(row, -1n),
  );

/** A vector of three exact numbers in a space, which the type alone holds, so that a vector of another space is refused while one written by hand fits any space. */
export type Vector<Space extends string> = Triple.Triple<Rational.Rational> & {
  readonly '~space'?: Space;
};

/** A matrix of three rows that turns a vector of one space into a vector of another. */
export type Matrix<From extends string, To extends string> = Triple.Triple<
  Triple.Triple<Rational.Rational>
> & { readonly '~spaces'?: { readonly from: From; readonly to: To } };

/** Gives tristimulus values as a vector. */
export const xyzOf = (value: Tristimulus.Tristimulus): Vector<'XYZ'> => [value.X, value.Y, value.Z];

/** Turns a vector into another space by a matrix, exactly. */
export const transform = <From extends string, To extends string>(
  matrix: Matrix<From, To>,
  vector: Vector<NoInfer<From>>,
): Vector<To> => Triple.transform(matrix, vector);

/** The chromaticities of the three primaries of a medium. */
export interface Primaries {
  readonly red: Chromaticity.Chromaticity;
  readonly green: Chromaticity.Chromaticity;
  readonly blue: Chromaticity.Chromaticity;
}

/** A white that the matrices of a medium rest on: the one its standard prints, or the exact one of the library. */
export type MediumWhite = 'standard' | 'exact';

/** A space of the linear channels of a medium on a white. */
export type LinearSpace<
  Space extends ColorSpace,
  White extends MediumWhite,
> = `linear ${Space}, ${White} white`;

/** A value relative to the white, whose linear channels are 1, such as a linear channel or a headroom. */
export type RelativeToWhite = Brand.Branded<Rational.Rational, 'relative to the white'>;

/** Brands a value relative to the white, which every function that takes one checks itself. */
export const relativeToWhite = Brand.nominal<RelativeToWhite>();

/**
 * A luminance relative to that of the white, from 0 for black to 1 for the white.
 *
 * @see https://www.w3.org/TR/WCAG22/#dfn-relative-luminance
 */
export type RelativeLuminance = Brand.Branded<Rational.Rational, 'relative luminance'>;

/** Brands a relative luminance, which every function that takes one checks itself. */
export const relativeLuminance = Brand.nominal<RelativeLuminance>();

/** A display color space in which a color is written, with the matrices that follow from its primaries and its white. */
export interface Medium<
  Space extends ColorSpace = ColorSpace,
  White extends MediumWhite = MediumWhite,
> {
  /** The identifier by which CSS writes the medium in `color()`. */
  readonly colorSpace: Space;
  readonly primaries: Primaries;
  readonly white: Chromaticity.Chromaticity;
  /** The matrix from linear channels to tristimulus values relative to the white, whose Y is 1. */
  readonly linearToXyz: Matrix<LinearSpace<Space, White>, 'XYZ'>;
  /** The inverse of `linearToXyz`. */
  readonly xyzToLinear: Matrix<'XYZ', LinearSpace<Space, White>>;
  /** The largest linear channel the medium holds. */
  readonly peak: RelativeToWhite;
}

/** Gives the light of a chromaticity at a Y of 1. */
const lightOf = (chromaticity: Chromaticity.Chromaticity): Vector<'XYZ'> => [
  Rational.divideUnsafe(chromaticity.x, chromaticity.y),
  one,
  Rational.divideUnsafe(Chromaticity.z(chromaticity), chromaticity.y),
];

/** Derives the matrices of a medium from its primaries, scaled so that the three add up to its white. */
const mediumOf = <Space extends ColorSpace, White extends MediumWhite>(
  colorSpace: Space,
  primaries: Primaries,
  white: Chromaticity.Chromaticity,
  peak: RelativeToWhite,
): Medium<Space, White> => {
  const lights = Triple.map([primaries.red, primaries.green, primaries.blue], lightOf);
  const amounts = Triple.transform(Triple.inverse(Triple.transpose(lights)), lightOf(white));
  const linearToXyz = Triple.transpose(Triple.zipWith(lights, amounts, Triple.scale));
  return {
    colorSpace,
    primaries,
    white,
    linearToXyz,
    xyzToLinear: Triple.inverse(linearToXyz),
    peak,
  };
};

const chromaticity = (x: string, y: string): Chromaticity.Chromaticity =>
  Chromaticity.makeUnsafe({ x: Decimal.read(x), y: Decimal.read(y) });

/**
 * The white of every standard medium, D65 rounded as the standards print it, so that conversions match the browsers to the last bit. `Chromaticity.white` differs from it in the fifth decimal place.
 *
 * @see https://www.w3.org/TR/2026/CRD-css-color-4-20261103/#d65
 */
export const standardWhiteChromaticity: Chromaticity.Chromaticity = chromaticity('0.3127', '0.329');

/** The level of the white, the default headroom of `purest`, at which a color is no brighter in HDR than in SDR. */
export const whiteLevel: RelativeToWhite = relativeToWhite(one);

/**
 * sRGB on the white of its standard.
 *
 * @see https://www.w3.org/TR/2026/CRD-css-color-4-20261103/#predefined-sRGB
 */
export const srgb: Medium<'srgb', 'standard'> = mediumOf(
  'srgb',
  {
    red: chromaticity('0.64', '0.33'),
    green: chromaticity('0.3', '0.6'),
    blue: chromaticity('0.15', '0.06'),
  },
  standardWhiteChromaticity,
  whiteLevel,
);

/**
 * Display P3 on the white of its standard.
 *
 * @see https://www.w3.org/TR/2026/CRD-css-color-4-20261103/#predefined-display-p3
 */
export const displayP3: Medium<'display-p3', 'standard'> = mediumOf(
  'display-p3',
  {
    red: chromaticity('0.68', '0.32'),
    green: chromaticity('0.265', '0.69'),
    blue: chromaticity('0.15', '0.06'),
  },
  standardWhiteChromaticity,
  whiteLevel,
);

/**
 * Rec. 2020 on the white of its standard.
 *
 * @see https://www.itu.int/rec/R-REC-BT.2020-2-201510-I/en
 * @see https://www.w3.org/TR/2026/CRD-css-color-4-20261103/#predefined-rec2020
 */
export const rec2020: Medium<'rec2020', 'standard'> = mediumOf(
  'rec2020',
  {
    red: chromaticity('0.708', '0.292'),
    green: chromaticity('0.17', '0.797'),
    blue: chromaticity('0.131', '0.046'),
  },
  standardWhiteChromaticity,
  whiteLevel,
);

/**
 * BT.2100 with PQ on the white of its standard. PQ encodes absolute luminance, so the white of the library is shown at HDR Reference White and the peak lies far above it.
 *
 * @see https://www.itu.int/rec/R-REC-BT.2100-3-202502-I/en
 * @see https://www.w3.org/TR/2026/WD-css-color-hdr-1-20261026/#rec2100-pq
 */
export const rec2100Pq: Medium<'rec2100-pq', 'standard'> = mediumOf(
  'rec2100-pq',
  rec2020.primaries,
  standardWhiteChromaticity,
  relativeToWhite(Rational.divideUnsafe(pqPeakLuminance, referenceWhiteLuminance)),
);

/**
 * BT.2100 with HLG on the white of its standard. How far HLG reaches above the white depends on the display, so the peak is the white.
 *
 * @see https://www.itu.int/rec/R-REC-BT.2100-3-202502-I/en
 * @see https://www.w3.org/TR/2026/WD-css-color-hdr-1-20261026/#rec2100-hlg
 */
export const rec2100Hlg: Medium<'rec2100-hlg', 'standard'> = mediumOf(
  'rec2100-hlg',
  rec2020.primaries,
  standardWhiteChromaticity,
  whiteLevel,
);

/** Puts a medium on the exact white of the library, `Chromaticity.white`. A browser still reads its colors on the white of the standard, which moves them in the fifth decimal place. */
export const onExactWhite = <Space extends ColorSpace>(
  medium: Medium<Space>,
): Medium<Space, 'exact'> =>
  mediumOf(medium.colorSpace, medium.primaries, Chromaticity.white, medium.peak);

/**
 * The bits of the deepest channel that colors are judged in, the most that a format such as PNG holds.
 *
 * @see https://www.w3.org/TR/png-3/#11IHDR
 */
export const deepestChannelBits = 16;

/** The decimal places of every number of a color: the fewest at which every step of the deepest channel reads back as itself, those at which a unit of the last place is below a step. */
export const decimalPlaces: number = String(2 ** deepestChannelBits - 1).length;

/** A color proven to lie in the gamut of a medium. */
export type InGamut<M extends Medium> = Brand.Branded<
  Tristimulus.Tristimulus,
  `in the gamut of ${NonNullable<M['xyzToLinear']['~spaces']>['to']}`
>;

/** A failure of a color that lies outside the gamut of a medium. */
export class OutOfGamut extends Schema.TaggedError<OutOfGamut, { readonly brand: unique symbol }>()(
  'OutOfGamut',
  {
    /** The identifier of the medium. */
    medium: Schema.String,
    /** The first channel that leaves the gamut, and its value. */
    message: Schema.String,
  },
) {}

/** Marks a color as proven to lie in the gamut of a medium. The brand exists in the type alone, which the signature adds. */
function markInGamut<M extends Medium>(medium: M, color: Tristimulus.Tristimulus): InGamut<M>;
function markInGamut(_medium: Medium, color: Tristimulus.Tristimulus): Tristimulus.Tristimulus {
  return color;
}

/** Gives the color of linear channels that are known to lie in the gamut of a medium. */
const colorOf = <M extends Medium>(
  medium: M,
  channels: Triple.Triple<Rational.Rational>,
): InGamut<M> => {
  const [X, Y, Z] = Triple.transform(medium.linearToXyz, channels);
  return markInGamut(medium, Tristimulus.makeUnsafe({ X, Y, Z }));
};

/** Proves that a color lies in the gamut of a medium, every linear channel from 0 to its peak, or fails with the first channel that leaves it. */
export const inGamut = <M extends Medium>(
  medium: M,
  color: Tristimulus.Tristimulus,
): Exit.Exit<InGamut<M>, OutOfGamut> => {
  const channels = transform(medium.xyzToLinear, xyzOf(color));
  const outside = channels.findIndex(
    (channel) => !Rational.between(channel, { minimum: zero, maximum: medium.peak }),
  );
  const channel = channels[outside];
  return channel === undefined
    ? Exit.succeed(markInGamut(medium, color))
    : Exit.fail(
        new OutOfGamut({
          medium: medium.colorSpace,
          message: `Expected a color within the gamut of ${medium.colorSpace}, each linear channel from 0 to ${Decimal.write(medium.peak, decimalPlaces)}; its ${['red', 'green', 'blue'][outside]} channel is ${Decimal.write(channel, decimalPlaces)}`,
        }),
      );
};

const written = (medium: Medium, color: Tristimulus.Tristimulus): string => {
  const steps = 10n ** BigInt(decimalPlaces);
  const channels = Triple.map(transform(medium.xyzToLinear, xyzOf(color)), (channel) => {
    const encoded = encode[medium.colorSpace](channel);
    return Decimal.write(
      Rational.isRational(encoded)
        ? encoded
        : Rational.makeUnsafe(Real.round(encoded, steps), steps),
      decimalPlaces,
    );
  });
  return `color(${medium.colorSpace} ${channels.join(' ')})`;
};

/**
 * Gives a color in the CSS syntax of a medium, such as `color(srgb 1 0.5 0)`, each channel encoded exactly and then rounded to `decimalPlaces` decimal places, from halfway toward +∞.
 *
 * @see https://www.w3.org/TR/2026/CRD-css-color-4-20261103/#serializing-color-function-values
 */
export const write = <M extends Medium>(medium: M, color: InGamut<NoInfer<M>>): string =>
  written(medium, color);

/**
 * A schema of a hue and a headroom, the largest linear channel that its purest color may reach. The hue is taken as `dominantWavelength` and `complementaryWavelength` make it.
 *
 * A headroom above the white is bounded by more than the medium. WCAG 2.2 defines no contrast there, a display may show less, a reader can lower it by `dynamic-range-limit`, and a color that flashes fails Three Flashes far sooner.
 *
 * @see https://www.w3.org/TR/2026/WD-css-color-hdr-1-20261026/#propdef-dynamic-range-limit
 * @see https://www.w3.org/TR/WCAG22/#three-flashes
 */
export const PurestOptions = Schema.Struct({
  hue: Schema.declare(
    (input): input is Hue =>
      Predicate.hasProperty(input, 'spectralLight') && Predicate.hasProperty(input, 'direction'),
  ),
  /** The largest linear channel relative to the white, `whiteLevel` by default. */
  headroom: Schema.optionalKey(
    Schema.declare((input): input is RelativeToWhite => Rational.isRational(input)).pipe(
      Schema.check(
        RationalCheck.isGreaterThan(zero, {
          message:
            'Expected a positive headroom, so that the color gives off light, as the purest color of a hue is not black',
        }),
      ),
    ),
  ),
});

/** A hue and a headroom, as they are written. */
export type PurestOptions = typeof PurestOptions.Encoded;

const PurestInMedium = Schema.Struct({
  ...PurestOptions.fields,
  medium: Schema.declare(
    (input): input is Medium =>
      Predicate.hasProperty(input, 'colorSpace') &&
      Predicate.hasProperty(input, 'xyzToLinear') &&
      Predicate.hasProperty(input, 'linearToXyz') &&
      Predicate.hasProperty(input, 'peak'),
  ),
}).pipe(
  Schema.check(
    Schema.makeFilter(({ headroom = whiteLevel, medium }) => {
      if (Rational.isLessThanOrEqualTo(headroom, medium.peak)) {
        return true;
      }
      const reason =
        medium.colorSpace === 'rec2100-pq'
          ? 'as BT.2100 encodes no luminance above 10 000 cd/m²'
          : medium.colorSpace === 'rec2100-hlg'
            ? 'as how far HLG reaches above the white is not decided yet'
            : 'as its channels reach no further than its white';
      const peak = Rational.isInteger(medium.peak)
        ? medium.peak.numerator
        : Rational.format(medium.peak);
      return {
        path: ['headroom'],
        issue: `Expected a headroom of at most ${peak} for ${medium.colorSpace}, so that the color stays within the medium, ${reason}`,
      };
    }),
  ),
);

/** A color apart from any medium, which gives a color in the gamut of each or a failure once `inMedium`, `inMedia`, or `writeMedia` evaluates it. */
export interface Definition<E = never> {
  readonly rule: <M extends Medium>(medium: M) => Exit.Exit<InGamut<M>, E>;
}

/**
 * Defines the purest color of a hue in every medium at the highest luminance that the headroom allows, exactly, or a failure where the headroom exceeds the peak of the medium.
 *
 * The color goes from the white in the direction of the hue until a linear channel reaches 0, and is then scaled until its largest channel reaches the headroom. The direction itself is the purest color where it lowers no channel, as the spectral light then lies in the gamut.
 */
export const purest = (options: PurestOptions): Definition<Schema.SchemaError> => ({
  rule: (medium) =>
    Exit.map(
      Schema.decodeExit(PurestInMedium)({ ...options, medium }, { errors: 'all' }),
      ({ hue, headroom = whiteLevel }) => {
        const white = transform(medium.xyzToLinear, xyzOf(Tristimulus.white));
        const direction = transform(medium.xyzToLinear, xyzOf(hue.direction));
        const limits = Triple.zipWith(white, direction, (level, change) =>
          Rational.isNegative(change)
            ? [Rational.divideUnsafe(level, Rational.negate(change))]
            : [],
        ).flat();
        const channels = Array.isArrayNonEmpty(limits)
          ? Triple.zipWith(
              white,
              Triple.scale(direction, Array.min(limits, Rational.Order)),
              Rational.sum,
            )
          : direction;
        const largest = Array.max(channels, Rational.Order);
        return colorOf(medium, Triple.scale(channels, Rational.divideUnsafe(headroom, largest)));
      },
    ),
});

/** Creates a definition from a rule that gives for every medium a color in its gamut, as `inGamut` proves it. A rule that does not finish synchronously fails with a defect. */
export const define = <E>(
  rule: <M extends Medium>(medium: M) => Effect.Effect<InGamut<M>, E>,
): Definition<E> => ({
  rule: (medium) => Effect.runSyncExit(rule(medium)),
});

/** The white of each medium, whose linear channels are all 1. */
export const white: Definition = {
  rule: (medium) => Exit.succeed(colorOf(medium, [one, one, one])),
};

/** A failure of a mixture that gives off no light, so that no scale brings it to a luminance. */
export class BlackMixture extends Schema.TaggedError<
  BlackMixture,
  { readonly brand: unique symbol }
>()('BlackMixture', {
  /** The identifier of the medium. */
  medium: Schema.String,
  message: Schema.String,
}) {}

/** A schema of the amounts of a mixture: the share of the tint, which sets its chromaticity, and its relative luminance. */
export const MixAmounts = Schema.Struct({
  /** The share of the tint from 0 to 1, the percentage of the tint in `color-mix()` over 100. */
  share: Schema.Rational.pipe(
    Schema.check(
      RationalCheck.isBetween(
        { minimum: zero, maximum: one },
        {
          message:
            'Expected a share of the tint from 0 to 1, as the percentage of the tint in color-mix() runs from 0% to 100%',
        },
      ),
    ),
  ),
  /** The relative luminance that the mixture is scaled to, above 0 and at most 1. */
  luminance: Schema.Rational.pipe(
    Schema.check(
      RationalCheck.isGreaterThan(zero, {
        message: 'Expected a positive luminance, so that the surface gives off light',
      }),
      RationalCheck.isLessThanOrEqualTo(one, {
        message:
          'Expected a luminance of at most 1, the luminance of the white, as a surface is no brighter than the white',
      }),
    ),
    Schema.brand('relative luminance'),
  ),
});

/** The amounts of a mixture, as `mix` takes them. */
export type MixAmounts = typeof MixAmounts.Type;

/** The colors and the amounts of a mixture. */
export interface MixOptions<EBase, ETint> extends MixAmounts {
  /** The color that the tint is mixed into, such as `white`. */
  readonly base: Definition<EBase>;
  /** The color mixed into the base, such as a brand. */
  readonly tint: Definition<ETint>;
}

/**
 * Combines two colors in each medium as lights mix, as `color-mix()` does in `xyz-d65`, and scales the mixture to a relative luminance, which CSS does not. It fails where a color fails, the amounts are refused, the mixture is black, or it leaves the gamut.
 *
 * @see https://www.w3.org/TR/2026/WD-css-color-5-20261029/#color-mix-result
 */
export const mix = <EBase, ETint>(
  options: MixOptions<EBase, ETint>,
): Definition<EBase | ETint | Schema.SchemaError | BlackMixture | OutOfGamut> =>
  define((medium) =>
    Effect.gen(function* () {
      const { share, luminance } = yield* Schema.decodeExit(MixAmounts)(
        { share: options.share, luminance: options.luminance },
        { errors: 'all' },
      );
      const base = yield* options.base.rule(medium);
      const tint = yield* options.tint.rule(medium);
      const mixture = Tristimulus.add(
        Tristimulus.scale(base, Rational.subtract(one, share)),
        Tristimulus.scale(tint, share),
      );
      // Every primary has a positive Y, so only black has a Y of 0 in a gamut.
      if (Rational.isZero(mixture.Y)) {
        return yield* new BlackMixture({
          medium: medium.colorSpace,
          message: `Expected a mixture that gives off light, so that it can be scaled to a luminance; its base and tint mix to black in ${medium.colorSpace}`,
        });
      }
      return yield* inGamut(
        medium,
        Tristimulus.scale(mixture, Rational.divideUnsafe(luminance, mixture.Y)),
      );
    }),
  );

/** The media of the library by name, each on the white of its standard. */
export const media = { srgb, displayP3, rec2020, rec2100Pq, rec2100Hlg } as const;

/** A name of a medium in `media`. */
export type MediumName = keyof typeof media;

/** Gives a definition exceptions for some media, each on either white, by the names of `media`. */
export function byMedium<
  E,
  Exceptions extends { readonly [Name in MediumName]?: Definition<unknown> },
>(
  definition: Definition<E>,
  exceptions: Exceptions & { readonly [Name in Exclude<keyof Exceptions, MediumName>]: never },
): Definition<
  | E
  | {
      readonly [Name in keyof Exceptions]: Exceptions[Name] extends Definition<infer F> ? F : never;
    }[keyof Exceptions]
>;
export function byMedium(
  definition: Definition<unknown>,
  exceptions: { readonly [Name in MediumName]?: Definition<unknown> },
): Definition<unknown> {
  return {
    rule: (medium) => {
      const name = Record.keys(media).find((name) => media[name].colorSpace === medium.colorSpace);
      return ((name && exceptions[name]) ?? definition).rule(medium);
    },
  };
}

/** Evaluates a definition in one medium, for further computation such as contrast. */
export const inMedium = <E, M extends Medium>(
  definition: Definition<E>,
  medium: M,
): Exit.Exit<InGamut<M>, E> => definition.rule(medium);

/** A failure of a definition in a medium. */
export class FailedInMedium<E, Name extends string = MediumName> extends Data.TaggedError(
  'FailedInMedium',
)<{
  /** The name of the medium. */
  readonly medium: Name;
  /** The failure of the definition there. */
  readonly error: E;
  /** The name of the medium followed by the reason. */
  readonly message: string;
}> {}

/** Evaluates a definition in every medium of a record, `media` by default, or fails with every medium it fails in, in the order of the record. */
export function inMedia<E>(
  definition: Definition<E>,
): Exit.Exit<{ readonly [Name in MediumName]: InGamut<(typeof media)[Name]> }, FailedInMedium<E>>;
export function inMedia<E, Selected extends { readonly [name: string]: Medium }>(
  definition: Definition<E>,
  selected: Selected,
): Exit.Exit<
  { readonly [Name in keyof Selected]: InGamut<Selected[Name]> },
  FailedInMedium<E, keyof Selected & string>
>;
export function inMedia<E>(
  definition: Definition<E>,
  selected: { readonly [name: string]: Medium } = media,
): Exit.Exit<{ readonly [name: string]: Tristimulus.Tristimulus }, FailedInMedium<E, string>> {
  const evaluated = Record.map(selected, (medium, name) =>
    Exit.mapError(definition.rule(medium), (error) => {
      const reason = Predicate.hasProperty(error, 'message') ? error.message : error;
      return new FailedInMedium({
        medium: name,
        error,
        message: `In ${name}: ${Predicate.isString(reason) ? reason : 'the definition failed'}`,
      });
    }),
  );
  const causes = Record.values(evaluated)
    .filter(Exit.isFailure)
    .map(({ cause }) => cause);
  return Array.isArrayNonEmpty(causes)
    ? Exit.failCause(causes.reduce((all, cause) => Cause.combine(all, cause)))
    : Exit.succeed(Record.getSomes(Record.map(evaluated, Exit.getSuccess)));
}

/** Writes a definition in CSS in every medium of a record, `media` by default, or fails as `inMedia` does. */
export function writeMedia<E>(
  definition: Definition<E>,
): Exit.Exit<{ readonly [Name in MediumName]: string }, FailedInMedium<E>>;
export function writeMedia<E, Selected extends { readonly [name: string]: Medium }>(
  definition: Definition<E>,
  selected: Selected,
): Exit.Exit<
  { readonly [Name in keyof Selected]: string },
  FailedInMedium<E, keyof Selected & string>
>;
export function writeMedia<E>(
  definition: Definition<E>,
  selected: { readonly [name: string]: Medium } = media,
): Exit.Exit<{ readonly [name: string]: string }, FailedInMedium<E, string>> {
  return Exit.map(inMedia(definition, selected), (colors) =>
    Record.intersection(selected, colors, written),
  );
}
