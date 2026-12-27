/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Mathlib.Data.Nat.Notation

/-!
# Layout

The module defines the line lengths of the measure tokens of USWDS 3, the longest a column of text
grows to, in the relative unit ex, the x-height of the font that the column is set in.

## Implementation Notes

The line lengths are whole numbers of ex, as USWDS 3 gives them, so the module holds them as natural
numbers, from the shortest to the longest, and leaves out the token {lit}`none`, which sets no line
length.

WCAG 2.2 Visual Presentation asks of a column a mechanism by which a reader brings its lines to 80
characters or fewer, and its sufficient technique C20 tests for it by column widths in relative
units, which narrow with the window, without asking the default view to stay under 80 characters,
so a line length in ex meets it at every length that the tokens give.
-/

@[expose] public section

namespace Falkara.Presentation

/-- The line lengths of the measure tokens of USWDS 3, from the shortest to the longest, in ex, the
x-height of the font they are set in, a relative unit, so that a column follows the font and every
size a reader gives it and narrows with the window. Narrowing the window is the mechanism by which
WCAG 2.2 Visual Presentation lets a reader bring lines to 80 characters or fewer, and its sufficient
technique C20 tests for it by column widths in relative units, without asking the default view to
stay under 80 characters.

[{cite "uswds2024measure"}[Measure tokens]](https://designsystem.digital.gov/design-tokens/typesetting/measure/#measure-tokens)
[{cite "w3c2024web"}[Success Criterion 1.4.8]](https://www.w3.org/TR/WCAG22/#visual-presentation)
[{cite "w3c2026wcag"}[C20]](https://www.w3.org/WAI/WCAG22/Techniques/css/C20) -/
def measures : List ℕ :=
  [44, 60, 64, 68, 72, 88]

end Falkara.Presentation
