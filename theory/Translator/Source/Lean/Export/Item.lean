/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Source.Lean.Export

import Lean.DocString
import Lean.Structure

/-!
# Item

The module defines the export that an item of the catalog gives the declaration that it forwards,
from documentation alone: the comment of the declaration from the documentation of the item, and the
comment of every field from the documentation of the declaration. It defines as well the export that
a declaration of the theory takes from its own documentation.

## Implementation Notes

An item states what a declaration is once, so no command repeats it. The design of a
library chooses which of the items the library exports, so an item exports nothing by itself.

A member of an item, such as the identity functor of the functor, names the item as its owner, so
that a design names the item alone and exports its members with it.

A declaration of the theory says what it is where it is declared, so it takes no item and no command
to state its comment, and only a design makes it an export of a library.

A name is no part of an item, as a target names a binder or a field its own way, by the command
{lit}`name_api`, and neither is the comment of a function that one target alone takes, which the
command {lit}`comment_api` gives.
-/

public section

namespace Translator.Source.Lean.Export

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

/-- Gives the export of every declaration that an item of the catalog or a member of an item
forwards, in the order of the modules of the catalog and of the lines of each, given the namespace
of the catalog, leaving out one whose documentation is not in the environment. A member is a
definition under the name of another definition of its module, the item. -/
def itemExportsOf (environment : Lean.Environment) (catalog : Lean.Name := `Catalog) :
    IO (List Export) := do
  let modules := environment.header.moduleNames.toList.zip environment.header.moduleData.toList
  (modules.filter fun (module, _) ↦ catalog.isPrefixOf module).flatMapM fun (_, data) ↦ do
    let forwards := data.constNames.toList.filterMap fun name ↦ do
      let .const declaration _ ← (← environment.find? name).value? | none
      if name.isInternalDetail || !catalog.isPrefixOf name then none else some (name, declaration)
    let lineOf := fun (name : Lean.Name) ↦
      ((Lean.declRangeExt.find? (level := .server) environment name).map
        (·.range.pos.line)).getD 0
    let ordered := forwards.mergeSort fun first second ↦ lineOf first.1 ≤ lineOf second.1
    ordered.filterMapM fun (name, declaration) ↦ do
      let some documentation ← Lean.findDocString? environment name | return none
      return some {
        declaration
        comment := paragraphOf documentation
        clauses := ← documentedFieldsOf environment declaration
        derived := []
        -- The item stands above its members, so it comes first among the names that a name opens
        -- with, as `PFunctor` before `PFunctor.Obj` for `PFunctor.Obj.mk`.
        owner? := (ordered.find? fun (item, _) ↦ item != name && item.isPrefixOf name).map
          (·.2) }

/-- Gives the export of every definition and theorem of the theory, given the namespace of the theory,
leaving out one whose documentation is not in the environment. -/
def theoryExportsOf (environment : Lean.Environment) (theory : Lean.Name := `Falkara) :
    IO (List Export) := do
  let modules := environment.header.moduleNames.toList.zip environment.header.moduleData.toList
  (modules.filter fun (module, _) ↦ theory.isPrefixOf module).flatMapM fun (_, data) ↦
    data.constNames.toList.filterMapM fun declaration ↦ do
      if declaration.isInternalDetail then return none
      let some documentation ← Lean.findDocString? environment declaration | return none
      return some {
        declaration
        comment := paragraphOf documentation
        clauses := ← documentedFieldsOf environment declaration
        derived := [] }

/-- Gives every export that a design of a library may choose: those of the commands, after them
those that the items of the catalog give, and last those that the theory gives. -/
def offeredOf (environment : Lean.Environment) : IO (List Export) := do
  return catalogOf environment ++ descriptionsOf environment ++ (← itemExportsOf environment) ++
    (← theoryExportsOf environment)

end Translator.Source.Lean.Export
