/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

import Design.Emit.Exports
import Design.Emit.Link
import Translator.Compile
import Translator.Conformance
import Translator.Lean.Export.Item
import Translator.Lean.Coverage
import Translator.Package
import Translator.Translate
import Translator.Write

/-!
# Translator

The module defines the program {lit}`translator`, which writes the declarations of the theory of a
package that the design of its library exports into files of TypeScript, a file for every module of
the theory, as {module}`Translator.Package` gives them. The program takes the design of the library,
such as {lit}`libraries/cli/Cli.library.json` for the theory in {lit}`Falkara/Cli` and the vectors
in {lit}`Translation/Vectors/Cli`, and the directory of the source of the package, and writes every
file that the theory takes into the directory, such as {lit}`Filename.ts` for
{lit}`Falkara/Cli/Filename.lean`, with the entry point {lit}`Entrypoint.ts`
and the files of tests. The program writes no path that holds a file by hand, which a file whose
first line is no header of a program of the theory is, and fails there, and it fails as well for
every file of the directory that the translator wrote and that the run writes no longer, such as
the file of a module deleted from the theory, and writes nothing, until a person deletes the file.

Given the word {lit}`rules` and the designs of the libraries, such as
{lit}`libraries/simulation/Simulation.library.json`, the program writes nothing and fails with a
reason for every rule of the translator that no expression that it reads of the theories and of the
records of the translation meets, and for every word of a vocabulary of the
core that no rule gives a constant, by {module}`Translator.Lean.Coverage`, so a rule and a word that
nothing uses fail the program, and for every refusal of the audit of {lit}`Translator.Target.JavaScript.Runtime.Audit`: a
rule of Effect that assumes a statement no vector checks, and a function that a library
exports and no vector checks.

Given the word {lit}`javascript`, the design of a library, and a directory, the
program writes the JavaScript of the file of every module of the theory into the directory, such as
{lit}`Coalgebra/MealyMachine.js`, the file of TypeScript without its types, which the task that runs
it writes once the type check and the lint of the TypeScript pass.

Given the word {lit}`compile` and a path, the program compiles every declaration that the theory
offers and writes the compiled theory to the path as JSON, and given the word {lit}`link`, the path
of a compiled theory, the design of a library, and the directory of the source of its package, it
writes the files of the package from the compiled theory, the same as it writes from the theory,
without reading the theory.

Given the word {lit}`conformance`, a directory, such as {lit}`libraries/conformance`, and the designs
of the libraries, the program writes the conformance suite into the directory instead: the tests of
every vector of the rules, {lit}`Translation.test.ts`, and the register of the assumptions,
{lit}`ASSUMPTIONS.md`, with the versions of Lean, which the program runs on, and of Mathlib, which
{lit}`lake-manifest.json` pins. A vector names no module of a package, so the suite is written once,
rather than into every package, and runs against every version of Effect that a package allows.

The palette of the editor, the image of the checker, and the check of a design are the programs
{lit}`palette` and {lit}`elaborator`, which the translator never links, so translating a package links
no elaborator of Lean.

## Implementation Notes

The program reads the files, calls the functions of {module}`Translator.Package`,
{module}`Translator.Conformance`, and {module}`Translator.Lean.Coverage`, which compute every file and every refusal, and writes what
they give. Every mode imports the modules of the theory with their environment
extensions and runs their initializers, the writing of the files for the information of the
matchers that the body of a function takes its patterns apart by, and every mode for the instances
of the monads that a function in a monad is written at.

The rules of the translator lie in a module of their own, {lit}`Translation.Rules`, which no module
of the theory imports, so the program imports it beside the theory.
-/

/-- Gives the name of the library whose design lies at a path, or fails where the path names none. -/
def libraryNameOf (library : String) : IO String := do
  let some name := Design.libraryNameOf? library
    | throw (IO.userError (← (Translator.Refusal.render .arguments).toString))
  return name

/-- Gives an environment with the exports that the designs of libraries at paths state, or fails
where a path names no design of a library, the text at a path is no design, or a declaration of a
design takes no export. -/
def withLibraries (environment : Lean.Environment) (libraries : List String) :
    IO Lean.Environment := do
  let offered ← Translator.Lean.Export.offeredOf environment
  let stated ← libraries.flatMapM fun library ↦ do
    let name ← libraryNameOf library
    let text ← IO.FS.readFile library
    if let .error refusal := Design.read name text then throw (IO.userError refusal.render)
    match Design.exportsOf offered name text with
    | .ok exports => return exports
    | .error reason => throw (IO.userError s!"{reason}.")
  return Design.withExports environment offered stated

