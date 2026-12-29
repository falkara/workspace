/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Design.Format.Read
public import Translator.Source.Lean.Export

/-!
# Exports

The module defines the exports of a library as its design states them: the export that the
translator writes of every declaration of the modules of the design, the modules whose
declarations the library exports, and the environment that holds the exports.

## Implementation Notes

A design alone chooses the declarations that a library exports and the modules that export them. A
declaration that an item of the catalog forwards takes its export from the item, and a declaration
of the theory from its own documentation, so a person who draws a design writes no comment, and a
comment is stated once. A declaration that neither gives an export, such as a functor of Mathlib
that is no item, and a declaration that the library names otherwise than the theory take the export
that the design states in full, with its documentation.
-/

public section

namespace Design

/-- Gives the namespace of the theory of a library by the name of the library, such as
{lit}`Falkara.Simulation`. -/
def theoryOf (name : String) : Lean.Name :=
  Lean.Name.mkStr `Falkara name

/-- Gives the export that the translator writes of a declaration that a module of the design of a
library states, given the exports of the catalog and the theory, the namespace of the theory of the
library, and the path of the module, which names the module under the namespace, whether a file holds
it or the design alone places declarations in it: the export that the catalog or the theory gives
the declaration, in the module of the design, where the design states no documentation of it, and
else the export that the design states in full. It refuses with the reason where neither gives the
declaration its documentation or the design names a role or a target that the translator lacks. -/
def statedExportOf (catalog : List Translator.Source.Lean.Export) (theory : Lean.Name)
    (path : String) (declared : Design.Declaration) :
    Except String Translator.Source.Lean.Export := do
  let module := (path.splitOn "/").foldl Lean.Name.mkStr theory
  let some comment := declared.documentation
    | match catalog.find? (·.declaration == declared.declaration.toName) with
      | some exported => return { exported with module? := some module }
      | none => throw s!"the declaration `{declared.declaration}` takes no documentation"
  let roleOf := fun (word : String) ↦
    match Translator.Source.Lean.Export.Derived.order.find? (·.word == word) with
    | some role => pure role
    | none => throw s!"the declaration `{declared.declaration}` names no role `{word}`"
  return {
    declaration := declared.declaration.toName
    exportedName := declared.name
    comment
    clauses := declared.clauses.map fun clause ↦ {
      binder := clause.binder.toName
      name := clause.name.getD clause.binder
      comment := clause.documentation }
    derived := ← declared.derived.mapM fun (word, text) ↦ return (← roleOf word, text)
    targetClauses := ← declared.targets.mapM fun clause ↦ do
      let some target := Translator.Source.Lean.Export.Target.all.find? (·.word == clause.target)
        | throw s!"the declaration `{declared.declaration}` names no target `{clause.target}`"
      return { target, name := clause.name, omitted := ← clause.omitted.mapM roleOf }
    module? := some module }

/-- Gives every declaration that the design of a library states, with the path of its module, in the
order of the design, given the name of the library and the text of its design, and none where the
text is no design. -/
def statedDeclarationsOf (name text : String) : List (String × Design.Declaration) :=
  match Design.read name text with
  | .ok design => ((design.package.map Design.Package.modules).getD []).flatMap
    fun (module : Design.Module) ↦ (module.declarations.getD []).map (module.path, ·)
  | .error _ => []

/-- Gives the exports of a library of a name from the declarations that its design states, each with
the path of its module, given the exports of the catalog and the theory, in the order of the design,
every item of the catalog followed by those of its members that the design states nowhere, in the
module of the item, less the members given as unwritten, those that the translator writes no
counterpart of, or refuses with the reason where a declaration takes no export. -/
def exportsOfStated (catalog : List Translator.Source.Lean.Export) (name : String)
    (stated : List (String × Design.Declaration)) (unwritten : List Lean.Name := []) :
    Except String (List Translator.Source.Lean.Export) := do
  let exports ← stated.mapM fun (path, declared) ↦ do
    let exported ← statedExportOf catalog (theoryOf name) path declared
    let members := catalog.filter fun member ↦ member.owner? == some exported.declaration &&
      !unwritten.contains member.declaration &&
      !stated.any (·.2.declaration.toName == member.declaration)
    return exported :: members.map ({ · with module? := exported.module? })
  return exports.flatten

/-- Gives the exports of a library as the text of its design states them, as
{name}`exportsOfStated` gives them, and none where the text is no design or states no
declaration. -/
def exportsOf (catalog : List Translator.Source.Lean.Export) (name text : String)
    (unwritten : List Lean.Name := []) : Except String (List Translator.Source.Lean.Export) :=
  exportsOfStated catalog name (statedDeclarationsOf name text) unwritten

/-- Gives the modules whose declarations a library exports, given the modules of its theory
and its exports: every module, and after them those that the design alone places
declarations in. -/
def sourcesOf (modules : List Lean.Name) (exports : List Translator.Source.Lean.Export) :
    List Lean.Name :=
  (modules ++ exports.filterMap (·.module?)).eraseDups

/-- Gives the name of the library whose design lies at a path, {lit}`Simulation` for
{lit}`libraries/simulation/Simulation.library.json`, and none for a path of no library. -/
def libraryNameOf? (path : String) : Option String :=
  ((System.FilePath.mk path).fileName.bind (·.dropSuffix? ".library.json")).map (·.toString)

/-- Gives the exports that the design of a library states together with every export of a command of
the imported modules that neither the design nor the environment states yet, each in the module whose
command exports it, so that a check reads the library beside the sample theory. -/
def withCommandsOf (environment : Lean.Environment) (stated : List Translator.Source.Lean.Export) :
    List Translator.Source.Lean.Export :=
  let held := stated ++ Translator.Source.Lean.Export.exportExtension.getEntries environment
  let unstated := (Translator.Source.Lean.Export.catalogOf environment).filter fun declared ↦
    !held.any (·.declaration == declared.declaration)
  unstated.map (fun declared ↦ { declared with
    module? :=
      Translator.Source.Lean.Export.exportingModuleOf? environment declared.declaration }) ++
    stated

/-- Gives an environment with the exports that a design may choose, which the reading of the theory
knows, and the exports of a library among them, added from the last, as the extension keeps the
entries of the current module the newest first, so that they read in the order of the design. -/
def withExports (environment : Lean.Environment)
    (offered exports : List Translator.Source.Lean.Export) : Lean.Environment :=
  Translator.Source.Lean.Export.withOffered
    (exports.reverse.foldl Translator.Source.Lean.Export.exportExtension.addEntry environment)
    offered exports

end Design
