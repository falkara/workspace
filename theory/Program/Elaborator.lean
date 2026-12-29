/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

import Design.Check.Image
import Design.Elaborate.Check
import Design.Elaborate.Image
import Design.Elaborate.Refusal
import Design.Emit.Exports
import Design.Emit.Exports.Written
import Design.Emit.Library
import Design.Emit.Program
import Design.Format.Schema
import Design.Native
import Design.Palette
import LeanExport.Basic
import Translator.Source.Lean.Export.Item
import Translator.Driver.Package
import Translator.Driver.Store
import Translator.Driver.Translate
import Translator.Driver.Write
import Translator.Target.JavaScript.Print

/-!
# Elaborator

The module defines the program {lit}`elaborator`, which checks a design file of the editor, as
{module}`Design.Elaborate.Check` gives the check. The program takes the design of the library that a
design builds on, such as {lit}`libraries/simulation/Simulation.library.json`, whose modules place
the declarations of its theory in the package, a design file of the editor, such as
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
the library, and the translator writes every module from them. A refusal of the translator, as
where an export needs a declaration that the library exports not, is a refusal of the library in
its diagnostics.

Given the word {lit}`c` or {lit}`webassembly`, a library, and a directory, the program writes the
files of the package that the compiler of Lean compiles of the library, as {module}`Design.Native`
gives them, with the license of every package whose functions they hold, where a destination of the
design takes the package in that target. A declaration that does not cross into C fails the program
with its reason.

Given the word {lit}`schemas` and the directory of the source of the editor, such as
{lit}`applications/editor/src`, the program writes instead the schemas of a design file, of its
diagnostics, and of a value of a parameter, {lit}`Design.theory.ts`, {lit}`Diagnostics.theory.ts`,
and {lit}`Value.theory.ts`, which {module}`Design.Format.Schema` states, the forms that the editor
and Lean read and write.

Given the word {lit}`palette`, the file of the palette of the editor, such as
{lit}`applications/editor/src/Palette.theory.ts`, the file of the image of the checker, such as
{lit}`applications/checker/assets/Simulation.export`, and modules of the theory of a library, such as
{lit}`Falkara.Simulation.Coalgebra.MealyMachine`, the program writes the image into its file first,
as {module}`Design.Elaborate.Image` gives it, the export of Lean of every leaf of the palettes of
the modules, of the definitions of the grammar of the wiring of machines, and of every constant that
they name, proofs included, and then the palette of {module}`Design.Palette` into its file, with the
identity of the image that it wrote, so the palette and the image that the checker holds always go
together. It writes no palette over a file by hand and fails for every file beside the palette that
a run of the palette wrote and that the run writes no longer, such as a palette of an earlier name,
until a person deletes it.

## Implementation Notes

The program reads the design file and the modules of the theory, calls the functions of
{module}`Design.Elaborate.Check` and {module}`Design.Format.Schema`, and writes what they give. A
check imports the modules of the theory with their environment extensions and runs their
initializers, which the parser of the texts of the parameters takes the notations of the imported
modules from, and the program takes the interpreter of Lean for the elaboration of the
texts. A library that holds no value imports nothing: it links from the compiled theory that
{module}`Translator.Driver.Store` keeps, by {module}`Design.Emit.Library`. The primitives take the
labels of their structures from every module of the theory, and the rules of the translator lie in a
module of their own, which the theory never imports.
-/

/-- Writes the files of a library into its directory: those of its package under the header of the
program, and those that the translator gives under the header of the translator, or fails for a path
that holds a file by hand and for a file that either wrote and writes no longer. The diagnostics and
the manifests, which are JSON and carry no header, and the texts of the package are written over
whatever their paths hold. -/
def writeLibrary (directory : System.FilePath) (files : Design.LibraryFiles) : IO Unit := do
  IO.FS.createDirAll directory
  let source := directory / "src"
  let held ← if ← source.pathExists then do pure (← source.walkDir).toList else pure []
  let (programs, texts) := files.package.partition (·.1.endsWith ".ts")
  Translator.Driver.writeOwnFiles "the elaborator" held
    (programs.map fun (path, text) ↦ (directory / path, text))
  texts.forM fun (path, text) ↦ IO.FS.writeFile (directory / path) text
  -- The files of a library that is refused stay as they are, as it has none to take their place.
  unless files.sources.isEmpty do
    Translator.Driver.writeOwnFiles "the translator" held
      (files.sources.map fun (path, text) ↦ (directory / path, text))

/-- Gives the environment that the palette and the designs of a library take, given the name of the
library: the modules of the whole theory, the rules of the translator with the equations of the
instances and of the values, and the catalog. -/
def theoryEnvironmentOf (name : String) : IO Lean.Environment := do
  Lean.initSearchPath (← Lean.findSysroot)
  Translator.Source.Lean.Source.enableInitializers
  Lean.importModules
    -- The whole theory, as the design alone tells where a declaration lies in the package, and the
    -- catalog, whose items the operations of the palette name. The equations of the instances and
    -- of the values tell the palette which declarations the translator writes a body of.
    (((← Translator.Source.Lean.Source.modulesOf name) ++ [`Falkara, `Translation.Descriptions,
        `Translation.Comments.Effect, `Translation.Names.Effect, `Translation.Rules,
        `Translation.Instances, `Translation.Values, `Catalog]).map ({ module := · })).toArray {}
    (loadExts := true)

