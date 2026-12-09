/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

import Translator.Binding.Effect.ExportTypeScript
import Falkara.Presentation.Layout

/-!
# Layout

The module gives the declarations of {module}`Falkara.Presentation.Layout` that the translator
writes as TypeScript their names and their comments there.
-/

export_typescript Falkara.Presentation.measures
  r"The line lengths of the USWDS 3 measure tokens, from the shortest to the longest. Measured in
  ex, the x-height of the font they are set in, a relative unit, so that a column follows the font
  and every size a reader gives it and narrows with the window. Narrowing the window is the
  mechanism by which WCAG 2.2 Visual Presentation lets a reader bring lines to 80 characters or
  fewer, and its sufficient technique C20 tests for it by column widths in relative units, without
  asking the default view to stay under 80 characters."
