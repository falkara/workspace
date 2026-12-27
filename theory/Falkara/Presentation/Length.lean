/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Data.Rat.Init

import Falkara.Linter

/-!
# Length

The module defines the lengths of CSS that the values of the theory are measured in: the layout
units of the Baseline core browsers, the finest and the coarsest, the CSS inch and the CSS point,
and the number of vw units in the viewport width.

## Implementation Notes

The layout units are those that the browsers implement and that no specification states, so their
definitions cite no work, and the units of CSS are those that CSS Values 4 states. Every length is
a rational number of CSS pixels, save the finest layout unit, which counts rendered pixels, as
WebKit and Chromium lay out the page zoomed.
-/

@[expose] public section

namespace Falkara.Presentation

/-- The layout unit that WebKit and Chromium implement, $`1/64` of a rendered pixel, a CSS pixel
times the page zoom, the finest among the Baseline core browsers, so that a rounding below it stays
below the layout unit of every one of them. -/
@[nolint sourced] -- WebKit and Chromium implement the layout unit, which no specification states.
def finestLayoutUnit : ℚ :=
  1 / 64

/-- The layout unit that Gecko implements, its app unit, $`1/60` of a CSS pixel at every page zoom,
the coarsest among the Baseline core browsers, so that lengths apart by at least it fall on
different points of the layout grid of every one of them. -/
@[nolint sourced] -- Gecko implements the app unit, which no specification states.
def coarsestLayoutUnit : ℚ :=
  1 / 60

/-- The length of a CSS inch, 96 CSS pixels.

[{cite "w3c2024css"}[Absolute lengths]](https://www.w3.org/TR/2024/WD-css-values-4-20240312/#absolute-lengths) -/
def inch : ℚ :=
  96

/-- The number of CSS points in a CSS inch, 72.

[{cite "w3c2024css"}[Absolute lengths]](https://www.w3.org/TR/2024/WD-css-values-4-20240312/#absolute-lengths) -/
def pointsPerInch : ℚ :=
  72

/-- The length of a CSS point, the inch shared by the points in it, in CSS pixels.

[{cite "w3c2024css"}[Absolute lengths]](https://www.w3.org/TR/2024/WD-css-values-4-20240312/#absolute-lengths) -/
def point : ℚ :=
  inch / pointsPerInch

/-- The number of vw units in the viewport width, 100, as CSS defines 1vw as 1 % of it.

[{cite "w3c2024css"}[Viewport-relative lengths]](https://www.w3.org/TR/2024/WD-css-values-4-20240312/#viewport-relative-lengths) -/
def viewportWidthUnits : ℚ :=
  100

/-- The coarsest layout unit is at least the finest, so lengths apart by it are apart on the layout
grid of every Baseline core browser. -/
theorem finestLayoutUnit_le_coarsestLayoutUnit : finestLayoutUnit ≤ coarsestLayoutUnit := by
  decide +kernel

/-- A CSS point is positive. -/
theorem point_pos : 0 < point := by
  decide +kernel

end Falkara.Presentation
