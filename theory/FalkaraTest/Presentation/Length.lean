module

public import Falkara.Presentation.Length

/-!
# Length

The module defines the checks of the lengths of CSS against the values that the browsers implement
and that CSS Values 4 states: the layout units of WebKit and Chromium and of Gecko, the CSS inch,
the CSS points in it and the CSS point, and the vw units in the viewport width.

## Implementation Notes

The checks are proved by {tactic}`decide +kernel`, as {tactic}`native_decide` proves every
statement by an axiom of its own.
-/

public section

namespace Falkara.Presentation

/-- The finest layout unit is $`1/64` of a rendered pixel, that of WebKit and Chromium. -/
theorem finestLayoutUnit_eq : finestLayoutUnit = 1 / 64 := by
  decide +kernel

/-- The coarsest layout unit is $`1/60` of a CSS pixel, the app unit of Gecko. -/
theorem coarsestLayoutUnit_eq : coarsestLayoutUnit = 1 / 60 := by
  decide +kernel

/-- A CSS inch is 96 CSS pixels.

[{cite "w3c2024css"}[Absolute lengths]](https://www.w3.org/TR/2024/WD-css-values-4-20240312/#absolute-lengths) -/
theorem inch_eq : inch = 96 := by
  decide +kernel

/-- A CSS inch holds 72 CSS points.

[{cite "w3c2024css"}[Absolute lengths]](https://www.w3.org/TR/2024/WD-css-values-4-20240312/#absolute-lengths) -/
theorem pointsPerInch_eq : pointsPerInch = 72 := by
  decide +kernel

/-- A CSS point is $`4/3` CSS pixels. -/
theorem point_eq : point = 4 / 3 := by
  decide +kernel

/-- The viewport width holds 100 vw units.

[{cite "w3c2024css"}[Viewport-relative lengths]](https://www.w3.org/TR/2024/WD-css-values-4-20240312/#viewport-relative-lengths) -/
theorem viewportWidthUnits_eq : viewportWidthUnits = 100 := by
  decide +kernel

end Falkara.Presentation
