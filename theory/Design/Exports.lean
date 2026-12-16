/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Design.Read
public import Translator.Lean.Export

/-!
# Exports

The module defines the exports of a library as its design states them: the export that the
translator writes of every declaration of the modules of the design, the modules whose
declarations the library exports, and the environment that holds the exports.

## Implementation Notes

A design chooses the declarations that a library exports and the modules that export them, and the
binding of the library gives every declaration its name and its comments, by the command
{lit}`export_api`, so a declaration of the design names its declaration alone and takes its export
from the binding. A person who draws a design writes no comment, and a comment of the theory is
stated once, in the theory.

A declaration that the binding gives no export takes the one that the design states in full, with
its documentation, so a library that has no binding yet states its exports in its design.

A design that states no declaration leaves the exports of the library to its binding whole.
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
library states, given the exports of the binding, the namespace of the binding of the library, and
the path of the module, the module of the binding that would export the declaration named after
the path: the export that the binding gives the declaration, in the module of the design, where the
design states no documentation of it, and else the export that the design states in full. It
refuses with the reason where neither gives the declaration its documentation or the design names a
role or a target that the translator lacks. -/
def statedExportOf (catalog : List Translator.Lean.Export) (binding : Lean.Name) (path : String)
    (declared : Design.Declaration) : Except String Translator.Lean.Export := do
  let module := (path.splitOn "/").foldl Lean.Name.mkStr binding
  let some comment := declared.documentation
    | match catalog.find? (·.declaration == declared.declaration.toName) with
      | some exported => return { exported with module? := some module }
      | none => throw s!"the declaration `{declared.declaration}` takes no documentation"
  let roleOf := fun (word : String) ↦
    match Translator.Lean.Export.Derived.order.find? (·.word == word) with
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
      let some target := Translator.Lean.Export.Target.all.find? (·.word == clause.target)
        | throw s!"the declaration `{declared.declaration}` names no target `{clause.target}`"
      return { target, name := clause.name, omitted := ← clause.omitted.mapM roleOf }
    module? := some module }

/-- Gives the exports of a library as the text of its design states them, given the exports of the
binding, in the order of the design, none where the text is no design or states no declaration, or
refuses with the reason where a declaration takes no export. -/
def exportsOf (catalog : List Translator.Lean.Export) (name text : String) :
    Except String (List Translator.Lean.Export) :=
  let stated : List (String × Design.Declaration) := match Design.read name text with
    | .ok design => ((design.package.map Design.Package.modules).getD []).flatMap
      fun (module : Design.Module) ↦ (module.declarations.getD []).map (module.path, ·)
    | .error _ => []
  stated.mapM fun (path, declared) ↦ statedExportOf catalog (bindingOf name) path declared

/-- Gives the modules whose declarations a library exports, given the modules of its theory and of
its binding and its exports: the modules of the theory with a module of the binding named for
every module of the design where the design states the exports, and every module otherwise. -/
def sourcesOf (name : String) (modules : List Lean.Name)
    (exports : List Translator.Lean.Export) : List Lean.Name :=
  if exports.isEmpty then modules
  else modules.filter (!(bindingOf name).isPrefixOf ·) ++
    (exports.filterMap (·.module?)).eraseDups

/-- Gives an environment with the exports of a library, added from the last, as the extension
keeps the entries of the current module the newest first, so that they read in the order of the
design, as the commands of a binding read in their order. -/
def withExports (environment : Lean.Environment) (exports : List Translator.Lean.Export) :
    Lean.Environment :=
  exports.reverse.foldl Translator.Lean.Export.exportExtension.addEntry environment

end Design
