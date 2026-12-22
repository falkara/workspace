import { Array, BigInt as Integer, Order, Predicate, Rational } from 'effect';

import * as Colorimetry from '#src/Colorimetry';
import * as Contrast from '#src/Contrast';
import type * as Coordinates from '#src/Coordinates';
import * as Oklch from '#src/Oklch';
import { once } from '#src/Once';
import * as Real from '#src/Real';

/** A color of the hue of another, whose chroma is that of the other or the largest written one that sRGB holds at its lightness. */
interface Shade {
  readonly lightness: Rational.Rational;
  readonly chroma: Rational.Rational;
  readonly channels: Coordinates.LinearSrgb;
  readonly luminance: Real.Real;
}

/** The number of units of the last decimal place in 1. */
const units = 10n ** BigInt(Colorimetry.decimalPlaces);

const written = (index: bigint): Rational.Rational => Rational.makeUnsafe(index, units);

const floor = ({ numerator, denominator }: Rational.Rational): bigint =>
  (numerator * units) / denominator;

const ceiling = ({ numerator, denominator }: Rational.Rational): bigint =>
  (numerator * units + denominator - 1n) / denominator;

/** Finds the last index at which a condition holds, on the way from one at which it does to one at which it fails. */
const lastHolding = (
  isHolding: (index: bigint) => boolean,
  holding: bigint,
  failing: bigint,
): bigint => {
  const middle = (holding + failing) / 2n;
  return Integer.abs(failing - holding) <= 1n
    ? holding
    : isHolding(middle)
      ? lastHolding(isHolding, middle, failing)
      : lastHolding(isHolding, holding, middle);
};

/** The units of lightness between two shades that the search looks at, fewer than move an 8-bit channel by a step. */
const stride = units / 4096n;

/** The shifts that take a channel near the middle of two 8-bit steps to the lower and to the higher one, as a tool may round it to either. What a tool gives for the three channels lies between the two. */
const shifts = [Rational.negate(Oklch.deepestChannelStep), Oklch.deepestChannelStep];

const roundedLuminancesOf = (
  channels: Coordinates.LinearSrgb,
): ReadonlyArray<Contrast.RoundedLuminance> =>
  shifts.map((shift) => Contrast.roundedLuminanceOf(channels, BigInt(Oklch.channelSteps), shift));

/** Finds the shade of a color closest to it by deltaEOK whose contrast against a background is at least a limit, both exactly and once 8-bit channels hold the two. */
export const closestShade = (
  color: Coordinates.Oklch,
  background: Coordinates.LinearSrgb,
  limit: Rational.Rational,
): Shade | undefined => {
  const direction = Oklch.directionOf(color);
  const shadeOf = (lightness: Rational.Rational): Shade => {
    const channelsOf = (chroma: Rational.Rational): Coordinates.LinearSrgb =>
      Oklch.linearSrgbOf(lightness, chroma, direction);
    const isHeld = (chroma: Rational.Rational): boolean => Oklch.isInSrgb(channelsOf(chroma));
    const chroma = isHeld(color.chroma)
      ? color.chroma
      : written(lastHolding((index) => isHeld(written(index)), 0n, ceiling(color.chroma)));
    const channels = channelsOf(chroma);
    return { lightness, chroma, channels, luminance: Contrast.luminanceOf(channels) };
  };

  const backgroundLuminance = Contrast.luminanceOf(background);
  const roundedBackgrounds = roundedLuminancesOf(background);
  const hasContrast = ({ luminance }: Shade): boolean =>
    Contrast.exactContrast(luminance, backgroundLuminance).isAtLeast(limit);
  const isLegible = (shade: Shade): boolean =>
    hasContrast(shade) &&
    roundedLuminancesOf(shade.channels).every((text) =>
      roundedBackgrounds.every((other) => Contrast.roundedContrast(text, other).isAtLeast(limit)),
    );

  const own = shadeOf(color.lightness);
  if (isLegible(own)) {
    return own;
  }

  const shadeAt = once((index: bigint) => shadeOf(written(index)));
  const hasContrastAt = (index: bigint): boolean => hasContrast(shadeAt(index));
  const isLegibleAt = (index: bigint): boolean => isLegible(shadeAt(index));

  /** Finds the legible shade nearest to a start on the way to an end, along which the exact contrast rises. */
  const nearest = (start: bigint, end: bigint): Shade | undefined => {
    if (!hasContrastAt(end)) {
      return undefined;
    }
    let index = hasContrastAt(start) ? start : lastHolding(hasContrastAt, end, start);
    if (isLegibleAt(index)) {
      return shadeAt(index);
    }
    // One channel may round down while another rounds up, so the rounded contrast rises toward the end in steps alone.
    while (index !== end) {
      const next =
        end < index ? Integer.max(index - stride, end) : Integer.min(index + stride, end);
      if (isLegibleAt(next)) {
        return shadeAt(lastHolding(isLegibleAt, next, index));
      }
      index = next;
    }
    return undefined;
  };

  // The contrast rises with the distance from the lightness at which a shade is as luminous as the background, so each side has one nearest shade.
  const equal = lastHolding(
    (index) =>
      Real.sign(
        Real.subtract(backgroundLuminance, shadeAt(index).luminance),
        Contrast.indistinguishableLuminance,
      ) >= 0,
    0n,
    units + 1n,
  );
  const lighter = Integer.max(ceiling(color.lightness), equal + 1n);
  const shades = [
    nearest(Integer.min(floor(color.lightness), equal), 0n),
    lighter > units ? undefined : nearest(lighter, units),
  ].filter(Predicate.isNotUndefined);

  // The largest chroma that sRGB holds at a hue rises with the lightness to one peak and falls after it, so the nearest shade of a side loses the least chroma as well.
  const distance = ({ lightness, chroma }: Shade): Rational.Rational =>
    Rational.sum(
      Rational.powUnsafe(Rational.subtract(color.lightness, lightness), 2),
      Rational.powUnsafe(Rational.subtract(color.chroma, chroma), 2),
    );
  return Array.isArrayNonEmpty(shades)
    ? Array.min(shades, Order.mapInput(Rational.Order, distance))
    : undefined;
};
