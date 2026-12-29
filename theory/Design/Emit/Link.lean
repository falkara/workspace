/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Driver.Link

import Design.Emit.Exports

/-!
# Link

The module defines the library that the design of a library chooses from a compiled theory, which
{lit}`Translator.Driver.Link` links into the files of its package.

## Implementation Notes

A compiled theory holds every declaration as the theory describes it, so a design that states the
documentation or the names of a declaration itself is refused here, as its declaration compiles from
the theory and the design together.
-/

public section

namespace Design

/-- Gives the library that a design chooses from a compiled theory, given the name of the library
and the text of its design, or refuses with the reason where the text is no design, the compiled
theory lacks a declaration of it, or the design describes a declaration itself. -/
def linkingOf (compiled : Translator.Driver.Compiled) (name text : String) :
    Except String Translator.Driver.Linking := do
  if let .error refusal := Design.read name text then throw refusal.render
  if let some (_, declared) := (statedDeclarationsOf name text).find?
      (·.2.documentation.isSome) then
    throw s!"The design describes `{declared.declaration}` itself, so it compiles with the theory \
      alone."
  let catalog : List Translator.Source.Lean.Export := compiled.declarations.map fun declared ↦ {
    declaration := declared.declaration
    exportedName := declared.exportedName
    comment := ""
    clauses := []
    derived := []
    owner? := declared.owner }
  -- A library takes an item of the catalog without the members that have no counterpart.
  let unwritten := (compiled.declarations.filter fun declared ↦
    declared.owner.isSome && declared.refusal.isSome).map (·.declaration)
  let exports ← (exportsOf catalog name text unwritten).mapError (s!"{·}.")
  return {
    theory := theoryOf name
    compiled
    choices := exports.map fun exported ↦ {
      declaration := exported.declaration
      module := exported.module?.getD .anonymous } }

end Design
