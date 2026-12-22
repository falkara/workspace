import {
  BigDecimal,
  Effect,
  Exit,
  Function,
  Option,
  Rational,
  Schema,
  SchemaIssue,
  SchemaTransformation,
  Struct,
} from 'effect';

import * as Colorimetry from '#src/Colorimetry';
import {
  type Contrast,
  contrastFlare,
  exactContrast,
  luminanceOf,
  roundedContrast,
  roundedLuminanceOf,
} from '#src/Contrast';
import type { Oklch } from '#src/Coordinates';
import * as Decimal from '#src/Decimal';
import * as Length from '#src/Length';
import { directionOf, isNearSrgb, linearSrgbOf } from '#src/Oklch';
import * as RationalCheck from '#src/RationalCheck';
import * as Real from '#src/Real';
import { closestShade } from '#src/Shade';
import * as Typography from '#src/Typography';

export { contrastFlare, encodedTransferThreshold, luminanceWeights } from '#src/Contrast';
export { channelSteps, gamutTolerance, halfTurns, lmsToXyz, oklabToLms } from '#src/Oklch';

const zero = Rational.fromBigInt(0n);
const one = Rational.fromBigInt(1n);
const hundred = Rational.fromBigInt(100n);

/**
 * The contrast ratio that WCAG 2.2 Contrast (Enhanced) requires for text.
 *
 * @see https://www.w3.org/TR/WCAG22/#contrast-enhanced
 */
export const enhancedContrastRatio = Rational.fromBigInt(7n);

/**
 * The contrast ratio that WCAG 2.2 Contrast (Enhanced) requires for large-scale text.
 *
 * @see https://www.w3.org/TR/WCAG22/#contrast-enhanced
 */
export const largeTextEnhancedContrastRatio = Rational.makeUnsafe(9n, 2n);

/**
 * The font size in points from which WCAG 2.2 counts text as large-scale.
 *
 * @see https://www.w3.org/TR/WCAG22/#dfn-large-scale
 */
export const largeTextPointSize = Rational.fromBigInt(18n);

/**
 * The font size in points from which WCAG 2.2 counts bold text as large-scale.
 *
 * @see https://www.w3.org/TR/WCAG22/#dfn-large-scale
 */
export const largeBoldTextPointSize = Rational.fromBigInt(14n);

/** The font size in CSS pixels from which text is large-scale. */
export const largeTextSize = Rational.multiply(largeTextPointSize, Length.point);

/** The font size in CSS pixels from which bold text is large-scale. */
export const largeBoldTextSize = Rational.multiply(largeBoldTextPointSize, Length.point);

/**
 * The chroma that 100% stands for in oklch().
 *
 * @see https://www.w3.org/TR/2026/CRD-css-color-4-20261103/#specifying-oklab-oklch
 */
export const fullChroma = Rational.makeUnsafe(2n, 5n);

/** The largest contrast ratio, of a relative luminance of 1 against one of 0. */
export const maximumContrastRatio = Rational.divideUnsafe(
  Rational.sum(one, contrastFlare),
  contrastFlare,
);

/** A schema of a rational number that CSS writes exactly, in decimal. */
const FiniteDecimal = Schema.Rational.pipe(
  Schema.check(
    Schema.makeFilter(
      (value) =>
        Decimal.isFinite(value) ||
        'Expected a number whose decimal expansion ends, as CSS writes numbers in decimal',
    ),
  ),
);

const hueUnits = ['deg', 'grad', 'rad', 'turn'] as const;

const channelsOf = Function.memoize((color: Oklch) =>
  linearSrgbOf(color.lightness, color.chroma, directionOf(color)),
);

const Components = Schema.Struct({
  /** The lightness, from 0 for black to 1 for white. */
  lightness: FiniteDecimal,
  /** The chroma, 0 for a gray. */
  chroma: FiniteDecimal,
  /** The hue in its unit of angle. */
  hue: FiniteDecimal,
  /** The unit of angle of the hue. */
  hueUnit: Schema.Literals(hueUnits),
  /** The alpha, from 0 for transparent to 1 for opaque. */
  alpha: FiniteDecimal,
}).pipe(
  Schema.check(
    Schema.makeFilter(
      ({ alpha }) =>
        Rational.isGreaterThanOrEqualTo(alpha, one) ||
        'Expected an opaque color, as WCAG 2.2 defines no contrast for a translucent one',
    ),
    Schema.makeFilter(
      (color) =>
        isNearSrgb(channelsOf(color)) ||
        'Expected a color within sRGB, the color space whose relative luminance WCAG 2.2 gives and in which it asks authors to evaluate contrast unless another is known to be used',
    ),
  ),
);

