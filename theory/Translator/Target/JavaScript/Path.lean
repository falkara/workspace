/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

meta import Mathlib.Init -- shake: keep

/-!
# Path

The module defines the path that a module of the theory of a package takes in the source of the
package: the words of the name of the module after the namespace of the theory, joined by slashes,
such as {lit}`Colorimetry/Tristimulus` for
{lit}`Falkara.Presentation.Colorimetry.Tristimulus` in the theory {lit}`Falkara.Presentation`.

## Implementation Notes

The path leaves out the namespace of the theory rather than the first word of the name, as every
theory of a package lies under the namespace {lit}`Falkara`, which the source of the package has
no directory for.
-/

public section

namespace Translator.Target.JavaScript

/-- Gives the path of a module of the theory of a package, the words of its name after the namespace
of the theory, joined by slashes. -/
def pathOf (theory module : Lean.Name) : String :=
  (module.replacePrefix theory .anonymous).toString.replace "." "/"

end Translator.Target.JavaScript
