/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Data.Rat.Init

import Falkara.Linter

/-!
# Viewport

The module defines the range of viewport widths that the values of the theory grow over, from the
minimum viewport width that WCAG 2.2 Reflow requires content to support to a maximum viewport width
of four times as wide, and the maximum page zooms of the Baseline core browsers, the lowest and the
highest, which what a reader reaches by zooming and what holds however far a reader zooms rest on.

## Implementation Notes

WCAG 2.2 sets no maximum viewport width, and an informative note of Reflow equates a desktop
viewport of 1280 CSS pixels with the minimum viewport width at a page zoom of 400 %, so the theory
takes that zoom as the ratio of the maximum to the minimum viewport width, the one choice of the
theory that no standard makes. The maximum page zooms are those that the browsers implement and
that no specification states, so their definitions cite no work.
-/

@[expose] public section

namespace Falkara.Presentation

/-- The minimum viewport width that WCAG 2.2 requires content to support, 320 CSS pixels.

[{cite "w3c2024web"}[Success Criterion 1.4.10]](https://www.w3.org/TR/WCAG22/#reflow) -/
def minimumViewportWidth : ℚ :=
  320

/-- The ratio of the maximum to the minimum viewport width, 4, the page zoom of 400 % by which an
informative note of WCAG 2.2 Reflow equates a desktop viewport of 1280 CSS pixels with the minimum
viewport width. WCAG 2.2 sets no maximum viewport width, while fluid values need one to stay
resizable, and a wider one would loosen the maximum text growth factor and spread growth over more
screens.

[{cite "w3c2024web"}[Success Criterion 1.4.10]](https://www.w3.org/TR/WCAG22/#reflow) -/
def viewportWidthFactor : ℚ :=
  4

/-- The maximum viewport width, the minimum viewport width grown by the viewport width factor, at
and beyond which fluid values hold their largest size, so that text stays resizable on every wider
screen, in CSS pixels.

[{cite "w3c2024web"}[Success Criterion 1.4.10]](https://www.w3.org/TR/WCAG22/#reflow) -/
def maximumViewportWidth : ℚ :=
  minimumViewportWidth * viewportWidthFactor

/-- The maximum page zoom factor that Safari implements, 3, the lowest maximum among the Baseline
core browsers, so that a reader reaches it in every one of them. What a reader must be able to reach
by zooming rests on it. -/
@[nolint sourced] -- Safari implements its maximum page zoom, which no specification states.
def lowestMaximumPageZoomFactor : ℚ :=
  3

/-- The maximum page zoom factor that Chromium and Firefox implement, 5, the highest maximum among
the Baseline core browsers, so that no reader zooms further in any of them. What must hold however
far a reader zooms rests on it. -/
@[nolint sourced] -- Chromium and Firefox implement their maximum page zoom, which no specification
-- states.
def highestMaximumPageZoomFactor : ℚ :=
  5

/-- The maximum viewport width narrows to the minimum viewport width at the page zoom of the
viewport width factor. -/
theorem maximumViewportWidth_div_viewportWidthFactor :
    maximumViewportWidth / viewportWidthFactor = minimumViewportWidth := by
  decide +kernel

/-- The maximum viewport width stays within the range of viewport widths at the lowest maximum page
zoom, as it narrows by that zoom to no less than the minimum viewport width. -/
theorem minimumViewportWidth_le_maximumViewportWidth_div :
    minimumViewportWidth ≤ maximumViewportWidth / lowestMaximumPageZoomFactor := by
  decide +kernel

/-- The highest maximum page zoom is at least the lowest. -/
theorem lowestMaximumPageZoomFactor_le_highestMaximumPageZoomFactor :
    lowestMaximumPageZoomFactor ≤ highestMaximumPageZoomFactor := by
  decide +kernel

end Falkara.Presentation
