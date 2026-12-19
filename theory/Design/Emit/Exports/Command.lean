/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public meta import Design.Emit.Exports
public meta import Lean.Elab.Command

import Design.Format.Read
import Lean.Message
import Translator.Lean.Export

/-!
# Command

The module defines the command {lit}`export_library`, which gives the module that states it the
exports of a library as the design of the library places them, as a program that reads the design
holds them, so that a check of a design reads the exports that the programs read.

## Implementation Notes

The command takes the path of the design from the directory of the module that states it, as
{lit}`include_str` takes the path of its file.

The command leaves out every declaration of the design that no module of the binding that the module
imports exports, so a check imports the modules of the binding that it needs alone.
-/

public meta section

namespace Design.Exports.Command

/-- The syntax of the exports of a library: the path of the design of the library from the
directory of the module. -/
syntax (name := exportLibrary) "export_library " str : command

/-- Gives the module the exports of the library that the command names, or refuses a path that names
no design of a library, a file that it cannot read, and a declaration that takes no export. -/
@[command_elab exportLibrary]
def elaborateExportLibrary : Lean.Elab.Command.CommandElab := fun command ↦ do
  let `(export_library $path:str) := command | Lean.Elab.throwUnsupportedSyntax
  let file := System.FilePath.mk path.getString
  let some name := file.fileName.bind (·.dropSuffix? ".library.json") |
    Lean.throwErrorAt path "The path names no design of a library, such as \
      `Simulation.library.json`."
  let name := name.toString
  let directory := (System.FilePath.mk (← Lean.getFileName)).parent.getD "."
  let text ← IO.FS.readFile (directory / file)
  if let .error refusal := Design.read name text then Lean.throwErrorAt path refusal.render
  let environment ← Lean.getEnv
  let catalog := Translator.Lean.Export.catalogOf environment
  let held := (Design.statedDeclarationsOf name text).filter fun (_, declared) ↦
    catalog.any (·.declaration == declared.declaration.toName)
  match held.mapM fun (path, declared) ↦
      Design.statedExportOf catalog (Design.bindingOf name) path declared with
  | .error reason => Lean.throwErrorAt path s!"{reason}."
  | .ok exports => Lean.setEnv (Design.withExports environment exports)

end Design.Exports.Command
