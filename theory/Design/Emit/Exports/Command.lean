/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public meta import Design.Emit.Exports
public meta import Design.Emit.Exports.Written
public meta import Lean.Elab.Command
public meta import Translator.Source.Lean.Export.Item

import Design.Format.Read
import Lean.Message
import Translator.Source.Lean.Export

/-!
# Command

The module defines the command {lit}`export_library`, which gives the module that states it the
exports of a library as the design of the library places them, as a program that reads the design
holds them, so that a check of a design reads the exports that the programs read.

## Implementation Notes

The command takes the path of the design from the directory of the module that states it, as
{lit}`include_str` takes the path of its file.

The command leaves out every declaration of the design that no import of the module gives an export
and, where the design states the export in full, that no import declares, so a check imports the
modules of the theory and the items of the catalog that it needs alone. A module of the theory and
an item give their exports where the module imports them whole, and the comments of the fields where
it imports the module that declares them whole, as Lean keeps documentation from every other
import. An item gives a member alone that the translator writes a counterpart of from the imports of
the module, so a check that reads such a member imports the rules and the equations that it takes.

The command keeps the exports that the module holds already, such as those of the design of another
library or of the sample theory.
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
  let some name := Design.libraryNameOf? path.getString
    | Lean.throwErrorAt path "The path names no design of a library, such as \
        `Simulation.library.json`."
  let directory := (System.FilePath.mk (← Lean.getFileName)).parent.getD "."
  let text ← IO.FS.readFile (directory / path.getString)
  if let .error refusal := Design.read name text then Lean.throwErrorAt path refusal.render
  let environment ← Lean.getEnv
  let catalog ← Translator.Source.Lean.Export.offeredOf environment
  let held := (Design.statedDeclarationsOf name text).filter fun (_, declared) ↦
    -- A declaration that the design states in full needs its declaration alone.
    catalog.any (·.declaration == declared.declaration.toName) ||
      (declared.documentation.isSome && environment.contains declared.declaration.toName)
  match ← Design.writtenExportsOfStated environment catalog name held with
  | .error reason => Lean.throwErrorAt path s!"{reason}."
  | .ok exports =>
    Lean.setEnv
      (Design.withExports environment catalog (Design.withCommandsOf environment exports))

end Design.Exports.Command