/-- Gives the name of the library whose design lies at a path and the environment that the designs
of the library take, {name}`theoryEnvironmentOf`, with the exports that the design places in its
modules. It fails where the path names no design of a library, the text at the path is no design,
or a declaration of the design takes no export. -/
def libraryEnvironmentOf (library : String) : IO (String × Lean.Environment) := do
  let some (name, "library") :=
      Design.Elaborate.designFileOf? ((System.FilePath.mk library).fileName.getD "")
    | throw (IO.userError (← Design.Elaborate.CheckRefusal.arguments.render.toString))
  let text ← IO.FS.readFile library
  if let .error refusal := Design.read name text then throw (IO.userError refusal.render)
  let environment ← theoryEnvironmentOf name
  let offered ← Translator.Source.Lean.Export.offeredOf environment
  match ← Design.writtenExportsOf environment offered name text with
  | .ok exports => return (name, Design.withExports environment offered exports)
  | .error reason => throw (IO.userError s!"{reason}.")

/-- Checks a design file of the editor and writes its diagnostics and its program into a directory,
writes the schemas of a design file, of its diagnostics, and of a value of a parameter into the
source of the editor, or writes the image of the checker and the palette of the editor that modules
of the theory of a package take into their files. -/
public def main (arguments : List String) : IO Unit := do
  if let "palette" :: paletteFile :: imageFile :: moduleNames@(first :: _) := arguments then
    -- The theory of the modules, such as `Falkara.Simulation`, lies under the first two names.
    let [`Falkara, library] := first.toName.components.take 2
      | throw (IO.userError (← Design.Elaborate.CheckRefusal.arguments.render.toString))
    let name := library.toString
    let theory := Design.theoryOf name
    let modules ← moduleNames.mapM fun moduleName ↦ do
      let module := moduleName.toName
      return (module, ← IO.FS.readFile (Lean.modToFilePath "." module "lean"))
    let environment ← theoryEnvironmentOf name
    let offered ← Translator.Source.Lean.Export.offeredOf environment
    let environment := Design.withExports environment offered
      (← Design.declaredExportsOf environment offered theory (modules.map (·.1)))
    -- The image is the export of Lean of its constants and of every constant that they name.
    let (imageEnvironment, roots) ←
      Translator.Driver.runIn environment (Design.Elaborate.imageOf theory modules)
    IO.FS.withFile imageFile .write fun handle ↦
      IO.withStdout (.ofHandle handle) (LeanExport.dumpEnv imageEnvironment roots)
    let paletteFile := System.FilePath.mk paletteFile
    let directory := paletteFile.parent.getD "."
    -- Every file beside the palette, by a path of the same form as the path of the palette.
    let held ← if ← directory.pathExists then do
        pure ((← directory.readDir).toList.map (paletteFile.withFileName ·.fileName))
      else pure []
    -- The palette keeps the writer that its header names, so the schemas beside it are no files of
    -- its run.
    Translator.Driver.writeOwnFiles "the palette program" held
      [(paletteFile, ← Translator.Driver.runIn environment
        (Design.Palette.paletteOf theory theory modules
          (Design.Check.Image.identityOf (← IO.FS.readBinFile imageFile))))]
    return
  if let [target, library, directory] := arguments then
    if Design.Native.targets.contains target then
      let (name, environment) ← libraryEnvironmentOf library
      let text ← IO.FS.readFile library
      let written ← Translator.Driver.runIn environment (Design.Native.filesOf target name text)
      let directory := System.FilePath.mk directory
      -- The license of every package whose functions the files hold beside the theory, and those of
      -- Lean where the package holds its runtime.
      let toolchain ← Lean.findSysroot
      let licenses : List (System.FilePath × String) :=
        (written.packages.map fun (package : String) ↦
          (System.FilePath.mk ".lake" / "packages" / package / "LICENSE",
            Design.Native.licenseOf package)) ++
        (if target == "webassembly" then Design.Native.toolchainLicenses.map
          fun (file, name) ↦ (toolchain / file, name) else [])
      let texts ← licenses.mapM fun (file, name) ↦ return (name, ← IO.FS.readFile file)
      for (path, text) in written.files ++ texts do
        let path := directory / path
        if let some parent := path.parent then IO.FS.createDirAll parent
        IO.FS.writeFile path text
      return
  if let ["schemas", directory] := arguments then
    let directory := System.FilePath.mk directory
    let held ← if ← directory.pathExists then do pure ((← directory.readDir).toList.map (·.path))
      else pure []
    Translator.Driver.writeOwnFiles "the elaborator" held
      ([(Design.Format.Schema.design, ``Design.Format.Schema.design),
          (Design.Format.Schema.diagnostics, ``Design.Format.Schema.diagnostics),
          (Design.Format.Schema.value, ``Design.Format.Schema.value)].map
        fun (form, declaration) ↦
          (directory / s!"{form.name}.theory.ts", (form.moduleOf declaration).print))
    return
  if let [file, directory] := arguments then
    let some (name, "library") :=
        Design.Elaborate.designFileOf? ((System.FilePath.mk file).fileName.getD "")
      | throw (IO.userError (← Design.Elaborate.CheckRefusal.arguments.render.toString))
    let text ← IO.FS.readFile file
    let theory := Design.theoryOf name
    -- The modules of the theory of the library, where the theory has a directory, whose exports the
    -- diagnostics give.
    let modules ← if ← (System.FilePath.mk "Falkara" / name).pathExists then
        Translator.Source.Lean.Source.modulesOf name
      else pure []
    let directory := System.FilePath.mk directory
    -- A declaration of the design that takes no export, as one with no documentation yet, and a
    -- failure of the translator, as where a declaration that the design exports needs one that it
    -- exports not, are refusals of the library, which its diagnostics say in place of the files
    -- that they leave unwritten.
    let refused := fun (reason : String) ↦
      writeLibrary directory (Design.refusedLibraryOf name [.untranslatable name reason])
    -- A library that holds no value links from the compiled theory, and its design alone chooses
    -- what it exports, so the program imports no theory for it.
    let linked := match Design.read name text with
      | .ok design => Design.isLinked design &&
          (modules.isEmpty || !(Design.statedDeclarationsOf name text).isEmpty)
      | .error _ => true
    if linked then
      -- A design that states no declaration reads nothing of the theory.
      let compiled ← if (Design.statedDeclarationsOf name text).isEmpty then
          pure .empty
        else Translator.Driver.compiledTheory
      writeLibrary directory (← Design.libraryOf compiled name text)
      return
    Lean.initSearchPath (← Lean.findSysroot)
    Translator.Source.Lean.Source.enableInitializers
    -- The whole theory gives the declarations that the design states their comments, as a design of
    -- any name places the declarations of any theory. A design that states none exports none, so it
    -- takes no other theory.
    let theories := if (Design.statedDeclarationsOf name text).isEmpty then [] else [`Falkara]
    let environment ← Lean.importModules
      -- The catalog, whose items the operations of the palette name, and the rules of the
      -- translator with the equations of the instances and of the values, which the translation of
      -- the source takes.
      ((modules ++ theories ++
          [`Translation.Descriptions, `Translation.Comments.Effect, `Translation.Names.Effect,
            `Translation.Rules, `Translation.Instances, `Translation.Values,
            `Catalog]).map ({ module := · })).toArray {}
      (loadExts := true)
    -- The declarations that the design of the library states in its modules, which are its
    -- exports where it states any, each with the comments of its item or of the theory.
    let offered ← Translator.Source.Lean.Export.offeredOf environment
    let converted ← Design.writtenExportsOf environment offered name text
    if let .error reason := converted then
      refused s!"{reason}."
      return
    let exports : List Translator.Source.Lean.Export := match converted with
      | .ok exports => exports
      | .error _ => []
    -- The modules of the library, those that its design alone places declarations in among them.
    let sources := Design.sourcesOf modules exports
    let environment := Design.withExports environment offered exports
    -- The check and the files of the source link the library from one compilation of its theory.
    let linking ←
      Translator.Driver.runIn environment (Translator.Driver.linkingOf theory theory sources)
    let files ← (some <$> Translator.Driver.runIn environment do
        let package ← Design.Elaborate.libraryFilesOf
          (if sources.isEmpty then none else some (linking, sources)) name text
        -- The exports of a design that states none are those of the commands of its theory, which
        -- the program `translator` writes.
        let translated ← if exports.isEmpty then pure [] else
          Translator.Driver.linkedOrFail (Design.linkedSourcesOf linking sources package)
        return { package, sources := translated }).tryCatch fun error ↦ do
      refused (toString error)
      pure none
    files.forM (writeLibrary directory)
    return
  let [library, file, directory] := arguments
    | throw (IO.userError (← Design.Elaborate.CheckRefusal.arguments.render.toString))
  let some (name, kind) :=
      Design.Elaborate.designFileOf? ((System.FilePath.mk file).fileName.getD "")
    | throw (IO.userError (← Design.Elaborate.CheckRefusal.arguments.render.toString))
  if kind == "library" then
    throw (IO.userError (← Design.Elaborate.CheckRefusal.arguments.render.toString))
  let (libraryName, environment) ← libraryEnvironmentOf library
  let sources ← (← Translator.Source.Lean.Source.modulesOf libraryName).mapM fun module ↦ do
    return (module, ← IO.FS.readFile (Lean.modToFilePath "." module "lean"))
  let files ← Translator.Driver.runIn environment (Design.Elaborate.checkedFilesOf
    (Lean.Name.mkStr `Falkara libraryName)
    (Design.Emit.Program.packageNameOf libraryName)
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
  Translator.Driver.writeOwnFiles "the elaborator" held
    (programs.map fun (fileName, text) ↦ (directory / fileName, text))
  IO.FS.createDirAll directory
  diagnostics.forM fun (fileName, text) ↦ IO.FS.writeFile (directory / fileName) text