/** The syntax of a color in oklch(), its numbers and its whitespace as CSS Syntax reads them. */
const syntax = (() => {
  const number = String.raw`[+-]?(?:\d+(?:\.\d+)?|\.\d+)(?:e[+-]?\d+)?`;
  const space = String.raw`[\t\n\f\r ]`;
  const component = (name: string, unit = '%'): string =>
    `(?:(?<${name}>${number})(?<${name}Unit>${unit})?|none)`;
  const components = [
    component('lightness'),
    component('chroma'),
    component('hue', hueUnits.join('|')),
  ].join(`${space}+`);
  const alpha = `(?<slash>/)${space}*${component('alpha')}${space}*`;
  return new RegExp(String.raw`^oklch\(${space}*${components}${space}*(?:${alpha})?\)$`, 'i');
})();

const decodeComponents = (
  groups: Readonly<Record<string, string | undefined>>,
): Option.Option<typeof Components.Type> => {
  const read = (name: string, whole = one): Option.Option<Rational.Rational> =>
    Option.map(BigDecimal.fromString(groups[name] ?? '0'), (decimal) => {
      const value = Rational.fromBigDecimal(decimal);
      return groups[`${name}Unit`] === '%'
        ? Rational.divideUnsafe(Rational.multiply(value, whole), hundred)
        : value;
    });
  const range = { minimum: zero, maximum: one };
  return Option.map(
    Option.all({
      lightness: read('lightness'),
      chroma: read('chroma', fullChroma),
      hue: read('hue'),
      alpha: groups['slash'] === undefined ? Option.some(one) : read('alpha'),
    }),
    ({ lightness, chroma, hue, alpha }) => ({
      lightness: Rational.clamp(lightness, range),
      chroma: Rational.max(chroma, zero),
      hue,
      hueUnit: hueUnits.find((unit) => unit === groups['hueUnit']?.toLowerCase()) ?? 'deg',
      alpha: Rational.clamp(alpha, range),
    }),
  );
};

const writeComponents = ({ lightness, chroma, hue, hueUnit }: Oklch): string =>
  `${[lightness, chroma, hue].map(Decimal.writeExactly).join(' ')}${hueUnit === 'deg' ? '' : hueUnit}`;

/**
 * A schema of an opaque color within sRGB in the syntax of oklch(), decoded into its components as CSS Color 4 reads them and encoded exactly.
 *
 * A component is a number, a percentage, or `none`, never a math function, and a relative color is refused, as a browser alone computes the two.
 *
 * @see https://www.w3.org/TR/2026/CRD-css-color-4-20261103/#specifying-oklab-oklch
 */
export const Color = Schema.String.pipe(
  Schema.decodeTo(
    Components,
    SchemaTransformation.transformEffect({
      decode: (color, options) => {
        const refuse = (message: string) =>
          Effect.fail(new SchemaIssue.InvalidValue({ message }, color, options));
        const groups = syntax.exec(color)?.groups;
        return groups === undefined
          ? refuse(
              'Expected a color written in oklch() as CSS Color 4 writes it, such as oklch(64% 0.17 147), with no math function or relative color',
            )
          : Option.match(decodeComponents(groups), {
              onNone: () =>
                refuse(
                  'Expected each number within the range BigDecimal reads exactly, an exponent of at most 10000 either way',
                ),
              onSome: Effect.succeed,
            });
      },
      encode: (color) =>
        Effect.succeed(`oklch(${writeComponents(color)} / ${Decimal.writeExactly(color.alpha)})`),
    }),
  ),
);

/** A color as its components. */
export type Color = typeof Color.Type;

const ChannelBits = Schema.Int.pipe(
  Schema.check(
    Schema.isBetween(
      { minimum: 1, maximum: Colorimetry.deepestChannelBits },
      {
        message: `Expected from 1 to ${Colorimetry.deepestChannelBits} bits per channel, as displays and image formats hold them`,
      },
    ),
  ),
);

/** A schema of the color of a text and the color behind it. */
export const Colors = Schema.Struct({
  /** The color of the text. */
  text: Color,
  /** The color of the background. */
  background: Color,
  /** The bits of a channel of the display or the tool that the colors are judged on, 8 for a color in hex. The exact colors are judged by default. */
  channelBits: Schema.optional(ChannelBits),
});

/** The color of a text and the color behind it, as they are written. */
export type Colors = typeof Colors.Encoded;

const contrastOf = ({ text, background, channelBits }: typeof Colors.Type): Contrast => {
  if (channelBits === undefined) {
    return exactContrast(luminanceOf(channelsOf(text)), luminanceOf(channelsOf(background)));
  }
  const steps = 2n ** BigInt(channelBits) - 1n;
  return roundedContrast(
    roundedLuminanceOf(channelsOf(text), steps),
    roundedLuminanceOf(channelsOf(background), steps),
  );
};

