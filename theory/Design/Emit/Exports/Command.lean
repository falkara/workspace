/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public meta import Design.Emit.Exports
public meta import Lean.Elab.Command
public meta import Translator.Lean.Export.Item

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

The command leaves out every declaration of the design that no import of the module gives an export,
so a check imports the modules of the binding and the items of the catalog that it needs alone. An item gives its export where the module imports the item whole, and the comments of the
fields where it imports the module that declares them whole, as Lean keeps documentation from every
other import.

The command keeps the exports of the binding that the design states not, such as those of another
package.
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
  let catalog ← Translator.Lean.Export.offeredOf environment
  let held := (Design.statedDeclarationsOf name text).filter fun (_, declared) ↦
    catalog.any (·.declaration == declared.declaration.toName)
  match held.mapM fun (path, declared) ↦
      Design.statedExportOf catalog (Design.bindingOf name) path declared with
  | .error reason => Lean.throwErrorAt path s!"{reason}."
  | .ok exports =>
    Lean.setEnv (Design.withExports environment (Design.withBindingOf environment exports))

end Design.Exports.Command
