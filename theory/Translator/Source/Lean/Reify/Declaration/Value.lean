/-
Copyright (c) 2026 Filip Falcon. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: Filip Falcon
-/
module

public import Translator.Source.Lean.Reify.Declaration.Basic

import Translator.Source.Lean.Evaluate

/-!
# Value

The module defines the reading of a value of the theory into a declaration of the core: the tree of
its type and its value as the module {lit}`Evaluate` gives it.

## Implementation Notes

A value is reduced by the kernel of Lean rather than computed by the compiler, so the reading holds
the value that the kernel checks every theorem of the value against. A value that the rules give an
equation is reduced from the right side of the equation, a closed term that the kernel has checked
the declaration equal to, which takes it milliseconds where the declaration takes it seconds.
-/

public section

namespace Translator.Source.Lean

/-- Gives the declarations of the core that a value takes, or refuses with the reason where it has
none. -/
def readValue (subject : Subject) : Lean.MetaM (List (Core.Declaration Tree Tree)) :=
  subject.withParameters fun _ _ rest _ ↦ do
    let name := subject.name
    let environment := subject.environment
    -- The value is evaluated apart from the reading, by the kernel of Lean alone, from the right
    -- side of the equation that the rules give the value, where they give one.
    let expression ← match Rule.valueEquationOf? environment name with
      | some equation =>
        match (← Lean.getConstInfo equation).type.eq? with
        | some (_, _, right) => pure right
        | none => Lean.throwError (Refusal.render (.noValueEquality equation))
      | none => pure (Lean.mkConst name)
    let value ← match Evaluate.valueOf environment name unfoldingDepth rest
        expression with
      | .ok value => pure value
      | .error refusal => Lean.throwError refusal.render
    let moduleOf := Source.declaringModuleOf environment
    if let some structureName := Evaluate.foreignStructureOf? moduleOf (moduleOf name) value then
      Lean.throwError (Refusal.render (.foreignStructureValue name structureName))
    return [.value name (← subject.comment) (← reify subject.context (fuelOf rest) rest) value]

end Translator.Source.Lean