/**
 * Gives the contrast ratio of a text over its background, the number of JavaScript nearest to the exact one.
 *
 * The matrices of CSS Color 4 put white slightly below a relative luminance of 1, so black against white gives 20.999999999999993. Whether a contrast is high enough is decided on the exact ratio, by `reaches` or `verify`.
 *
 * @see https://www.w3.org/TR/WCAG22/#dfn-contrast-ratio
 */
export const contrast = (text: string, background: string): Exit.Exit<number, Schema.SchemaError> =>
  Exit.map(Schema.decodeExit(Colors)({ text, background }, { errors: 'all' }), (colors) =>
    Real.nearestNumber(contrastOf(colors).ratio),
  );

const writeRatio = (ratio: Rational.Rational): string =>
  `${Decimal.write(ratio, Colorimetry.decimalPlaces)}:1`;

const Threshold = Schema.Struct({
  ...Colors.fields,
  /** The contrast ratio that the colors are to reach. */
  ratio: Schema.Rational.pipe(
    Schema.check(
      RationalCheck.isBetween(
        { minimum: one, maximum: maximumContrastRatio },
        {
          message: `Expected a contrast ratio from 1:1 to ${writeRatio(maximumContrastRatio)}, the range of the contrast WCAG 2.2 defines`,
        },
      ),
    ),
  ),
});

/** Tells whether the contrast of a text over its background is at least a ratio. The colors are judged as `verify` judges them. */
export const reaches: {
  (ratio: Rational.Rational): (colors: Colors) => Exit.Exit<boolean, Schema.SchemaError>;
  (colors: Colors, ratio: Rational.Rational): Exit.Exit<boolean, Schema.SchemaError>;
} = Function.dual(
  2,
  (colors: Colors, ratio: Rational.Rational): Exit.Exit<boolean, Schema.SchemaError> =>
    Exit.map(Schema.decodeExit(Threshold)({ ...colors, ratio }, { errors: 'all' }), (threshold) =>
      contrastOf(threshold).isAtLeast(threshold.ratio),
    ),
);

const TextStep = Typography.Step.mapFields(Struct.omit(['position']), {
  unsafePreserveChecks: true,
});

/** The fields that the text of a pair and the text of a shade share. */
const textFields = {
  /** The color of the background. */
  background: Color,
  /** The step of the type scale that the text is set in. */
  step: TextStep,
  /** The font weight of the text, bold from the weight of the keyword `bold` of CSS Fonts. */
  fontWeight: Schema.Finite.pipe(
    Schema.check(
      Schema.isBetween(
        { minimum: Typography.minimumFontWeight, maximum: Typography.maximumFontWeight },
        {
          message: `Expected a font weight from ${Typography.minimumFontWeight} to ${Typography.maximumFontWeight}, as CSS Fonts allows`,
        },
      ),
    ),
  ),
  /** A contrast ratio above the one that WCAG 2.2 requires, which the project asks for. */
  minimumContrast: Schema.optional(
    Schema.Rational.pipe(
      Schema.check(
        RationalCheck.isLessThanOrEqualTo(maximumContrastRatio, {
          message: `Expected a minimum contrast of at most ${writeRatio(maximumContrastRatio)}, the largest contrast WCAG 2.2 defines, of black against white`,
        }),
      ),
    ),
  ),
};

/** A text as the contrast that it needs depends on it. */
interface Text {
  readonly step: typeof TextStep.Type;
  readonly fontWeight: number;
  readonly minimumContrast?: Rational.Rational | undefined;
}

/** Gives the contrast ratio that WCAG 2.2 Contrast (Enhanced) requires for a text at its smallest size. */
const enhancedContrastOf = ({ step, fontWeight }: Text): Rational.Rational =>
  Rational.isGreaterThanOrEqualTo(
    step.minimumSize,
    fontWeight >= Typography.boldFontWeight ? largeBoldTextSize : largeTextSize,
  )
    ? largeTextEnhancedContrastRatio
    : enhancedContrastRatio;

const requiredContrastOf = (text: Text): Rational.Rational =>
  text.minimumContrast ?? enhancedContrastOf(text);

const describe = ({ step, fontWeight }: Text): string =>
  `text of ${Decimal.write(step.minimumSize, Typography.decimalPlaces)} px at weight ${fontWeight}`;

const isStrictEnough = Schema.makeFilter(
  (text: Text) =>
    Rational.isGreaterThanOrEqualTo(requiredContrastOf(text), enhancedContrastOf(text)) || {
      path: ['minimumContrast'],
      issue: `Expected a minimum contrast of at least ${writeRatio(enhancedContrastOf(text))}, the ratio WCAG 2.2 Contrast (Enhanced) requires for ${describe(text)}`,
    },
);

