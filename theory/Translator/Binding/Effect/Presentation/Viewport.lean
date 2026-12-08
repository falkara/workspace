/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

import Translator.Binding.Effect.ExportTypeScript
import Falkara.Presentation.Viewport

/-!
# Viewport

The module gives the declarations of {module}`Falkara.Presentation.Viewport` that the translator
writes as TypeScript their names and their comments there.
-/

export_typescript Falkara.Presentation.minimumViewportWidth
  r"The minimum viewport width that WCAG 2.2 requires content to support. Measured in CSS pixels."

export_typescript Falkara.Presentation.viewportWidthFactor
  r"The ratio of the maximum to the minimum viewport width, chosen as the 400 % page zoom by which
  an informative note of WCAG 2.2 Reflow equates a desktop viewport of 1280 CSS pixels with the
  minimum viewport width. WCAG 2.2 sets no maximum viewport width; fluid values need one to stay
  resizable, and a wider one would loosen the maximum text growth factor and spread growth over
  more screens."

export_typescript Falkara.Presentation.maximumViewportWidth
  r"The maximum viewport width, at and beyond which fluid values hold their largest size, so that
  text stays resizable on every wider screen. Measured in CSS pixels."

export_typescript Falkara.Presentation.lowestMaximumPageZoomFactor
  r"The maximum page zoom factor that Safari implements, the lowest maximum among the Baseline core
  browsers, so that a reader reaches it in every one of them. What a reader must be able to reach
  by zooming rests on it."

export_typescript Falkara.Presentation.highestMaximumPageZoomFactor
  r"The maximum page zoom factor that Chromium and Firefox implement, the highest maximum among the
  Baseline core browsers, so that no reader zooms further in any of them. What must hold however
  far a reader zooms rests on it."

export_typescript Falkara.Presentation.maximumViewportWidth_div_viewportWidthFactor
  r"The maximum viewport width narrows to the minimum viewport width at the page zoom WCAG 2.2
  pairs them with."
