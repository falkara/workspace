module

meta import Design.Emit.Library
meta import Design.Format.Read

/-!
# Library

The module defines the checks of the library that links from a compiled theory: a library whose
boxes hold values and one that describes a declaration itself link from no compiled theory, and a
library that chooses a declaration that the compiled theory lacks is refused with the reason.

## Implementation Notes

The checks compare their values with the expected ones by {lit}`#guard_msgs` on {lit}`#eval`, as
{lit}`#guard` emits no message on success, which the linter {option}`linter.hashCommand` of Mathlib
refuses.
-/

public section

/-- Gives the text of the design of a library with one module of declarations. -/
private meta def designOf (declarations : String) : String :=
  "{\"boxes\":[],\"wires\":[],\
    \"package\":{\"name\":\"library\",\"kind\":\"library\",\"version\":\"0.0.0\",\
    \"description\":\"\",\"license\":\"UNLICENSED\",\"author\":\"\",\"repository\":\"\",\
    \"directory\":\"\",\"readme\":\"# library\\n\",\"licenseText\":\"\",\"changelog\":\"\",\
    \"modules\":[{\"path\":\"Module\",\"declarations\":[" ++ declarations ++ "]}]}}"

/-- The compiled theory of no declaration. -/
private meta def noTheory : Translator.Driver.Compiled :=
  { declarations := [], modules := [], names := [], functorClass := none }

/-- info: [some false, some true, some true, some false] -/
#guard_msgs in
#eval show IO (List (Option Bool)) from do
  return [include_str "../Elaborate/Length.library.json", designOf "",
    designOf "{\"declaration\":\"Nat.add\"}",
    designOf "{\"declaration\":\"Nat.add\",\"documentation\":\"Gives a sum.\"}"].map
      fun text ↦ (Design.read "Library" text).toOption.map Design.isLinked

/-- info: ["the declaration `Nat.add` takes no documentation."] -/
#guard_msgs in
#eval show IO (List String) from do
  match Design.linkedLibraryOf noTheory "Library" (designOf "{\"declaration\":\"Nat.add\"}") with
  | .ok _ => return []
  | .error refusals => refusals.mapM (·.render.toString)
