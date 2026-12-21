module

meta import Translator.Target.JavaScript.Path

/-!
# Path

The module defines the checks of the paths that the modules of a theory take in the source of the
package: a module in a folder of the theory takes the folder, and a module at the root of the
theory its name alone.

## Implementation Notes

The checks compare the paths with their expected values by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of Mathlib
refuses.
-/

/-- info: ["Colorimetry/Tristimulus", "Functor"] -/
#guard_msgs in
#eval [
  Translator.Target.JavaScript.pathOf `Falkara.Presentation
    `Falkara.Presentation.Colorimetry.Tristimulus,
  Translator.Target.JavaScript.pathOf `Falkara.Simulation `Falkara.Simulation.Functor]
