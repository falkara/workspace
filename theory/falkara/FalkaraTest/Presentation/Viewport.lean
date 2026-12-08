module

public import Falkara.Presentation.Viewport

/-!
# Viewport

The module defines the checks of the range of viewport widths and of the maximum page zooms against
the values that WCAG 2.2 Reflow states and that the browsers implement: the minimum viewport width,
the viewport width factor, the maximum viewport width of a desktop, and the maximum page zooms of
Safari and of Chromium and Firefox.

## Implementation Notes

The checks are proved by {tactic}`decide +kernel`, as {tactic}`native_decide` proves every
statement by an axiom of its own.
-/

public section

namespace Falkara.Presentation

/-- The minimum viewport width is 320 CSS pixels.

[{cite "w3c2024web"}[Success Criterion 1.4.10]](https://www.w3.org/TR/WCAG22/#reflow) -/
theorem minimumViewportWidth_eq : minimumViewportWidth = 320 := by
  decide +kernel

/-- The viewport width factor is 4, the page zoom of 400 % of the note of Reflow.

[{cite "w3c2024web"}[Success Criterion 1.4.10]](https://www.w3.org/TR/WCAG22/#reflow) -/
theorem viewportWidthFactor_eq : viewportWidthFactor = 4 := by
  decide +kernel

/-- The maximum viewport width is 1280 CSS pixels, the desktop viewport that the note of Reflow
pairs with the minimum viewport width.

[{cite "w3c2024web"}[Success Criterion 1.4.10]](https://www.w3.org/TR/WCAG22/#reflow) -/
theorem maximumViewportWidth_eq : maximumViewportWidth = 1280 := by
  decide +kernel

/-- The lowest maximum page zoom is 3, that of Safari. -/
theorem lowestMaximumPageZoomFactor_eq : lowestMaximumPageZoomFactor = 3 := by
  decide +kernel

/-- The highest maximum page zoom is 5, that of Chromium and Firefox. -/
theorem highestMaximumPageZoomFactor_eq : highestMaximumPageZoomFactor = 5 := by
  decide +kernel

end Falkara.Presentation