/-- Writes a file of TypeScript for every module of the theory of a package into the directory of
the source of the package, writes the conformance suite into a directory, or fails for every rule of
the translator that the theories of packages leave unread and for every refusal of the audit. -/
public def main (arguments : List String) : IO Unit := do
  if let "rules" :: libraries@(_ :: _) := arguments then
    Lean.initSearchPath (← Lean.findSysroot)
    let modules ← libraries.flatMapM fun library ↦ do
      Translator.Lean.Source.modulesOf (← libraryNameOf library)
    -- The rules, their vectors, and the equations of the instances and of the values lie in
    -- modules of their own, which the theory never imports, as the items of the catalog do.
    Translator.Lean.Source.enableInitializers
    let environment ← Lean.importModules
      ((modules ++ [`Translation.Descriptions, `Translation.Comments.Effect,
          `Translation.Names.Effect, `Translation.Rules, `Translation.Vectors,
          `Translation.Instances, `Translation.Values, `Catalog]).map
        ({ module := · })).toArray {}
      (loadExts := true)
    let environment ← withLibraries environment libraries
    let refusals := Translator.Lean.coverageOf (Translator.Lean.Rule.rulesOf environment)
      (Translator.Lean.readExpressionsOf environment) ++
        (← Translator.runIn environment Translator.auditOf)
    unless refusals.isEmpty do
      throw (IO.userError ("\n\n".intercalate (← refusals.mapM (·.render.toString))))
    return
  if let ["compile", file] := arguments then
    Lean.initSearchPath (← Lean.findSysroot)
    Translator.Lean.Source.enableInitializers
    let environment ← Lean.importModules
      ([`Falkara, `Translation, `Catalog].map ({ module := · })).toArray {} (loadExts := true)
    let offered ← Translator.Lean.Export.offeredOf environment
    let compiled ← Translator.runIn
      (Translator.Lean.Export.withOffered environment offered [])
      (Translator.compiledOf (offered := offered))
    IO.FS.writeFile file (Lean.toJson compiled).compress
    return
  if let ["link", file, library, directory] := arguments then
    let name ← libraryNameOf library
    let compiled : Translator.Compiled ← IO.ofExcept
      (Lean.Json.parse (← IO.FS.readFile file) >>= Lean.fromJson?)
    let linking ← IO.ofExcept
      (Design.linkingOf compiled name (← IO.FS.readFile library))
    let directory := System.FilePath.mk directory
    let entrypoint := directory / "Entrypoint.ts"
    let held ← if ← directory.pathExists then do pure (← directory.walkDir).toList else pure []
    let text ← if ← entrypoint.pathExists then do pure (some (← IO.FS.readFile entrypoint))
      else pure none
    match linking.filesOf (linking.choices.map (·.module)).eraseDups directory held text with
    | .ok files => Translator.writeOwnFiles "the translator" held files
    | .error refusals =>
      throw (IO.userError ("\n\n".intercalate (← refusals.mapM (·.render.toString))))
    return
  if let "conformance" :: directory :: libraries := arguments then
    Lean.initSearchPath (← Lean.findSysroot)
    -- The rules and their vectors lie in modules of their own, which the theory never imports, and
    -- the register finds the model among the exports. A vector reads the matchers of the patterns of
    -- its steps and the instances of its monads, which extensions of the environment hold.
    Translator.Lean.Source.enableInitializers
    let environment ← Lean.importModules
      ([`Falkara, `Translation.Descriptions, `Translation.Comments.Effect,
          `Translation.Names.Effect, `Translation.Rules, `Translation.Vectors, `Catalog].map ({ module := · })).toArray {}
      (loadExts := true)
    let environment ← withLibraries environment libraries
    let some mathlib := Translator.mathlibOf? (← IO.FS.readFile "lake-manifest.json")
      | throw (IO.userError (← (Translator.Refusal.render .noMathlib).toString))
    let directory := System.FilePath.mk directory
    -- The suite lies at the top of its directory, beside the files of its package.
    let held ← if ← directory.pathExists then do pure ((← directory.readDir).toList.map (·.path))
      else pure []
    Translator.writeOwnFiles "the translator" held
      [(directory / "Translation.test.ts", ← Translator.runIn environment Translator.vectorFileOf),
        (directory / "ASSUMPTIONS.md",
          ← Translator.runIn environment (Translator.registerFileOf mathlib))]
    return
  -- The JavaScript of a package, the files of its modules erased, which the task that runs the
  -- program writes after the type check and the lint of the TypeScript.
  let (erased, library, directory) ← match arguments with
    | ["javascript", library, directory] => pure (true, library, directory)
    | [library, directory] => pure (false, library, directory)
    | _ => throw (IO.userError (← (Translator.Refusal.render .arguments).toString))
  let directoryOfTheory ← libraryNameOf library
  Lean.initSearchPath (← Lean.findSysroot)
  let modules ← Translator.Lean.Source.modulesOf directoryOfTheory
  -- The rules of the translator and the equations of the instances and of the values lie in
  -- modules of their own, which the theory never imports. The body of a function reads the
  -- matchers of its patterns, whose information an extension of the environment holds, so the
  -- program loads the extensions as it imports, which takes the initializers of the imported
  -- modules. The names that Effect gives lie in a module of their own as well.
  Translator.Lean.Source.enableInitializers
  let environment ← Lean.importModules
    ((modules ++ [`Translation.Descriptions, `Translation.Comments.Effect,
        `Translation.Names.Effect, `Translation.Rules, `Translation.Instances, `Translation.Values, `Catalog]).map ({ module := · })).toArray {}
    (loadExts := true)
  let environment ← withLibraries environment [library]
  let directory := System.FilePath.mk directory
  let entrypoint := directory / "Entrypoint.ts"
  let held ← if ← directory.pathExists then do pure (← directory.walkDir).toList else pure []
  let text ← if ← entrypoint.pathExists then do pure (some (← IO.FS.readFile entrypoint))
    else pure none
  let theory := Design.theoryOf directoryOfTheory
  let files ← Translator.runIn environment do
    let linking ← Translator.linkingOf theory theory modules
    Translator.linkedOrFail (linking.filesOf modules directory held text erased)
  Translator.writeOwnFiles "the translator" held files
