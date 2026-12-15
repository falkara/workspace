/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Design.Read
public import Translator.Export.Basic

/-!
# Exports

The module defines the exports of a library as its design states them: the export that the
translator writes of every declaration of the modules of the design, in place of the commands
{lit}`export_api` of the binding of the library, the modules of the theory that a program imports
in place of the modules of the binding, and the environment that holds the exports.

## Implementation Notes

A design that states no declaration leaves the exports of the library to its binding, so a program
imports the modules of the binding where the design gives no export.

The model of the effects lies under the binding and declares what the theory takes of Effect, so a
program imports it beside the modules of the theory where it leaves the binding out.
-/

public section

namespace Design

/-- Gives the name of a library by the name of the file of its design, the name before
{lit}`.library.json`, or none where the file is no design of a library. -/
def libraryNameOf? (fileName : String) : Option String :=
  match fileName.splitOn ".library.json" with
  | [name, ""] => if name.isEmpty then none else some name
  | _ => none

/-- Gives the namespace of the binding of a library by the name of the library, such as
{lit}`Binding.Simulation`. -/
def bindingOf (name : String) : Lean.Name :=
  Lean.Name.mkStr `Binding name

/-- Gives the export that the translator writes of a declaration that a module of the design of a
library states, given the namespace of the binding of the library and the path of the module, the
module of the binding that would export the declaration named after the path, or refuses with the
reason where the declaration takes no documentation or names a role or a target that the translator
lacks. -/
def statedExportOf (binding : Lean.Name) (path : String) (declared : Design.Declaration) :
    Except String Translator.Export := do
  let some comment := declared.documentation
    | throw s!"the declaration `{declared.declaration}` takes no documentation"
  let roleOf := fun (word : String) ↦
    match Translator.Export.Derived.order.find? (·.word == word) with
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
      let some target := Translator.Export.Target.all.find? (·.word == clause.target)
        | throw s!"the declaration `{declared.declaration}` names no target `{clause.target}`"
      return { target, name := clause.name, omitted := ← clause.omitted.mapM roleOf }
    module? := some ((path.splitOn "/").foldl Lean.Name.mkStr binding) }

/-- Gives the exports of a library as the text of its design states them, in the order of the
design, none where the text is no design or states no declaration, or refuses with the reason
where a declaration takes no export. -/
def exportsOf (name text : String) : Except String (List Translator.Export) :=
  let stated : List (String × Design.Declaration) := match Design.read name text with
    | .ok design => ((design.package.map Design.Package.modules).getD []).flatMap
      fun (module : Design.Module) ↦ (module.declarations.getD []).map (module.path, ·)
    | .error _ => []
  stated.mapM fun (path, declared) ↦ statedExportOf (bindingOf name) path declared

/-- Gives the modules that a program imports of a library, given the modules of its theory and of
its binding and its exports: the modules of the theory with the model of the effects where the
design states the exports, in place of the modules of the binding, and every module otherwise. -/
def importedOf (name : String) (modules : List Lean.Name)
    (exports : List Translator.Export) : List Lean.Name :=
  if exports.isEmpty then modules
  else modules.filter (!(bindingOf name).isPrefixOf ·) ++ [`Binding.Effect.Model]

/-- Gives the modules whose declarations a library exports, given the modules of its theory and of
its binding and its exports: the modules of the theory with a module of the binding named for
every module of the design where the design states the exports, and every module otherwise. -/
def sourcesOf (name : String) (modules : List Lean.Name)
    (exports : List Translator.Export) : List Lean.Name :=
  if exports.isEmpty then modules
  else modules.filter (!(bindingOf name).isPrefixOf ·) ++
    (exports.filterMap (·.module?)).eraseDups

/-- Gives an environment with the exports of a library, added from the last, as the extension
keeps the entries of the current module the newest first, so that they read in the order of the
design, as the commands of a binding read in their order. -/
def withExports (environment : Lean.Environment) (exports : List Translator.Export) :
    Lean.Environment :=
  exports.reverse.foldl Translator.Export.exportExtension.addEntry environment

end Design