/** A schema of a text and its background, whose contrast `verify` decides. */
export const Pair = Schema.Struct({
  /** The color of the text. */
  text: Color,
  ...textFields,
  /** The bits of a channel of the display or the tool that the colors are judged on, 8 for a color in hex. The exact colors are judged by default. */
  channelBits: Schema.optional(ChannelBits),
}).pipe(Schema.check(isStrictEnough));

/** A text and its background, as they are written. */
export type Pair = typeof Pair.Encoded;

/** A failure of a pair whose contrast is below the one that its text needs. */
export class ContrastShortfall extends Schema.TaggedError<
  ContrastShortfall,
  { readonly brand: unique symbol }
>()('ContrastShortfall', {
  /** The contrast ratio of the pair, the number of JavaScript nearest to it. */
  contrast: Schema.Finite,
  /** The contrast ratio that the text needs. */
  requiredContrast: Schema.Rational,
  message: Schema.String,
}) {}

/**
 * Gives the contrast ratio of a text over its background, as `contrast` does, or fails where it is below the one that WCAG 2.2 Contrast (Enhanced) requires or the project asks for.
 *
 * The exact ratio decides, and one that no display can tell from the required one counts as high enough. With bits per channel, the colors are judged as a display or a tool holds them, every channel rounded to the nearest step, and up where no display can tell it from halfway.
 *
 * @see https://www.w3.org/TR/WCAG22/#contrast-enhanced
 */
export const verify = (pair: Pair): Exit.Exit<number, Schema.SchemaError | ContrastShortfall> =>
  Exit.match(Schema.decodeExit(Pair)(pair, { errors: 'all' }), {
    onFailure: Exit.failCause,
    onSuccess: (colors) => {
      const { ratio, isAtLeast } = contrastOf(colors);
      const contrast = Real.nearestNumber(ratio);
      const requiredContrast = requiredContrastOf(colors);
      return isAtLeast(requiredContrast)
        ? Exit.succeed(contrast)
        : Exit.fail(
            new ContrastShortfall({
              contrast,
              requiredContrast,
              message: `Expected a contrast of at least ${writeRatio(requiredContrast)}${
                colors.minimumContrast === undefined
                  ? ` for ${describe(colors)}, as WCAG 2.2 Contrast (Enhanced) requires`
                  : ', the ratio the project asks for'
              }`,
            }),
          );
    },
  });

/** A failure of a color no shade of which has the contrast that its text needs. */
export class NoLegibleShade extends Schema.TaggedError<
  NoLegibleShade,
  { readonly brand: unique symbol }
>()('NoLegibleShade', {
  /** The contrast ratio that the text needs. */
  requiredContrast: Schema.Rational,
  message: Schema.String,
}) {}

/** A schema of a color and the text that a shade of it is to set. */
export const Brand = Schema.Struct({
  /** The color whose shade is sought. */
  color: Color,
  ...textFields,
}).pipe(Schema.check(isStrictEnough));

/** A color and the text that a shade of it is to set, as they are written. */
export type Brand = typeof Brand.Encoded;

/**
 * Finds the shade of a color for a text and writes it in oklch(): of the colors of its hue whose contrast is high enough for the text, the closest to it by deltaEOK. It fails where no shade has the contrast.
 *
 * A shade keeps the chroma of the color, reduced only where sRGB does not hold it. Its contrast is high enough both exactly and once the shade and the background are written in hex, however a tool rounds their channels.
 *
 * @see https://www.w3.org/TR/2026/CRD-css-color-4-20261103/#color-difference-OK
 * @see https://www.w3.org/TR/2026/CRD-css-color-4-20261103/#css-gamut-mapping-algorithms
 */
export const shade = (brand: Brand): Exit.Exit<string, Schema.SchemaError | NoLegibleShade> =>
  Exit.match(Schema.decodeExit(Brand)(brand, { errors: 'all' }), {
    onFailure: Exit.failCause,
    onSuccess: (colors) => {
      const { color, background, minimumContrast } = colors;
      const requiredContrast = requiredContrastOf(colors);
      const closest = closestShade(color, channelsOf(background), requiredContrast);
      return closest === undefined
        ? Exit.fail(
            new NoLegibleShade({
              requiredContrast,
              message: `Expected a background against which a shade of the color within sRGB reaches ${writeRatio(requiredContrast)}, the contrast ${
                minimumContrast === undefined
                  ? `WCAG 2.2 Contrast (Enhanced) requires for ${describe(colors)}`
                  : 'the project asks for'
              }`,
            }),
          )
        : Exit.succeed(
            `oklch(${writeComponents({ ...color, lightness: closest.lightness, chroma: closest.chroma })})`,
          );
    },
  });
