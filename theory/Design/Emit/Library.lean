/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Design.Check.Diagnostics
public import Translator.Driver.Link

import Design.Emit.Link
import Design.Emit.Package
import Design.Emit.Program
import Translator.Target.JavaScript.Path

/-!
# Library

The module defines the files of a library that a design gives: its diagnostics, with the
declarations that every module of it exports, the files of its package, and the modules of its
source, which {lit}`Translator.Driver.Link` links from a compiled theory.

## Implementation Notes

No function here reads a file or an environment of Lean, so a program that holds a compiled theory
checks and writes a library without the theory, the program {lit}`checker` in a Worker as well. A
library whose boxes hold values is the exception, as the kernel of Lean checks every value, so
{lit}`Design.Elaborate.Check` gives its diagnostics and its modules, and this module the rest of its
package.
-/

public section

namespace Design

open Translator Translator.Driver Translator.Target

/-- The files of a library, each by its path from the directory of the library and its text. -/
structure LibraryFiles where
  /-- The diagnostics of the library and the files of its package. -/
  package : List (String × String)
  /-- The modules of its source that the translator writes, with their tests. -/
  sources : List (String × String)
  deriving BEq

/-- Gives the name of the file of the diagnostics of a library by the name of the library. -/
def diagnosticsNameOf (name : String) : String :=
  s!"{name}.library.diagnostics.json"

/-- Gives the files of a library that is refused, its diagnostics alone. -/
def refusedLibraryOf (name : String) (refusals : List DesignRefusal) : LibraryFiles where
  package := [(diagnosticsNameOf name,
    ({ design := name, refusals, types := [], terms := [] } : Diagnostics).render)]
  sources := []

/-- Gives the declarations that modules of a library export, by the path of the module, in the order
of the paths, leaving out every module that exports none, given the library to link, or refuses
with every reason where a declaration has no counterpart. -/
def libraryExportsOf (linking : Linking) (modules : List Lean.Name) :
    Except (List Refusal) (List (String × List Design.ExportedDeclaration)) := do
  let refusals := linking.refusalsOf modules
  unless refusals.isEmpty do throw refusals
  -- The modules in the order of their paths, as the order in which a directory lists its files
  -- differs by the system.
  let modules := modules.mergeSort fun first second ↦
    decide (JavaScript.pathOf linking.theory first ≤ JavaScript.pathOf linking.theory second)
  modules.filterMapM fun module ↦ do
    if (linking.declarationsOf module).isEmpty then return none
    let exported ← (linking.exportedOf module).mapError ([·])
    return some (JavaScript.pathOf linking.theory module, exported.map fun declared ↦ {
      declaration := declared.declaration.toString
      kind := declared.kind
      roles := declared.roles.map (·.word)
      counterparts := declared.counterparts.map fun counterpart ↦ {
        target := counterpart.target.word
        names := counterpart.names
        signature := counterpart.signature } })

/-- Gives the diagnostics of a library that Lean accepts and the files of its package, where its
design names one, given the diagnostics and the modules that its boxes give with their tests, each
by its path and its text, or the diagnostics with a refusal where the package lacks a field that the
files take or a module that the boxes name. -/
def packagedFilesOf (design : Diagram) (diagnostics : Diagnostics)
    (modules tests : List (String × String)) : List (String × String) :=
  let diagnosticsName := diagnosticsNameOf design.name
  let sources := modules.map (fun (module, text) ↦ (s!"src/{module}.ts", text)) ++
    tests.map fun (module, text) ↦ (s!"src/{module}.test.ts", text)
  let refusedFor := fun (reason : String) ↦
    [(diagnosticsName, { diagnostics with
      refusals := [.untranslatable design.name reason] }.render)]
  match design.package with
  | none => (diagnosticsName, diagnostics.render) :: sources
  | some package =>
    match Package.Published.of package,
        Package.developmentVersionsOf Package.repositoryManifest package with
    | .error reason, _ | _, .error reason => refusedFor reason
    | .ok published, .ok versions =>
      match modules.find? fun (module, _) ↦ !package.modules.any (·.path == module) with
      | some (module, _) => refusedFor
          s!"The package `{package.name}` exports no module `{module}` that the boxes name."
      | none =>
        let header := Emit.Program.designHeaderOf design.name
        -- A module that exports nothing yet, which no box names and no theory writes, is an empty
        -- module, so that the entry point that exports it as a namespace resolves.
        let empty := package.modules.filterMap fun module ↦
          if module.declarations == some [] && module.theory.isNone &&
              !modules.any (·.1 == module.path) then
            some (s!"src/{module.path}.ts", s!"// {header}\nexport \{};\n")
          else none
        let sources := sources ++ empty
        (diagnosticsName, diagnostics.render) :: sources ++
          Package.filesOf header (sources.map (·.1)) published versions

