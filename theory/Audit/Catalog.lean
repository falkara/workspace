/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Lean.Environment

import Lean.DocString

/-!
# Catalog

The module defines the audit of the catalog, the library whose every module holds one item that the
editor offers: a module holds one definition, the definition takes the name of its module, its
documentation ends in a paragraph of its own that names its source, a declaration that its code
takes, and the module imports no other module of the catalog. Every module has a check at its own
path in the library of the checks.

## Implementation Notes

An item alone knows its source, so no item builds on another, and what an item needs follows from
the declaration that it forwards. A theorem about an item lies beside its definition and counts as
no definition.

The audit reads the documentation of the items, which a module reads of no declaration that it
imports by a plain {lit}`import`, so it takes an environment that a program imports whole, by
{name}`Lean.importModules`, rather than the environment of the module that checks it.

The audit takes the name of the catalog as an argument, so that the checks of the audit give it a
library that breaks the rules and see the violations named.
-/

public section

open Lean

namespace Audit

/-- Gives the definitions that a person wrote in a module of an environment, private ones included,
without the theorems and without what Lean derives. -/
def definitionsOf (environment : Environment) (index : Nat) : List Name :=
  ((environment.header.moduleData[index]?.map (·.constNames.toList)).getD []).filterMap
    fun name ↦
      let written := (privateToUserName? name).getD name
      let defines := match environment.find? name with
        | some (.defnInfo _) | some (.inductInfo _) | some (.opaqueInfo _)
        | some (.axiomInfo _) => true
        | _ => false
      if defines && !written.isInternalDetail then some written else none

/-- Tells whether the documentation of a definition ends in a paragraph, after the one that says
what the definition is, that names a constant that the code of the definition takes. -/
def namesSource (environment : Environment) (name : Name) : IO Bool := do
  let some documentation ← findDocString? environment name | return false
  let paragraphs := documentation.trimAscii.toString.splitOn "\n\n"
  let source := ((paragraphs.getLastD "").replace "`" "").trimAscii.toString.toName
  let code := ((environment.find? name).bind (·.value?)).map (·.getUsedConstants)
  return paragraphs.length > 1 && (code.getD #[]).contains source

/-- Tells whether a definition takes the name of its module, whose last word a function writes with a
small first letter, as {lit}`add` in the module {lit}`Add`. -/
def takesNameOf (definition module : Name) : Bool :=
  match definition with
  | .str container word => Name.str container word.capitalize == module
  | _ => false

/-- Gives the violations of the rules of the catalog in an environment, each as a sentence, in the
order of the modules: every module under the name of the catalog, its root module aside, that holds
no definition or more than one, whose definition takes another name than the module, whose
definition names no source, or that imports another module of the catalog. -/
def catalogViolationsOf (environment : Environment) (catalog : Name := `Catalog) :
    IO (List String) := do
  let modules := environment.header.moduleNames.toList.zipIdx.filter fun (module, _) ↦
    catalog.isPrefixOf module && module != catalog
  let violations ← modules.mapM fun (module, index) ↦ do
    let imports := (environment.header.moduleData[index]?.map (·.imports.toList)).getD []
    let items := (imports.map (·.module)).eraseDups.filter (catalog.isPrefixOf ·)
    let imported := items.map (s!"`{module}` imports the item `{·}`")
    let held ← match definitionsOf environment index with
      | [definition] => do
        let named := if takesNameOf definition module then []
          else [s!"`{module}` holds `{definition}`, which takes another name"]
        return named ++ if ← namesSource environment definition then []
          else [s!"`{definition}` names no source"]
      | definitions => pure [s!"`{module}` holds {definitions.length} definitions"]
    return held ++ imported
  return violations.flatten

/-- Gives every module of the catalog without a check of its own, each as a sentence, in the order of
the modules: the check of {lit}`Catalog/System/Coalgebra.lean` is
{lit}`CatalogTest/System/Coalgebra.lean`, the same path in the library of the checks. -/
def uncheckedItemsOf (environment : Environment) (catalog : Name := `Catalog) :
    IO (List String) := do
  let modules := environment.header.moduleNames.toList.filter fun module ↦
    catalog.isPrefixOf module && module != catalog
  let root := catalog.getRoot
  modules.filterMapM fun module ↦ do
    let check := module.replacePrefix root (root.appendAfter "Test")
    return if ← (modToFilePath "." check "lean").pathExists then none
      else some s!"`{module}` has no check `{check}`"

end Audit
