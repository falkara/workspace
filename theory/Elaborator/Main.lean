/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

import Elaborator.Check
import Design.Program
import Elaborator.Refusal
import Design.Schema
import Translator.Package
import Translator.Translate
import Translator.Write
import Translator.TypeScript.Print

/-!
# Main

The module defines the program {lit}`elaborator`, which checks a design file of the editor, as
{module}`Elaborator.Check` gives the check. The program takes the directory of the theory of a package,
such as {lit}`Simulation`, a design file of the editor, such as
{lit}`applications/editor/designs/Twice.design.json`, or a diagram of signals, such as
{lit}`applications/editor/designs/Accumulator.wiring.json`, and a directory, and writes into the
directory the diagnostics of the design, such as {lit}`Twice.design.diagnostics.json`, and, where
Lean accepts the design, its program, such as {lit}`Twice.design.ts`, and the test of the program,
such as {lit}`Twice.design.test.ts`, where a box of the design is a stream. A refusal of the design
is a value of its diagnostics, so the program exits with {lit}`0` once it has written them, and
fails only for other arguments, a file that it cannot read or write, a program or a test at a path
that holds a file by hand, a file whose first line is no header of a program of the theory, and a
program or a test of the design that it wrote and that the run writes no longer, such as the
program of a design that Lean now refuses, which fails the program until a person deletes the
file, while the diagnostics carry no header, as JSON holds no comment, and are written over
whatever their path holds. The schemas fail the same way.

Given a library, {lit}`<Name>.library.json`, and its directory alone, the program writes the
diagnostics and the files of its package, and, where the design states the declarations that its
modules export, the modules of its source too: the declarations of the design are the exports of
the library in place of the commands {lit}`export_api` of its binding, whose modules the program
then leaves out, and the translator writes every module from them. A refusal of the translator, as
where an export needs a declaration that the library exports not, is a refusal of the library in
its diagnostics.

Given the word {lit}`schemas` and the directory of the source of the editor, such as
{lit}`applications/editor/src`, the program writes instead the schemas of a design file, of its
diagnostics, and of a value of a parameter, {lit}`Design.theory.ts`, {lit}`Diagnostics.theory.ts`,
and {lit}`Value.theory.ts`, which {module}`Design.Schema` states, the forms that the editor and Lean
read and write.

## Implementation Notes

The program reads the design file and the modules of the theory, calls the functions of
{module}`Elaborator.Check` and {module}`Design.Schema`, and writes what they give. A check imports the
modules of the theory and of its binding with their environment extensions and runs their
initializers, which the parser of the texts of the parameters takes the notations of the imported
modules from, and the program takes the interpreter of Lean for the elaboration of the texts. The
primitives take the labels of their structures from every module of the theory, and the rules of
the translator lie in a module of their own, which the theory never imports.
-/

/-- Gives the export that the translator writes of a declaration that a module of the design of a
library states, given the namespace of the binding of the library and the path of the module, the
module of the binding that would export the declaration named after the path, or refuses with the
reason where the declaration takes no documentation or names a role or a target that the translator
lacks. -/
def exportOf (binding : Lean.Name) (path : String) (declared : Design.Declaration) :
    Except String Translator.Export := do
  let some comment := declared.documentation
    | throw s!"the declaration `{declared.declaration}` takes no documentation"
  let roleOf := fun (word : String) ↦ match Translator.Export.Derived.order.find? (·.word == word) with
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

