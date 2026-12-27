/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Design.Format.Read
public import Translator.Source.Lean.Export

import Design.Emit.Exports
import Translator.Driver.Compile
import Translator.Driver.Translate

/-!
# Written

The module defines the exports of a library as an environment of its theory gives them, each item of
the catalog with those of its members alone that the translator writes a counterpart of.

## Implementation Notes

The catalog holds an item whole, whatever the translator can write of it, so a library takes an item
without the members that have no counterpart, as {lit}`Design/Emit/Link` does by the reasons that
the compiled theory holds. The environment holds the equations of the instances and of the values,
as a member whose body they give has no counterpart without them.
-/

public section

namespace Design

/-- Gives the exports of a library of a name from the declarations that its design states, as
{name}`exportsOfStated` gives them, without the members of the items among them that the translator
writes no counterpart of, given the environment of the theory and the exports of the catalog and the
theory. -/
def writtenExportsOfStated (environment : Lean.Environment)
    (offered : List Translator.Source.Lean.Export) (name : String)
    (stated : List (String × Design.Declaration)) :
    IO (Except String (List Translator.Source.Lean.Export)) := do
  let names := stated.map (·.2.declaration.toName)
  let members := offered.filter (·.owner?.any names.contains)
  -- Most designs state no item with members, and take no time to read any.
  if members.isEmpty then return exportsOfStated offered name stated
  let unwritten ← Translator.Driver.runIn
    (Translator.Source.Lean.Export.withOffered environment offered []) do
      members.filterM fun member ↦ return (← Translator.Driver.implementationOf
        (← Translator.Driver.interfaceOf member)).refusal.isSome
  return exportsOfStated offered name stated (unwritten.map (·.declaration))

/-- Gives the exports of a library as the text of its design states them, as
{name}`writtenExportsOfStated` gives them, and none where the text is no design or states no
declaration. -/
def writtenExportsOf (environment : Lean.Environment)
    (offered : List Translator.Source.Lean.Export) (name text : String) :
    IO (Except String (List Translator.Source.Lean.Export)) :=
  writtenExportsOfStated environment offered name (statedDeclarationsOf name text)

end Design
