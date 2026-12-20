// Written by the translator from `Falkara.Presentation.Viewport`, so every change by hand is lost when the translator runs.
import { describe, expect, it } from '@effect/vitest';
import { Function, Option, Rational } from 'effect';

import * as Viewport from '#src/Viewport';

describe('Viewport', () => {
  /** The maximum viewport width narrows to the minimum viewport width at the page zoom of the viewport width factor. */
  it('maximumViewportWidth_div_viewportWidthFactor', () => {
    const actual = Option.getOrElse(
      Rational.divide(Viewport.maximumViewportWidth, Viewport.viewportWidthFactor),
      Function.constant(Rational.fromBigInt(0n)),
    );
    const expected = Viewport.minimumViewportWidth;
    expect(actual).toEqual(expected);
  });
});
