/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

import Translator.Binding.Effect.ExportTypeScript
import Falkara.Presentation.Length

/-!
# Length

The module gives the declarations of {module}`Falkara.Presentation.Length` that the translator
writes as TypeScript their names and their comments there.
-/

export_typescript Falkara.Presentation.finestLayoutUnit
  r"The layout unit that WebKit and Chromium implement, the finest among the Baseline core
  browsers, so that a rounding below it stays below the layout unit of every one of them. Measured
  in rendered pixels, CSS pixels times the page zoom."

export_typescript Falkara.Presentation.coarsestLayoutUnit
  r"The layout unit that Gecko implements, its app unit, the coarsest among the Baseline core
  browsers, so that lengths apart by at least it fall on different points of the layout grid of
  every one of them. Measured in CSS pixels, as Gecko keeps 60 app units to the CSS pixel at every
  page zoom."

export_typescript Falkara.Presentation.inch
  r"The length of a CSS inch. Measured in CSS pixels."

export_typescript Falkara.Presentation.pointsPerInch
  r"The number of CSS points in a CSS inch."

export_typescript Falkara.Presentation.point
  r"The length of a CSS point, the inch shared by the points in it. Measured in CSS pixels."

export_typescript Falkara.Presentation.viewportWidthUnits
  r"The number of vw units in the viewport width, as CSS defines 1vw as 1 % of it."
