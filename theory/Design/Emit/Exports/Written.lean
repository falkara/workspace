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

/-- Gives the exports of modules of a theory where no design chooses any, each once, given the
environment of the theory, the exports of the catalog and the theory, and the namespace of the
theory: every declaration that the modules declare, in the module that declares it, and every
declaration of Mathlib among the exports that the translator writes a counterpart of, in a module
under the namespace named after the declaration, or after the one that it is a member of. A
declaration of Mathlib takes its name in a package from the name of its module, such as
{lit}`BinaryProductFunctor` for {lit}`CategoryTheory.Limits.Types.binaryProductFunctor`. -/
def declaredExportsOf (environment : Lean.Environment)
    (offered : List Translator.Source.Lean.Export) (theory : Lean.Name)
    (modules : List Lean.Name) : IO (List Translator.Source.Lean.Export) := do
  let moduleOf := fun (exported : Translator.Source.Lean.Export) ↦
    (environment.getModuleIdxFor? exported.declaration).bind fun index ↦
      environment.header.moduleNames[index.toNat]?
  let once := offered.foldl (init := #[]) fun kept exported ↦
    if kept.any (·.declaration == exported.declaration) then kept else kept.push exported
  let declared := once.toList.filterMap fun exported ↦ do
    let module ← moduleOf exported
    if modules.contains module then some { exported with module? := some module } else none
  let adopted ← Translator.Driver.runIn
    (Translator.Source.Lean.Export.withOffered environment offered []) do
      (once.toList.filter fun exported ↦ (moduleOf exported).any (·.getRoot == `Mathlib)).filterM
        fun exported ↦ return (← Translator.Driver.implementationOf
          (← Translator.Driver.interfaceOf exported)).refusal.isNone
  return declared ++ adopted.filterMap fun exported ↦ do
    let .str _ last := exported.owner?.getD exported.declaration | none
    return { exported with module? := some (.str theory last.capitalize) }

end Design
