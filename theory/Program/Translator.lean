/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

import Design.Emit.Exports
import Design.Emit.Exports.Written
import Translator.Driver.Conformance
import Translator.Source.Lean.Export.Item
import Translator.Source.Lean.Coverage
import Translator.Driver.Package
import Translator.Driver.Python
import Translator.Driver.Store
import Translator.Driver.Translate
import Translator.Driver.Write

/-!
# Translator

The module defines the program {lit}`translator`, which writes the declarations of the theory of a
package that the design of its library exports into files of TypeScript, a file for every module of
the theory, as {module}`Translator.Driver.Package` gives them. The program takes the design of the
library, such as {lit}`libraries/cli/Cli.library.json` for the theory in {lit}`Falkara/Cli` and the
vectors in {lit}`Translation/Vectors/Cli`, and the directory of the source of the package, and
writes every file that the theory takes into the directory, such as {lit}`Filename.ts` for
{lit}`Falkara/Cli/Filename.lean`, with the entry point {lit}`Entrypoint.ts` and the files of tests.
The program writes no path that holds a file by hand, which a file whose first line is no header of
a program of the theory is, and fails there, and it fails as well for every file of the directory
that the translator wrote and that the run writes no longer, such as the file of a module deleted
from the theory, and writes nothing, until a person deletes the file.

Given the word {lit}`rules` and the designs of the libraries, such as
{lit}`libraries/simulation/Simulation.library.json`, the program writes nothing and fails with a
reason for every rule of the translator that no expression that it reads of the theories and of the
records of the translation meets, and for every word of a vocabulary of the core that no rule gives
a constant, by {module}`Translator.Source.Lean.Coverage`, so a rule and a word that nothing uses
fail the program, and for every refusal of the audit of
{lit}`Translator.Target.JavaScript.Runtime.Audit`: a rule of Effect that assumes a statement no
vector checks, and a function that a library exports and no vector checks.

Given the word {lit}`javascript`, the design of a library, and a directory, the
program writes the JavaScript of the file of every module of the theory into the directory, such as
{lit}`Coalgebra/MealyMachine.js`, the file of TypeScript without its types, which the task that runs
it writes once the type check and the lint of the TypeScript pass.

Given the word {lit}`python`, the design of a library, such as
{lit}`libraries/proportion/Proportion.library.json`, and a directory, the program writes the Python
of every module of the theory into the directory, such as {lit}`scaling.py`, with a file of tests of
its functions, such as {lit}`test_scaling.py`, as {module}`Translator.Driver.Python` gives them. It
writes no theorem that the design exports, as a theorem has no counterpart in Python, and fails with
a reason and writes nothing where the target refuses a declaration. The directory holds the Python
alone, as the program takes every other file of the translator in it for a stale one.

Given the words {lit}`python conformance` and a directory, the program writes the modules of the
sample theory {lit}`Fixture/Arithmetic` and {lit}`Fixture/Dial` into the directory instead, with
tests that check every rule of the target Python at samples of its arguments.

Given the word {lit}`compile` and a path, the program compiles every declaration that the theory
offers and writes the compiled theory to the path as JSON, such as
{lit}`applications/checker/assets/Theory.compiled`, which the program {lit}`checker` links a library
from.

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

The program reads the files, calls the functions of {module}`Translator.Driver.Package`,
{module}`Translator.Driver.Python`, {module}`Translator.Driver.Conformance`, and
{module}`Translator.Source.Lean.Coverage`, which compute every file and every refusal, and writes
what they give. Every mode imports the modules of
the theory with their environment extensions and runs their initializers, the writing of the files
for the information of the matchers that the body of a function takes its patterns apart by, and
every mode for the instances of the monads that a function in a monad is written at.

The rules of the translator lie in a module of their own, {lit}`Translation.Rules`, which no module
of the theory imports, so the program imports it beside the theory.
-/

/-- Gives the name of the library whose design lies at a path, or fails where the path names none. -/
def libraryNameOf (library : String) : IO String := do
  let some name := Design.libraryNameOf? library
    | throw (IO.userError (← (Translator.Driver.Refusal.render .arguments).toString))
  return name

/-- Gives an environment with the exports that the designs of libraries at paths state, or fails
where a path names no design of a library, the text at a path is no design, or a declaration of a
design takes no export. -/
def withLibraries (environment : Lean.Environment) (libraries : List String) :
    IO Lean.Environment := do
  let offered ← Translator.Source.Lean.Export.offeredOf environment
  let stated ← libraries.flatMapM fun library ↦ do
    let name ← libraryNameOf library
    let text ← IO.FS.readFile library
    if let .error refusal := Design.read name text then throw (IO.userError refusal.render)
    match ← Design.writtenExportsOf environment offered name text with
    | .ok exports => return exports
    | .error reason => throw (IO.userError s!"{reason}.")
  return Design.withExports environment offered stated

