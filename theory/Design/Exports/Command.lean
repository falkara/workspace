/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public meta import Design.Exports
public meta import Lean.Elab.Command

import Lean.Message
import Translator.Export.Basic

/-!
# Command

The module defines the command {lit}`export_library`, which gives the module that states it the
exports of a library as the design of the library states them, as a program that reads the design
holds them, so that a check of the theory reads the exports that the programs read.

## Implementation Notes

The command takes the path of the design from the directory of the module that states it, as
{lit}`include_str` takes the path of its file.

The command leaves out the export of every declaration that the environment lacks, so a module
takes the exports of the modules of the theory that it imports alone, and of every declaration that
a module it imports exports already, so no declaration takes two exports.

The command runs while a module compiles, so it lies in a meta section.
-/

public meta section

namespace Design.Exports.Command

/-- The syntax of the exports of a library: the path of the design of the library from the
directory of the module. -/
syntax (name := exportLibrary) "export_library " str : command

/-- The command that gives the module the exports of a library, refusing a path that names no
design of a library, a file that it cannot read, and a declaration that takes no export. -/
@[command_elab exportLibrary]
def elaborateExports : Lean.Elab.Command.CommandElab := fun command ↦ do
  let `(export_library $path:str) := command
    | Lean.Elab.throwUnsupportedSyntax
  let file := System.FilePath.mk path.getString
  let some name := file.fileName.bind Design.libraryNameOf?
    | Lean.throwErrorAt path "The path names no design of a library, such as \
        `Simulation.library.json`."
  let directory := (System.FilePath.mk (← Lean.getFileName)).parent.getD "."
  let text ← IO.FS.readFile (directory / file)
  match Design.exportsOf name text with
  | .error reason => Lean.throwErrorAt path m!"The design gives no exports, as {reason}."
  | .ok exports =>
    let environment ← Lean.getEnv
    let held := exports.filter fun declared ↦ environment.contains declared.declaration &&
      !Translator.Export.isExported environment declared.declaration
    -- An export records the name of its declaration alone, which `lake shake` sees in no constant.
    Lean.Elab.Command.liftCoreM <| held.forM fun declared ↦
      Lean.recordExtraModUseFromDecl declared.declaration (isMeta := false)
    Lean.setEnv (Design.withExports environment held)

end Design.Exports.Command
