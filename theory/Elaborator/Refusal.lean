/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under MIT license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Lean.Message

/-!
# Refusal

The module defines the refusals of the program {lit}`elaborator` that are no refusal of a design: a call
of the program with other arguments than it takes, with the message that it renders. A refusal of a
design is a value of its diagnostics, {lit}`DesignRefusal` of {lit}`Design/Refusal`, which the
program writes rather than fails with.

## Implementation Notes

A refusal is data, which renders its message only where it is reported, as a refusal of the
translator does.
-/

public section

namespace Elaborator

/-- A reason why the program {lit}`elaborator` writes nothing. -/
inductive CheckRefusal where
  /-- The program takes other arguments than the design of a library, a design file or a diagram
  of signals, and a directory, a library and its directory, or the word {lit}`schemas` and a
  directory. -/
  | arguments

/-- Gives the message of a refusal of the program {lit}`elaborator`. -/
def CheckRefusal.render : CheckRefusal → Lean.MessageData
  | .arguments => m!"The program `elaborator` takes the design of a library, whose declarations \
      are the exports of the library, such as `Simulation.library.json`, a design file, `<Name>.design.json`, or a diagram of signals, \
      `<Name>.wiring.json`, and the directory to write its diagnostics and its program into, a \
      library, `<Name>.library.json`, and the directory of the library to write its diagnostics \
      and the modules of its source into, or `schemas` and the directory of the source of the \
      editor to write the schemas of a design file and of its diagnostics into."

end Elaborator