/-- Writes the files of Python of modules of a theory into a directory, given the designs of the
libraries that export their declarations and whether the tests check samples, or fails with the
reason where the target Python refuses a declaration. -/
def writePython (theory : Lean.Name) (modules : List Lean.Name) (libraries : List String)
    (directory : System.FilePath) (sampled : Bool) : IO Unit := do
  Lean.initSearchPath (← Lean.findSysroot)
  Translator.Source.Lean.Source.enableInitializers
  let environment ← Lean.importModules
    ((modules ++ [`Translation.Rules]).map ({ module := · })).toArray {} (loadExts := true)
  let environment ← withLibraries environment libraries
  let held ← if ← directory.pathExists then do pure (← directory.walkDir).toList else pure []
  let files ← Translator.Driver.runIn environment do
    Translator.Driver.linkedOrFail
      (← Translator.Driver.Python.filesOf theory modules directory sampled)
  Translator.Driver.writeOwnFiles "the translator" held files

/-- Writes a file of TypeScript for every module of the theory of a package into the directory of
the source of the package, writes the files of Python of the package or of the sample theory or the
conformance suite into a directory, or fails for every rule of the translator that the theories of
packages leave unread and for every refusal of the audit. -/
public def main (arguments : List String) : IO Unit := do
  if let ["python", "conformance", directory] := arguments then
    writePython `Fixture [`Fixture.Arithmetic, `Fixture.Dial] [] directory (sampled := true)
    return
  if let ["python", library, directory] := arguments then
    let name ← libraryNameOf library
    writePython (Design.theoryOf name) (← Translator.Source.Lean.Source.modulesOf name) [library]
      directory (sampled := false)
    return
  if let "rules" :: libraries@(_ :: _) := arguments then
    Lean.initSearchPath (← Lean.findSysroot)
    let modules ← libraries.flatMapM fun library ↦ do
      Translator.Source.Lean.Source.modulesOf (← libraryNameOf library)
    -- The rules, their vectors, and the equations of the instances and of the values lie in
    -- modules of their own, which the theory never imports, as the items of the catalog do.
    Translator.Source.Lean.Source.enableInitializers
    let environment ← Lean.importModules
      ((modules ++ [`Translation.Descriptions, `Translation.Comments.Effect,
          `Translation.Names.Effect, `Translation.Rules, `Translation.Vectors,
          `Translation.Instances, `Translation.Values, `Catalog]).map
        ({ module := · })).toArray {}
      (loadExts := true)
    let environment ← withLibraries environment libraries
    let refusals :=
      (Translator.Source.Lean.coverageOf (Translator.Source.Lean.Rule.rulesOf environment)
        (Translator.Source.Lean.readExpressionsOf environment)).map .source ++
        (← Translator.Driver.runIn environment Translator.Driver.auditOf)
    unless refusals.isEmpty do
      throw (IO.userError ("\n\n".intercalate (← refusals.mapM (·.render.toString))))
    return
  if let ["compile", file] := arguments then
    IO.FS.writeFile file (← Translator.Driver.compileTheory).render
    return
  if let "conformance" :: directory :: libraries := arguments then
    Lean.initSearchPath (← Lean.findSysroot)
    -- The rules, their vectors, and the equations of the instances and of the values, which tell
    -- the members that a library takes, lie in modules of their own, which the theory never
    -- imports, and the register finds the model among the exports. A vector reads the matchers of
    -- the patterns of its steps and the instances of its monads, which extensions of the
    -- environment hold.
    Translator.Source.Lean.Source.enableInitializers
    let environment ← Lean.importModules
      ([`Falkara, `Translation.Descriptions, `Translation.Comments.Effect,
          `Translation.Names.Effect, `Translation.Rules, `Translation.Vectors,
          `Translation.Instances, `Translation.Values, `Catalog].map ({ module := · })).toArray {}
      (loadExts := true)
    let environment ← withLibraries environment libraries
    let some mathlib := Translator.Driver.mathlibOf? (← IO.FS.readFile "lake-manifest.json")
      | throw (IO.userError (← (Translator.Driver.Refusal.render .noMathlib).toString))
    let directory := System.FilePath.mk directory
    -- The suite lies at the top of its directory, beside the files of its package.
    let held ← if ← directory.pathExists then do pure ((← directory.readDir).toList.map (·.path))
      else pure []
    Translator.Driver.writeOwnFiles "the translator" held
      [(directory / "Translation.test.ts",
          ← Translator.Driver.runIn environment Translator.Driver.vectorFileOf),
        (directory / "ASSUMPTIONS.md",
          ← Translator.Driver.runIn environment (Translator.Driver.registerFileOf mathlib))]
    return
  -- The JavaScript of a package, the files of its modules erased, which the task that runs the
  -- program writes after the type check and the lint of the TypeScript.
  let (erased, library, directory) ← match arguments with
    | ["javascript", library, directory] => pure (true, library, directory)
    | [library, directory] => pure (false, library, directory)
    | _ => throw (IO.userError (← (Translator.Driver.Refusal.render .arguments).toString))
  let directoryOfTheory ← libraryNameOf library
  Lean.initSearchPath (← Lean.findSysroot)
  let modules ← Translator.Source.Lean.Source.modulesOf directoryOfTheory
  -- The rules of the translator and the equations of the instances and of the values lie in
  -- modules of their own, which the theory never imports. The body of a function reads the
  -- matchers of its patterns, whose information an extension of the environment holds, so the
  -- program loads the extensions as it imports, which takes the initializers of the imported
  -- modules. The names that Effect gives lie in a module of their own as well.
  Translator.Source.Lean.Source.enableInitializers
  let environment ← Lean.importModules
    ((modules ++ [`Translation.Descriptions, `Translation.Comments.Effect,
        `Translation.Names.Effect, `Translation.Rules, `Translation.Instances,
        `Translation.Values, `Catalog]).map ({ module := · })).toArray {}
    (loadExts := true)
  let environment ← withLibraries environment [library]
  let directory := System.FilePath.mk directory
  let entrypoint := directory / "Entrypoint.ts"
  let held ← if ← directory.pathExists then do pure (← directory.walkDir).toList else pure []
  let text ← if ← entrypoint.pathExists then do pure (some (← IO.FS.readFile entrypoint))
    else pure none
  let theory := Design.theoryOf directoryOfTheory
  let files ← Translator.Driver.runIn environment do
    let linking ← Translator.Driver.linkingOf theory theory modules
    Translator.Driver.linkedOrFail (linking.filesOf modules directory held text erased)
  Translator.Driver.writeOwnFiles "the translator" held files
