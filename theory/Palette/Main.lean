/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

import Checker.Image
import Design.Exports
import LeanExport.Basic
import Palette.Image
import Palette.Theory
import Translator.Translate
import Translator.Write

/-!
# Main

The module defines the program {lit}`palette`, which writes what modules of the theory give the
editor and its checker, as {module}`Palette.Theory` and {module}`Palette.Image` give it. The program takes the
design of a library, such as {lit}`libraries/simulation/Simulation.library.json`, whose
declarations are the exports of the library in place of those of its binding, the file of the
palette of the editor, such as
{lit}`applications/editor/src/Palette.theory.ts`, the file of the image of the checker, such as
{lit}`applications/checker/assets/Simulation.export`, and modules of the theory, such as
{lit}`Falkara.Simulation.Coalgebra.MealyMachine`. It writes the image into its file first, the
export of Lean of every leaf of the palettes of the modules, of the definitions of the grammar of
the wiring of machines, and of every constant that they name, proofs included, and then the palette
into its file: a primitive for every declaration of the modules that lowers into the primitives of
the palette, each with its definition as the file of its module writes it, beside the plumbing of a
diagram of signals and the identity of the image that the program wrote. The program writes no
palette over a file by hand, a file whose first line is no header of a program of the theory, and
fails for every file beside the palette that it wrote and that the run writes no longer, such as a
palette of an earlier name, until a person deletes it.

## Implementation Notes

The program reads the texts of the modules and the image that it writes, calls the functions of
{module}`Palette.Theory` and {module}`Palette.Image`, and writes what they give. It imports the modules of the theory, and
those of its binding where the design states no export, with their environment extensions and runs
their initializers, as a function in a monad
takes the instances of the monad, which an extension of the environment holds, and the rules of the
translator lie in a module of their own, which the theory never imports.

The palette takes the identity of the image that the program writes in the same run, so the palette
and the image that the checker holds always go together.
-/

/-- Writes the image of the checker and the palette of the editor that modules of the theory of a
package take into their files. -/
public def main (arguments : List String) : IO Unit := do
  let library :: paletteFile :: imageFile :: moduleNames@(_ :: _) := arguments
    | throw (IO.userError (← Palette.PaletteRefusal.arguments.render.toString))
  let some directoryOfTheory :=
      Design.libraryNameOf? ((System.FilePath.mk library).fileName.getD "")
    | throw (IO.userError (← Palette.PaletteRefusal.arguments.render.toString))
  Lean.initSearchPath (← Lean.findSysroot)
  let theory := Lean.Name.mkStr `Falkara directoryOfTheory
  Translator.Lean.Source.enableInitializers
  -- The exports of the library as its design states them, in place of those of its binding where
  -- it states any.
  let exports ← match Design.exportsOf directoryOfTheory (← IO.FS.readFile library) with
    | .ok exports => pure exports
    | .error reason => throw (IO.userError s!"{reason}.")
  let environment ← Lean.importModules
    -- The boxes of Falkara Workspace, which the operations of the palette name.
    ((Design.importedOf directoryOfTheory
          (← Translator.Lean.Source.modulesOf directoryOfTheory) exports ++
        [`Translation.Rules, `Operation]).map ({ module := · })).toArray {}
    (loadExts := true)
  let environment := Design.withExports environment exports
  let modules ← moduleNames.mapM fun moduleName ↦ do
    let module := moduleName.toName
    return (module, ← IO.FS.readFile (Lean.modToFilePath "." module "lean"))
  -- The image is the export of Lean of its constants and of every constant that they name.
  let (imageEnvironment, roots) ← Translator.runIn environment (Palette.imageOf theory modules)
  IO.FS.withFile imageFile .write fun handle ↦
    IO.withStdout (.ofHandle handle) (LeanExport.dumpEnv imageEnvironment roots)
  let paletteFile := System.FilePath.mk paletteFile
  let directory := paletteFile.parent.getD "."
  -- Every file beside the palette, by a path of the same form as the path of the palette.
  let held ← if ← directory.pathExists then do
      pure ((← directory.readDir).toList.map (paletteFile.withFileName ·.fileName))
    else pure []
  Translator.writeOwnFiles "the palette program" held
    [(paletteFile, ← Translator.runIn environment (Palette.paletteOf theory theory modules
      (Checker.Image.identityOf (← IO.FS.readBinFile imageFile))))]