/-- Gives the modules of the source of a library that the translator writes, given the library to
link, its modules, and the files of its package, and none where the design states no declaration or
the package has no entry point, as where it is refused. -/
def linkedSourcesOf (linking : Linking) (modules : List Lean.Name)
    (package : List (String × String)) : Except (List Refusal) (List (String × String)) := do
  let some entrypoint := package.lookup "src/Entrypoint.ts" | return []
  if linking.choices.isEmpty then return []
  let files ← linking.filesOf modules "src" [] (some entrypoint)
  return files.map fun (path, text) ↦ (path.toString, text)

/-- Tells whether a library links from a compiled theory alone: whether no box of its design holds a
value, which the kernel of Lean checks, and the design describes no declaration itself. -/
def isLinked (design : Diagram) : Bool :=
  design.boxes.isEmpty && ((design.package.map (·.modules)).getD []).all fun module ↦
    (module.declarations.getD []).all (·.documentation.isNone)

/-- Gives the files of a library of a name whose design holds a text from a compiled theory, where
{name}`isLinked` holds of the design, or refuses with every reason where a declaration that it
chooses has no counterpart or needs one that it leaves out. -/
def linkedLibraryOf (compiled : Compiled) (name text : String) :
    Except (List Refusal) LibraryFiles := do
  let design ← match Design.read name text with
    | .ok design => pure design
    | .error refusal => return refusedLibraryOf name [refusal]
  let linking ← (linkingOf compiled name text).mapError ([.uncompiled ·])
  let modules := (linking.choices.map (·.module)).eraseDups
  let exports ← if modules.isEmpty then pure none
    else some <$> libraryExportsOf linking modules
  let package := packagedFilesOf design
    { design := name, refusals := [], types := [], terms := [], modules := exports } [] []
  return { package, sources := ← linkedSourcesOf linking modules package }

/-- Gives the files of a library of a name whose design holds a text from a compiled theory, or its
diagnostics alone with the reasons where {name}`linkedLibraryOf` refuses it and where it takes more
than a compiled theory, as {name}`isLinked` tells. -/
def libraryOf (compiled : Compiled) (name text : String) : IO LibraryFiles := do
  if let .ok design := Design.read name text then
    unless isLinked design do
      return refusedLibraryOf name [.untranslatable name "A box of the library holds a value or the \
        design describes a declaration itself, which only the program `elaborator` checks, with the \
        theory."]
  match linkedLibraryOf compiled name text with
  | .ok files => return files
  | .error refusals =>
    let reasons ← refusals.mapM (·.render.toString)
    return refusedLibraryOf name [.untranslatable name ("\n\n".intercalate reasons)]

/-- Gives every file of a library that Lean accepts, its design among them, in the order of their
paths, as a folder of the package holds them, given the name and the text of the design, or none
where the library is refused. -/
def LibraryFiles.folder? (files : LibraryFiles) (name text : String) :
    Option (List (String × String)) :=
  if files.sources.isEmpty && files.package.length ≤ 1 then none
  else some (((s!"{name}.library.json", text) :: files.package ++ files.sources).mergeSort
    fun first second ↦ first.1 ≤ second.1)

end Design
