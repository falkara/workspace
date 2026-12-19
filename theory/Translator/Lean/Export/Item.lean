/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Lean.Export

import Lean.DocString
import Lean.Structure

/-!
# Item

The module defines the export that an item of the catalog gives the declaration that it forwards,
from documentation alone: the comment of the declaration from the documentation of the item, and the
comment of every field from the documentation of the declaration.

## Implementation Notes

An item states what a declaration is once, so no command repeats it in the binding. The design of a
library chooses which of the items the library exports, so an item exports nothing by itself.

A name is no part of an item, as a target names a binder or a field its own way, by the command
{lit}`name_api`.
-/

public section

namespace Translator.Lean.Export

/-- Gives the first paragraph of a documentation on one line. -/
def paragraphOf (documentation : String) : String :=
  let paragraph := (documentation.trimAscii.toString.splitOn "\n\n").headD ""
  " ".intercalate ((paragraph.splitOn "\n").map (·.trimAscii.toString))

/-- Gives a clause for every field of a structure that has documentation in an environment, with the
first paragraph of the documentation as its comment, and none for a declaration that is no
structure. -/
def documentedFieldsOf (environment : Lean.Environment) (declaration : Lean.Name) :
    IO (List Clause) := do
  unless Lean.isStructure environment declaration do return []
  (Lean.getStructureFields environment declaration).toList.filterMapM fun field ↦ do
    let documentation? ← Lean.findDocString? environment (declaration ++ field)
    return documentation?.map fun documentation ↦
      { binder := field, name := field.toString, comment := some (paragraphOf documentation) }

/-- Gives the export of every declaration that an item of the catalog forwards, in the order of the
modules of the catalog, given the namespace of the catalog, leaving out an item whose documentation
is not in the environment. -/
def itemExportsOf (environment : Lean.Environment) (catalog : Lean.Name := `Catalog) :
    IO (List Export) := do
  let modules := environment.header.moduleNames.toList.zip environment.header.moduleData.toList
  let items := (modules.filter fun (module, _) ↦ catalog.isPrefixOf module).flatMap
    fun (_, data) ↦ data.constNames.toList.filterMap fun name ↦ do
      let .const declaration _ ← (← environment.find? name).value? | none
      if name.isInternalDetail || !catalog.isPrefixOf name then none else some (name, declaration)
  items.filterMapM fun (name, declaration) ↦ do
    let some documentation ← Lean.findDocString? environment name | return none
    return some {
      declaration
      comment := paragraphOf documentation
      clauses := ← documentedFieldsOf environment declaration
      derived := [] }

/-- Gives every export that a design of a library may choose: those of the binding, and after them
those that the items of the catalog give. -/
def offeredOf (environment : Lean.Environment) : IO (List Export) := do
  return catalogOf environment ++ (← itemExportsOf environment)

end Translator.Lean.Export