/-- Checks a design file of the editor and writes its diagnostics and its program into a directory,
or writes the schemas of a design file, of its diagnostics, and of a value of a parameter into the
source of the editor. -/
public def main (arguments : List String) : IO Unit := do
  if let ["schemas", directory] := arguments then
    let directory := System.FilePath.mk directory
    let held ← if ← directory.pathExists then do pure ((← directory.readDir).toList.map (·.path))
      else pure []
    Translator.writeOwnFiles "the elaborator" held
      ([(Design.Schema.design, ``Design.Schema.design),
          (Design.Schema.diagnostics, ``Design.Schema.diagnostics),
          (Design.Schema.value, ``Design.Schema.value)].map
        fun (form, declaration) ↦
          (directory / s!"{form.name}.theory.ts", (form.moduleOf declaration).print))
    return
  if let [file, directory] := arguments then
    let some (name, "library") :=
        Elaborator.designFileOf? ((System.FilePath.mk file).fileName.getD "")
      | throw (IO.userError (← Elaborator.CheckRefusal.arguments.render.toString))
    Lean.initSearchPath (← Lean.findSysroot)
    Translator.Lean.Source.enableInitializers
    let text ← IO.FS.readFile file
    let theory := Lean.Name.mkStr `Falkara name
    let binding := theory.replacePrefix `Falkara `Binding.Effect
    -- The modules of the theory of the library and of its binding, where the theory has a
    -- directory, whose exports the diagnostics give.
    let modules ← if ← (System.FilePath.mk "Falkara" / name).pathExists then
        Translator.Lean.Source.modulesOf name
      else pure []
    -- The declarations that the design of the library states in its modules, which are its
    -- exports in place of those of its binding where it states any.
    let stated : List (String × Design.Declaration) := match Design.read name text with
      | .ok design => ((design.package.map Design.Package.modules).getD []).flatMap
        fun (module : Design.Module) ↦ (module.declarations.getD []).map (module.path, ·)
      | .error _ => []
    let directory := System.FilePath.mk directory
    -- A declaration of the design that takes no export, as one with no documentation yet, and a
    -- failure of the translator, as where a declaration that the design exports needs one that it
    -- exports not, are refusals of the library, which its diagnostics say in place of the files
    -- that they leave unwritten.
    let refused := fun (reason : String) ↦ do
      IO.FS.createDirAll directory
      IO.FS.writeFile (directory / s!"{name}.library.diagnostics.json")
        ({ design := name, refusals := [.untranslatable name reason], types := [],
            terms := [] } : Design.Diagnostics).render
    let converted := stated.mapM fun (path, declared) ↦ exportOf binding path declared
    if let .error reason := converted then
      refused s!"{reason}."
      return
    let exports : List Translator.Export := match converted with
      | .ok exports => exports
      | .error _ => []
    let designed := !exports.isEmpty
    -- A design that states its exports takes the place of the modules of the binding of its
    -- library, a module of the binding named for every module of the design, while the model of
    -- the effects, which the binding imports, declares what the theory takes of Effect.
    let theoryModules := modules.filter (!binding.isPrefixOf ·)
    let sources := if designed then
        theoryModules ++ (stated.map (·.1)).eraseDups.map fun path ↦
          (path.splitOn "/").foldl Lean.Name.mkStr binding
      else modules
    let imported := if designed then theoryModules ++ [`Binding.Effect.Model] else modules
    let environment ← Lean.importModules
      -- The boxes of Falkara Workspace, which the operations of the palette name, and the rules
      -- of the translator with the equations of the instances and of the values, which the
      -- translation of the source takes.
      ((imported ++ [`Translation.Rules, `Translation.Instances, `Translation.Values,
          `Operation]).map ({ module := · })).toArray {}
      (loadExts := true)
    -- The extension keeps the entries of the current module the newest first, so the exports are
    -- added from the last, so that they read in the order of the design, as the commands of the
    -- binding read in their order.
    let environment := exports.reverse.foldl Translator.Export.exportExtension.addEntry environment
    let some files ← (some <$> Translator.runIn environment
        (Elaborator.libraryFilesOf sources name text)).tryCatch fun error ↦ do
          refused (toString error)
          pure none
      | return
    -- The modules carry the header of the program, and the diagnostics, which are JSON, carry
    -- none, so they are written over whatever their path holds.
    let (programs, diagnostics) := files.partition (·.1.endsWith ".ts")
    -- The files of the library are those of its source.
    let source := directory / "src"
    let held ← if ← source.pathExists then do pure (← source.walkDir).toList else pure []
    Translator.writeOwnFiles "the elaborator" held
      (programs.map fun (fileName, text) ↦ (directory / fileName, text))
    diagnostics.forM fun (fileName, text) ↦ IO.FS.writeFile (directory / fileName) text
    -- The modules of the source of a library whose design states its exports, which the
    -- translator writes from them where Lean accepts the library and the entry point is written.
    let entrypoint := source / "Entrypoint.ts"
    if designed && (← entrypoint.pathExists) &&
        programs.any (·.1 == "src/Entrypoint.ts") then
      let held ← (← source.walkDir).toList.filterM fun path ↦ do
        return !(← path.isDir)
      let some translated ← (some <$> Translator.runIn environment
          (Translator.packageFilesOf theory
            (sources.map (Translator.Lean.Source.moduleOf environment)) source held
            (some (← IO.FS.readFile entrypoint)))).tryCatch fun error ↦ do
            refused (toString error)
            pure none
        | return
      Translator.writeOwnFiles "the translator" held translated
    return
  let [directoryOfTheory, file, directory] := arguments
    | throw (IO.userError (← Elaborator.CheckRefusal.arguments.render.toString))
  let some (name, kind) := Elaborator.designFileOf? ((System.FilePath.mk file).fileName.getD "")
    | throw (IO.userError (← Elaborator.CheckRefusal.arguments.render.toString))
  if kind == "library" then
    throw (IO.userError (← Elaborator.CheckRefusal.arguments.render.toString))
  Lean.initSearchPath (← Lean.findSysroot)
  Translator.Lean.Source.enableInitializers
  let modules ← Translator.Lean.Source.modulesOf directoryOfTheory
  let environment ← Lean.importModules
    -- The boxes of Falkara Workspace, which the operations of the palette name.
    ((modules ++ [`Translation.Rules, `Operation]).map ({ module := · })).toArray {}
    (loadExts := true)
  let sources ← modules.mapM fun module ↦ do
    return (module, ← IO.FS.readFile (Lean.modToFilePath "." module "lean"))
  let files ← Translator.runIn environment (Elaborator.checkedFilesOf
    (Lean.Name.mkStr `Falkara directoryOfTheory) (Design.Program.packageNameOf directoryOfTheory)
    sources
    name kind (← IO.FS.readFile file))
  let directory := System.FilePath.mk directory
  -- The program and its test carry the header of the program, and the diagnostics, which are JSON,
  -- carry none, so they are written over whatever their path holds.
  let (programs, diagnostics) := files.partition (·.1.endsWith ".ts")
  -- The files of the design are those whose names open with its name and its kind.
  let held ← if ← directory.pathExists then do
      pure (((← directory.readDir).toList.filter (·.fileName.startsWith s!"{name}.{kind}.")).map
        (·.path))
    else pure []
  Translator.writeOwnFiles "the elaborator" held
    (programs.map fun (fileName, text) ↦ (directory / fileName, text))
  IO.FS.createDirAll directory
  diagnostics.forM fun (fileName, text) ↦ IO.FS.writeFile (directory / fileName) text
