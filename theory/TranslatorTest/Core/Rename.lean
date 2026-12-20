module

meta import Translator.Core.Rename

/-!
# Rename

The module defines the checks of the renaming of the core: one name changes wherever a term binds
and uses it, as a variable and as a field, and the name of a declaration of the theory stays.

## Implementation Notes

The checks compare the terms with their expected values by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of
Mathlib refuses.
-/

open Translator.Core

/-- info: true -/
#guard_msgs in
#eval
  let names := fun name ↦ if name == "Chest.depth" then "Length" else name
  let term := fun name ↦ Term.lambda ⟨.name name, some (.parameter name)⟩
    (.construct `Chest.depth none [(name, .field (.bound "chest") name), ("width", .bound name)])
    none
  (term "Chest.depth").rename names == term "Length"
