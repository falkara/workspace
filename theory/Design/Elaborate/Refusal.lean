/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Lean.Message

/-!
# Refusal

The module defines the refusals of the program {lit}`elaborator` that are no refusal of a design: a
call of the program with other arguments than it takes, and rules of the translator that give no
grammar of the wiring of machines for the image of the checker, each with the message that it
renders. A refusal of a design is a value of its diagnostics, {lit}`DesignRefusal` of
{lit}`Design/Format/Refusal`, which the program writes rather than fails with.

## Implementation Notes

A refusal is data, which renders its message only where it is reported, as a refusal of the
translator does.
-/

public section

namespace Design.Elaborate

/-- A reason why the program {lit}`elaborator` writes nothing. -/
inductive CheckRefusal where
  /-- The program takes other arguments than the directory of a theory, a design file or a diagram
  of signals, and a directory, a library and its directory, the word {lit}`schemas` and a
  directory, or the word {lit}`palette`, the directory of a theory, the file of the palette, the
  file of the image, and modules of the theory. -/
  | arguments
  /-- The rules of the translator give no grammar of the wiring of machines, which the image of the
  checker holds. -/
  | noGrammar

/-- Gives the message of a refusal of the program {lit}`elaborator`. -/
def CheckRefusal.render : CheckRefusal → Lean.MessageData
  | .arguments => m!"The program `elaborator` takes the directory of the theory of a package, such as \
      `Simulation`, a design file, `<Name>.design.json`, or a diagram of signals, \
      `<Name>.wiring.json`, and the directory to write its diagnostics and its program into, a \
      library, `<Name>.library.json`, and the directory of the library to write its diagnostics \
      and the modules of its source into, `schemas` and the directory of the source of the \
      editor to write the schemas of a design file and of its diagnostics into, or `palette`, the \
      directory of the theory of a package, the file of TypeScript to write the palette of the \
      editor into, the file to write the image of the checker into, and the modules of the theory \
      whose declarations the palette offers, such as `Falkara.Simulation.Coalgebra.MealyMachine`."
  | .noGrammar => m!"The rules of the translator give no grammar of the wiring of machines."

end Design.Elaborate
