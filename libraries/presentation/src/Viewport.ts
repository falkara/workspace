// Written by the translator from `Falkara.Presentation.Viewport`, so every change by hand is lost when the translator runs.
import { Rational } from 'effect';

/**
 * The minimum viewport width that WCAG 2.2 requires content to support, 320 CSS pixels.
 *
 * @see https://www.w3.org/TR/WCAG22/#reflow
 */
export const minimumViewportWidth: Rational.Rational = Rational.fromBigInt(320n);

/**
 * The ratio of the maximum to the minimum viewport width, 4, the page zoom of 400 % by which an informative note of WCAG 2.2 Reflow equates a desktop viewport of 1280 CSS pixels with the minimum viewport width. WCAG 2.2 sets no maximum viewport width, while fluid values need one to stay resizable, and a wider one would loosen the maximum text growth factor and spread growth over more screens.
 *
 * @see https://www.w3.org/TR/WCAG22/#reflow
 */
export const viewportWidthFactor: Rational.Rational = Rational.fromBigInt(4n);

/**
 * The maximum viewport width, the minimum viewport width grown by the viewport width factor, at and beyond which fluid values hold their largest size, so that text stays resizable on every wider screen, in CSS pixels.
 *
 * @see https://www.w3.org/TR/WCAG22/#reflow
 */
export const maximumViewportWidth: Rational.Rational = Rational.fromBigInt(1280n);

/** The maximum page zoom factor that Safari implements, 3, the lowest maximum among the Baseline core browsers, so that a reader reaches it in every one of them. What a reader must be able to reach by zooming rests on it. */
export const lowestMaximumPageZoomFactor: Rational.Rational = Rational.fromBigInt(3n);

/** The maximum page zoom factor that Chromium and Firefox implement, 5, the highest maximum among the Baseline core browsers, so that no reader zooms further in any of them. What must hold however far a reader zooms rests on it. */
export const highestMaximumPageZoomFactor: Rational.Rational = Rational.fromBigInt(5n);
