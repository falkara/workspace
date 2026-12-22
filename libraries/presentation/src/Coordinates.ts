import type { Rational } from 'effect';

import type { LinearSpace } from '#src/Colorimetry';
import type { halfTurns } from '#src/Oklch';
import type { Real } from '#src/Real';
import type { Triple } from '#src/Triple';

// These types have a module apart from the constants of `Oklch`. JSR cuts a module that gives the public interface a constant down to that constant, yet still checks the internal modules that name its types.

/** A vector of three real numbers in a space. */
export type Vector<Space extends string> = Triple<Real> & { readonly '~space'?: Space };

/** The linear channels of a color in sRGB, on the white of its standard. */
export type LinearSrgb = Vector<LinearSpace<'srgb', 'standard'>>;

/** The lightness, the chroma, and the hue of a color, the hue in its unit of angle. */
export interface Oklch {
  readonly lightness: Rational.Rational;
  readonly chroma: Rational.Rational;
  readonly hue: Rational.Rational;
  readonly hueUnit: keyof typeof halfTurns | 'rad';
}
